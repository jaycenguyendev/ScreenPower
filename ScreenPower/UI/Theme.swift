import AppKit
import SwiftUI

enum Theme {
    static let forest = Color(hex: 0x2F4A3E)
    static let sage = Color(hex: 0x6F8F7A)
    static let sageLight = Color(hex: 0xA8C3A0)
    static let sand = Color(hex: 0xD9C9A8)
    static let cream = Color(hex: 0xF4F0E6)

    static let accentText = Color(light: 0x4F7360, dark: 0xA8C3A0)
    static let caution = Color(light: 0xB07A3E, dark: 0xD9B07A)
    static let ctaFill = Color(light: 0x2F4A3E, dark: 0x5E7F6B)
    static let track = Color(light: 0xE3DCCB, dark: 0xFFFFFF, darkAlpha: 0.15)
    static let cardFill = Color(light: 0xF4F0E6, lightAlpha: 0.85, dark: 0x6F8F7A, darkAlpha: 0.10)

    static let power = LinearGradient(colors: [Color(hex: 0x8DAE8E), Color(hex: 0x5A7C67)], startPoint: .leading, endPoint: .trailing)
    static let powerDiagonal = LinearGradient(colors: [Color(hex: 0x8DAE8E), Color(hex: 0x4F7360)], startPoint: .topLeading, endPoint: .bottomTrailing)

    static let cardRadius: CGFloat = 14
    static let tileRadius: CGFloat = 9
    static let panelWidth: CGFloat = 420
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(nsColor: NSColor(hex: hex, alpha: alpha))
    }

    init(light: UInt32, lightAlpha: Double = 1, dark: UInt32, darkAlpha: Double = 1) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                ? NSColor(hex: dark, alpha: darkAlpha)
                : NSColor(hex: light, alpha: lightAlpha)
        })
    }
}

private extension NSColor {
    convenience init(hex: UInt32, alpha: Double) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

private struct PowerCard: ViewModifier {
    var dimmed = false

    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .fill(Theme.cardFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(dimmed ? 0.05 : 0.09), lineWidth: 0.5)
            )
    }
}

extension View {
    func powerCard(dimmed: Bool = false) -> some View {
        modifier(PowerCard(dimmed: dimmed))
    }
}

struct IconTile: View {
    let systemName: String
    var highlighted = false
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
                .fill(highlighted ? AnyShapeStyle(Theme.powerDiagonal) : AnyShapeStyle(Color.primary.opacity(0.08)))
            Image(systemName: systemName)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundStyle(highlighted ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
        }
        .frame(width: size, height: size)
    }
}

struct Chip: View {
    let text: String
    var accent = false

    var body: some View {
        Text(verbatim: text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(accent ? AnyShapeStyle(Theme.accentText) : AnyShapeStyle(.secondary))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Capsule().fill(accent ? AnyShapeStyle(Theme.sageLight.opacity(0.3)) : AnyShapeStyle(Color.primary.opacity(0.08)))
            )
    }
}

/// Round power key used in place of a switch: a live display is always "on", so pressing it powers the display off.
struct PowerKey: View {
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: "power")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(
                    Circle().fill(isEnabled ? AnyShapeStyle(Theme.powerDiagonal) : AnyShapeStyle(Color.secondary.opacity(0.35)))
                )
                .shadow(color: Theme.sage.opacity(isEnabled ? (hovering ? 0.55 : 0.3) : 0), radius: hovering ? 7 : 4)
                .scaleEffect(hovering && isEnabled ? 1.06 : 1)
                .animation(.easeOut(duration: 0.12), value: hovering)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

struct CircleIconButton: View {
    let systemName: String
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color.primary.opacity(hovering ? 0.12 : 0.06)))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}
