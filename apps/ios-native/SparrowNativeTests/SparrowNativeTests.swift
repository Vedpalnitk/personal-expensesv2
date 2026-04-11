import XCTest
@testable import SparrowNative

final class SparrowNativeTests: XCTestCase {
    func testQuickActionCount() {
        XCTAssertEqual(QuickActionType.allCases.count, 5)
    }

    func testRootTabsCount() {
        XCTAssertEqual(RootTab.allCases.count, 5)
    }
}
