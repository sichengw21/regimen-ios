import SwiftUI
import RegimenCore

struct RegimenPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect((!reduceMotion && configuration.isPressed) ? 0.97 : 1)
            .opacity((reduceMotion && configuration.isPressed) ? 0.72 : 1)
            .animation(RegimenMotion.press, value: configuration.isPressed)
    }
}

struct SectionCaption: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(RegimenType.caption)
            .tracking(0.7)
            .foregroundStyle(RegimenColor.secondaryInk)
    }
}

struct CheckOffButton: View {
    let taken: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .strokeBorder(taken ? RegimenColor.pine : RegimenColor.well, lineWidth: 1.5)
                    .background(Circle().fill(taken ? RegimenColor.pine : Color.clear))
                    .frame(width: 26, height: 26)
                if taken {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(RegimenColor.onPine)
                        .transition(.opacity)
                }
            }
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(RegimenPressStyle())
        .accessibilityLabel(taken ? "Taken" : "Mark taken")
    }
}

struct PrimaryCTA: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(RegimenType.headline)
                .foregroundStyle(RegimenColor.canvas)
                .frame(maxWidth: .infinity)
                .frame(height: RegimenSpace.ctaHeight)
                .background(RegimenColor.ink, in: RoundedRectangle(cornerRadius: RegimenSpace.controlRadius, style: .continuous))
        }
        .buttonStyle(RegimenPressStyle())
    }
}

struct SecondaryCTA: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(RegimenType.headline)
                .foregroundStyle(RegimenColor.ink)
                .frame(maxWidth: .infinity)
                .frame(height: RegimenSpace.ctaHeight)
                .background(RegimenColor.well, in: RoundedRectangle(cornerRadius: RegimenSpace.controlRadius, style: .continuous))
        }
        .buttonStyle(RegimenPressStyle())
    }
}

struct ScanCapsuleButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "barcode.viewfinder")
                    .font(.system(size: 13, weight: .semibold))
                Text("Scan")
                    .font(RegimenType.footnote.weight(.semibold))
            }
            .foregroundStyle(RegimenColor.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(RegimenColor.well, in: Capsule())
        }
        .buttonStyle(RegimenPressStyle())
        .accessibilityLabel("Scan to audit")
    }
}

struct DosageMeterBar: View {
    let meter: DosageMeter

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var addedRevealed = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let scale = max(meter.total, meter.upperLimit ?? meter.total, 1)
            let currentWidth = width * CGFloat(meter.current / scale)
            let fullAddedWidth = width * CGFloat(meter.added / scale)
            let addedWidth = (reduceMotion || addedRevealed) ? fullAddedWidth : 0
            let tickX = meter.upperLimit.map { width * CGFloat($0 / scale) }

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(RegimenColor.well)
                HStack(spacing: 0) {
                    Rectangle()
                        .fill(RegimenColor.ink)
                        .frame(width: max(currentWidth, meter.current > 0 ? 4 : 0))
                    Rectangle()
                        .fill(meter.status == .overLimit ? RegimenColor.terracotta : RegimenColor.ochre)
                        .frame(width: max(addedWidth, meter.added > 0 && (reduceMotion || addedRevealed) ? 4 : 0))
                    Spacer(minLength: 0)
                }
                .clipShape(Capsule())

                if let tickX {
                    Rectangle()
                        .fill(RegimenColor.ink)
                        .frame(width: 1.5, height: 16)
                        .offset(x: min(max(tickX - 0.75, 0), width - 1.5))
                }
            }
        }
        .frame(height: 10)
        .accessibilityLabel("\(meter.name) dosage meter")
        .onAppear {
            if reduceMotion {
                addedRevealed = true
            } else {
                withAnimation(RegimenMotion.meter) {
                    addedRevealed = true
                }
            }
        }
    }
}

struct PineTag: View {
    let text: String

    var body: some View {
        Text(text)
            .font(RegimenType.subhead.weight(.semibold))
            .foregroundStyle(RegimenColor.pine)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(RegimenColor.pineTint, in: Capsule())
    }
}

struct EmptyStackNote: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(RegimenType.headline)
                .foregroundStyle(RegimenColor.ink)
            Text(detail)
                .font(RegimenType.subhead)
                .foregroundStyle(RegimenColor.secondaryInk)
        }
        .regimenTile()
    }
}

struct InlineNotice: View {
    let text: String
    var tone: Color = RegimenColor.terracotta

    var body: some View {
        Text(text)
            .font(RegimenType.footnote)
            .foregroundStyle(tone)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
