import SwiftUI
import SwiftData
import RegimenCore

struct ManualAddView: View {
    var startsInAudit: Bool
    var onAudit: ((AuditProduct) -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(StackController.self) private var stack

    @State private var brand = ""
    @State private var name = ""
    @State private var schedule: ScheduleSlot = .morning
    @State private var servings = "30"
    @State private var ingredientName = ""
    @State private var ingredientAmount = ""
    @State private var ingredientUnit = "mg"
    @State private var nutrients: [NutrientAmount] = []
    @State private var ingredientError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RegimenSpace.tileGap) {
                    field("Brand", text: $brand)
                    field("Product name", text: $name)
                    schedulePicker
                    field("Servings per container", text: $servings)
                        .keyboardType(.numberPad)

                    VStack(alignment: .leading, spacing: 8) {
                        SectionCaption(text: "Key ingredients")
                        field("Ingredient", text: $ingredientName)
                        HStack(spacing: 8) {
                            field("Amount", text: $ingredientAmount)
                                .keyboardType(.decimalPad)
                            unitPicker
                        }
                        SecondaryCTA(title: "Add ingredient") {
                            appendIngredient()
                        }
                        if let ingredientError {
                            InlineNotice(text: ingredientError)
                        }
                        ForEach(nutrients) { nutrient in
                            HStack {
                                Text(nutrient.displayName)
                                    .font(RegimenType.body)
                                    .foregroundStyle(RegimenColor.ink)
                                Spacer()
                                Text(NutrientNormalizer.format(nutrient.amount, unit: nutrient.unit))
                                    .font(RegimenType.body)
                                    .foregroundStyle(RegimenColor.secondaryInk)
                                    .monospacedDigit()
                            }
                        }
                    }
                    .regimenTile()

                    PrimaryCTA(title: startsInAudit ? "Audit" : "Add Directly") {
                        submit(audit: startsInAudit)
                    }
                    if startsInAudit {
                        SecondaryCTA(title: "Add Directly") {
                            submit(audit: false)
                        }
                    } else {
                        SecondaryCTA(title: "Audit first") {
                            submit(audit: true)
                        }
                    }
                }
                .padding(RegimenSpace.screenInset)
            }
            .regimenScreenBackground()
            .navigationTitle("Add Manually")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(RegimenColor.ink)
                }
            }
        }
    }

    private var schedulePicker: some View {
        HStack(spacing: 8) {
            ForEach(ScheduleSlot.allCases, id: \.self) { slot in
                Button {
                    schedule = slot
                } label: {
                    Text(slot.title)
                        .font(RegimenType.subhead.weight(.semibold))
                        .foregroundStyle(schedule == slot ? RegimenColor.canvas : RegimenColor.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(schedule == slot ? RegimenColor.ink : RegimenColor.well, in: Capsule())
                }
                .buttonStyle(RegimenPressStyle())
            }
        }
        .regimenTile()
    }

    private var unitPicker: some View {
        Menu {
            Button("mg") { ingredientUnit = "mg" }
            Button("mcg") { ingredientUnit = "mcg" }
            Button("IU") { ingredientUnit = "IU" }
            Button("g") { ingredientUnit = "g" }
        } label: {
            Text(ingredientUnit)
                .font(RegimenType.body)
                .foregroundStyle(RegimenColor.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(RegimenColor.well, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text)
            .font(RegimenType.body)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(RegimenColor.tile, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func appendIngredient() {
        let trimmed = ingredientName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            ingredientError = "Enter an ingredient name before adding it."
            return
        }
        guard let amount = Double(ingredientAmount), amount > 0 else {
            ingredientError = "Enter an amount greater than 0."
            return
        }
        ingredientError = nil
        let unit = NutrientNormalizer.unit(from: ingredientUnit)
        nutrients.append(
            NutrientAmount(
                key: NutrientNormalizer.key(for: trimmed),
                displayName: trimmed,
                amount: amount,
                unit: unit
            )
        )
        ingredientName = ""
        ingredientAmount = ""
    }

    private func submit(audit: Bool) {
        let count = Int(servings) ?? 30
        let product = AuditProduct(
            brand: brand.trimmingCharacters(in: .whitespacesAndNewlines),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Untitled bottle" : name,
            schedule: schedule,
            doseLabel: "1 serving",
            servingsPerContainer: max(count, 1),
            servingsRemaining: max(count, 1),
            source: .manual,
            nutrients: nutrients
        )
        if audit {
            if let onAudit {
                onAudit(product)
                dismiss()
            } else {
                stack.add(product, context: context)
                dismiss()
            }
        } else {
            stack.add(product, context: context)
            dismiss()
        }
    }
}
