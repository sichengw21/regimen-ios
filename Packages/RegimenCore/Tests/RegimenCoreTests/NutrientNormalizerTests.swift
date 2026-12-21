import XCTest
@testable import RegimenCore

final class NutrientNormalizerTests: XCTestCase {
    func testVitaminDNamesAndIUConversion() {
        XCTAssertEqual(NutrientNormalizer.key(for: "Cholecalciferol"), .vitaminD)
        XCTAssertEqual(NutrientNormalizer.key(for: "Vitamin D3"), .vitaminD)
        XCTAssertEqual(NutrientNormalizer.key(for: "Vitamin D", group: "Vitamin D"), .vitaminD)

        let fromIU = NutrientNormalizer.canonicalAmount(key: .vitaminD, amount: 2_000, unit: .iu)
        XCTAssertEqual(fromIU?.unit, .mcg)
        XCTAssertEqual(fromIU?.value ?? 0, 50, accuracy: 0.001)

        let fromMcg = NutrientNormalizer.canonicalAmount(key: .vitaminD, amount: 50, unit: .mcg)
        XCTAssertEqual(fromMcg?.value ?? 0, 50, accuracy: 0.001)
    }

    func testVitaminARetinolIUConversion() {
        let converted = NutrientNormalizer.canonicalAmount(key: .vitaminA, amount: 5_000, unit: .iu)
        XCTAssertEqual(converted?.value ?? 0, 1_500, accuracy: 0.001)
        XCTAssertEqual(converted?.unit, .mcg)
    }

    func testMineralAliases() {
        XCTAssertEqual(NutrientNormalizer.key(for: "Zinc Sulfate", group: "Zinc"), .zinc)
        XCTAssertEqual(NutrientNormalizer.key(for: "Magnesium Citrate"), .magnesium)
        XCTAssertEqual(NutrientNormalizer.key(for: "Magnesium Stearate"), .other)
        XCTAssertEqual(NutrientNormalizer.key(for: "Menaquinone-7"), .vitaminK2)
        XCTAssertEqual(NutrientNormalizer.key(for: "Ashwagandha Root Extract"), .ashwagandha)
        XCTAssertEqual(NutrientNormalizer.key(for: "N-Acetyl Cysteine"), .nac)
    }

    func testBarcodeNormalizationDropsLeadingZero() {
        XCTAssertEqual(BarcodeNormalizer.normalize("0693749500018"), "693749500018")
        XCTAssertEqual(BarcodeNormalizer.normalize("6 93749 50001 8"), "693749500018")
        XCTAssertEqual(BarcodeNormalizer.normalize("733739003690"), "733739003690")
        XCTAssertNil(BarcodeNormalizer.normalize("123"))
        XCTAssertEqual(BarcodeNormalizer.candidates(from: "0693749500018").first, "693749500018")
    }
}
