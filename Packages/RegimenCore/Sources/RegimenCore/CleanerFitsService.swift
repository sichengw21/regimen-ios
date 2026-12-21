import Foundation

public struct CleanerFitsService: Sendable {
    public var dsld: DSLDClient

    public init(dsld: DSLDClient = DSLDClient()) {
        self.dsld = dsld
    }

    public func fits(
        for candidate: AuditProduct,
        verdict: AuditVerdict,
        stack: [AuditProduct]
    ) async -> [CleanerFit] {
        let gapKeys = prioritizedGapNutrients(candidate: candidate, verdict: verdict, stack: stack)
        let overlapKeys = overlappingKeys(verdict: verdict)
        var results: [CleanerFit] = []
        var seen = Set<Int>()

        for key in gapKeys {
            guard results.count < 3 else { break }
            let query = searchQuery(for: key)
            do {
                let hits = try await dsld.search(query: query, onMarketOnly: true, size: 12)
                for hit in hits where !hit.offMarket {
                    guard seen.insert(hit.id).inserted else { continue }
                    guard isFocusedHit(hit, target: key, overlapKeys: overlapKeys) else { continue }
                    guard let product = try? await dsld.label(id: hit.id) else { continue }
                    if containsOverlap(product, overlapKeys: overlapKeys) { continue }
                    if !covers(product, key: key) { continue }
                    let display = "\(product.brand) \(product.name)".trimmingCharacters(in: .whitespaces)
                    if results.contains(where: { "\($0.brand) \($0.name)".trimmingCharacters(in: .whitespaces).localizedCaseInsensitiveCompare(display) == .orderedSame }) {
                        continue
                    }
                    results.append(
                        CleanerFit(
                            id: "dsld-\(hit.id)",
                            brand: product.brand,
                            name: product.name,
                            reason: reason(for: key, overlapKeys: overlapKeys),
                            dsldID: hit.id,
                            isOfflineFallback: false,
                            product: product
                        )
                    )
                    break
                }
            } catch {
                continue
            }
        }

        if results.isEmpty {
            return SeedCatalog.offlineCleanerFits(for: verdict)
        }
        if results.count < 3 {
            for fallback in SeedCatalog.offlineCleanerFits(for: verdict) where results.count < 3 {
                if !results.contains(where: { $0.name == fallback.name }) {
                    results.append(fallback)
                }
            }
        }
        return results
    }

    public func prioritizedGapNutrients(candidate: AuditProduct, verdict: AuditVerdict, stack: [AuditProduct]) -> [NutrientKey] {
        var keys = verdict.netNew.map(\.key).filter { $0 != .other && $0 != .probiotic }
        if keys.isEmpty {
            let stackKeys = Set(StackAuditEngine.dailyTotals(for: stack).keys)
            keys = candidate.nutrients.map(\.key).filter { !stackKeys.contains($0) && $0 != .other }
        }
        var unique: [NutrientKey] = []
        for key in keys where !unique.contains(key) {
            unique.append(key)
        }
        if unique.isEmpty {
            unique = [.ashwagandha, .vitaminK2, .magnesium]
        }
        return unique.sorted { lhs, rhs in
            let left = gapPriority(lhs)
            let right = gapPriority(rhs)
            if left != right { return left < right }
            return unique.firstIndex(of: lhs)! < unique.firstIndex(of: rhs)!
        }
    }

    private func gapPriority(_ key: NutrientKey) -> Int {
        switch key {
        case .ashwagandha:
            return 0
        case .maca, .vitaminK2:
            return 1
        case .vitaminD, .vitaminA, .vitaminB6, .vitaminC, .vitaminE, .nac, .omega3, .epa, .dha:
            return 1
        case .magnesium, .zinc:
            return 2
        case .calcium, .copper, .iron, .selenium:
            return 3
        case .probiotic, .other:
            return 4
        }
    }

    private func overlappingKeys(verdict: AuditVerdict) -> Set<NutrientKey> {
        Set(verdict.meters.filter { $0.current > 0 }.map(\.key))
    }

    private func searchQuery(for key: NutrientKey) -> String {
        switch key {
        case .magnesium: return "Magnesium Glycinate"
        case .vitaminK2: return "Vitamin K2 MK-7"
        case .ashwagandha: return "Ashwagandha"
        case .maca: return "Maca"
        case .copper: return "Copper"
        case .calcium: return "Calcium"
        case .zinc: return "Zinc"
        default: return key.displayName
        }
    }

    private func isFocusedHit(_ hit: SearchHit, target: NutrientKey, overlapKeys: Set<NutrientKey>) -> Bool {
        let names = hit.ingredientNames.joined(separator: " ")
        let targetHit = NutrientNormalizer.key(for: names) == target
            || hit.ingredientNames.contains { NutrientNormalizer.key(for: $0) == target }
            || NutrientNormalizer.normalizeToken(hit.name).contains(NutrientNormalizer.normalizeToken(target.displayName))
        guard targetHit else { return false }

        let overlapHits = overlapKeys.filter { key in
            hit.ingredientNames.contains { NutrientNormalizer.key(for: $0) == key }
        }
        return overlapHits.isEmpty
    }

    private func containsOverlap(_ product: AuditProduct, overlapKeys: Set<NutrientKey>) -> Bool {
        let keys = Set(product.nutrients.map(\.key))
        return !keys.intersection(overlapKeys).isEmpty
    }

    private func covers(_ product: AuditProduct, key: NutrientKey) -> Bool {
        product.nutrients.contains { $0.key == key }
    }

    private func reason(for key: NutrientKey, overlapKeys: Set<NutrientKey>) -> String {
        let avoided = overlapKeys.map(\.displayName).sorted().prefix(2).joined(separator: " or ")
        if avoided.isEmpty {
            return "On-market NIH DSLD label focused on \(key.displayName)."
        }
        return "Covers \(key.displayName) without \(avoided) already in your stack."
    }
}
