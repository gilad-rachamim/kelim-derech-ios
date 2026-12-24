import CoreLocation
import SwiftUI

enum Jerusalem {
    static let templeMount = CLLocationCoordinate2D(latitude: 31.7780, longitude: 35.2354)

    /// Initial bearing of the shortest (great circle) route, in degrees clockwise from true north.
    static func bearing(from here: CLLocationCoordinate2D) -> Double {
        let lat1 = here.latitude * .pi / 180, lat2 = templeMount.latitude * .pi / 180
        let delta = (templeMount.longitude - here.longitude) * .pi / 180
        let y = sin(delta) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(delta)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    static func kilometers(from here: CLLocationCoordinate2D) -> Double {
        CLLocation(latitude: here.latitude, longitude: here.longitude)
            .distance(from: CLLocation(latitude: templeMount.latitude, longitude: templeMount.longitude)) / 1000
    }

    static func windName(_ degrees: Double) -> String {
        let names = ["צפון", "צפון מזרח", "מזרח", "דרום מזרח", "דרום", "דרום מערב", "מערב", "צפון מערב"]
        return names[Int((degrees / 45).rounded()) % 8]
    }
}

/// Location and heading, only while the compass screen is open. Nothing is stored or sent.
final class Navigator: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var status = CLAuthorizationStatus.notDetermined
    @Published private(set) var here: CLLocationCoordinate2D?
    @Published private(set) var heading: Double?

    private let manager = CLLocationManager()

    override init() {
        super.init()
        status = manager.authorizationStatus
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 100
        manager.headingFilter = 1
    }

    var allowed: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }

    func ask() { manager.requestWhenInUseAuthorization() }

    func start() {
        guard allowed else { return }
        here = manager.location?.coordinate
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        status = manager.authorizationStatus
        start()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        here = locations.last?.coordinate
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        // The arrow is drawn relative to the top of the screen, which turns with the interface.
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        switch scene?.interfaceOrientation {
        case .landscapeLeft: manager.headingOrientation = .landscapeRight
        case .landscapeRight: manager.headingOrientation = .landscapeLeft
        case .portraitUpsideDown: manager.headingOrientation = .portraitUpsideDown
        default: manager.headingOrientation = .portrait
        }
        guard newHeading.headingAccuracy >= 0 else {
            heading = nil
            return
        }
        heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

struct CompassView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @StateObject private var navigator = Navigator()

    private var turn: Double? {
        guard let here = navigator.here, let heading = navigator.heading else { return nil }
        let angle = (Jerusalem.bearing(from: here) - heading + 540).truncatingRemainder(dividingBy: 360)
        return angle - 180
    }

    private var aligned: Bool { turn.map { abs($0) < 6 } ?? false }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) { content }
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .padding(24)
                    .frame(maxWidth: .infinity)
            }
            .background(Palette.sky)
            .navigationTitle("מצפן לירושלים")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } }
            }
        }
        .sensoryFeedback(.success, trigger: aligned) { _, now in now }
        .onAppear { navigator.start() }
        .onDisappear { navigator.stop() }
    }

    @ViewBuilder private var content: some View {
        switch navigator.status {
        case .notDetermined:
            Text("כדי לחשב את הכיוון לירושלים צריך לדעת איפה אתם. המיקום נשאר בטלפון.")
                .font(.title3)
            action("הפעלת המצפן") { navigator.ask() }
        case .denied, .restricted:
            Text("הגישה למיקום כבויה, ולכן אי אפשר לחשב את הכיוון. אפשר להפעיל אותה בהגדרות.")
                .font(.title3)
            action("פתיחת ההגדרות") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        default:
            if let here = navigator.here {
                direction(from: here)
            } else {
                ProgressView()
                Text("מחפשים את המיקום. זה עובד גם בלי אינטרנט, ומהר יותר תחת כיפת השמיים.")
            }
        }
    }

    @ViewBuilder private func direction(from here: CLLocationCoordinate2D) -> some View {
        let bearing = Jerusalem.bearing(from: here)
        ZStack {
            Circle().fill(aligned ? Palette.sign : Palette.road)
            Circle().stroke(.white, lineWidth: 6).padding(6)
            Image(systemName: "arrow.up")
                .font(.system(size: 120, weight: .black))
                .foregroundStyle(aligned ? Color.white : Palette.lane)
                .rotationEffect(.degrees(turn ?? bearing))
        }
        .frame(width: 260, height: 260)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel(spoken(bearing))
        Text(aligned ? "אתם פונים לירושלים" : spoken(bearing))
            .font(.title2.bold())
        Text("\(Int(Jerusalem.kilometers(from: here).rounded())) ק״מ להר הבית, לכיוון \(Jerusalem.windName(bearing))")
            .font(.title3)
        if navigator.heading == nil {
            Text("אין כרגע קריאה מחיישן הכיוון. החץ מסומן ביחס לצפון. אפשר להזיז את הטלפון בצורת שמונה לכיול.")
        } else {
            Text("החזיקו את הטלפון שטוח, הרחק ממתכת.")
        }
    }

    private func spoken(_ bearing: Double) -> String {
        guard let turn else { return "\(Int(bearing.rounded())) מעלות מהצפון" }
        if abs(turn) < 6 { return "ירושלים לפניכם" }
        return turn > 0 ? "פנו ימינה \(Int(turn.rounded())) מעלות" : "פנו שמאלה \(Int((-turn).rounded())) מעלות"
    }

    private func action(_ title: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Palette.sign, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
