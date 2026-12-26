import Foundation
import Network

/// Answers GPSemu on the PSP. The plugin connects to its Wi-Fi gateway on
/// port 52380 and sends a newline whenever it wants the current position.
final class LocationServer {
    static let port: UInt16 = 52380

    enum State: Equatable { case stopped, ready, failed(String) }

    /// The callbacks arrive on the main queue.
    var onState: ((State) -> Void)?
    var onClients: ((Int) -> Void)?
    /// A position went out. Called at most twice a second.
    var onSent: (() -> Void)?

    private let queue = DispatchQueue(label: "PSPGPS.server", qos: .userInitiated)
    private let allows: ((NWEndpoint) -> Bool)?
    private var sameWiFi = false
    private var listener: NWListener?
    private var wanted = false
    private var ready = false
    private var failures = 0
    private var lastSent = Date.distantPast
    private var clients: [ObjectIdentifier: Client] = [:]
    private var fix: GPSPacket?

    private final class Client {
        let connection: NWConnection
        var sending = false
        /// GPSemu's setup app never asks. It waits for one position after
        /// connecting, so each client gets one as soon as there is a fix.
        var greeted = false
        init(_ connection: NWConnection) { self.connection = connection }
    }

    /// Tests can replace the address rules.
    init(allows: ((NWEndpoint) -> Bool)? = nil) { self.allows = allows }

    /// Personal Hotspot always hands out 172.20.10.0/28. Everyone else is
    /// refused unless the user turns on sharing over the same Wi-Fi.
    static func isHotspotClient(_ endpoint: NWEndpoint) -> Bool {
        guard case .hostPort(let host, _) = endpoint, case .ipv4(let address) = host else { return false }
        let bytes = [UInt8](address.rawValue)
        return bytes[0] == 172 && bytes[1] == 20 && bytes[2] == 10 && bytes[3] < 16
    }

    /// True when a device is on the same subnet as the given address.
    static func isNeighbor(_ endpoint: NWEndpoint, of wifi: WiFiAddress?) -> Bool {
        guard let wifi, case .hostPort(let host, _) = endpoint, case .ipv4(let address) = host else { return false }
        let peer = address.rawValue.reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        return peer & wifi.mask == wifi.address & wifi.mask
    }

    /// Turning this off drops anyone who joined over Wi-Fi.
    func setSameWiFi(_ on: Bool) {
        queue.async {
            self.sameWiFi = on
            for (id, client) in self.clients where !self.permits(client.connection.endpoint) { self.remove(id) }
        }
    }

    private func permits(_ endpoint: NWEndpoint) -> Bool {
        if let allows { return allows(endpoint) }
        return Self.isHotspotClient(endpoint) || (sameWiFi && Self.isNeighbor(endpoint, of: .current()))
    }

    func update(_ packet: GPSPacket?) {
        queue.async { self.fix = packet; self.clients.values.forEach(self.greet) }
    }

    func start() { queue.async { self.wanted = true; self.open() } }

    /// Try again at once, for example when the hotspot has just started.
    func wake() { queue.async { if self.wanted, !self.ready { self.close(); self.open() } } }

    private func open() {
        guard wanted, listener == nil else { return }
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        // Notice a PSP that was switched off without saying goodbye.
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = 5; tcp.keepaliveInterval = 5; tcp.keepaliveCount = 3
        let parameters = NWParameters(tls: nil, tcp: tcp)
        parameters.allowLocalEndpointReuse = true
        (parameters.defaultProtocolStack.internetProtocol as? NWProtocolIP.Options)?.version = .v4
        do {
            let listener = try NWListener(using: parameters, on: NWEndpoint.Port(rawValue: Self.port)!)
            listener.stateUpdateHandler = { [weak self, weak listener] state in
                guard let self, let listener, listener === self.listener else { return }
                switch state {
                case .ready: self.ready = true; self.failures = 0; self.report(.ready)
                case .failed(let error), .waiting(let error): self.retry(after: error)
                default: break
                }
            }
            listener.newConnectionHandler = { [weak self] in self?.accept($0) }
            self.listener = listener
            listener.start(queue: self.queue)
        } catch { retry(after: error) }
    }

    private func retry(after error: Error) {
        close()
        report(.failed(error.localizedDescription))
        let delay = min(0.25 * pow(2, Double(failures)), 4)
        failures += 1
        queue.asyncAfter(deadline: .now() + delay) { [weak self] in self?.open() }
    }

    func stop() { queue.async { self.wanted = false; self.failures = 0; self.close(); self.report(.stopped) } }

    private func close() {
        listener?.cancel(); listener = nil; ready = false
        clients.values.forEach { $0.connection.cancel() }
        clients.removeAll(); reportClients()
    }

    private func report(_ state: State) { DispatchQueue.main.async { self.onState?(state) } }
    private func reportClients() { let n = clients.count; DispatchQueue.main.async { self.onClients?(n) } }

    private func accept(_ connection: NWConnection) {
        guard permits(connection.endpoint) else { connection.cancel(); return }
        let client = Client(connection), id = ObjectIdentifier(client)
        clients[id] = client; reportClients()
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready: self?.greet(client)
            case .failed, .cancelled: self?.remove(id)
            default: break
            }
        }
        connection.start(queue: queue)
        receive(client)
    }

    private func greet(_ client: Client) {
        guard fix != nil, !client.greeted, case .ready = client.connection.state else { return }
        reply(client)
    }

    private func remove(_ id: ObjectIdentifier) {
        guard let client = clients.removeValue(forKey: id) else { return }
        client.connection.cancel(); reportClients()
    }

    private func receive(_ client: Client) {
        client.connection.receive(minimumIncompleteLength: 1, maximumLength: 256) { [weak self, weak client] data, _, done, error in
            guard let self, let client else { return }
            if data?.contains(0x0A) == true { self.reply(client) }
            if done || error != nil { self.remove(ObjectIdentifier(client)) } else { self.receive(client) }
        }
    }

    /// Stay silent until there is a real fix. Skip a request while the last
    /// reply is still queued, so a slow link never builds up stale positions.
    private func reply(_ client: Client) {
        guard let fix, !client.sending else { return }
        client.sending = true; client.greeted = true
        // A phone at rest may not produce new fixes. Stamp the reply with the
        // current time so the PSP can tell the link is still alive.
        client.connection.send(content: fix.encoded(at: Date()), completion: .contentProcessed { [weak self, weak client] error in
            client?.sending = false
            guard let self, error == nil, Date().timeIntervalSince(self.lastSent) > 0.5 else { return }
            self.lastSent = Date()
            DispatchQueue.main.async { self.onSent?() }
        })
    }
}
