import SwiftUI
import SwiftData

struct SettingsSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(StackController.self) private var stack
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: RegimenSpace.sectionGap) {
                Text("Settings")
                    .font(RegimenType.title2)
                    .foregroundStyle(RegimenColor.ink)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Sample stack")
                        .font(RegimenType.headline)
                        .foregroundStyle(RegimenColor.ink)
                    Text("Restore the first-launch bottles, including Fish Oil at 6 days left.")
                        .font(RegimenType.subhead)
                        .foregroundStyle(RegimenColor.secondaryInk)
                    SecondaryCTA(title: "Reset to sample stack") {
                        confirmReset = true
                    }
                }
                .regimenTile()

                Text("Regimen keeps the stack on this iPhone. NIH DSLD lookups need a network connection. Barcode scanning needs a physical camera.")
                    .font(RegimenType.footnote)
                    .foregroundStyle(RegimenColor.secondaryInk)

                Spacer()
            }
            .padding(RegimenSpace.screenInset)
            .regimenScreenBackground()
            .confirmationDialog(
                "Reset to the sample stack?",
                isPresented: $confirmReset,
                titleVisibility: .visible
            ) {
                Button("Reset to sample stack", role: .destructive) {
                    stack.seedSampleStack(context: context)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This replaces the bottles currently on this iPhone.")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(RegimenType.footnote.weight(.semibold))
                        .foregroundStyle(RegimenColor.ink)
                }
            }
        }
    }
}
