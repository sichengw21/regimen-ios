import Foundation

public enum VerdictKind: String, Codable, Sendable, Hashable {
    case keep
    case transition
    case skip

    public var title: String {
        switch self {
        case .keep: return "Keep"
        case .transition: return "Transition"
        case .skip: return "Skip"
        }
    }
}

public enum MeterStatus: String, Codable, Sendable, Hashable {
    case withinLimit
    case redundant
    case overLimit
}

public struct DosageMeter: Codable, Sendable, Hashable, Identifiable {
    public var id: String { key.rawValue }
    public var key: NutrientKey
    public var name: String
    public var unit: NutrientUnit
    public var current: Double
    public var added: Double
    public var total: Double
    public var upperLimit: Double?
    public var status: MeterStatus
    public var statusLabel: String

    public init(
        key: NutrientKey,
        name: String,
        unit: NutrientUnit,
        current: Double,
        added: Double,
        total: Double,
        upperLimit: Double?,
        status: MeterStatus,
        statusLabel: String
    ) {
        self.key = key
        self.name = name
        self.unit = unit
        self.current = current
        self.added = added
        self.total = total
        self.upperLimit = upperLimit
        self.status = status
        self.statusLabel = statusLabel
    }
}

public struct OverlapBottle: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var brand: String
    public var name: String
    public var sharedNutrients: [String]

    public init(id: String, brand: String, name: String, sharedNutrients: [String]) {
        self.id = id
        self.brand = brand
        self.name = name
        self.sharedNutrients = sharedNutrients
    }
}

public struct NetNewNutrient: Codable, Sendable, Hashable, Identifiable {
    public var id: String { key.rawValue + name }
    public var key: NutrientKey
    public var name: String
    public var label: String

    public init(key: NutrientKey, name: String, label: String) {
        self.key = key
        self.name = name
        self.label = label
    }
}

public struct AuditVerdict: Codable, Sendable, Hashable {
    public var kind: VerdictKind
    public var headline: String
    public var detail: String
    public var meters: [DosageMeter]
    public var netNew: [NetNewNutrient]
    public var overlappingBottles: [OverlapBottle]
    public var droppableBottleIDs: [String]
    public var overlappingNutrientCount: Int

    /// Meters for nutrients already present in the current stack.
    public var overlapMeters: [DosageMeter] {
        meters.filter { $0.current > 0 }
    }

    public init(
        kind: VerdictKind,
        headline: String,
        detail: String,
        meters: [DosageMeter],
        netNew: [NetNewNutrient],
        overlappingBottles: [OverlapBottle],
        droppableBottleIDs: [String],
        overlappingNutrientCount: Int
    ) {
        self.kind = kind
        self.headline = headline
        self.detail = detail
        self.meters = meters
        self.netNew = netNew
        self.overlappingBottles = overlappingBottles
        self.droppableBottleIDs = droppableBottleIDs
        self.overlappingNutrientCount = overlappingNutrientCount
    }
}

public enum StackAuditEngine {
    public static func dailyTotals(for stack: [AuditProduct]) -> [NutrientKey: CanonicalAmount] {
        var totals: [NutrientKey: CanonicalAmount] = [:]
        for product in stack {
            for nutrient in product.nutrients {
                guard nutrient.key != .other, let canonical = NutrientNormalizer.canonicalize(nutrient) else { continue }
                let daily = canonical.amount * Double(max(product.servingsPerDay, 1))
                if let existing = totals[nutrient.key] {
                    totals[nutrient.key] = CanonicalAmount(value: existing.value + daily, unit: canonical.unit)
                } else {
                    totals[nutrient.key] = CanonicalAmount(value: daily, unit: canonical.unit)
                }
            }
        }
        return totals
    }

    public static func audit(candidate: AuditProduct, stack: [AuditProduct]) -> AuditVerdict {
        let stackTotals = dailyTotals(for: stack)
        let candidateDaily = dailyMap(for: candidate)

        var meters: [DosageMeter] = []
        var overlappingKeys = Set<NutrientKey>()

        let meterKeys = Set(candidateDaily.keys).union(stackTotals.keys).filter { key in
            candidateDaily[key] != nil && (key.isAuditedMineralOrVitamin || key.upperLimit != nil)
        }

        for key in meterKeys.sorted(by: { $0.displayName < $1.displayName }) {
            let added = candidateDaily[key]?.value ?? 0
            guard added > 0 else { continue }
            let current = stackTotals[key]?.value ?? 0
            let total = current + added
            let unit = candidateDaily[key]?.unit ?? key.canonicalUnit
            let limit = key.upperLimit?.value
            let status: MeterStatus
            let label: String

            if let limit, total > limit + 0.05 {
                status = .overLimit
                let over = total - limit
                label = "\(NutrientNormalizer.format(over, unit: unit).replacingOccurrences(of: " \(unit.symbol)", with: "")) \(unit.symbol) over"
                    .replacingOccurrences(of: "  ", with: " ")
            } else if current > 0 {
                status = .redundant
                label = "Redundant"
            } else if let limit {
                status = .withinLimit
                label = "Within \(NutrientNormalizer.format(limit, unit: unit)) limit"
            } else {
                status = .withinLimit
                label = "No established UL"
            }

            if current > 0 {
                overlappingKeys.insert(key)
            }

            meters.append(
                DosageMeter(
                    key: key,
                    name: key.displayName,
                    unit: unit,
                    current: current,
                    added: added,
                    total: total,
                    upperLimit: limit,
                    status: status,
                    statusLabel: label.trimmingCharacters(in: .whitespaces)
                )
            )
        }

        meters.sort { lhs, rhs in
            rank(lhs.status) < rank(rhs.status)
        }

        let stackKeys = Set(stackTotals.keys)
        var netNew: [NetNewNutrient] = []
        var seenNet = Set<String>()
        for nutrient in candidate.nutrients {
            let key = nutrient.key
            guard key != .other else {
                let token = nutrient.displayName
                if seenNet.insert(token.lowercased()).inserted, !stackContainsName(token, stack: stack) {
                    netNew.append(NetNewNutrient(key: .other, name: token, label: token))
                }
                continue
            }
            if !stackKeys.contains(key), seenNet.insert(key.rawValue).inserted {
                let canonical = NutrientNormalizer.canonicalize(nutrient)
                let label: String
                if let canonical, key.isAuditedMineralOrVitamin || key.upperLimit != nil || key == .vitaminK2 {
                    let daily = canonical.amount * Double(max(candidate.servingsPerDay, 1))
                    label = "\(key.displayName) \(NutrientNormalizer.format(daily, unit: canonical.unit))"
                } else {
                    label = key == .other ? nutrient.displayName : key.displayName
                }
                netNew.append(NetNewNutrient(key: key, name: key.displayName, label: label))
            }
        }

        let candidateKeys = Set(candidate.nutrients.map(\.key).filter { $0 != .other })
        var overlappingBottles: [OverlapBottle] = []
        var droppable: [String] = []

        for bottle in stack {
            let bottleKeys = Set(bottle.nutrients.map(\.key).filter { $0 != .other && $0 != .probiotic })
            let shared = bottleKeys.intersection(candidateKeys)
            guard !shared.isEmpty else { continue }
            overlappingBottles.append(
                OverlapBottle(
                    id: bottle.id,
                    brand: bottle.brand,
                    name: bottle.name,
                    sharedNutrients: shared.map(\.displayName).sorted()
                )
            )
            if isDroppable(bottle: bottle, candidateKeys: candidateKeys) {
                droppable.append(bottle.id)
            }
        }

        let overLimit = meters.contains { $0.status == .overLimit }
        let overlapCount = overlappingKeys.count
        let kind: VerdictKind
        if overlapCount == 0 && !overLimit {
            kind = .keep
        } else if netNew.isEmpty {
            kind = .skip
        } else {
            kind = .transition
        }

        let headline: String
        let detail: String
        switch kind {
        case .keep:
            headline = overlapCount == 0 ? "Fits your stack" : "Keep"
            detail = netNew.isEmpty
                ? "No overlapping nutrients with your current bottles."
                : "Adds \(netNew.count) nutrient\(netNew.count == 1 ? "" : "s") your stack does not already cover."
        case .transition:
            headline = "Overlaps \(overlapCount) nutrient\(overlapCount == 1 ? "" : "s")"
            if droppable.isEmpty {
                detail = "Adds new nutrients, and repeats others already in your stack."
            } else {
                let names = overlappingBottles.filter { droppable.contains($0.id) }.map(\.name)
                detail = "Drop \(names.joined(separator: " & ")) if you switch."
            }
        case .skip:
            headline = "Already covered"
            detail = overLimit
                ? "This bottle repeats your stack and would push a daily total over the upper limit."
                : "Every audited nutrient in this bottle is already in your stack."
        }

        return AuditVerdict(
            kind: kind,
            headline: headline,
            detail: detail,
            meters: meters,
            netNew: netNew,
            overlappingBottles: overlappingBottles,
            droppableBottleIDs: droppable,
            overlappingNutrientCount: overlapCount
        )
    }

    /// A bottle is droppable when every audited nutrient it contributes is also in the candidate.
    public static func isDroppable(bottle: AuditProduct, candidateKeys: Set<NutrientKey>) -> Bool {
        var keys = Set<NutrientKey>()
        for nutrient in bottle.nutrients {
            let key = nutrient.key
            let audited = key.isAuditedMineralOrVitamin || key.upperLimit != nil || key == .vitaminK2
            if key != .other && key != .probiotic && audited {
                keys.insert(key)
            }
        }
        guard !keys.isEmpty else { return false }
        return keys.isSubset(of: candidateKeys)
    }

    private static func dailyMap(for product: AuditProduct) -> [NutrientKey: CanonicalAmount] {
        var totals: [NutrientKey: CanonicalAmount] = [:]
        for nutrient in product.nutrients {
            guard nutrient.key != .other, let canonical = NutrientNormalizer.canonicalize(nutrient) else { continue }
            let daily = canonical.amount * Double(max(product.servingsPerDay, 1))
            if let existing = totals[nutrient.key] {
                totals[nutrient.key] = CanonicalAmount(value: existing.value + daily, unit: canonical.unit)
            } else {
                totals[nutrient.key] = CanonicalAmount(value: daily, unit: canonical.unit)
            }
        }
        return totals
    }

    private static func stackContainsName(_ name: String, stack: [AuditProduct]) -> Bool {
        let token = NutrientNormalizer.normalizeToken(name)
        return stack.contains { product in
            product.nutrients.contains { NutrientNormalizer.normalizeToken($0.displayName).contains(token) }
        }
    }

    private static func rank(_ status: MeterStatus) -> Int {
        switch status {
        case .overLimit: return 0
        case .redundant: return 1
        case .withinLimit: return 2
        }
    }
}
