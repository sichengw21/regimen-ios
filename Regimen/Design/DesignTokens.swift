import SwiftUI
import UIKit

enum RegimenColor {
    static let canvas = Color(light: 0xF7F6F2, dark: 0x0E0E0D)
    static let tile = Color(light: 0xFFFFFF, dark: 0x181816)
    static let well = Color(light: 0xEFECE5, dark: 0x262522)
    static let ink = Color(light: 0x141413, dark: 0xF2F0EB)
    static let secondaryInk = Color(light: 0x6B6860, dark: 0xA19E95)
    static let muted = Color(light: 0x9B978E, dark: 0x8A867C)
    static let pine = Color(light: 0x24563B, dark: 0x7DCAA0)
    static let pineTint = Color(light: 0xEDF4F0, dark: 0x1A2A22)
    static let ochre = Color(light: 0xB46916, dark: 0xE0A04A)
    static let ochreTint = Color(light: 0xFDF5E8, dark: 0x2A2418)
    static let terracotta = Color(light: 0xB83B2A, dark: 0xE07A6C)
    static let terracottaTint = Color(light: 0xFCEEEB, dark: 0x2C1C1A)
    static let onPine = Color(light: 0xF7F6F2, dark: 0x0E0E0D)
    static let scannerCanvas = Color(light: 0x141413, dark: 0x0E0E0D)
}

enum RegimenSpace {
    static let screenInset: CGFloat = 20
    static let tileGap: CGFloat = 8
    static let sectionGap: CGFloat = 20
    static let tilePaddingV: CGFloat = 14
    static let tilePaddingH: CGFloat = 16
    static let tileRadius: CGFloat = 16
    static let controlRadius: CGFloat = 14
    static let ctaHeight: CGFloat = 50
}

enum RegimenMotion {
    static let press = Animation.easeOut(duration: 0.15)
    static let state = Animation.spring(duration: 0.16, bounce: 0.0)
    static let meter = Animation.easeOut(duration: 0.22)
    static let crossfade = Animation.easeOut(duration: 0.18)
}

enum RegimenType {
    static let largeTitle = Font.system(size: 34, weight: .bold)
    static let title2 = Font.system(size: 22, weight: .bold)
    static let headline = Font.system(size: 17, weight: .semibold)
    static let body = Font.system(size: 16, weight: .regular)
    static let subhead = Font.system(size: 15, weight: .regular)
    static let footnote = Font.system(size: 13, weight: .regular)
    static let caption = Font.system(size: 12, weight: .semibold)
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        self.init(red: red, green: green, blue: blue, alpha: 1)
    }
}

extension View {
    func regimenScreenBackground() -> some View {
        background(RegimenColor.canvas.ignoresSafeArea())
    }

    func regimenTile() -> some View {
        padding(.vertical, RegimenSpace.tilePaddingV)
            .padding(.horizontal, RegimenSpace.tilePaddingH)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RegimenColor.tile, in: RoundedRectangle(cornerRadius: RegimenSpace.tileRadius, style: .continuous))
    }
}
