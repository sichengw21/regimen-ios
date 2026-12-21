import SwiftUI
import SwiftData
import RegimenCore

struct CleanerFitsView: View {
    let candidate: AuditProduct
    let verdict: AuditVerdict

    @Environment(\.modelContext) private var context
    @Environment(StackController.self) private var stack
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fits: [CleanerFit] = []
    @State private var isLoading = true
    @State private var route: VerdictRoute?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RegimenSpace.sectionGap) {
                Text("Cleaner Fits")
                    .font(RegimenType.largeTitle)
                    .foregroundStyle(RegimenColor.ink)
                Text("Matched from NIH DSLD for what \(candidate.name) adds without doubling what you already take.")
                    .font(RegimenType.subhead)
                    .foregroundStyle(RegimenColor.secondaryInk)

                ZStack(alignment: .topLeading) {
                    if isLoading {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Looking up on-market labels…")
                                .font(RegimenType.subhead)
                                .foregroundStyle(RegimenColor.secondaryInk)
                        }
                        .regimenTile()
                        .transition(.opacity)
                    } else if fits.isEmpty {
                        EmptyStackNote(
                            title: "No cleaner fits yet",
                            detail: "No on-market labels filled the gap without repeating your current stack."
                        )
                        .transition(.opacity)
                    } else {
                        VStack(alignment: .leading, spacing: RegimenSpace.tileGap) {
                            ForEach(fits) { fit in
                                Button {
                                    open(fit)
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text(fit.brand.isEmpty ? fit.name : "\(fit.brand) \(fit.name)")
                                                .font(RegimenType.headline)
                                                .foregroundStyle(RegimenColor.ink)
                                            Spacer()
                                            if fit.isOfflineFallback {
                                                Text("Offline")
                                                    .font(RegimenType.caption)
                                                    .foregroundStyle(RegimenColor.ochre)
                                            }
                                        }
                                        Text(fit.reason)
                                            .font(RegimenType.footnote)
                                            .foregroundStyle(RegimenColor.secondaryInk)
                                            .multilineTextAlignment(.leading)
                                    }
                                    .regimenTile()
                                }
                                .buttonStyle(RegimenPressStyle())
                            }
                        }
                        .transition(.opacity)
                    }
                }
                .animation(reduceMotion ? nil : RegimenMotion.crossfade, value: isLoading)
            }
            .padding(.horizontal, RegimenSpace.screenInset)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .regimenScreenBackground()
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            fits = await CleanerFitsService().fits(
                for: candidate,
                verdict: verdict,
                stack: stack.auditProducts(in: context)
            )
            isLoading = false
        }
        .sheet(item: $route) { route in
            VerdictSheetView(route: route)
                .presentationDragIndicator(.visible)
        }
    }

    private func open(_ fit: CleanerFit) {
        let product = fit.product ?? fallbackProduct(for: fit)
        let next = StackAuditEngine.audit(candidate: product, stack: stack.auditProducts(in: context))
        let note = fit.isOfflineFallback ? "Offline suggestion" : "NIH DSLD Verified"
        route = VerdictRoute(product: product, verdict: next, sourceNote: note)
    }

    private func fallbackProduct(for fit: CleanerFit) -> AuditProduct {
        AuditProduct(
            id: fit.id,
            brand: fit.brand,
            name: fit.name,
            schedule: .morning,
            doseLabel: "1 serving",
            servingsPerContainer: 60,
            servingsRemaining: 60,
            dsldID: fit.dsldID,
            source: fit.isOfflineFallback ? .manual : .dsld,
            nutrients: []
        )
    }
}
