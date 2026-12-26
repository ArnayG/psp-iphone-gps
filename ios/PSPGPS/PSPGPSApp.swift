import SwiftUI

@main
struct PSPGPSApp: App {
    @StateObject private var model = LocationModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                .tint(.brand)
                .onChange(of: phase) { value in if value == .active { model.resume() } }
        }
    }
}

extension Color {
    /// The teal and amber of the app icon.
    #if os(iOS)
    static let brand = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.10, green: 0.62, blue: 0.60, alpha: 1)
                                                                     : UIColor(red: 0.05, green: 0.50, blue: 0.50, alpha: 1) })
    #else
    static let brand = Color(red: 0.05, green: 0.50, blue: 0.50)
    #endif
    static let amber = Color(red: 0.94, green: 0.64, blue: 0.10)
}
