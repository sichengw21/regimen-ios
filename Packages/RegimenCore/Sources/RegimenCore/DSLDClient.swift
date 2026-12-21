import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct DSLDClient: Sendable {
    public var session: URLSession
    public var baseURL: URL

    public init(
        session: URLSession = .shared,
        baseURL: URL = URL(string: "https://api.ods.od.nih.gov/dsld/v9")!
    ) {
        self.session = session
        self.baseURL = baseURL
    }

    public func search(query: String, onMarketOnly: Bool = true, size: Int = 20) async throws -> [SearchHit] {
        var components = URLComponents(url: baseURL.appendingPathComponent("search-filter"), resolvingAgainstBaseURL: false)!
        var items = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "size", value: String(size))
        ]
        if onMarketOnly {
            items.append(URLQueryItem(name: "status", value: "1"))
        }
        components.queryItems = items
        guard let url = components.url else { throw LookupFailure.network("Bad search URL") }
        let data = try await get(url)
        return try Self.decodeSearchHits(data)
    }

    public func searchByIngredient(_ ingredient: String, size: Int = 25) async throws -> [SearchHit] {
        var components = URLComponents(url: baseURL.appendingPathComponent("search-filter"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "ingredient_name", value: ingredient),
            URLQueryItem(name: "status", value: "1"),
            URLQueryItem(name: "size", value: String(size))
        ]
        guard let url = components.url else { throw LookupFailure.network("Bad ingredient URL") }
        let data = try await get(url)
        return try Self.decodeSearchHits(data)
    }

    public func searchBarcode(_ barcode: String) async throws -> [SearchHit] {
        let quoted = "\"\(barcode)\""
        return try await search(query: quoted, onMarketOnly: false, size: 25)
    }

    public func label(id: Int) async throws -> AuditProduct {
        let url = baseURL.appendingPathComponent("label").appendingPathComponent(String(id))
        let data = try await get(url)
        return try Self.decodeLabel(data)
    }

    public func newestOnMarketLabel(from hits: [SearchHit]) -> SearchHit? {
        hits
            .filter { !$0.offMarket }
            .sorted { lhs, rhs in
                if lhs.entryDate != rhs.entryDate { return lhs.entryDate > rhs.entryDate }
                return lhs.id > rhs.id
            }
            .first
            ?? hits.sorted { $0.entryDate > $1.entryDate }.first
    }

    public static func decodeSearchHits(_ data: Data) throws -> [SearchHit] {
        let decoded: DSLDSearchResponse
        do {
            decoded = try JSONDecoder().decode(DSLDSearchResponse.self, from: data)
        } catch {
            throw LookupFailure.decoding(error.localizedDescription)
        }
        return decoded.hits.compactMap { hit in
            guard let id = Int(hit.id) else { return nil }
            let source = hit.source
            return SearchHit(
                id: id,
                brand: source.brandName ?? "",
                name: source.fullName ?? "Untitled label",
                entryDate: source.entryDate ?? "",
                offMarket: (source.offMarket ?? 0) != 0,
                ingredientNames: (source.allIngredients ?? []).compactMap(\.name)
            )
        }
    }

    public static func decodeLabel(_ data: Data, schedule: ScheduleSlot = .morning) throws -> AuditProduct {
        let label: DSLDLabel
        do {
            label = try JSONDecoder().decode(DSLDLabel.self, from: data)
        } catch {
            throw LookupFailure.decoding(error.localizedDescription)
        }

        let nutrients: [NutrientAmount] = (label.ingredientRows ?? []).compactMap { row in
            let name = row.name ?? row.ingredientGroup ?? ""
            guard !name.isEmpty else { return nil }
            let quantity = row.quantity?.first
            let amount = quantity?.quantity?.value ?? 0
            let unit = NutrientNormalizer.unit(from: quantity?.unit ?? "")
            let key = NutrientNormalizer.key(for: name, group: row.ingredientGroup)
            let form = row.forms?.compactMap(\.name).joined(separator: ", ")
            return NutrientAmount(
                key: key,
                displayName: name,
                amount: amount,
                unit: unit == .unknown && amount == 0 ? .unknown : (unit == .unknown ? .mg : unit),
                form: form?.isEmpty == true ? nil : form
            )
        }

        let servings = Int(label.servingsPerContainer?.value ?? "") ?? 30
        let servingSize = label.servingSizes?.first
        let dose: String
        if let qty = servingSize?.minQuantity?.value, let unit = servingSize?.unit {
            let qtyText = qty == floor(qty) ? String(Int(qty)) : String(qty)
            dose = "\(qtyText) \(unit)"
        } else {
            dose = "1 serving"
        }

        let net = label.netContents?.first?.display
        let barcode = BarcodeNormalizer.normalize(label.upcSku ?? "")

        return AuditProduct(
            id: "dsld-\(label.id)",
            brand: label.brandName ?? "",
            name: label.fullName ?? "Supplement",
            schedule: schedule,
            doseLabel: dose,
            servingsPerDay: 1,
            servingsPerContainer: max(servings, 1),
            servingsRemaining: max(servings, 1),
            barcode: barcode,
            dsldID: label.id,
            source: .dsld,
            nutrients: nutrients,
            netContentsLabel: net
        )
    }

    private func get(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue("Regimen/1.0 (iOS; stack audit)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 20
        do {
            let (data, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw LookupFailure.network("HTTP \(http.statusCode)")
            }
            return data
        } catch let error as LookupFailure {
            throw error
        } catch {
            throw LookupFailure.network(error.localizedDescription)
        }
    }
}

// MARK: - DSLD decoding

struct DSLDSearchResponse: Decodable {
    var hits: [DSLDHit]
}

struct DSLDHit: Decodable {
    var id: String
    var source: DSLDHitSource

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case source = "_source"
    }
}

struct DSLDHitSource: Decodable {
    var brandName: String?
    var fullName: String?
    var entryDate: String?
    var offMarket: Int?
    var allIngredients: [DSLDHitIngredient]?
}

struct DSLDHitIngredient: Decodable {
    var name: String?
    var ingredientGroup: String?
}

struct DSLDLabel: Decodable {
    var id: Int
    var fullName: String?
    var brandName: String?
    var upcSku: String?
    var servingsPerContainer: FlexibleString?
    var servingSizes: [DSLDServingSize]?
    var netContents: [DSLDNetContent]?
    var ingredientRows: [DSLDIngredientRow]?
    var offMarket: Int?
    var entryDate: String?
}

struct DSLDServingSize: Decodable {
    var minQuantity: FlexibleDouble?
    var unit: String?
}

struct DSLDNetContent: Decodable {
    var display: String?
}

struct DSLDIngredientRow: Decodable {
    var name: String?
    var ingredientGroup: String?
    var quantity: [DSLDQuantity]?
    var forms: [DSLDForm]?
}

struct DSLDQuantity: Decodable {
    var quantity: FlexibleDouble?
    var unit: String?
}

struct DSLDForm: Decodable {
    var name: String?
}

struct FlexibleString: Decodable {
    var value: String

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let string = try? container.decode(String.self) {
            value = string
        } else if let int = try? container.decode(Int.self) {
            value = String(int)
        } else if let double = try? container.decode(Double.self) {
            value = String(double)
        } else {
            value = ""
        }
    }
}

struct FlexibleDouble: Decodable {
    var value: Double

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let double = try? container.decode(Double.self) {
            value = double
        } else if let int = try? container.decode(Int.self) {
            value = Double(int)
        } else if let string = try? container.decode(String.self) {
            value = Double(string.replacingOccurrences(of: ",", with: "")) ?? 0
        } else {
            value = 0
        }
    }
}
