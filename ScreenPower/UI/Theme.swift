import SwiftUI

enum Theme {
    static let amber = Color(red: 1.00, green: 0.74, blue: 0.10)
    static let ember = Color(red: 1.00, green: 0.42, blue: 0.08)
    static let power = LinearGradient(colors: [amber, ember], startPoint: .leading, endPoint: .trailing)
    static let powerDiagonal = LinearGradient(colors: [amber, ember], startPoint: .topLeading, endPoint: .bottomTrailing)

    static let cardRadius: CGFloat = 14
    static let tileRadius: CGFloat = 9
    static let panelWidth: CGFloat = 420
}

private struct PowerCard: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var dimmed = false

    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .fill(Color.primary.opacity(colorScheme == .dark ? 0.07 : 0.045))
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
            .foregroundStyle(accent ? AnyShapeStyle(Theme.ember) : AnyShapeStyle(.secondary))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Capsule().fill(accent ? AnyShapeStyle(Theme.amber.opacity(0.18)) : AnyShapeStyle(Color.primary.opacity(0.08)))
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
                .shadow(color: Theme.ember.opacity(isEnabled ? (hovering ? 0.55 : 0.3) : 0), radius: hovering ? 7 : 4)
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
