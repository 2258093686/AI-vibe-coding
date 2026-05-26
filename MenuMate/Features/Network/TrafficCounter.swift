import Foundation
import Darwin

/// 通过 `sysctl(CTL_NET, AF_LINK, NET_RT_IFLIST2, ...)` 读取所有接口 64 位累计字节数。
public enum TrafficCounter {

    public struct InterfaceBytes: Sendable, Equatable {
        public let name: String
        public let rxBytes: UInt64   // ifi_ibytes
        public let txBytes: UInt64   // ifi_obytes
    }

    public enum CounterError: Error { case sysctlFailed(errno: Int32) }

    public static func readAll() throws -> [InterfaceBytes] {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var len: size_t = 0
        if sysctl(&mib, u_int(mib.count), nil, &len, nil, 0) != 0 {
            throw CounterError.sysctlFailed(errno: errno)
        }
        var buf = [UInt8](repeating: 0, count: len)
        let rc = buf.withUnsafeMutableBufferPointer { ptr -> Int32 in
            sysctl(&mib, u_int(mib.count), ptr.baseAddress, &len, nil, 0)
        }
        if rc != 0 {
            throw CounterError.sysctlFailed(errno: errno)
        }

        var results: [InterfaceBytes] = []
        buf.withUnsafeBufferPointer { rawBuf in
            guard let base = rawBuf.baseAddress else { return }
            var offset = 0
            while offset < len {
                let hdrPtr = (base + offset).withMemoryRebound(to: if_msghdr.self, capacity: 1) { $0 }
                let msgLen = Int(hdrPtr.pointee.ifm_msglen)
                if msgLen == 0 { break }

                if Int32(hdrPtr.pointee.ifm_type) == RTM_IFINFO2 {
                    (base + offset).withMemoryRebound(to: if_msghdr2.self, capacity: 1) { ifm2 in
                        let ifData = ifm2.pointee.ifm_data
                        // 拿接口名：紧跟在 if_msghdr2 后的 sockaddr_dl
                        let sdlOffset = MemoryLayout<if_msghdr2>.size
                        let sdlPtr = (base + offset + sdlOffset).withMemoryRebound(to: sockaddr_dl.self, capacity: 1) { $0 }
                        let nameLen = Int(sdlPtr.pointee.sdl_nlen)
                        var nameBytes = [UInt8](repeating: 0, count: nameLen)
                        // sdl_data 是 tuple of CChar (12)。我们直接走指针偏移：
                        let dataStart = (base + offset + sdlOffset + MemoryLayout.offset(of: \sockaddr_dl.sdl_data)!)
                        for i in 0..<nameLen {
                            nameBytes[i] = (dataStart + i).pointee
                        }
                        let name = String(bytes: nameBytes, encoding: .utf8) ?? ""
                        if !name.isEmpty {
                            results.append(InterfaceBytes(
                                name: name,
                                rxBytes: UInt64(ifData.ifi_ibytes),
                                txBytes: UInt64(ifData.ifi_obytes)
                            ))
                        }
                    }
                }
                offset += msgLen
            }
        }
        return results
    }
}
