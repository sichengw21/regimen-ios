import Foundation

public enum ScheduleSlot: String, Codable, Sendable, CaseIterable, Hashable {
    case morning
    case evening

    public var title: String {
        switch self {
        case .morning: return "Morning"
        case .evening: return "Evening"
        }
    }
}

public enum ProductSource: String, Codable, Sendable, Hashable {
    case seed
    case dsld
    case labelScan
    case manual
    case openFoodFacts
}

public struct NutrientAmount: Codable, Sendable, Hashable, Identifiable {
    public var id: String { "\(key.rawValue)-\(displayName)-\(amount)-\(unit.rawValue)" }
    public var key: NutrientKey
    public var displayName: String
    public var amount: Double
    public var unit: NutrientUnit
    public var form: String?

    public init(
        key: NutrientKey,
        displayName: String,
        amount: Double,
        unit: NutrientUnit,
        form: String? = nil
    ) {
        self.key = key
        self.displayName = displayName
        self.amount = amount
        self.unit = unit
        self.form = form
    }
}

public enum NutrientUnit: String, Codable, Sendable, Hashable {
    case mcg
    case mg
    case g
    case iu
    case unknown

    public var symbol: String {
        switch self {
        case .mcg: return "mcg"
        case .mg: return "mg"
        case .g: return "g"
        case .iu: return "IU"
        case .unknown: return ""
        }
    }
}

public enum NutrientKey: String, Codable, Sendable, Hashable, CaseIterable {
    case vitaminD
    case vitaminA
    case vitaminK2
    case vitaminB6
    case vitaminC
    case vitaminE
    case zinc
    case magnesium
    case copper
    case iron
    case selenium
    case calcium
    case omega3
    case epa
    case dha
    case maca
    case ashwagandha
    case nac
    case probiotic
    case other

    public var displayName: String {
        switch self {
        case .vitaminD: return "Vitamin D3"
        case .vitaminA: return "Vitamin A"
        case .vitaminK2: return "Vitamin K2"
        case .vitaminB6: return "Vitamin B6"
        case .vitaminC: return "Vitamin C"
        case .vitaminE: return "Vitamin E"
        case .zinc: return "Zinc"
        case .magnesium: return "Magnesium"
        case .copper: return "Copper"
        case .iron: return "Iron"
        case .selenium: return "Selenium"
        case .calcium: return "Calcium"
        case .omega3: return "Omega-3"
        case .epa: return "EPA"
        case .dha: return "DHA"
        case .maca: return "Maca"
        case .ashwagandha: return "Ashwagandha"
        case .nac: return "NAC"
        case .probiotic: return "Probiotic"
        case .other: return "Other"
        }
    }

    /// NIH Tolerable Upper Intake Level for adults, expressed in the canonical unit.
    public var upperLimit: CanonicalAmount? {
        switch self {
        case .vitaminD: return CanonicalAmount(value: 100, unit: .mcg)
        case .vitaminA: return CanonicalAmount(value: 3_000, unit: .mcg)
        case .vitaminB6: return CanonicalAmount(value: 100, unit: .mg)
        case .zinc: return CanonicalAmount(value: 40, unit: .mg)
        case .magnesium: return CanonicalAmount(value: 350, unit: .mg)
        case .copper: return CanonicalAmount(value: 10, unit: .mg)
        case .iron: return CanonicalAmount(value: 45, unit: .mg)
        case .selenium: return CanonicalAmount(value: 400, unit: .mcg)
        case .calcium: return CanonicalAmount(value: 2_500, unit: .mg)
        default: return nil
        }
    }

    public var canonicalUnit: NutrientUnit {
        switch self {
        case .vitaminD, .vitaminA, .vitaminK2, .selenium: return .mcg
        case .vitaminB6, .vitaminC, .vitaminE, .zinc, .magnesium, .copper, .iron, .calcium, .omega3, .epa, .dha, .maca, .ashwagandha, .nac:
            return .mg
        case .probiotic, .other:
            return .unknown
        }
    }

    public var isAuditedMineralOrVitamin: Bool {
        upperLimit != nil || self == .vitaminK2 || self == .omega3 || self == .epa || self == .dha
    }
}

public struct CanonicalAmount: Codable, Sendable, Hashable {
    public var value: Double
    public var unit: NutrientUnit

    public init(value: Double, unit: NutrientUnit) {
        self.value = value
        self.unit = unit
    }
}

public struct AuditProduct: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var brand: String
    public var name: String
    public var schedule: ScheduleSlot
    public var doseLabel: String
    public var servingsPerDay: Int
    public var servingsPerContainer: Int
    public var servingsRemaining: Int
    public var monthlyPrice: Double?
    public var barcode: String?
    public var dsldID: Int?
    public var source: ProductSource
    public var nutrients: [NutrientAmount]
    public var netContentsLabel: String?

    public init(
        id: String = UUID().uuidString,
        brand: String,
        name: String,
        schedule: ScheduleSlot,
        doseLabel: String,
        servingsPerDay: Int = 1,
        servingsPerContainer: Int,
        servingsRemaining: Int,
        monthlyPrice: Double? = nil,
        barcode: String? = nil,
        dsldID: Int? = nil,
        source: ProductSource,
        nutrients: [NutrientAmount],
        netContentsLabel: String? = nil
    ) {
        self.id = id
        self.brand = brand
        self.name = name
        self.schedule = schedule
        self.doseLabel = doseLabel
        self.servingsPerDay = servingsPerDay
        self.servingsPerContainer = servingsPerContainer
        self.servingsRemaining = servingsRemaining
        self.monthlyPrice = monthlyPrice
        self.barcode = barcode
        self.dsldID = dsldID
        self.source = source
        self.nutrients = nutrients
        self.netContentsLabel = netContentsLabel
    }

    public var displayTitle: String {
        if brand.isEmpty { return name }
        return "\(brand) · \(name)"
    }

    public var daysRemaining: Int {
        let perDay = max(servingsPerDay, 1)
        return servingsRemaining / perDay
    }

    public var isLowSupply: Bool {
        daysRemaining <= 7
    }
}

public struct SearchHit: Codable, Sendable, Hashable, Identifiable {
    public var id: Int
    public var brand: String
    public var name: String
    public var entryDate: String
    public var offMarket: Bool
    public var ingredientNames: [String]

    public init(
        id: Int,
        brand: String,
        name: String,
        entryDate: String,
        offMarket: Bool,
        ingredientNames: [String]
    ) {
        self.id = id
        self.brand = brand
        self.name = name
        self.entryDate = entryDate
        self.offMarket = offMarket
        self.ingredientNames = ingredientNames
    }
}

public enum LookupFailure: Error, Sendable, Equatable {
    case invalidBarcode
    case notFound
    case network(String)
    case decoding(String)
}

public struct CleanerFit: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var brand: String
    public var name: String
    public var reason: String
    public var dsldID: Int?
    public var isOfflineFallback: Bool
    public var product: AuditProduct?

    public init(
        id: String,
        brand: String,
        name: String,
        reason: String,
        dsldID: Int? = nil,
        isOfflineFallback: Bool,
        product: AuditProduct? = nil
    ) {
        self.id = id
        self.brand = brand
        self.name = name
        self.reason = reason
        self.dsldID = dsldID
        self.isOfflineFallback = isOfflineFallback
        self.product = product
    }
}
