import XCTest
@testable import RegimenCore

final class StackAuditEngineTests: XCTestCase {
    func testRomanAgainstSeedStackIsTransition() {
        let verdict = StackAuditEngine.audit(
            candidate: SeedCatalog.romanTestosteroneSupport(),
            stack: SeedCatalog.startingStack()
        )

        XCTAssertEqual(verdict.kind, .transition)
        XCTAssertGreaterThanOrEqual(verdict.overlappingNutrientCount, 2)

        let zinc = verdict.meters.first { $0.key == .zinc }
        XCTAssertNotNil(zinc)
        XCTAssertEqual(zinc?.current ?? 0, 11, accuracy: 0.01)
        XCTAssertEqual(zinc?.added ?? 0, 30, accuracy: 0.01)
        XCTAssertEqual(zinc?.total ?? 0, 41, accuracy: 0.01)
        XCTAssertEqual(zinc?.status, .overLimit)
        XCTAssertTrue(zinc?.statusLabel.contains("over") == true)

        let vitaminD = verdict.meters.first { $0.key == .vitaminD }
        XCTAssertEqual(vitaminD?.current ?? 0, 75, accuracy: 0.01)
        XCTAssertEqual(vitaminD?.added ?? 0, 20, accuracy: 0.01)
        XCTAssertEqual(vitaminD?.total ?? 0, 95, accuracy: 0.01)
        XCTAssertEqual(vitaminD?.status, .redundant)

        let magnesium = verdict.meters.first { $0.key == .magnesium }
        XCTAssertEqual(magnesium?.current ?? 0, 50, accuracy: 0.01)
        XCTAssertEqual(magnesium?.added ?? 0, 350, accuracy: 0.01)
        XCTAssertEqual(magnesium?.status, .overLimit)

        let netNames = Set(verdict.netNew.map(\.name))
        XCTAssertTrue(netNames.contains("Maca"))
        XCTAssertTrue(netNames.contains("Ashwagandha"))
        XCTAssertTrue(netNames.contains("Copper"))
        XCTAssertFalse(netNames.contains("Zinc"))
        XCTAssertFalse(netNames.contains("Vitamin D3"))

        XCTAssertTrue(verdict.overlappingBottles.contains { $0.id == "seed-multi" })
        XCTAssertTrue(verdict.overlappingBottles.contains { $0.id == "seed-d3k2" })
        XCTAssertFalse(verdict.droppableBottleIDs.contains("seed-d3k2"), "D3+K2 still contributes K2")
        XCTAssertFalse(verdict.droppableBottleIDs.contains("seed-multi"), "Multivitamin is not fully covered by Roman")
    }

    func testRomanOverlapMetersExcludeNetNewMinerals() {
        let verdict = StackAuditEngine.audit(
            candidate: SeedCatalog.romanTestosteroneSupport(),
            stack: SeedCatalog.startingStack()
        )

        let overlapKeys = Set(verdict.overlapMeters.map(\.key))
        XCTAssertEqual(overlapKeys, [.zinc, .magnesium, .vitaminD])
        XCTAssertFalse(verdict.overlapMeters.contains { $0.key == .calcium })
        XCTAssertFalse(verdict.overlapMeters.contains { $0.key == .copper })

        let calcium = verdict.meters.first { $0.key == .calcium }
        XCTAssertEqual(calcium?.current ?? -1, 0, accuracy: 0.01)
        XCTAssertEqual(calcium?.added ?? 0, 70, accuracy: 0.01)

        let copper = verdict.meters.first { $0.key == .copper }
        XCTAssertEqual(copper?.current ?? -1, 0, accuracy: 0.01)

        let netKeys = Set(verdict.netNew.map(\.key))
        XCTAssertTrue(netKeys.contains(.calcium))
        XCTAssertTrue(netKeys.contains(.copper))
        XCTAssertTrue(netKeys.contains(.maca))
        XCTAssertTrue(netKeys.contains(.ashwagandha))
    }

    func testStandaloneOverlapIsSkip() {
        let zincOnly = AuditProduct(
            id: "zinc",
            brand: "Test",
            name: "Zinc",
            schedule: .morning,
            doseLabel: "1 cap",
            servingsPerContainer: 30,
            servingsRemaining: 30,
            source: .manual,
            nutrients: [NutrientAmount(key: .zinc, displayName: "Zinc", amount: 15, unit: .mg)]
        )
        let verdict = StackAuditEngine.audit(candidate: zincOnly, stack: SeedCatalog.startingStack())
        XCTAssertEqual(verdict.kind, .skip)
        XCTAssertTrue(verdict.netNew.isEmpty)
    }

    func testNovelBottleIsKeep() {
        let k2 = AuditProduct(
            id: "k2",
            brand: "Thorne",
            name: "Vitamin K2",
            schedule: .morning,
            doseLabel: "1 cap",
            servingsPerContainer: 60,
            servingsRemaining: 60,
            source: .manual,
            nutrients: [NutrientAmount(key: .vitaminK2, displayName: "Vitamin K2", amount: 100, unit: .mcg)]
        )
        // Seed stack already has K2 from D3+K2, so this should skip/overlap rather than keep.
        let overlap = StackAuditEngine.audit(candidate: k2, stack: SeedCatalog.startingStack())
        XCTAssertEqual(overlap.kind, .skip)

        let creatine = AuditProduct(
            id: "creatine",
            brand: "Test",
            name: "Creatine",
            schedule: .evening,
            doseLabel: "5 g",
            servingsPerContainer: 30,
            servingsRemaining: 30,
            source: .manual,
            nutrients: [NutrientAmount(key: .other, displayName: "Creatine", amount: 5, unit: .g)]
        )
        let keep = StackAuditEngine.audit(candidate: creatine, stack: SeedCatalog.startingStack())
        XCTAssertEqual(keep.kind, .keep)
    }

    func testDroppableWhenCandidateCoversBottle() {
        let bottle = AuditProduct(
            id: "d3",
            brand: "Now",
            name: "Vitamin D3",
            schedule: .morning,
            doseLabel: "1 softgel",
            servingsPerContainer: 60,
            servingsRemaining: 60,
            source: .manual,
            nutrients: [NutrientAmount(key: .vitaminD, displayName: "Vitamin D3", amount: 25, unit: .mcg)]
        )
        let candidate = AuditProduct(
            id: "combo",
            brand: "Now",
            name: "D3 Zinc",
            schedule: .morning,
            doseLabel: "1 cap",
            servingsPerContainer: 30,
            servingsRemaining: 30,
            source: .manual,
            nutrients: [
                NutrientAmount(key: .vitaminD, displayName: "Vitamin D3", amount: 25, unit: .mcg),
                NutrientAmount(key: .zinc, displayName: "Zinc", amount: 15, unit: .mg)
            ]
        )
        let verdict = StackAuditEngine.audit(candidate: candidate, stack: [bottle])
        XCTAssertEqual(verdict.kind, .transition)
        XCTAssertEqual(verdict.droppableBottleIDs, ["d3"])
    }

    func testFishOilStartsLowSupply() {
        let fish = SeedCatalog.startingStack().first { $0.id == "seed-fish-oil" }
        XCTAssertEqual(fish?.daysRemaining, 6)
        XCTAssertEqual(fish?.isLowSupply, true)
    }
}
