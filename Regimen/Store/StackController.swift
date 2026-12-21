import Foundation
import SwiftData
import RegimenCore

@MainActor
@Observable
final class StackController {
    var checkFeedback = 0
    var lastError: String?

    private let defaultsKey = "regimen.didSeedSampleStack"

    func bootstrap(context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<SupplementBottle>())) ?? []
        let didSeed = UserDefaults.standard.bool(forKey: defaultsKey)
        if existing.isEmpty && !didSeed {
            seedSampleStack(context: context)
        }
    }

    func seedSampleStack(context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<SupplementBottle>())) ?? []
        for bottle in existing {
            context.delete(bottle)
        }
        for product in SeedCatalog.startingStack() {
            context.insert(SupplementBottle(product: product))
        }
        UserDefaults.standard.set(true, forKey: defaultsKey)
        save(context)
    }

    func activeBottles(in context: ModelContext) -> [SupplementBottle] {
        let descriptor = FetchDescriptor<SupplementBottle>(
            predicate: #Predicate { $0.isActive },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    func toggleTaken(_ bottle: SupplementBottle, context: ModelContext) {
        let today = DayKey.today()
        if bottle.isTaken(on: today) {
            bottle.takenDayKey = nil
            bottle.servingsRemaining += bottle.servingsPerDay
        } else {
            bottle.takenDayKey = today
            bottle.servingsRemaining = max(0, bottle.servingsRemaining - bottle.servingsPerDay)
            checkFeedback += 1
        }
        save(context)
    }

    func logAll(_ bottles: [SupplementBottle], context: ModelContext) {
        let today = DayKey.today()
        var loggedAny = false
        for bottle in bottles where !bottle.isTaken(on: today) {
            bottle.takenDayKey = today
            bottle.servingsRemaining = max(0, bottle.servingsRemaining - bottle.servingsPerDay)
            loggedAny = true
        }
        if loggedAny {
            checkFeedback += 1
            save(context)
        }
    }

    func refill(_ bottle: SupplementBottle, context: ModelContext) {
        bottle.servingsRemaining = bottle.servingsPerContainer
        save(context)
    }

    func updateSchedule(_ bottle: SupplementBottle, schedule: ScheduleSlot, context: ModelContext) {
        bottle.schedule = schedule
        save(context)
    }

    func remove(_ bottle: SupplementBottle, context: ModelContext) {
        bottle.isActive = false
        save(context)
    }

    func add(_ product: AuditProduct, context: ModelContext) {
        var copy = product
        if copy.id.isEmpty || copy.id.hasPrefix("demo-") || copy.id.hasPrefix("dsld-") || copy.id.hasPrefix("off-") || copy.id.hasPrefix("fallback-") {
            copy.id = UUID().uuidString
        }
        let existing = activeBottles(in: context)
        if existing.contains(where: { $0.bottleID == copy.id }) {
            copy.id = UUID().uuidString
        }
        context.insert(SupplementBottle(product: copy))
        save(context)
    }

    func switchAndDrop(candidate: AuditProduct, dropIDs: [String], context: ModelContext) {
        let bottles = activeBottles(in: context)
        for bottle in bottles where dropIDs.contains(bottle.bottleID) {
            bottle.isActive = false
        }
        add(candidate, context: context)
    }

    func auditProducts(in context: ModelContext) -> [AuditProduct] {
        activeBottles(in: context).map { $0.asAuditProduct() }
    }

    private func save(_ context: ModelContext) {
        do {
            try context.save()
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }
}
