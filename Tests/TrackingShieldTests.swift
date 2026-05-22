import XCTest
@testable import Brevity

final class TrackingShieldTests: XCTestCase {

    private func testList() -> TrackerDomainList {
        TrackerDomainList(domains: ["track.mailchimp.com", "list-manage.com", "hubspot.com"], version: "test")
    }

    func test_list_matchesExactDomain() {
        let list = testList()
        XCTAssertTrue(list.isTracker(url: URL(string: "https://track.mailchimp.com/abc.gif")!))
    }

    func test_list_matchesSubdomain() {
        let list = testList()
        XCTAssertTrue(list.isTracker(url: URL(string: "https://abc.list-manage.com/pixel")!))
    }

    func test_list_doesNotMatchUnrelatedDomain() {
        let list = testList()
        XCTAssertFalse(list.isTracker(url: URL(string: "https://example.com/cat.jpg")!))
    }

    func test_list_heuristicCatchesPixelPath() {
        let list = testList()
        XCTAssertTrue(list.isTracker(url: URL(string: "https://other.example.com/pixel/track.gif")!))
    }

    func test_sanitizer_removesKnownTrackerImg() {
        let html = """
        <html><body>
        <img src="https://track.mailchimp.com/open.gif?id=1" width="1" height="1" />
        <p>Hello</p>
        </body></html>
        """
        let sanitizer = HTMLSanitizer(list: testList())
        let result = sanitizer.sanitize(html)
        XCTAssertEqual(result.pixelsBlocked, 1)
        XCTAssertFalse(result.html.contains("track.mailchimp.com"))
        XCTAssertTrue(result.html.contains("data:image/svg+xml"))
        XCTAssertTrue(result.html.contains("Hello"))
    }

    func test_sanitizer_detectsOnePixelImage() {
        let html = #"<img src="https://example.com/transparent.gif" width="1" height="1" />"#
        let sanitizer = HTMLSanitizer(list: testList())
        let result = sanitizer.sanitize(html)
        XCTAssertEqual(result.pixelsBlocked, 1)
    }

    func test_sanitizer_keepsNormalImage() {
        let html = #"<img src="https://example.com/banner.jpg" width="600" height="200" />"#
        let sanitizer = HTMLSanitizer(list: testList())
        let result = sanitizer.sanitize(html)
        XCTAssertEqual(result.pixelsBlocked, 0)
        XCTAssertTrue(result.html.contains("banner.jpg"))
    }

    func test_sanitizer_countsMultipleTrackers() {
        let html = """
        <img src="https://track.mailchimp.com/a.gif" width="1" height="1" />
        <img src="https://list-manage.com/b.gif" width="1" height="1" />
        <img src="https://normalcdn.com/photo.jpg" width="800" height="600" />
        """
        let sanitizer = HTMLSanitizer(list: testList())
        let result = sanitizer.sanitize(html)
        XCTAssertEqual(result.pixelsBlocked, 2)
        XCTAssertTrue(result.html.contains("photo.jpg"))
    }

    func test_bundledList_loadsManyDomains() {
        // Sanity: bundled list must be non-trivial.
        XCTAssertGreaterThan(TrackerDomainList.bundled.count, 50)
    }
}
