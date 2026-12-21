import Foundation

public enum SeedCatalog {
    public static let romanDemoID = 303543

    public static func startingStack() -> [AuditProduct] {
        [
            AuditProduct(
                id: "seed-probiotic",
                brand: "Seed",
                name: "Probiotic",
                schedule: .morning,
                doseLabel: "DS-01 Daily Synbiotic · 2 caps",
                servingsPerContainer: 30,
                servingsRemaining: 24,
                source: .seed,
                nutrients: [
                    NutrientAmount(key: .probiotic, displayName: "Daily Synbiotic", amount: 1, unit: .unknown)
                ],
                netContentsLabel: "60 capsules"
            ),
            AuditProduct(
                id: "seed-multi",
                brand: "Seed",
                name: "Multivitamin",
                schedule: .morning,
                doseLabel: "DM-02 · 2 caps",
                servingsPerContainer: 30,
                servingsRemaining: 24,
                source: .seed,
                nutrients: [
                    NutrientAmount(key: .vitaminD, displayName: "Vitamin D3", amount: 25, unit: .mcg),
                    NutrientAmount(key: .zinc, displayName: "Zinc", amount: 11, unit: .mg),
                    NutrientAmount(key: .magnesium, displayName: "Magnesium", amount: 50, unit: .mg),
                    NutrientAmount(key: .vitaminA, displayName: "Vitamin A", amount: 900, unit: .mcg),
                    NutrientAmount(key: .vitaminC, displayName: "Vitamin C", amount: 90, unit: .mg),
                    NutrientAmount(key: .vitaminE, displayName: "Vitamin E", amount: 15, unit: .mg),
                    NutrientAmount(key: .vitaminB6, displayName: "Vitamin B6", amount: 2, unit: .mg),
                    NutrientAmount(key: .selenium, displayName: "Selenium", amount: 55, unit: .mcg)
                ],
                netContentsLabel: "60 capsules"
            ),
            AuditProduct(
                id: "seed-d3k2",
                brand: "Sports Nutrition",
                name: "Vitamin D3+K2",
                schedule: .morning,
                doseLabel: "1 softgel",
                servingsPerContainer: 60,
                servingsRemaining: 42,
                source: .seed,
                nutrients: [
                    NutrientAmount(key: .vitaminD, displayName: "Vitamin D3", amount: 50, unit: .mcg, form: "2000 IU"),
                    NutrientAmount(key: .vitaminK2, displayName: "Vitamin K2", amount: 100, unit: .mcg)
                ],
                netContentsLabel: "60 softgels"
            ),
            AuditProduct(
                id: "seed-fish-oil",
                brand: "",
                name: "Fish Oil",
                schedule: .morning,
                doseLabel: "1,000 mg",
                servingsPerContainer: 60,
                servingsRemaining: 6,
                source: .seed,
                nutrients: [
                    NutrientAmount(key: .omega3, displayName: "Fish Oil", amount: 1_000, unit: .mg)
                ],
                netContentsLabel: "60 softgels"
            ),
            AuditProduct(
                id: "seed-nac",
                brand: "",
                name: "NAC",
                schedule: .evening,
                doseLabel: "600 mg",
                servingsPerContainer: 60,
                servingsRemaining: 48,
                source: .seed,
                nutrients: [
                    NutrientAmount(key: .nac, displayName: "NAC", amount: 600, unit: .mg)
                ],
                netContentsLabel: "60 capsules"
            )
        ]
    }

    /// Roman Testosterone Support, DSLD label 303543. No UPC on the NIH record.
    public static func romanTestosteroneSupport() -> AuditProduct {
        AuditProduct(
            id: "demo-roman-303543",
            brand: "Roman",
            name: "Testosterone Support",
            schedule: .morning,
            doseLabel: "4 tablets",
            servingsPerDay: 1,
            servingsPerContainer: 30,
            servingsRemaining: 30,
            dsldID: romanDemoID,
            source: .dsld,
            nutrients: [
                NutrientAmount(key: .vitaminD, displayName: "Vitamin D", amount: 20, unit: .mcg, form: "Cholecalciferol"),
                NutrientAmount(key: .calcium, displayName: "Calcium", amount: 70, unit: .mg),
                NutrientAmount(key: .magnesium, displayName: "Magnesium", amount: 350, unit: .mg),
                NutrientAmount(key: .zinc, displayName: "Zinc", amount: 30, unit: .mg),
                NutrientAmount(key: .copper, displayName: "Copper", amount: 2, unit: .mg),
                NutrientAmount(key: .maca, displayName: "Maca", amount: 3_000, unit: .mg),
                NutrientAmount(key: .ashwagandha, displayName: "Ashwagandha", amount: 600, unit: .mg)
            ],
            netContentsLabel: "120 tablets"
        )
    }

    public static func offlineCleanerFits(for verdict: AuditVerdict) -> [CleanerFit] {
        var fits: [CleanerFit] = []
        let netKeys = Set(verdict.netNew.map(\.key))

        if netKeys.contains(.magnesium) || verdict.meters.contains(where: { $0.key == .magnesium }) {
            fits.append(
                CleanerFit(
                    id: "fallback-mag-glycinate",
                    brand: "Pure Encapsulations",
                    name: "Magnesium Glycinate",
                    reason: "Standalone magnesium, without the zinc or D3 already in your stack.",
                    isOfflineFallback: true,
                    product: AuditProduct(
                        id: "fallback-mag-glycinate",
                        brand: "Pure Encapsulations",
                        name: "Magnesium Glycinate",
                        schedule: .evening,
                        doseLabel: "1 capsule",
                        servingsPerContainer: 90,
                        servingsRemaining: 90,
                        source: .manual,
                        nutrients: [
                            NutrientAmount(key: .magnesium, displayName: "Magnesium", amount: 120, unit: .mg, form: "Glycinate")
                        ]
                    )
                )
            )
        }

        if verdict.overlappingBottles.contains(where: { $0.name.localizedCaseInsensitiveContains("D3") })
            || verdict.meters.contains(where: { $0.key == .vitaminD }) {
            fits.append(
                CleanerFit(
                    id: "fallback-k2",
                    brand: "Thorne",
                    name: "Vitamin K2 MK-7",
                    reason: "Adds K2 without doubling the D3 you already take.",
                    isOfflineFallback: true,
                    product: AuditProduct(
                        id: "fallback-k2",
                        brand: "Thorne",
                        name: "Vitamin K2",
                        schedule: .morning,
                        doseLabel: "1 capsule",
                        servingsPerContainer: 60,
                        servingsRemaining: 60,
                        source: .manual,
                        nutrients: [
                            NutrientAmount(key: .vitaminK2, displayName: "Vitamin K2", amount: 100, unit: .mcg, form: "MK-7")
                        ]
                    )
                )
            )
        }

        if netKeys.contains(.ashwagandha) {
            fits.append(
                CleanerFit(
                    id: "fallback-ashwagandha",
                    brand: "Gaia Herbs",
                    name: "Ashwagandha Root",
                    reason: "Standalone ashwagandha, without repeating zinc or vitamin D.",
                    isOfflineFallback: true,
                    product: AuditProduct(
                        id: "fallback-ashwagandha",
                        brand: "Gaia Herbs",
                        name: "Ashwagandha Root",
                        schedule: .evening,
                        doseLabel: "1 capsule",
                        servingsPerContainer: 60,
                        servingsRemaining: 60,
                        source: .manual,
                        nutrients: [
                            NutrientAmount(key: .ashwagandha, displayName: "Ashwagandha", amount: 600, unit: .mg)
                        ]
                    )
                )
            )
        }

        if netKeys.contains(.maca) {
            fits.append(
                CleanerFit(
                    id: "fallback-maca",
                    brand: "Gaia Herbs",
                    name: "Maca Root",
                    reason: "Standalone maca, without repeating zinc, magnesium, or vitamin D.",
                    isOfflineFallback: true,
                    product: AuditProduct(
                        id: "fallback-maca",
                        brand: "Gaia Herbs",
                        name: "Maca Root",
                        schedule: .morning,
                        doseLabel: "1 capsule",
                        servingsPerContainer: 60,
                        servingsRemaining: 60,
                        source: .manual,
                        nutrients: [
                            NutrientAmount(key: .maca, displayName: "Maca", amount: 500, unit: .mg)
                        ]
                    )
                )
            )
        }

        if fits.isEmpty {
            fits.append(
                CleanerFit(
                    id: "fallback-k2-default",
                    brand: "Thorne",
                    name: "Vitamin K2",
                    reason: "A single-nutrient bottle to fill a gap without stacking overlaps.",
                    isOfflineFallback: true,
                    product: AuditProduct(
                        id: "fallback-k2-default",
                        brand: "Thorne",
                        name: "Vitamin K2",
                        schedule: .morning,
                        doseLabel: "1 capsule",
                        servingsPerContainer: 60,
                        servingsRemaining: 60,
                        source: .manual,
                        nutrients: [
                            NutrientAmount(key: .vitaminK2, displayName: "Vitamin K2", amount: 100, unit: .mcg, form: "MK-7")
                        ]
                    )
                )
            )
        }

        let priority: [String] = ["fallback-ashwagandha", "fallback-maca", "fallback-k2", "fallback-mag-glycinate", "fallback-k2-default"]
        fits.sort { lhs, rhs in
            (priority.firstIndex(of: lhs.id) ?? 99) < (priority.firstIndex(of: rhs.id) ?? 99)
        }
        return Array(fits.prefix(3))
    }
}
