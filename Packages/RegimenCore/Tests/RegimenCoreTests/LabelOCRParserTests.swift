import XCTest
@testable import RegimenCore

final class LabelOCRParserTests: XCTestCase {
    func testParsesSupplementFactsPanel() {
        let text = """
        Roman Testosterone Support
        Supplement Facts
        Serving Size 4 Tablets
        Servings Per Container 30
        Vitamin D (as Cholecalciferol) 20 mcg
        Calcium 70 mg
        Magnesium 350 mg
        Zinc 30 mg
        Copper 2 mg
        Maca, Powder 3000 mg
        Ashwagandha Root Extract 600 mg
        """

        let parsed = LabelOCRParser.parse(text)
        XCTAssertEqual(parsed.servingsPerContainer, 30)
        XCTAssertEqual(parsed.productName, "Roman Testosterone Support")

        let byKey = Dictionary(uniqueKeysWithValues: parsed.nutrients.map { ($0.key, $0) })
        XCTAssertEqual(byKey[.vitaminD]?.amount ?? 0, 20, accuracy: 0.01)
        XCTAssertEqual(byKey[.vitaminD]?.unit, .mcg)
        XCTAssertEqual(byKey[.zinc]?.amount ?? 0, 30, accuracy: 0.01)
        XCTAssertEqual(byKey[.magnesium]?.amount ?? 0, 350, accuracy: 0.01)
        XCTAssertEqual(byKey[.copper]?.amount ?? 0, 2, accuracy: 0.01)
        XCTAssertEqual(byKey[.ashwagandha]?.amount ?? 0, 600, accuracy: 0.01)
    }

    func testParsesIUAndThousandsSeparator() {
        let text = "Vitamin D3 2,000 IU\nOmega-3 1,000 mg"
        let parsed = LabelOCRParser.parse(text)
        let vitaminD = parsed.nutrients.first { $0.key == .vitaminD }
        XCTAssertEqual(vitaminD?.amount ?? 0, 2_000, accuracy: 0.01)
        XCTAssertEqual(vitaminD?.unit, .iu)
        let omega = parsed.nutrients.first { $0.key == .omega3 }
        XCTAssertEqual(omega?.amount ?? 0, 1_000, accuracy: 0.01)
    }
}
