import SwiftUI
import SwiftData
import RegimenCore

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(StackController.self) private var stack
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(filter: #Predicate<SupplementBottle> { $0.isActive }, sort: \SupplementBottle.createdAt)
    private var bottles: [SupplementBottle]

    @State private var showScanner = false
    @State private var detailBottleID: String?

    private var todayKey: String { DayKey.today() }

    private var allLogged: Bool {
        !bottles.isEmpty && bottles.allSatisfy { $0.isTaken(on: todayKey) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RegimenSpace.sectionGap) {
                    header
                    scheduleSection(.morning)
                    scheduleSection(.evening)
                    if allLogged {
                        Text("Today is logged.")
                            .font(RegimenType.subhead)
                            .foregroundStyle(RegimenColor.secondaryInk)
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, RegimenSpace.screenInset)
                .padding(.top, 8)
                .padding(.bottom, 28)
                .animation(reduceMotion ? nil : RegimenMotion.meter, value: allLogged)
            }
            .regimenScreenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sensoryFeedback(.success, trigger: stack.checkFeedback)
            .fullScreenCover(isPresented: $showScanner) {
                ScannerView()
            }
            .sheet(isPresented: Binding(
                get: { detailBottleID != nil },
                set: { if !$0 { detailBottleID = nil } }
            )) {
                if let bottle = bottles.first(where: { $0.bottleID == detailBottleID }) {
                    SupplementDetailView(bottle: bottle)
                        .presentationDragIndicator(.visible)
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Today")
                    .font(RegimenType.largeTitle)
                    .foregroundStyle(RegimenColor.ink)
                Text(Date.now.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                    .font(RegimenType.subhead)
                    .foregroundStyle(RegimenColor.secondaryInk)
            }
            Spacer()
            ScanCapsuleButton { showScanner = true }
                .padding(.top, 8)
        }
    }

    @ViewBuilder
    private func scheduleSection(_ slot: ScheduleSlot) -> some View {
        let items = bottles.filter { $0.schedule == slot }
        let taken = items.filter { $0.isTaken(on: todayKey) }.count

        VStack(alignment: .leading, spacing: RegimenSpace.tileGap) {
            HStack {
                SectionCaption(text: "\(slot.title)  \(taken)/\(items.count)")
                Spacer()
                if !items.isEmpty {
                    Button("Log all") {
                        withAnimation(reduceMotion ? nil : RegimenMotion.state) {
                            stack.logAll(items, context: context)
                        }
                    }
                    .font(RegimenType.footnote.weight(.semibold))
                    .foregroundStyle(RegimenColor.secondaryInk)
                    .buttonStyle(RegimenPressStyle())
                }
            }
            .padding(.horizontal, 4)

            if items.isEmpty {
                EmptyStackNote(
                    title: "Nothing scheduled",
                    detail: "Add a bottle from Stack, or scan one to audit it first."
                )
            } else {
                ForEach(items, id: \.bottleID) { bottle in
                    TodayBottleTile(
                        bottle: bottle,
                        taken: bottle.isTaken(on: todayKey),
                        onToggle: {
                            withAnimation(reduceMotion ? nil : RegimenMotion.state) {
                                stack.toggleTaken(bottle, context: context)
                            }
                        },
                        onOpenSupply: { detailBottleID = bottle.bottleID }
                    )
                }
            }
        }
    }
}

private struct TodayBottleTile: View {
    let bottle: SupplementBottle
    let taken: Bool
    let onToggle: () -> Void
    let onOpenSupply: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            CheckOffButton(taken: taken, action: onToggle)

            Button(action: onToggle) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(bottle.name)
                        .font(RegimenType.headline)
                        .foregroundStyle(taken ? RegimenColor.secondaryInk : RegimenColor.ink)
                    Text(taken ? "\(bottle.doseLabel) · Taken" : bottle.doseLabel)
                        .font(RegimenType.footnote)
                        .foregroundStyle(RegimenColor.secondaryInk)
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(RegimenPressStyle())

            if bottle.isLowSupply {
                Button(action: onOpenSupply) {
                    Text("\(bottle.daysRemaining) days left · Reorder")
                        .font(RegimenType.footnote.weight(.semibold))
                        .foregroundStyle(RegimenColor.ochre)
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                }
                .buttonStyle(RegimenPressStyle())
            }
        }
        .regimenTile()
    }
}
