import Foundation

public enum NutrientNormalizer {
    public static func key(for rawName: String, group: String? = nil) -> NutrientKey {
        let haystack = normalizeToken([rawName, group ?? ""].joined(separator: " "))

        if haystack.contains("cholecalciferol") || haystack.contains("vitamin d3") || haystack.contains("vitamin d") || haystack.contains("d3") && haystack.contains("vitamin") {
            return .vitaminD
        }
        if haystack.contains("menaquinone") || haystack.contains("vitamin k2") || haystack.contains("mk 7") || haystack.contains("mk7") || haystack.contains("mk 4") {
            return .vitaminK2
        }
        if haystack.contains("vitamin k") && (haystack.contains("k2") || haystack.contains("menaquinone")) {
            return .vitaminK2
        }
        if haystack.contains("vitamin a") || haystack.contains("retinol") || haystack.contains("beta carotene") {
            return .vitaminA
        }
        if haystack.contains("vitamin b6") || haystack.contains("pyridox") {
            return .vitaminB6
        }
        if haystack.contains("vitamin c") || haystack.contains("ascorb") {
            return .vitaminC
        }
        if haystack.contains("vitamin e") || haystack.contains("tocopherol") {
            return .vitaminE
        }
        if haystack.contains("zinc") { return .zinc }
        if haystack.contains("magnesium") && !haystack.contains("stearate") { return .magnesium }
        if haystack.contains("copper") || haystack.contains("cupric") { return .copper }
        if haystack.contains("iron") || haystack.contains("ferrous") { return .iron }
        if haystack.contains("selenium") { return .selenium }
        if haystack.contains("calcium") { return .calcium }
        if haystack.contains("ashwagandha") || haystack.contains("withania") { return .ashwagandha }
        if haystack.contains("maca") { return .maca }
        if containsWord(haystack, "epa") || haystack.contains("eicosapentaenoic") { return .epa }
        if containsWord(haystack, "dha") || haystack.contains("docosahexaenoic") { return .dha }
        if haystack.contains("omega 3") || haystack.contains("omega3") || haystack.contains("fish oil") { return .omega3 }
        if haystack.contains("n acetyl") || haystack.contains("acetylcysteine") || containsWord(haystack, "nac") {
            return .nac
        }
        if haystack.contains("probiotic") || haystack.contains("synbiotic") || haystack.contains("lactobacillus") || haystack.contains("bifidobacterium") {
            return .probiotic
        }
        return .other
    }

    public static func unit(from raw: String) -> NutrientUnit {
        let token = normalizeToken(raw)
        if token == "iu" || token.contains("i u") { return .iu }
        if token == "mcg" || token == "ug" || token == "µg" || token.contains("microgram") { return .mcg }
        if token == "mg" || token.contains("milligram") { return .mg }
        if token == "g" || token == "gram" || token == "grams" { return .g }
        return .unknown
    }

    public static func canonicalAmount(
        key: NutrientKey,
        amount: Double,
        unit: NutrientUnit
    ) -> CanonicalAmount? {
        guard amount.isFinite, amount >= 0 else { return nil }

        switch key {
        case .vitaminD:
            // 1 mcg vitamin D = 40 IU
            if unit == .iu { return CanonicalAmount(value: amount / 40.0, unit: .mcg) }
            if unit == .mcg { return CanonicalAmount(value: amount, unit: .mcg) }
            if unit == .mg { return CanonicalAmount(value: amount * 1_000, unit: .mcg) }
        case .vitaminA:
            // Retinol: 1 IU = 0.3 mcg RAE
            if unit == .iu { return CanonicalAmount(value: amount * 0.3, unit: .mcg) }
            if unit == .mcg { return CanonicalAmount(value: amount, unit: .mcg) }
            if unit == .mg { return CanonicalAmount(value: amount * 1_000, unit: .mcg) }
        case .vitaminK2, .selenium:
            if unit == .mcg || unit == .iu { return CanonicalAmount(value: amount, unit: .mcg) }
            if unit == .mg { return CanonicalAmount(value: amount * 1_000, unit: .mcg) }
        case .omega3, .epa, .dha:
            if unit == .mg { return CanonicalAmount(value: amount, unit: .mg) }
            if unit == .g { return CanonicalAmount(value: amount * 1_000, unit: .mg) }
            if unit == .mcg { return CanonicalAmount(value: amount / 1_000, unit: .mg) }
        default:
            if unit == .mg { return CanonicalAmount(value: amount, unit: .mg) }
            if unit == .mcg { return CanonicalAmount(value: amount / 1_000, unit: .mg) }
            if unit == .g { return CanonicalAmount(value: amount * 1_000, unit: .mg) }
            if unit == .iu, key.canonicalUnit == .mcg {
                return CanonicalAmount(value: amount, unit: .mcg)
            }
        }

        if key.canonicalUnit == .unknown {
            return CanonicalAmount(value: amount, unit: unit == .unknown ? .mg : unit)
        }
        return nil
    }

    public static func canonicalize(_ nutrient: NutrientAmount) -> NutrientAmount? {
        guard let canonical = canonicalAmount(key: nutrient.key, amount: nutrient.amount, unit: nutrient.unit) else {
            return nil
        }
        return NutrientAmount(
            key: nutrient.key,
            displayName: nutrient.displayName.isEmpty ? nutrient.key.displayName : nutrient.displayName,
            amount: canonical.value,
            unit: canonical.unit,
            form: nutrient.form
        )
    }

    public static func format(_ value: Double, unit: NutrientUnit) -> String {
        let rounded: String
        if abs(value - value.rounded()) < 0.05 {
            rounded = String(Int(value.rounded()))
        } else if value >= 10 {
            rounded = String(format: "%.0f", value)
        } else {
            rounded = String(format: "%.1f", value)
        }
        let symbol = unit.symbol
        return symbol.isEmpty ? rounded : "\(rounded) \(symbol)"
    }

    private static func containsWord(_ haystack: String, _ word: String) -> Bool {
        haystack.split(separator: " ").contains { $0 == word }
    }

    public static func normalizeToken(_ raw: String) -> String {
        raw
            .lowercased()
            .replacingOccurrences(of: "µ", with: "u")
            .replacingOccurrences(of: "[^a-z0-9]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
