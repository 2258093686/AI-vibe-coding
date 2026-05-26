import SwiftUI
import AppKit
import Combine

/// 用于剪贴板列表 + 搜索 + 类型过滤的共享 view model（@MainActor）。
@MainActor
final class ClipboardViewModel: ObservableObject {
    @Published var items: [ClipboardItem] = []
    @Published var query: String = ""
    @Published var typeFilter: ClipboardItemType? = nil
    @Published var selectedId: String?

    private var cancellables = Set<AnyCancellable>()
    private var searchTask: Task<Void, Never>?

    init() {
        ClipboardService.shared.itemsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] all in
                guard let self else { return }
                if self.query.isEmpty && self.typeFilter == nil {
                    self.items = all
                    if self.selectedId == nil { self.selectedId = all.first?.id }
                } else {
                    self.scheduleSearch()
                }
            }
            .store(in: &cancellables)

        $query
            .removeDuplicates()
            .debounce(for: .milliseconds(150), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.scheduleSearch() }
            .store(in: &cancellables)

        $typeFilter
            .removeDuplicates()
            .sink { [weak self] _ in self?.scheduleSearch() }
            .store(in: &cancellables)
    }

    func scheduleSearch() {
        searchTask?.cancel()
        let q = query
        let t = typeFilter
        searchTask = Task { [weak self] in
            guard let self else { return }
            let results = await ClipboardService.shared.search(query: q, type: t)
            await MainActor.run {
                self.items = results
                if self.selectedId == nil || !results.contains(where: { $0.id == self.selectedId }) {
                    self.selectedId = results.first?.id
                }
            }
        }
    }

    func selectIndex(_ idx: Int) {
        guard idx >= 0, idx < items.count else { return }
        selectedId = items[idx].id
    }

    func moveSelection(by delta: Int) {
        guard !items.isEmpty else { return }
        let curIdx = items.firstIndex(where: { $0.id == selectedId }) ?? 0
        let next = max(0, min(items.count - 1, curIdx + delta))
        selectedId = items[next].id
    }

    func pasteCurrent(closingPanel: (() -> Void)? = nil) {
        guard let id = selectedId else { return }
        Task {
            try? await ClipboardService.shared.writeBack(itemId: id)
            await MainActor.run { closingPanel?() }
        }
    }

    func pasteAtIndex(_ idx: Int, closingPanel: (() -> Void)? = nil) {
        guard idx >= 0, idx < items.count else { return }
        let id = items[idx].id
        Task {
            try? await ClipboardService.shared.writeBack(itemId: id)
            await MainActor.run { closingPanel?() }
        }
    }

    func togglePin(_ id: String) {
        Task { try? await ClipboardService.shared.togglePin(itemId: id) }
    }

    func delete(_ id: String) {
        Task { try? await ClipboardService.shared.delete(itemId: id) }
    }

    func clearAll() {
        Task { try? await ClipboardService.shared.clearAll() }
    }
}

struct ClipboardListView: View {
    @StateObject var vm: ClipboardViewModel
    var showSearch: Bool = true
    var onPick: (() -> Void)? = nil
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(spacing: 0) {
            if showSearch {
                searchBar
                typeBar
                Divider()
            }
            if vm.items.isEmpty {
                ClipboardEmptyStateView()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(vm.items.enumerated()), id: \.element.id) { idx, item in
                                ClipboardItemRow(
                                    item: item,
                                    index: idx + 1,
                                    isSelected: vm.selectedId == item.id
                                )
                                .contentShape(Rectangle())
                                .onTapGesture(count: 2) {
                                    vm.selectedId = item.id
                                    vm.pasteCurrent(closingPanel: onPick)
                                }
                                .onTapGesture {
                                    vm.selectedId = item.id
                                }
                                .contextMenu {
                                    Button(item.isPinned ? "取消收藏" : "收藏置顶") {
                                        vm.togglePin(item.id)
                                    }
                                    Button("写回剪贴板") {
                                        vm.selectedId = item.id
                                        vm.pasteCurrent(closingPanel: onPick)
                                    }
                                    Divider()
                                    Button("删除", role: .destructive) {
                                        vm.delete(item.id)
                                    }
                                }
                                .id(item.id)
                            }
                        }
                    }
                    .onChange(of: vm.selectedId) { _, newValue in
                        if let id = newValue {
                            withAnimation(.linear(duration: 0.1)) {
                                proxy.scrollTo(id, anchor: .center)
                            }
                        }
                    }
                }
            }
            Divider()
            footer
        }
        .background(KeyEventHandlerView { event in
            handleKey(event)
        })
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("搜索剪贴板…", text: $vm.query)
                .textFieldStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private var typeBar: some View {
        HStack(spacing: 6) {
            tab(label: "全部", value: nil)
            tab(label: "文本", value: .text)
            tab(label: "图片", value: .image)
            tab(label: "文件", value: .file)
            tab(label: "富文本", value: .richText)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 4)
    }

    private func tab(label: String, value: ClipboardItemType?) -> some View {
        Button {
            vm.typeFilter = value
        } label: {
            Text(label)
                .font(.caption)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(
                    Capsule().fill(vm.typeFilter == value ? Color.accentColor.opacity(0.2) : Color.gray.opacity(0.1))
                )
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        HStack {
            Text("共 \(vm.items.count) 条").font(.caption).foregroundStyle(.secondary)
            Spacer()
            Button("清空") { vm.clearAll() }.buttonStyle(.borderless).font(.caption)
            Button("导出 JSON") { exportJSON() }.buttonStyle(.borderless).font(.caption)
            Button {
                NSApp.setActivationPolicy(.regular)
                NSApp.activate(ignoringOtherApps: true)
                openSettings()
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
            .help("设置")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }

    private func exportJSON() {
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "menumate-export"
        panel.prompt = "导出"
        if panel.runModal() == .OK, let folder = panel.url {
            let items = vm.items
            Task.detached {
                _ = try? ClipboardExporter.export(items: items, to: folder)
            }
        }
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        switch event.keyCode {
        case 125: // down
            vm.moveSelection(by: 1); return true
        case 126: // up
            vm.moveSelection(by: -1); return true
        case 36, 76: // return
            vm.pasteCurrent(closingPanel: onPick); return true
        case 53: // esc
            onPick?(); return true
        default:
            // ⌘1-⌘9
            if event.modifierFlags.contains(.command) {
                if let chars = event.charactersIgnoringModifiers, let n = Int(chars), (1...9).contains(n) {
                    vm.pasteAtIndex(n - 1, closingPanel: onPick); return true
                }
            }
            return false
        }
    }
}

// MARK: - Key event helper

struct KeyEventHandlerView: NSViewRepresentable {
    let onKey: (NSEvent) -> Bool

    func makeNSView(context: Context) -> KeyView {
        let v = KeyView()
        v.onKey = onKey
        return v
    }

    func updateNSView(_ nsView: KeyView, context: Context) {
        nsView.onKey = onKey
    }

    final class KeyView: NSView {
        var onKey: ((NSEvent) -> Bool)?
        override var acceptsFirstResponder: Bool { true }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.makeFirstResponder(self)
        }
        override func keyDown(with event: NSEvent) {
            if onKey?(event) == true { return }
            super.keyDown(with: event)
        }
    }
}
