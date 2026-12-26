import Foundation

/// The phone's own IPv4 address on Wi-Fi, in host byte order.
struct WiFiAddress: Equatable {
    let address, mask: UInt32

    var text: String { Self.dotted(address) }
    var maskText: String { Self.dotted(mask) }

    static func dotted(_ n: UInt32) -> String {
        [24, 16, 8, 0].map { String(n >> UInt32($0) & 255) }.joined(separator: ".")
    }

    /// en0 is Wi-Fi on every iPhone. Returns nil when it has no address.
    static func current(interface: String = "en0") -> WiFiAddress? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return nil }
        defer { freeifaddrs(list) }
        var item = list
        while let entry = item?.pointee {
            item = entry.ifa_next
            guard String(cString: entry.ifa_name) == interface, let address = entry.ifa_addr, let mask = entry.ifa_netmask,
                  address.pointee.sa_family == UInt8(AF_INET) else { continue }
            func value(_ pointer: UnsafeMutablePointer<sockaddr>) -> UInt32 {
                pointer.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { UInt32(bigEndian: $0.pointee.sin_addr.s_addr) }
            }
            return WiFiAddress(address: value(address), mask: value(mask))
        }
        return nil
    }
}
