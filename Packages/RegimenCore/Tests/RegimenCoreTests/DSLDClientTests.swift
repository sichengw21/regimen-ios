import XCTest
@testable import RegimenCore

final class DSLDClientTests: XCTestCase {
    func testDecodesSearchHitsAndPicksNewestOnMarket() throws {
        let json = """
        {
          "hits": [
            {
              "_id": "70187",
              "_source": {
                "brandName": "NOW",
                "fullName": "Vitamin D-3 & K-2",
                "entryDate": "2017-01-25",
                "offMarket": 1,
                "allIngredients": [{"name": "Vitamin D"}]
              }
            },
            {
              "_id": "314214",
              "_source": {
                "brandName": "NOW",
                "fullName": "Vitamin D-3 & K-2 1,000 IU/45 mcg",
                "entryDate": "2024-07-25",
                "offMarket": 0,
                "allIngredients": [{"name": "Vitamin D"}, {"name": "Vitamin K2"}]
              }
            },
            {
              "_id": "60472",
              "_source": {
                "brandName": "NOW",
                "fullName": "Vitamin D-3 & K-2",
                "entryDate": "2016-06-24",
                "offMarket": 1,
                "allIngredients": [{"name": "Vitamin D"}]
              }
            }
          ],
          "stats": {"count": 3}
        }
        """.data(using: .utf8)!

        let hits = try DSLDClient.decodeSearchHits(json)
        XCTAssertEqual(hits.count, 3)
        let chosen = DSLDClient().newestOnMarketLabel(from: hits)
        XCTAssertEqual(chosen?.id, 314214)
        XCTAssertEqual(chosen?.brand, "NOW")
    }

    func testDecodesRomanLabelFixture() throws {
        let json = """
        {
          "id": 303543,
          "fullName": "Testosterone Support",
          "brandName": "Roman",
          "upcSku": "",
          "servingsPerContainer": "30",
          "servingSizes": [{"minQuantity": 4, "unit": "Tablet(s)"}],
          "netContents": [{"display": "120 Tablet(s)"}],
          "offMarket": 0,
          "entryDate": "2024-02-22",
          "ingredientRows": [
            {"name": "Vitamin D", "ingredientGroup": "Vitamin D", "quantity": [{"quantity": 20, "unit": "mcg"}], "forms": [{"name": "Cholecalciferol"}]},
            {"name": "Calcium", "ingredientGroup": "Calcium", "quantity": [{"quantity": 70, "unit": "mg"}]},
            {"name": "Magnesium", "ingredientGroup": "Magnesium", "quantity": [{"quantity": 350, "unit": "mg"}]},
            {"name": "Zinc", "ingredientGroup": "Zinc", "quantity": [{"quantity": 30, "unit": "mg"}]},
            {"name": "Copper", "ingredientGroup": "Copper", "quantity": [{"quantity": 2, "unit": "mg"}]},
            {"name": "Maca, Powder", "ingredientGroup": "Maca", "quantity": [{"quantity": 3000, "unit": "mg"}]},
            {"name": "Ashwagandha Root Extract", "ingredientGroup": "Ashwagandha", "quantity": [{"quantity": 600, "unit": "mg"}]}
          ]
        }
        """.data(using: .utf8)!

        let product = try DSLDClient.decodeLabel(json)
        XCTAssertEqual(product.dsldID, 303543)
        XCTAssertEqual(product.brand, "Roman")
        XCTAssertEqual(product.name, "Testosterone Support")
        XCTAssertEqual(product.servingsPerContainer, 30)
        XCTAssertEqual(product.doseLabel, "4 Tablet(s)")
        XCTAssertEqual(product.netContentsLabel, "120 Tablet(s)")
        XCTAssertEqual(product.nutrients.first { $0.key == .zinc }?.amount ?? 0, 30, accuracy: 0.01)
        XCTAssertEqual(product.nutrients.first { $0.key == .vitaminD }?.amount ?? 0, 20, accuracy: 0.01)
        XCTAssertEqual(product.nutrients.first { $0.key == .maca }?.key, .maca)
    }

    func testLiveRomanLabelIfNetworkAvailable() async throws {
        let client = DSLDClient()
        do {
            let product = try await client.label(id: 303543)
            XCTAssertEqual(product.brand, "Roman")
            XCTAssertTrue(product.nutrients.contains { $0.key == .zinc })
            XCTAssertTrue(product.nutrients.contains { $0.key == .vitaminD })
        } catch {
            throw XCTSkip("DSLD network unavailable: \(error)")
        }
    }
}
