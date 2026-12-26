import CoreLocation
import SwiftUI

final class LocationModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var sharing = false
    @Published private(set) var server = LocationServer.State.stopped
    @Published private(set) var clients = 0
    @Published private(set) var location: CLLocation?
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

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        manager.pausesLocationUpdatesAutomatically = false
        link.onState = { [weak self] in self?.server = $0 }
        link.onClients = { [weak self] in self?.clients = $0 }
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
        location = nil
    }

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
        manager.startUpdatingLocation()
        link.start()
    }

    func refreshWiFi() { let now = WiFiAddress.current(); if now != wifi { wifi = now } }

    /// iOS can close a listener while the app is suspended.
    func resume() { refreshWiFi(); if sharing, server != .ready { begin() } }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        permission = manager.authorizationStatus
        precise = manager.accuracyAuthorization == .fullAccuracy
        // Pick up where the last launch left off.
        if allowed, UserDefaults.standard.bool(forKey: "sharing") { sharing = true }
        begin()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard sharing, let fix = locations.last, fix.horizontalAccuracy >= 0 else { return }
        location = fix
        refreshWiFi()
        link.update(GPSPacket(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude,
                              altitude: fix.verticalAccuracy > 0 ? fix.altitude : 0, accuracy: fix.horizontalAccuracy,
                              speed: fix.speed, course: fix.course))
    }

    // A temporary failure, such as a tunnel, keeps the last known position.
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
