import XCTest
@testable import RegimenCore

final class CleanerFitsServiceTests: XCTestCase {
    func testRomanGapsPrioritizeBotanicalsOverTraceMinerals() {
        let candidate = SeedCatalog.romanTestosteroneSupport()
        let stack = SeedCatalog.startingStack()
        let verdict = StackAuditEngine.audit(candidate: candidate, stack: stack)
        let keys = CleanerFitsService().prioritizedGapNutrients(
            candidate: candidate,
            verdict: verdict,
            stack: stack
        )

        XCTAssertFalse(keys.isEmpty)
        XCTAssertEqual(keys.first, .ashwagandha)
        XCTAssertEqual(Array(keys.prefix(2)), [.ashwagandha, .maca])
        if let calciumIndex = keys.firstIndex(of: .calcium),
           let ashwagandhaIndex = keys.firstIndex(of: .ashwagandha) {
            XCTAssertLessThan(ashwagandhaIndex, calciumIndex)
        }
        if let copperIndex = keys.firstIndex(of: .copper),
           let macaIndex = keys.firstIndex(of: .maca) {
            XCTAssertLessThan(macaIndex, copperIndex)
        }
        XCTAssertNotEqual(Array(keys.prefix(3)), [.calcium, .copper, .maca])
    }

    func testOfflineRomanFitsPreferAshwagandhaMacaAndK2() {
        let verdict = StackAuditEngine.audit(
            candidate: SeedCatalog.romanTestosteroneSupport(),
            stack: SeedCatalog.startingStack()
        )
        let fits = SeedCatalog.offlineCleanerFits(for: verdict)
        let names = fits.map(\.name)

        XCTAssertEqual(fits.count, 3)
        XCTAssertTrue(names.contains("Ashwagandha Root"))
        XCTAssertTrue(names.contains("Maca Root"))
        XCTAssertTrue(names.contains("Vitamin K2 MK-7") || names.contains("Vitamin K2"))
        XCTAssertFalse(names.contains { $0.localizedCaseInsensitiveContains("Calcium") })
        XCTAssertTrue(fits.allSatisfy { $0.product != nil })
    }
}
