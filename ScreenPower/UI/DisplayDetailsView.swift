import SwiftUI

/// Collapsible spec sheet: what the display reports about itself through EDID and CoreDisplay.
struct DisplayDetailsView: View {
    let display: DisplayInfo

    @State private var expanded = false
    @State private var hovering = false

    private var specs: DisplaySpecs { display.specs }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { expanded.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .frame(width: 10)
                    Image(systemName: "info.circle")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Text("Display details")
                        .font(.system(size: 13, weight: .medium))
                    Spacer()
                    Text(verbatim: summary)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(hovering ? Color.primary.opacity(0.06) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, -6)
            .padding(.vertical, -2)
            .onHover { hovering = $0 }
            .help(expanded ? "Hide display details" : "Show what this display reports about itself")

            if expanded {
                Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 14, verticalSpacing: 6) {
                    ForEach(rows, id: \.label) { row in
                        GridRow {
                            Text(row.label)
                                .foregroundStyle(.secondary)
                                .gridColumnAlignment(.leading)
                            Text(verbatim: row.value)
                                .foregroundStyle(row.muted ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
                                .fixedSize(horizontal: false, vertical: true)
                                .help(row.help ?? "")
                        }
                    }
                }
                .font(.system(size: 12))
                .textSelection(.enabled)
                .padding(.leading, 16)
            }
        }
    }

    private var summary: String {
        var parts: [String] = []
        if let gamut = specs.gamut {
            switch gamut {
            case let .named(name, _): parts.append(name)
            case let .unnamed(wide): parts.append(wide ? "Wide color" : "sRGB class")
            }
        }
        if let hz = specs.maxRefreshHz { parts.append("\(hz) Hz") }
        return parts.joined(separator: " · ")
    }

    private struct Row {
        let label: String
        let value: String
        var muted = false
        var help: String?
    }

    private var rows: [Row] {
        var rows: [Row] = [Row(label: "Name", value: display.displayName)]
        if display.isBuiltin, display.name != display.displayName {
            rows.append(Row(label: "Reported as", value: display.name, muted: true))
        }

        let maker = [specs.manufacturer, specs.hardwareID].compactMap { $0 }
        if !maker.isEmpty {
            rows.append(Row(label: "Manufacturer", value: maker.joined(separator: " · "),
                            help: "Vendor and product code from EDID; search the code to find the exact model."))
        }

        if display.isBuiltin {
            rows.append(Row(label: "Panel", value: DisplaySpecs.builtInPanelName(peakHDRNits: specs.peakHDRNits)))
        } else {
            rows.append(Row(label: "Panel", value: "Not reported by the monitor", muted: true,
                            help: "EDID has no field for panel type (IPS, VA, OLED…), so macOS and apps can't read it. Check the monitor's spec sheet."))
        }

        if display.nativeWidth > 0 {
            var native = "\(display.nativeWidth) × \(display.nativeHeight)"
            if let aspect = DisplaySpecs.aspectRatio(width: display.nativeWidth, height: display.nativeHeight) {
                native += " · \(aspect)"
            }
            rows.append(Row(label: "Native", value: native))
        }

        if let current = display.current {
            var running = current.isHiDPI ? "Looks like \(current.width) × \(current.height) (HiDPI)" : "\(current.width) × \(current.height)"
            if current.refreshRate > 0 { running += " · \(Int(current.refreshRate.rounded())) Hz" }
            rows.append(Row(label: "Running at", value: running))
        }

        let size = [display.diagonalInches.map(ScreenGeometry.label), display.pixelsPerInch.map { "\($0) PPI" }].compactMap { $0 }
        if !size.isEmpty {
            rows.append(Row(label: "Size", value: size.joined(separator: " · ") + (display.hasCustomSize ? " (set by you)" : "")))
        }

        if let hz = specs.maxRefreshHz {
            rows.append(Row(label: "Refresh", value: "Up to \(hz) Hz"))
        }

        if let gamut = specs.gamut {
            var color = gamut.label
            if let gamma = specs.gamma { color += String(format: " · gamma %.1f", gamma) }
            rows.append(Row(label: "Color", value: color, help: "From the red, green and blue primaries the display reports."))
        }

        let nits = [specs.peakSDRNits.map { "\($0) nits SDR" }, specs.peakHDRNits.map { "\($0) nits HDR" }].compactMap { $0 }
        if !nits.isEmpty {
            rows.append(Row(label: "Brightness", value: nits.joined(separator: " · ")))
        }

        if let made = specs.manufactured {
            rows.append(Row(label: "Made", value: made))
        }

        if let connection = specs.connection {
            rows.append(Row(label: "Connection", value: connection))
        }
        return rows
    }
}
