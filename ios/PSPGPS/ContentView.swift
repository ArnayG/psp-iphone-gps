import CoreLocation
import SwiftUI

/// Where the link is up to, and what to do next.
struct LinkStatus {
    let title, detail: String
    let symbol: String
    let color: Color

    init(_ model: LocationModel) {
        if model.denied {
            (title, detail, symbol, color) = ("Location is off", "Allow location for PSP GPS in Settings.", "location.slash.fill", .red)
        } else if !model.sharing {
            (title, detail, symbol, color) = ("Not sharing", "Start sharing, then join the hotspot on the PSP.", "pause.fill", .gray)
        } else if case .failed(let reason) = model.server {
            (title, detail, symbol, color) = ("Trying again", reason, "exclamationmark.triangle.fill", .red)
        } else if model.location == nil {
            (title, detail, symbol, color) = ("Finding your location", "This is fastest outdoors.", "location.magnifyingglass", .amber)
        } else if model.sending {
            (title, detail, symbol, color) = ("Sending to PSP", "You can lock the iPhone. Sharing continues.", "dot.radiowaves.left.and.right", .brand)
        } else if model.clients > 0 {
            (title, detail, symbol, color) = ("PSP connected", "It is not asking for a position right now.", "checkmark", .brand)
        } else if model.sameWiFi {
            (title, detail, symbol, color) = ("Waiting for the PSP", "Start GPS on the PSP. It must use this iPhone as its router.", "hourglass", .amber)
        } else if model.hotspot {
            (title, detail, symbol, color) = ("Waiting for the PSP", "The hotspot is running. Start GPS on the PSP.", "hourglass", .amber)
        } else {
            (title, detail, symbol, color) = ("Waiting for the PSP", "Open Settings, Personal Hotspot. Stay there until the PSP joins.", "personalhotspot", .amber)
        }
    }
}

struct ContentView: View {
    @ObservedObject var model: LocationModel
    @State private var following = true
    @State private var showingOptions = false
    @State private var cardHeight: CGFloat = 0

    var body: some View {
        ZStack(alignment: .topTrailing) {
            background.ignoresSafeArea()
            VStack(spacing: 10) {
                roundButton("gearshape.fill", "Options and help") { showingOptions = true }
                if model.location != nil, !following {
                    roundButton("location.fill", "Follow my position") { following = true }
                }
            }
            .padding(.trailing, 16).padding(.top, 8)
        }
        .safeAreaInset(edge: .bottom) { 
            StatusCard(model: model).frame(maxWidth: 520).padding(12)
                .background(GeometryReader { box in
                    Color.clear.onAppear { cardHeight = box.size.height }
                        .onChange(of: box.size.height) { cardHeight = $0 }
                })
        }
        .sheet(isPresented: $showingOptions) { OptionsView(model: model).tint(.brand) }
    }

    @ViewBuilder private var background: some View {
        #if os(iOS)
        if model.sharing, model.location != nil {
            PositionMap(following: $following, covered: cardHeight)
        } else {
            placeholder
        }
        #else
        placeholder
        #endif
    }

    private var placeholder: some View {
        Color.gray.opacity(0.12).overlay {
            Image(systemName: "map").font(.system(size: 64, weight: .light)).foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
    }

    private func roundButton(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.body.weight(.semibold)).frame(width: 44, height: 44)
                .background(.regularMaterial, in: Circle())
        }
        .accessibilityLabel(label)
    }
}

struct StatusCard: View {
    @ObservedObject var model: LocationModel
    @State private var copied = false

    var body: some View {
        let status = LinkStatus(model)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: status.symbol).font(.body.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 40, height: 40).background(status.color, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(status.title).font(.title3.bold())
                    Text(status.detail).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            if let fix = model.location { position(fix) }
            if !model.precise {
                Text("Precise Location is off, so the PSP may be kilometres out.")
                    .font(.footnote).foregroundStyle(.red)
            }
            Button(action: act) {
                Text(model.denied ? "Open Settings" : model.sharing ? "Stop sharing" : "Share location with PSP")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(model.sharing ? Color.gray : .brand)
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func position(_ fix: CLLocation) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(coordinates(fix)).font(.headline.monospacedDigit()).textSelection(.enabled)
                    .minimumScaleFactor(0.7).lineLimit(1)
                Text(quality(fix)).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Button { copy(fix) } label: {
                Image(systemName: copied ? "checkmark" : "doc.on.doc").frame(width: 44, height: 44)
            }
            .accessibilityLabel(copied ? "Copied" : "Copy latitude and longitude")
        }
    }

    private func coordinates(_ fix: CLLocation) -> String {
        String(format: "%.5f, %.5f", fix.coordinate.latitude, fix.coordinate.longitude)
    }

    private func quality(_ fix: CLLocation) -> String {
        var text = String(format: "Accurate to %.0f m", fix.horizontalAccuracy)
        if !model.live { return text + ", from a moment ago" }
        if fix.speed >= 0.5 { text += String(format: ", %.0f km/h", fix.speed * 3.6) }
        return text
    }

    private func act() {
        if model.denied {
            #if os(iOS)
            UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
            #endif
        } else if model.sharing { model.stop() } else { model.start() }
    }

    private func copy(_ fix: CLLocation) {
        #if os(iOS)
        UIPasteboard.general.string = coordinates(fix)
        #endif
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
    }
}

struct OptionsView: View {
    @ObservedObject var model: LocationModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Each time") {
                    Label("In Settings, open Personal Hotspot. Stay there until the PSP joins.", systemImage: "1.circle.fill")
                    Label("Open PSP GPS and share your location.", systemImage: "2.circle.fill")
                    Label("Start GPS in the PSP game.", systemImage: "3.circle.fill")
                }
                Section {
                    Text("Turn on Allow Others to Join and Maximize Compatibility in Personal Hotspot. A PSP-3000 also needs the hotspot fix plugin.")
                } header: { Text("Once") }
                Section {
                    Toggle("PSP on the same Wi-Fi", isOn: $model.sameWiFi)
                    if model.sameWiFi {
                        LabeledContent("Default Router", value: model.wifi?.text ?? "Join Wi-Fi first")
                        if let wifi = model.wifi { LabeledContent("Subnet Mask", value: wifi.maskText) }
                    }
                } footer: {
                    Text(model.sameWiFi ? "Enter these in the PSP's connection under Address Settings, Custom. Use this only on a network you trust, since anyone on it can read your location."
                                        : "Use this if the PSP cannot join the hotspot.")
                }
                Section("Privacy") {
                    Text("Your position goes to the PSP. Apple receives the area shown on the map, to load it. Nothing else leaves this iPhone.")
                }
            }
            .navigationTitle("PSP GPS")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
