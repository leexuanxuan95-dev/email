import XCTest
import SwiftUI
@testable import Brevity

final class AppearanceSettingsTests: XCTestCase {

    func test_appearanceMode_systemHasNilColorScheme() {
        XCTAssertNil(AppearanceMode.system.colorScheme)
    }

    func test_appearanceMode_lightAndDarkMap() {
        XCTAssertEqual(AppearanceMode.light.colorScheme, .light)
        XCTAssertEqual(AppearanceMode.dark.colorScheme, .dark)
    }

    func test_appearanceMode_rawValuesStableForPersistence() {
        XCTAssertEqual(AppearanceMode.system.rawValue, "system")
        XCTAssertEqual(AppearanceMode.light.rawValue, "light")
        XCTAssertEqual(AppearanceMode.dark.rawValue, "dark")
    }

    func test_densityMode_rawValuesStableForPersistence() {
        XCTAssertEqual(DensityMode.compact.rawValue, "compact")
        XCTAssertEqual(DensityMode.standard.rawValue, "standard")
        XCTAssertEqual(DensityMode.comfortable.rawValue, "comfortable")
    }

    func test_appearanceMode_roundTripsThroughRawValue() {
        for mode in AppearanceMode.allCases {
            XCTAssertEqual(AppearanceMode(rawValue: mode.rawValue), mode)
        }
    }
}
