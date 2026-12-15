import Testing
@testable import OpenWaterSpots

/// Which cameras a list leaves out, and it has to be the website's answer.
///
/// The site and the apps read one collection. A camera marked `offline` on
/// 2026-12-14 — nineteen of them, streams that had ended and pages that had
/// gone — left the site that day and stayed on every phone and television,
/// because the apps did not read `status` at all.
@Suite("Camera status")
struct CamStatusTests {

    @Test("A camera with no status, or an active one, is shown")
    func shownByDefault() {
        #expect(SpotGuideStore.cameraIsShown(status: nil))
        #expect(SpotGuideStore.cameraIsShown(status: "active"))
    }

    @Test("Offline and out-of-service cameras are kept and not shown",
          arguments: ["offline", "Offline", "hidden", "inactive", "retired"])
    func notShown(status: String) {
        #expect(!SpotGuideStore.cameraIsShown(status: status))
    }

    @Test("A status nobody has defined does not take a camera off the list")
    func unknownStatusIsShown() {
        #expect(SpotGuideStore.cameraIsShown(status: "unknown"))
        #expect(SpotGuideStore.cameraIsShown(status: ""))
    }
}
