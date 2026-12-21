import SwiftUI
import SwiftData
import RegimenCore

struct SupplementDetailView: View {
    @Bindable var bottle: SupplementBottle
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(StackController.self) private var stack
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var confirmRemove = false
    @State private var refillTick = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RegimenSpace.sectionGap) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(bottle.brand.isEmpty ? bottle.name : "\(bottle.brand) · \(bottle.name)")
                            .font(RegimenType.title2)
                            .foregroundStyle(RegimenColor.ink)
                        Text(supplyLine)
                            .font(RegimenType.subhead)
                            .foregroundStyle(bottle.isLowSupply ? RegimenColor.ochre : RegimenColor.secondaryInk)
                            .monospacedDigit()
                    }

                    supplyTile
                    scheduleTile
                    ingredientTile

                    SecondaryCTA(title: "Remove from stack") {
                        confirmRemove = true
                    }
                }
                .padding(.horizontal, RegimenSpace.screenInset)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .regimenScreenBackground()
            .sensoryFeedback(.success, trigger: refillTick)
            .confirmationDialog(
                "Remove this bottle from your stack?",
                isPresented: $confirmRemove,
                titleVisibility: .visible
            ) {
                Button("Remove from stack", role: .destructive) {
                    stack.remove(bottle, context: context)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(RegimenColor.ink)
                            .frame(width: 32, height: 32)
                            .background(RegimenColor.well, in: Circle())
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
    }

    private var supplyLine: String {
        if bottle.isLowSupply {
            return "\(bottle.daysRemaining) days left · Running low"
        }
        return "\(bottle.servingsRemaining) of \(bottle.servingsPerContainer) servings left"
    }

    private var supplyTile: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionCaption(text: "Bottle supply")
            GeometryReader { proxy in
                let fraction = min(max(CGFloat(bottle.servingsRemaining) / CGFloat(max(bottle.servingsPerContainer, 1)), 0), 1)
                ZStack(alignment: .leading) {
                    Capsule().fill(RegimenColor.well)
                    Capsule()
                        .fill(bottle.isLowSupply ? RegimenColor.ochre : RegimenColor.pine)
                        .frame(width: proxy.size.width)
                        .scaleEffect(x: max(fraction, 0.02), y: 1, anchor: .leading)
                }
                .clipShape(Capsule())
            }
            .frame(height: 8)
            .animation(reduceMotion ? nil : RegimenMotion.meter, value: bottle.servingsRemaining)

            HStack(spacing: 8) {
                PrimaryCTA(title: "Reorder") {
                    openReorder()
                }
                SecondaryCTA(title: "Refill Bottle (+\(bottle.servingsPerContainer))") {
                    stack.refill(bottle, context: context)
                    refillTick += 1
                }
            }
        }
        .regimenTile()
    }

    private var scheduleTile: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionCaption(text: "Schedule")
            HStack(spacing: 8) {
                scheduleChip(.morning)
                scheduleChip(.evening)
            }
        }
        .regimenTile()
    }

    private var ingredientTile: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionCaption(text: "Ingredients")
            if bottle.nutrients.isEmpty {
                Text("No ingredient amounts saved for this bottle.")
                    .font(RegimenType.subhead)
                    .foregroundStyle(RegimenColor.secondaryInk)
            } else {
                ForEach(bottle.nutrients) { nutrient in
                    HStack {
                        Text(nutrient.displayName)
                            .font(RegimenType.body)
                            .foregroundStyle(RegimenColor.ink)
                        Spacer()
                        Text(amountText(nutrient))
                            .font(RegimenType.body)
                            .foregroundStyle(RegimenColor.secondaryInk)
                            .monospacedDigit()
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .regimenTile()
    }

    private func scheduleChip(_ slot: ScheduleSlot) -> some View {
        let selected = bottle.schedule == slot
        return Button {
            stack.updateSchedule(bottle, schedule: slot, context: context)
        } label: {
            Text(slot.title)
                .font(RegimenType.subhead.weight(.semibold))
                .foregroundStyle(selected ? RegimenColor.canvas : RegimenColor.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(selected ? RegimenColor.ink : RegimenColor.well, in: Capsule())
        }
        .buttonStyle(RegimenPressStyle())
    }

    private func amountText(_ nutrient: NutrientAmount) -> String {
        if nutrient.amount == 0 { return "—" }
        return NutrientNormalizer.format(nutrient.amount, unit: nutrient.unit)
    }

    private func openReorder() {
        let query = [bottle.brand, bottle.name, "supplement"]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        var components = URLComponents(string: "https://www.google.com/search")
        components?.queryItems = [URLQueryItem(name: "q", value: query)]
        if let url = components?.url {
            openURL(url)
        }
    }
}
