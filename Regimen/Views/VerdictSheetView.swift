import SwiftUI
import SwiftData
import RegimenCore

struct VerdictSheetView: View {
    let route: VerdictRoute

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(StackController.self) private var stack

    @State private var showCleanerFits = false
    @State private var confirmSwitch = false

    private var product: AuditProduct { route.product }
    private var verdict: AuditVerdict { route.verdict }
    private var overlapMeters: [DosageMeter] { verdict.overlapMeters }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                pinnedHeader

                ScrollView {
                    VStack(alignment: .leading, spacing: RegimenSpace.sectionGap) {
                        banner
                        if !overlapMeters.isEmpty {
                            metersSection
                        }
                        if !verdict.netNew.isEmpty {
                            netNewTile
                        }
                        if !verdict.overlappingBottles.isEmpty {
                            overlapTile
                        }
                        cleanerFitsLink
                    }
                    .padding(.horizontal, RegimenSpace.screenInset)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }

                actionBar
            }
            .regimenScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showCleanerFits) {
                CleanerFitsView(candidate: product, verdict: verdict)
            }
            .confirmationDialog(
                "Switch and drop overlapping bottles?",
                isPresented: $confirmSwitch,
                titleVisibility: .visible
            ) {
                Button("Switch & Drop Overlaps") {
                    stack.switchAndDrop(candidate: product, dropIDs: verdict.droppableBottleIDs, context: context)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This adds \(product.name) and removes bottles the new product fully replaces.")
            }
        }
    }

    private var pinnedHeader: some View {
        HStack(alignment: .top, spacing: 12) {
            header
            Spacer(minLength: 8)
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(RegimenColor.ink)
                    .frame(width: 32, height: 32)
                    .background(RegimenColor.well, in: Circle())
            }
            .buttonStyle(RegimenPressStyle())
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, RegimenSpace.screenInset)
        .padding(.top, 18)
        .padding(.bottom, 8)
        .background(RegimenColor.canvas)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if !product.brand.isEmpty {
                    Text(shortBrand(product.brand))
                        .font(RegimenType.title2)
                        .foregroundStyle(RegimenColor.secondaryInk)
                    Text("·")
                        .font(RegimenType.title2)
                        .foregroundStyle(RegimenColor.muted)
                }
                Text(product.name)
                    .font(RegimenType.title2)
                    .foregroundStyle(RegimenColor.ink)
            }
            Text(subtitle)
                .font(RegimenType.footnote)
                .foregroundStyle(RegimenColor.secondaryInk)
                .monospacedDigit()
        }
    }

    private var subtitle: String {
        let contents = product.netContentsLabel ?? "\(product.servingsPerContainer) servings"
        return "\(contents) · \(product.servingsPerContainer) servings · \(route.sourceNote)"
    }

    private var banner: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(verdict.kind.title)
                .font(RegimenType.footnote.weight(.semibold))
                .foregroundStyle(RegimenColor.canvas)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(bannerAccent, in: Capsule())
            VStack(alignment: .leading, spacing: 2) {
                Text(verdict.headline)
                    .font(RegimenType.headline)
                    .foregroundStyle(RegimenColor.ink)
                Text(verdict.detail)
                    .font(RegimenType.footnote)
                    .foregroundStyle(RegimenColor.secondaryInk)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(bannerTint, in: RoundedRectangle(cornerRadius: RegimenSpace.tileRadius, style: .continuous))
    }

    private var metersSection: some View {
        VStack(alignment: .leading, spacing: RegimenSpace.tileGap) {
            HStack {
                SectionCaption(text: "Daily totals if combined")
                Spacer()
                SectionCaption(text: "vs. upper limit")
            }
            .padding(.horizontal, 4)

            ForEach(overlapMeters) { meter in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(meter.name)
                            .font(RegimenType.headline)
                            .foregroundStyle(RegimenColor.ink)
                        Spacer()
                        Text(totalLine(meter))
                            .font(RegimenType.footnote.weight(.semibold))
                            .foregroundStyle(meter.status == .overLimit ? RegimenColor.terracotta : RegimenColor.secondaryInk)
                            .monospacedDigit()
                    }
                    if let limit = meter.upperLimit {
                        Text("\(NutrientNormalizer.format(limit, unit: meter.unit)) limit")
                            .font(RegimenType.caption)
                            .foregroundStyle(RegimenColor.muted)
                            .monospacedDigit()
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    DosageMeterBar(meter: meter)
                    HStack {
                        legendDot(RegimenColor.ink, "\(NutrientNormalizer.format(meter.current, unit: meter.unit)) current")
                        legendDot(
                            meter.status == .overLimit ? RegimenColor.terracotta : RegimenColor.ochre,
                            "\(NutrientNormalizer.format(meter.added, unit: meter.unit)) from \(shortBrand(product.brand.isEmpty ? product.name : product.brand))"
                        )
                        Spacer()
                        Text(meter.statusLabel)
                            .font(RegimenType.footnote.weight(.semibold))
                            .foregroundStyle(meter.status == .overLimit ? RegimenColor.terracotta : RegimenColor.ochre)
                            .monospacedDigit()
                    }
                }
                .regimenTile()
            }
        }
    }

    private var netNewTile: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionCaption(text: "What's net new from \(shortBrand(product.brand.isEmpty ? product.name : product.brand))")
                Spacer()
                Text("Not in your stack")
                    .font(RegimenType.caption)
                    .foregroundStyle(RegimenColor.muted)
            }
            FlowTags(tags: verdict.netNew.map(\.label))
        }
        .regimenTile()
    }

    private var overlapTile: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionCaption(text: "Overlapping bottles")
            ForEach(verdict.overlappingBottles) { bottle in
                Text("\(bottle.name) · \(bottle.sharedNutrients.joined(separator: ", "))")
                    .font(RegimenType.subhead)
                    .foregroundStyle(RegimenColor.ink)
            }
            if verdict.droppableBottleIDs.isEmpty {
                Text("Those bottles still contribute nutrients this product does not replace, so Switch adds the new bottle and leaves them in the stack.")
                    .font(RegimenType.footnote)
                    .foregroundStyle(RegimenColor.secondaryInk)
            }
        }
        .regimenTile()
    }

    private var cleanerFitsLink: some View {
        Button {
            showCleanerFits = true
        } label: {
            HStack {
                Text("See cleaner fits without overlap")
                    .font(RegimenType.headline)
                    .foregroundStyle(RegimenColor.pine)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(RegimenColor.pine)
            }
            .regimenTile()
        }
        .buttonStyle(RegimenPressStyle())
    }

    private var actionBar: some View {
        VStack(spacing: 4) {
            PrimaryCTA(title: primaryTitle) {
                applyPrimary()
            }
            if showsAddAnyway {
                Button("Add Anyway") {
                    stack.add(product, context: context)
                    dismiss()
                }
                .font(RegimenType.subhead)
                .foregroundStyle(RegimenColor.secondaryInk)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .buttonStyle(RegimenPressStyle())
            }
        }
        .padding(.horizontal, RegimenSpace.screenInset)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(RegimenColor.canvas)
    }

    private var primaryTitle: String {
        switch verdict.kind {
        case .keep: return "Add to Stack"
        case .transition: return "Switch & Drop Overlaps"
        case .skip: return "Keep Current Stack"
        }
    }

    private var showsAddAnyway: Bool {
        verdict.kind == .transition || verdict.kind == .skip
    }

    private func applyPrimary() {
        switch verdict.kind {
        case .skip:
            dismiss()
        case .keep:
            stack.add(product, context: context)
            dismiss()
        case .transition:
            confirmSwitch = true
        }
    }

    private var bannerAccent: Color {
        switch verdict.kind {
        case .keep: return RegimenColor.pine
        case .transition: return RegimenColor.ochre
        case .skip: return RegimenColor.terracotta
        }
    }

    private var bannerTint: Color {
        switch verdict.kind {
        case .keep: return RegimenColor.pineTint
        case .transition: return RegimenColor.ochreTint
        case .skip: return RegimenColor.terracottaTint
        }
    }

    private func totalLine(_ meter: DosageMeter) -> String {
        let total = NutrientNormalizer.format(meter.total, unit: meter.unit)
        if let limit = meter.upperLimit {
            return "\(total) total · limit \(NutrientNormalizer.format(limit, unit: meter.unit))"
        }
        return "\(total) total"
    }

    private func legendDot(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text)
                .font(RegimenType.caption)
                .foregroundStyle(RegimenColor.secondaryInk)
                .monospacedDigit()
        }
    }

    private func shortBrand(_ brand: String) -> String {
        if brand.localizedCaseInsensitiveContains("roman") { return "Ro" }
        return brand
    }
}

private struct FlowTags: View {
    let tags: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(row, id: \.self) { tag in
                        PineTag(text: "+ \(tag)")
                    }
                }
            }
        }
    }

    private var rows: [[String]] {
        var result: [[String]] = []
        var current: [String] = []
        for tag in tags {
            current.append(tag)
            if current.count == 2 {
                result.append(current)
                current = []
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }
}
