import XCTest
@testable import Brevity

@MainActor
final class SnoozeSchedulerTests: XCTestCase {

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    func test_quick_oneHour_addsHour() {
        let now = ISO8601DateFormatter().date(from: "2026-05-22T10:00:00Z")!
        let target = SnoozeScheduler.Quick.oneHour.wakeDate(from: now, calendar: calendar)
        XCTAssertEqual(target, now.addingTimeInterval(3600))
    }

    func test_quick_tomorrowMorning_returns9AMTomorrow() {
        let now = ISO8601DateFormatter().date(from: "2026-05-22T15:30:00Z")!
        let target = SnoozeScheduler.Quick.tomorrowMorning.wakeDate(from: now, calendar: calendar)
        let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: target)
        XCTAssertEqual(comps.day, 23)
        XCTAssertEqual(comps.hour, 9)
        XCTAssertEqual(comps.minute, 0)
    }

    func test_quick_thisWeekend_returnsSaturday9AM() {
        // 2026-05-22 is a Friday.
        let now = ISO8601DateFormatter().date(from: "2026-05-22T10:00:00Z")!
        let target = SnoozeScheduler.Quick.thisWeekend.wakeDate(from: now, calendar: calendar)
        XCTAssertEqual(calendar.component(.weekday, from: target), 7) // Saturday
        XCTAssertEqual(calendar.component(.hour, from: target), 9)
    }

    func test_quick_nextWeek_returnsMonday9AM() {
        let now = ISO8601DateFormatter().date(from: "2026-05-22T10:00:00Z")!
        let target = SnoozeScheduler.Quick.nextWeek.wakeDate(from: now, calendar: calendar)
        XCTAssertEqual(calendar.component(.weekday, from: target), 2) // Monday
        XCTAssertEqual(calendar.component(.hour, from: target), 9)
    }

    // MARK: - Send Later backoff

    func test_sendLater_backoffSequenceIncreasesExponentially() {
        let dates = (0..<4).compactMap { SendLaterScheduler.nextRetryDate(attemptCount: $0, from: Date(timeIntervalSince1970: 0)) }
        XCTAssertEqual(dates.count, 4)
        XCTAssertEqual(dates[0].timeIntervalSince1970, 30)
        XCTAssertEqual(dates[1].timeIntervalSince1970, 300)
        XCTAssertEqual(dates[2].timeIntervalSince1970, 1800)
        XCTAssertEqual(dates[3].timeIntervalSince1970, 14400)
        XCTAssertNil(SendLaterScheduler.nextRetryDate(attemptCount: 4))
    }
}
