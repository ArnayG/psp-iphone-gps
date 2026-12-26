#if os(iOS)
import MapKit
import SwiftUI

/// Apple's map, following the phone. Tiles load by themselves over cellular,
/// and the server has its own queue, so a slow map never delays the PSP.
struct PositionMap: UIViewRepresentable {
    @Binding var following: Bool
    /// Height of the card over the bottom edge. Keeps the position and Apple's
    /// credits in the part that is visible.
    let covered: CGFloat

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsUserLocation = true
        map.isPitchEnabled = false
        map.showsCompass = false
        map.tintColor = .systemBlue
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        context.coordinator.parent = self
        if map.layoutMargins.bottom != covered { map.layoutMargins.bottom = covered }
        if following, map.userTrackingMode == .none, context.coordinator.centred { map.setUserTrackingMode(.follow, animated: true) }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: PositionMap
        private(set) var centred = false
        init(_ parent: PositionMap) { self.parent = parent }

        func mapView(_ map: MKMapView, didUpdate user: MKUserLocation) {
            guard !centred, let position = user.location else { return }
            centred = true
            map.setRegion(MKCoordinateRegion(center: position.coordinate, latitudinalMeters: 700, longitudinalMeters: 700), animated: false)
            map.setUserTrackingMode(.follow, animated: false)
        }

        // Dragging the map stops following. The button starts it again.
        func mapView(_ map: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) {
            let on = mode != .none
            DispatchQueue.main.async { if self.parent.following != on { self.parent.following = on } }
        }
    }
}
#endif
