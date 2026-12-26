import Foundation

/// The phone's own IPv4 address on Wi-Fi, in host byte order.
struct WiFiAddress: Equatable {
    let address, mask: UInt32

    var text: String { Self.dotted(address) }
    var maskText: String { Self.dotted(mask) }

    static func dotted(_ n: UInt32) -> String {
        [24, 16, 8, 0].map { String(n >> UInt32($0) & 255) }.joined(separator: ".")
    }

    /// The address an iPhone gives itself while its hotspot is running.
    static let hotspot: UInt32 = 0xAC140A01

    /// en0 is Wi-Fi on every iPhone. Returns nil when it has no address.
    static func current() -> WiFiAddress? { first { name, _ in name == "en0" } }

    static func hotspotRunning() -> Bool { first { _, found in found.address == hotspot } != nil }

    private static func first(where matches: (String, WiFiAddress) -> Bool) -> WiFiAddress? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return nil }
        defer { freeifaddrs(list) }
        var item = list
        while let entry = item?.pointee {
            item = entry.ifa_next
            guard let address = entry.ifa_addr, let mask = entry.ifa_netmask,
                  address.pointee.sa_family == UInt8(AF_INET) else { continue }
            func value(_ pointer: UnsafeMutablePointer<sockaddr>) -> UInt32 {
                pointer.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { UInt32(bigEndian: $0.pointee.sin_addr.s_addr) }
            }
            let found = WiFiAddress(address: value(address), mask: value(mask))
            if matches(String(cString: entry.ifa_name), found) { return found }
        }
        return nil
    }
}
