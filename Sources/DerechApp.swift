import SwiftUI

@main
struct DerechApp: App {
    init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_RESET"] != nil, let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            HomeView().hebrew()
        }
    }
}

extension View {
    /// Sheets do not always inherit the direction, so every presented screen applies this too.
    func hebrew() -> some View {
        environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "he_IL"))
            .tint(Palette.returnInk)
    }
}

enum Palette {
    static func dynamic(_ light: (Double, Double, Double), _ dark: (Double, Double, Double)) -> Color {
        Color(UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0 / 255, green: c.1 / 255, blue: c.2 / 255, alpha: 1)
        })
    }
    static let sky = dynamic((247, 226, 184), (20, 26, 44))
    static let sand = dynamic((233, 208, 160), (46, 38, 28))
    static let road = dynamic((52, 56, 63), (33, 36, 42))
    static let paper = dynamic((255, 249, 236), (30, 32, 38))
    static let ink = dynamic((35, 33, 30), (244, 238, 224))
    static let returnInk = dynamic((0, 100, 63), (110, 220, 160))
    static let sign = Color(red: 0, green: 0.42, blue: 0.27)
    static let lane = Color(red: 1, green: 0.77, blue: 0.14)
    static let asphaltText = Color(red: 0.13, green: 0.13, blue: 0.15)
}

/// A green highway sign with the double white frame, used across the app.
struct RoadSign<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(14)
            .background(Palette.sign, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(.white, lineWidth: 3).padding(5))
    }
}
