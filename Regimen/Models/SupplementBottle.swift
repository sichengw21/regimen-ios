import Foundation
import SwiftData
import RegimenCore

@Model
final class SupplementBottle {
    @Attribute(.unique) var bottleID: String
    var brand: String
    var name: String
    var scheduleRaw: String
    var doseLabel: String
    var servingsPerDay: Int
    var servingsPerContainer: Int
    var servingsRemaining: Int
    var monthlyPrice: Double?
    var barcode: String?
    var dsldID: Int?
    var sourceRaw: String
    var nutrientsJSON: String
    var netContentsLabel: String?
    var takenDayKey: String?
    var isActive: Bool
    var createdAt: Date

    init(product: AuditProduct) {
        self.bottleID = product.id
        self.brand = product.brand
        self.name = product.name
        self.scheduleRaw = product.schedule.rawValue
        self.doseLabel = product.doseLabel
        self.servingsPerDay = max(product.servingsPerDay, 1)
        self.servingsPerContainer = max(product.servingsPerContainer, 1)
        self.servingsRemaining = max(product.servingsRemaining, 0)
        self.monthlyPrice = product.monthlyPrice
        self.barcode = product.barcode
        self.dsldID = product.dsldID
        self.sourceRaw = product.source.rawValue
        self.nutrientsJSON = SupplementBottle.encode(product.nutrients)
        self.netContentsLabel = product.netContentsLabel
        self.takenDayKey = nil
        self.isActive = true
        self.createdAt = Date()
    }

    var schedule: ScheduleSlot {
        get { ScheduleSlot(rawValue: scheduleRaw) ?? .morning }
        set { scheduleRaw = newValue.rawValue }
    }

    var source: ProductSource {
        ProductSource(rawValue: sourceRaw) ?? .manual
    }

    var nutrients: [NutrientAmount] {
        get { SupplementBottle.decode(nutrientsJSON) }
        set { nutrientsJSON = SupplementBottle.encode(newValue) }
    }

    var daysRemaining: Int {
        servingsRemaining / max(servingsPerDay, 1)
    }

    var isLowSupply: Bool {
        daysRemaining <= 7
    }

    func isTaken(on dayKey: String) -> Bool {
        takenDayKey == dayKey
    }

    func asAuditProduct() -> AuditProduct {
        AuditProduct(
            id: bottleID,
            brand: brand,
            name: name,
            schedule: schedule,
            doseLabel: doseLabel,
            servingsPerDay: servingsPerDay,
            servingsPerContainer: servingsPerContainer,
            servingsRemaining: servingsRemaining,
            monthlyPrice: monthlyPrice,
            barcode: barcode,
            dsldID: dsldID,
            source: source,
            nutrients: nutrients,
            netContentsLabel: netContentsLabel
        )
    }

    static func encode(_ nutrients: [NutrientAmount]) -> String {
        guard let data = try? JSONEncoder().encode(nutrients),
              let string = String(data: data, encoding: .utf8)
        else { return "[]" }
        return string
    }

    static func decode(_ json: String) -> [NutrientAmount] {
        guard let data = json.data(using: .utf8),
              let nutrients = try? JSONDecoder().decode([NutrientAmount].self, from: data)
        else { return [] }
        return nutrients
    }
}

enum DayKey {
    static func today(calendar: Calendar = .current, date: Date = Date()) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 0
        let month = parts.month ?? 0
        let day = parts.day ?? 0
        return String(format: "%04d-%02d-%02d", year, month, day)
    }
}
