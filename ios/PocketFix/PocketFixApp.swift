import SwiftUI

@main
struct PocketFixApp: App {
    @StateObject private var model = LocationModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                .onChange(of: phase) { value in if value == .active { model.resume() } }
        }
    }
}

struct ContentView: View {
    @ObservedObject var model: LocationModel

    private var denied: Bool { model.permission == .denied || model.permission == .restricted }

    private var status: String {
        if denied { return "Location is off for Pocket Fix" }
        guard model.sharing else { return "Not sharing" }
        if case .failed(let reason) = model.server { return "Could not start: \(reason)" }
        if model.location == nil { return "Finding your location" }
        return model.clients > 0 ? "PSP connected" : "Waiting for the PSP"
    }

    var body: some View {
        Form {
            Section {
                Text(status).font(.title2.bold())
                Button(model.sharing ? "Stop sharing" : "Share location with PSP") {
                    model.sharing ? model.stop() : model.start()
                }
                .disabled(denied)
            } footer: {
                Text(denied ? "Turn it on in Settings, Privacy & Security, Location Services."
                            : (model.sameWiFi ? "Devices on this iPhone's hotspot or Wi-Fi network can connect." : "Only devices on this iPhone's hotspot can connect.")
                            + " Sharing continues with the screen locked.")
            }
            if let fix = model.location {
                Section("Position") {
                    row("Latitude", String(format: "%.5f", fix.coordinate.latitude))
                    row("Longitude", String(format: "%.5f", fix.coordinate.longitude))
                    row("Accuracy", String(format: "%.0f m", fix.horizontalAccuracy))
                }
            }
            if !model.precise {
                Section { Text("Precise Location is off, so the PSP may be kilometres out. Turn it on for Pocket Fix in Settings.") }
            }
            Section {
                Toggle("PSP on the same Wi-Fi", isOn: $model.sameWiFi)
                if model.sameWiFi {
                    row("Default Router", model.wifi?.text ?? "Join Wi-Fi first")
                    if let wifi = model.wifi { row("Subnet Mask", wifi.maskText) }
                }
            } footer: {
                Text(model.sameWiFi ? "Enter these in the PSP's connection under Address Settings, Custom. Use this only on a network you trust, since anyone on it can read your location."
                                    : "Use this if the PSP cannot join the hotspot.")
            }
            if !model.sameWiFi { Section("Hotspot setup") {
                Text("1. In Settings, open Personal Hotspot. Turn on Allow Others to Join and Maximize Compatibility.")
                Text("2. Stay on that screen while the PSP joins the hotspot.")
                Text("3. Share your location here, then start GPS on the PSP.")
            } }
        }
    }

    private func row(_ name: String, _ value: String) -> some View {
        HStack { Text(name); Spacer(); Text(value).foregroundColor(.secondary).monospacedDigit() }
    }
}
