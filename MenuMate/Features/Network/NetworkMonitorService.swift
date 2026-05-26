import Foundation
@preconcurrency import Combine
import Network
import Defaults
import os

public actor NetworkMonitorService {
    public static let shared = NetworkMonitorService()

    // MARK: - State

    private var timer: Task<Void, Never>?
    private var pathMonitor: NWPathMonitor?
    private var pathQueue = DispatchQueue(label: "io.github.MenuMate.NWPathMonitor")
    private var lastDefaultRouteInterface: String?
    private var lastReadings: [String: TrafficCounter.InterfaceBytes] = [:]
    private var lastSampleAt: Date?
    private var rxSmoother = EMASmoother(alpha: 0.3)
    private var txSmoother = EMASmoother(alpha: 0.3)
    private var history: [NetworkSnapshot] = []
    private let historyCap = 120

    nonisolated(unsafe) private let snapshotSubject = CurrentValueSubject<NetworkSnapshot, Never>(NetworkSnapshot())
    nonisolated(unsafe) private let totalsSubject = CurrentValueSubject<TrafficTotals, Never>(TrafficTotals())

    private lazy var repo = TrafficRepository(db: AppDatabase.shared.writer)
    private var currentMinuteAccumRx: Int64 = 0
    private var currentMinuteAccumTx: Int64 = 0
    private var currentMinute: Int64 = 0
    private var totalsRefreshCounter = 0

    nonisolated public var snapshotPublisher: AnyPublisher<NetworkSnapshot, Never> {
        snapshotSubject.eraseToAnyPublisher()
    }

    nonisolated public var totalsPublisher: AnyPublisher<TrafficTotals, Never> {
        totalsSubject.eraseToAnyPublisher()
    }

    // MARK: - Lifecycle

    public func start() async {
        guard timer == nil else { return }
        Logger.network.info("NetworkMonitorService starting")
        startPathMonitor()
        startSamplingLoop()
        // 启动后即刷一次累计
        if let totals = try? await loadTotals() {
            totalsSubject.send(totals)
        }
    }

    public func stop() async {
        timer?.cancel()
        timer = nil
        pathMonitor?.cancel()
        pathMonitor = nil
        Logger.network.info("NetworkMonitorService stopped")
    }

    public func reconfigure() async {
        // EMA / 采样间隔等会在下次 tick 时自动读取最新 Defaults。
    }

    public func refreshNetworkInfo() async -> NetworkInfo {
        let activeInterface = lastDefaultRouteInterface
        let local = LocalNetInfo.localIPv4(interfaceName: activeInterface)
        let gw = LocalNetInfo.defaultGatewayIPv4()
        let publicIP = await PublicIPFetcher.fetch()
        return NetworkInfo(publicIP: publicIP, localIPv4: local, gatewayIP: gw)
    }

    public func recentHistory(seconds: Int) async -> [NetworkSnapshot] {
        let cutoff = Date().addingTimeInterval(-Double(seconds))
        return history.filter { $0.timestamp >= cutoff }
    }

    // MARK: - Internals

    private func startPathMonitor() {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            Task { [weak self] in
                await self?.applyPath(path)
            }
        }
        monitor.start(queue: pathQueue)
        self.pathMonitor = monitor
    }

    private func applyPath(_ path: NWPath) async {
        // 取第一个可用接口作为默认路由接口名
        if let iface = path.availableInterfaces.first {
            lastDefaultRouteInterface = iface.name
        } else {
            lastDefaultRouteInterface = nil
        }
    }

    private func startSamplingLoop() {
        timer = Task { [weak self] in
            while !Task.isCancelled {
                let interval = Defaults[.samplingInterval].rawValue
                await self?.tick()
                try? await Task.sleep(nanoseconds: UInt64(interval) * 1_000_000_000)
            }
        }
    }

    private func tick() async {
        let now = Date()
        guard let readings = try? TrafficCounter.readAll() else {
            return
        }
        let strategy = Defaults[.interfaceStrategy]
        let includeVPN = Defaults[.includeVPNTraffic]
        let manualSelection = Set(Defaults[.manualInterfaces])
        let targetNames = selectInterfaces(
            readings: readings,
            strategy: strategy,
            includeVPN: includeVPN,
            manual: manualSelection
        )

        // 累计 delta
        var rxDelta: Int64 = 0
        var txDelta: Int64 = 0
        for r in readings where targetNames.contains(r.name) {
            if let prev = lastReadings[r.name] {
                let dRx = Int64(r.rxBytes &- prev.rxBytes)
                let dTx = Int64(r.txBytes &- prev.txBytes)
                if dRx >= 0, dRx < 50_000_000_000 { rxDelta += dRx }
                if dTx >= 0, dTx < 50_000_000_000 { txDelta += dTx }
            }
        }
        // 全量更新 lastReadings（不只是 target，便于切换策略时连续）
        var map: [String: TrafficCounter.InterfaceBytes] = [:]
        for r in readings { map[r.name] = r }
        lastReadings = map

        let interval: Double
        if let lastSampleAt {
            interval = max(0.1, now.timeIntervalSince(lastSampleAt))
        } else {
            interval = Double(Defaults[.samplingInterval].rawValue)
        }
        lastSampleAt = now

        // 首次：仅记录基线，不发布
        if rxDelta == 0 && txDelta == 0 && history.isEmpty && lastReadings.count > 0 && !targetNames.isEmpty {
            // 首次循环也允许发布 0
        }

        let rawRx = Double(rxDelta) / interval
        let rawTx = Double(txDelta) / interval

        let emaOn = Defaults[.emaEnabled]
        let displayedRx = emaOn ? rxSmoother.update(rawRx) : rawRx
        let displayedTx = emaOn ? txSmoother.update(rawTx) : rawTx
        if !emaOn {
            rxSmoother.reset(rawRx)
            txSmoother.reset(rawTx)
        }

        let activeIface: String? = (strategy == .defaultRoute) ? lastDefaultRouteInterface
                                                                : (targetNames.count == 1 ? targetNames.first : nil)
        let snapshot = NetworkSnapshot(
            uploadBytesPerSec: displayedTx,
            downloadBytesPerSec: displayedRx,
            rawUploadBytesPerSec: rawTx,
            rawDownloadBytesPerSec: rawRx,
            activeInterface: activeIface,
            timestamp: now
        )
        history.append(snapshot)
        if history.count > historyCap {
            history.removeFirst(history.count - historyCap)
        }
        snapshotSubject.send(snapshot)

        // 累计到当前分钟
        let nowMinute = Int64(now.timeIntervalSince1970 / 60)
        if currentMinute == 0 {
            currentMinute = nowMinute
        }
        if nowMinute != currentMinute {
            // flush 上一分钟
            try? repo.appendMinute(tsMinute: currentMinute, rxDelta: currentMinuteAccumRx, txDelta: currentMinuteAccumTx)
            currentMinute = nowMinute
            currentMinuteAccumRx = 0
            currentMinuteAccumTx = 0
            // 顺便 purge 老数据
            try? repo.purgeOlderThan(days: 35)
        }
        currentMinuteAccumRx += rxDelta
        currentMinuteAccumTx += txDelta

        // 周期刷新 totals
        totalsRefreshCounter += 1
        if totalsRefreshCounter >= 10 {
            totalsRefreshCounter = 0
            if let totals = try? await loadTotals() {
                totalsSubject.send(totals)
            }
        }
    }

    private func loadTotals() async throws -> TrafficTotals {
        let today = try repo.todayTotals()
        let month = try repo.last30DaysTotals()
        return TrafficTotals(
            todayUploadBytes: today.tx + currentMinuteAccumTx,
            todayDownloadBytes: today.rx + currentMinuteAccumRx,
            monthUploadBytes: month.tx + currentMinuteAccumTx,
            monthDownloadBytes: month.rx + currentMinuteAccumRx
        )
    }

    private func selectInterfaces(readings: [TrafficCounter.InterfaceBytes],
                                  strategy: InterfaceStrategy,
                                  includeVPN: Bool,
                                  manual: Set<String>) -> Set<String> {
        let all = InterfaceEnumerator.all()
        let classify: [String: NetworkInterface] = Dictionary(uniqueKeysWithValues: all.map { ($0.name, $0) })

        func acceptable(_ name: String) -> Bool {
            guard let info = classify[name] else { return false }
            if info.isLoopbackOrSystem { return false }
            if info.isVPN && !includeVPN { return false }
            return true
        }

        switch strategy {
        case .defaultRoute:
            if let active = lastDefaultRouteInterface, acceptable(active) {
                return [active]
            }
            // 兜底：第一个物理接口
            if let first = readings.map(\.name).first(where: { (classify[$0]?.isPhysical ?? false) && acceptable($0) }) {
                return [first]
            }
            return []
        case .sumAllPhysical:
            return Set(readings.map(\.name).filter { (classify[$0]?.isPhysical ?? false) && acceptable($0) })
        case .manual:
            return Set(manual.filter { acceptable($0) })
        }
    }
}
