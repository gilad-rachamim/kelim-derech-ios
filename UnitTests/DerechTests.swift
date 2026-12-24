import CoreLocation
import XCTest
@testable import Derech

final class DerechTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        XCTAssertFalse((info["NSLocationWhenInUseUsageDescription"] as? String ?? "").isEmpty)
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    func testEveryNusachIsBundled() throws {
        for nusach in Nusach.allCases {
            let prayer = try XCTUnwrap(Prayer.all[nusach.rawValue], nusach.rawValue)
            XCTAssertGreaterThan(Speech.letters(prayer.blessing(returning: false)).count, 150)
            XCTAssertFalse(prayer.extras.isEmpty)
            XCTAssertTrue(prayer.blessing(returning: true).contains(prayer.phrase))
            XCTAssertFalse(prayer.blessing(returning: false).contains(prayer.phrase))
        }
    }

    func testTheNameIsNeverSpokenAsWritten() throws {
        for nusach in Nusach.allCases {
            let prayer = try XCTUnwrap(Prayer.all[nusach.rawValue])
            let spoken = prayer.spoken(returning: true, withExtras: true).joined(separator: " ")
            for word in spoken.split(separator: " ") {
                let bare = Speech.letters(String(word))
                XCTAssertFalse(bare.hasSuffix("יהוה") || bare == "יי", "\(nusach.rawValue): \(word)")
            }
            XCTAssertTrue(spoken.contains("אֲדוֹנָי"))
            XCTAssertFalse(spoken.contains("("), spoken)
            XCTAssertFalse(spoken.contains("פעמים"), spoken)
        }
    }

    func testBearingToJerusalem() {
        func bearing(_ lat: Double, _ lon: Double) -> Double {
            Jerusalem.bearing(from: CLLocationCoordinate2D(latitude: lat, longitude: lon))
        }
        XCTAssertEqual(bearing(32.0853, 34.7818), 129, accuracy: 4)  // Tel Aviv: south east
        XCTAssertEqual(bearing(32.7940, 34.9896), 169, accuracy: 4)  // Haifa: south
        XCTAssertEqual(bearing(29.5577, 34.9519), 6, accuracy: 4)    // Eilat: north
        XCTAssertEqual(bearing(40.7128, -74.0060), 54, accuracy: 4)  // New York: north east
        let km = Jerusalem.kilometers(from: CLLocationCoordinate2D(latitude: 32.0853, longitude: 34.7818))
        XCTAssertEqual(km, 55, accuracy: 4)
        XCTAssertEqual(Jerusalem.windName(359), "צפון")
    }
}
