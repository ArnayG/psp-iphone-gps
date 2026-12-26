import Foundation
import Network
// Run the app's packet and server code on a Mac for client.py.
func check(_ ok: Bool, _ name: String) { if !ok { print("FAIL \(name)"); exit(1) } }
func peer(_ ip: String) -> NWEndpoint { .hostPort(host: .ipv4(IPv4Address(ip)!), port: 1000) }
check(LocationServer.isHotspotClient(peer("172.20.10.2")), "hotspot client")
for ip in ["192.168.1.5", "172.20.11.2", "172.20.10.16", "127.0.0.1"] { check(!LocationServer.isHotspotClient(peer(ip)), ip) }
let lan = WiFiAddress(address: 0xC0A80143, mask: 0xFFFFFF00)
check(lan.text == "192.168.1.67" && lan.maskText == "255.255.255.0", "address text")
check(LocationServer.isNeighbor(peer("192.168.1.222"), of: lan), "neighbor")
for ip in ["192.168.2.5", "8.8.8.8", "127.0.0.1"] { check(!LocationServer.isNeighbor(peer(ip), of: lan), "stranger \(ip)") }
check(!LocationServer.isNeighbor(peer("192.168.1.222"), of: nil), "no Wi-Fi")
let old = Date(timeIntervalSince1970: 1_000_000_000) // 2001-09-09 01:46:40 UTC
let cached = GPSPacket(latitude: 48.8584, longitude: 2.2945, measured: old).encoded(at: Date())
check(cached.count == 244 && cached.prefix(12) == Data([0xD1, 7, 9, 0, 9, 0, 1, 0, 46, 0, 40, 0]), "an earlier fix keeps its own time")
check([1, 60, 3600].map { GPSPacket.freshness(age: $0) } == [.live, .recent, .stale], "fix age")
let strict = CommandLine.arguments.contains("strict")
let wifi = CommandLine.arguments.contains("wifi")
let server = strict || wifi ? LocationServer() : LocationServer(allows: { _ in true })
server.onState = { print("state \($0)"); fflush(stdout) }
server.onSent = { print("sent"); fflush(stdout) }
server.onClients = { print("clients \($0)"); fflush(stdout) }
if wifi { server.setSameWiFi(true) }
server.start()
// Withhold the fix first, so the client can check that nothing is invented.
DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
    server.update(GPSPacket(latitude: 48.8584, longitude: 2.2945, altitude: 30, accuracy: 10, speed: 10, course: 90))
}
DispatchQueue.main.asyncAfter(deadline: .now() + 12) { exit(0) }
dispatchMain()
