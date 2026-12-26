import CoreLocation
import SwiftUI

final class LocationModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var sharing = false
    @Published private(set) var server = LocationServer.State.stopped
    @Published private(set) var clients = 0
    @Published private(set) var location: CLLocation?
    /// False while showing a position from just before sharing started.
    @Published private(set) var live = false
    @Published private(set) var sending = false
    @Published private(set) var hotspot = WiFiAddress.hotspotRunning()
    @Published private(set) var permission = CLAuthorizationStatus.notDetermined
    @Published private(set) var precise = true
    @Published private(set) var wifi = WiFiAddress.current()
    /// Off by default, because anyone on the same Wi-Fi could then ask.
    @Published var sameWiFi = UserDefaults.standard.bool(forKey: "sameWiFi") {
        didSet {
            UserDefaults.standard.set(sameWiFi, forKey: "sameWiFi")
            link.setSameWiFi(sameWiFi); refreshWiFi()
        }
    }

    private let manager = CLLocationManager()
    private let link = LocationServer()
    private var lastSent = Date.distantPast
    private var timer: Timer?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        manager.pausesLocationUpdatesAutomatically = false
        link.onState = { [weak self] in self?.server = $0 }
        link.onClients = { [weak self] in self?.clients = $0 }
        link.onSent = { [weak self] in self?.lastSent = Date(); self?.setSending(true) }
        link.setSameWiFi(sameWiFi)
    }

    func start() {
        sharing = true
        UserDefaults.standard.set(true, forKey: "sharing")
        if permission == .notDetermined { manager.requestWhenInUseAuthorization() } else { begin() }
    }

    func stop() {
        sharing = false
        UserDefaults.standard.set(false, forKey: "sharing")
        manager.stopUpdatingLocation()
        link.stop(); link.update(nil)
        location = nil; live = false; setSending(false)
        timer?.invalidate(); timer = nil
    }

    var denied: Bool { permission == .denied || permission == .restricted }

    private var allowed: Bool {
        #if os(iOS)
        return permission == .authorizedWhenInUse || permission == .authorizedAlways
        #else
        return permission == .authorizedAlways
        #endif
    }

    private func begin() {
        guard sharing else { return }
        guard allowed else { if permission != .notDetermined { stop() }; return }
        #if os(iOS)
        // An active location session started here keeps the app, and so the
        // server, running after the screen locks.
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        #endif
        link.start()
        // The GPS can take several seconds. Offer a recent position meanwhile.
        if location == nil, let last = manager.location { use(last) }
        manager.startUpdatingLocation()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
    }

    private func setSending(_ on: Bool) { if sending != on { sending = on } }

    private func tick() {
        // GPSemu asks about five times a second while a game uses the GPS.
        setSending(Date().timeIntervalSince(lastSent) < 3 && clients > 0)
        refreshWiFi()
    }

    func refreshWiFi() {
        let running = WiFiAddress.hotspotRunning()
        if running != hotspot { hotspot = running; if running { link.wake() } }
        let now = WiFiAddress.current(); if now != wifi { wifi = now }
    }

    /// iOS can close a listener while the app is suspended.
    func resume() { refreshWiFi(); if sharing { begin(); link.wake() } }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        permission = manager.authorizationStatus
        precise = manager.accuracyAuthorization == .fullAccuracy
        // Pick up where the last launch left off.
        if allowed, UserDefaults.standard.bool(forKey: "sharing") { sharing = true }
        begin()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let fix = locations.last { use(fix) }
    }

    private func use(_ fix: CLLocation) {
        guard sharing, fix.horizontalAccuracy >= 0 else { return }
        let freshness = GPSPacket.freshness(age: -fix.timestamp.timeIntervalSinceNow)
        guard freshness != .stale, freshness == .live || !live else { return }
        location = fix; live = freshness == .live
        link.update(GPSPacket(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude,
                              altitude: fix.verticalAccuracy > 0 ? fix.altitude : 0, accuracy: fix.horizontalAccuracy,
                              speed: fix.speed, course: fix.course,
                              measured: live ? nil : fix.timestamp))
    }

    // A temporary failure, such as a tunnel, keeps the last known position.
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
