import SwiftUI
import SwiftData
import RegimenCore

struct StackView: View {
    @Environment(\.modelContext) private var context
    @Environment(StackController.self) private var stack
    @Query(filter: #Predicate<SupplementBottle> { $0.isActive }, sort: \SupplementBottle.createdAt)
    private var bottles: [SupplementBottle]

    @State private var showSettings = false
    @State private var showManual = false
    @State private var selectedID: String?
    @State private var verdictRoute: VerdictRoute?
    @State private var pendingAudit: AuditProduct?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RegimenSpace.sectionGap) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Stack")
                            .font(RegimenType.largeTitle)
                            .foregroundStyle(RegimenColor.ink)
                        Spacer()
                        Button("Add") { showManual = true }
                            .font(RegimenType.footnote.weight(.semibold))
                            .foregroundStyle(RegimenColor.secondaryInk)
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(RegimenColor.secondaryInk)
                                .frame(width: 36, height: 36)
                                .background(RegimenColor.well, in: Circle())
                        }
                        .buttonStyle(RegimenPressStyle())
                        .accessibilityLabel("Settings")
                    }

                    if bottles.isEmpty {
                        EmptyStackNote(
                            title: "No bottles yet",
                            detail: "Restore the sample stack from settings, or add a bottle manually."
                        )
                    } else {
                        bottleGroup("Morning", bottles.filter { $0.schedule == .morning })
                        bottleGroup("Evening", bottles.filter { $0.schedule == .evening })
                    }
                }
                .padding(.horizontal, RegimenSpace.screenInset)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .regimenScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: Binding(
                get: { selectedID != nil },
                set: { if !$0 { selectedID = nil } }
            )) {
                if let bottle = bottles.first(where: { $0.bottleID == selectedID }) {
                    SupplementDetailView(bottle: bottle)
                        .presentationDragIndicator(.visible)
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showManual, onDismiss: {
                guard let product = pendingAudit else { return }
                pendingAudit = nil
                let verdict = StackAuditEngine.audit(candidate: product, stack: stack.auditProducts(in: context))
                verdictRoute = VerdictRoute(product: product, verdict: verdict, sourceNote: "Manual entry")
            }) {
                ManualAddView(startsInAudit: false) { product in
                    pendingAudit = product
                }
                .presentationDragIndicator(.visible)
            }
            .sheet(item: $verdictRoute) { route in
                VerdictSheetView(route: route)
                    .presentationDragIndicator(.visible)
            }
        }
    }

    @ViewBuilder
    private func bottleGroup(_ title: String, _ items: [SupplementBottle]) -> some View {
        VStack(alignment: .leading, spacing: RegimenSpace.tileGap) {
            SectionCaption(text: title)
                .padding(.horizontal, 4)
            ForEach(items, id: \.bottleID) { bottle in
                Button {
                    selectedID = bottle.bottleID
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(bottle.name)
                                .font(RegimenType.headline)
                                .foregroundStyle(RegimenColor.ink)
                            Text(bottle.brand.isEmpty ? bottle.doseLabel : "\(bottle.brand) · \(bottle.doseLabel)")
                                .font(RegimenType.footnote)
                                .foregroundStyle(RegimenColor.secondaryInk)
                        }
                        Spacer()
                        Text("\(bottle.servingsRemaining)/\(bottle.servingsPerContainer)")
                            .font(RegimenType.footnote)
                            .foregroundStyle(bottle.isLowSupply ? RegimenColor.ochre : RegimenColor.secondaryInk)
                            .monospacedDigit()
                    }
                    .regimenTile()
                }
                .buttonStyle(RegimenPressStyle())
            }
        }
    }
}
