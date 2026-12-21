import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct BarcodeLookupResult: Sendable {
    public var product: AuditProduct
    public var resolvedVia: ProductSource
    public var note: String

    public init(product: AuditProduct, resolvedVia: ProductSource, note: String) {
        self.product = product
        self.resolvedVia = resolvedVia
        self.note = note
    }
}

public struct BarcodeLookupService: Sendable {
    public var dsld: DSLDClient
    public var session: URLSession
    public var openFoodFactsBase: URL

    public init(
        dsld: DSLDClient = DSLDClient(),
        session: URLSession = .shared,
        openFoodFactsBase: URL = URL(string: "https://world.openfoodfacts.org/api/v2/product")!
    ) {
        self.dsld = dsld
        self.session = session
        self.openFoodFactsBase = openFoodFactsBase
    }

    public func lookup(barcode raw: String) async throws -> BarcodeLookupResult {
        let candidates = BarcodeNormalizer.candidates(from: raw)
        guard !candidates.isEmpty else { throw LookupFailure.invalidBarcode }

        for candidate in candidates {
            if let product = try await lookupDSLDBarcode(candidate) {
                return BarcodeLookupResult(
                    product: product,
                    resolvedVia: .dsld,
                    note: "NIH DSLD Verified"
                )
            }
        }

        if let named = try await lookupOpenFoodFacts(candidates[0]) {
            let query = [named.brand, named.name].filter { !$0.isEmpty }.joined(separator: " ")
            let hits = try await dsld.search(query: query, onMarketOnly: true, size: 15)
            if let best = pickNameMatch(hits: hits, brand: named.brand, name: named.name) {
                var product = try await dsld.label(id: best.id)
                product.barcode = candidates[0]
                product.source = .dsld
                return BarcodeLookupResult(
                    product: product,
                    resolvedVia: .openFoodFacts,
                    note: "Matched via Open Food Facts, then NIH DSLD"
                )
            }

            var fallback = named
            fallback.barcode = candidates[0]
            fallback.source = .openFoodFacts
            return BarcodeLookupResult(
                product: fallback,
                resolvedVia: .openFoodFacts,
                note: "Open Food Facts name only. Scan the facts label for dosages."
            )
        }

        throw LookupFailure.notFound
    }

    private func lookupDSLDBarcode(_ barcode: String) async throws -> AuditProduct? {
        let hits = try await dsld.searchBarcode(barcode)
        guard let chosen = dsld.newestOnMarketLabel(from: hits) else { return nil }
        var product = try await dsld.label(id: chosen.id)
        product.barcode = barcode
        return product
    }

    private func lookupOpenFoodFacts(_ barcode: String) async throws -> AuditProduct? {
        let url = openFoodFactsBase.appendingPathComponent("\(barcode).json")
        var request = URLRequest(url: url)
        request.setValue("Regimen/1.0 (iOS; stack audit)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            return nil
        }
        if let http = response as? HTTPURLResponse, http.statusCode == 404 {
            return nil
        }
        guard let decoded = try? JSONDecoder().decode(OFFResponse.self, from: data),
              decoded.status == 1,
              let product = decoded.product
        else { return nil }

        let name = product.productName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let brand = product.brands?.split(separator: ",").first.map { String($0).trimmingCharacters(in: .whitespaces) } ?? ""
        guard !name.isEmpty || !brand.isEmpty else { return nil }

        return AuditProduct(
            id: "off-\(barcode)",
            brand: brand,
            name: name.isEmpty ? brand : name,
            schedule: .morning,
            doseLabel: "1 serving",
            servingsPerContainer: 30,
            servingsRemaining: 30,
            barcode: barcode,
            source: .openFoodFacts,
            nutrients: []
        )
    }

    private func pickNameMatch(hits: [SearchHit], brand: String, name: String) -> SearchHit? {
        let brandToken = NutrientNormalizer.normalizeToken(brand)
        let nameToken = NutrientNormalizer.normalizeToken(name)
        let ranked = hits.filter { !$0.offMarket }.sorted { lhs, rhs in
            score(lhs, brandToken: brandToken, nameToken: nameToken) > score(rhs, brandToken: brandToken, nameToken: nameToken)
        }
        return ranked.first ?? dsld.newestOnMarketLabel(from: hits)
    }

    private func score(_ hit: SearchHit, brandToken: String, nameToken: String) -> Int {
        var value = 0
        let hitBrand = NutrientNormalizer.normalizeToken(hit.brand)
        let hitName = NutrientNormalizer.normalizeToken(hit.name)
        if !brandToken.isEmpty, hitBrand.contains(brandToken) || brandToken.contains(hitBrand) { value += 3 }
        if !nameToken.isEmpty, hitName.contains(nameToken) || nameToken.contains(hitName) { value += 4 }
        return value
    }
}

struct OFFResponse: Decodable {
    var status: Int?
    var product: OFFProduct?
}

struct OFFProduct: Decodable {
    var productName: String?
    var brands: String?

    enum CodingKeys: String, CodingKey {
        case productName = "product_name"
        case brands
    }
}
