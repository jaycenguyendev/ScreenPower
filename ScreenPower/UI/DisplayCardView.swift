import SwiftUI

struct DisplayCardView: View {
    let model: AppModel
    let display: DisplayInfo

    @State private var editingSize = false
    @State private var sizeText = ""
    @State private var scalingExpanded = false
    @State private var hoveringScaling = false
    @State private var previewScaleReadout: String?

    private var busy: Bool { model.isBusy(display.uuid) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            if editingSize { customSizeEditor }
            if model.brightness.isAvailable(for: display) {
                BrightnessSliderView(service: model.brightness, display: display, busy: busy)
            }
            Divider()
                .opacity(0.4)
            if display.isMirrorTarget {
                Text("Mirroring another display. Change the size on that display.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            } else {
                scalingSection
            }
            Divider()
                .opacity(0.4)
            DisplayDetailsView(display: display)
            if let error = model.error(for: display.uuid) {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .powerCard()
        .onAppear {
            if display.isBuiltin, model.hiDPI.isInstalled(display) {
                scalingExpanded = true
            }
        }
    }

    private var scalingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    scalingExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(scalingExpanded ? 90 : 0))
                        .frame(width: 10)
                    Image(systemName: "textformat.size")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Text("UI size & HiDPI")
                        .font(.system(size: 13, weight: .medium))
                    if display.isBuiltin, model.hiDPI.isInstalled(display) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.caution)
                    }
                    Spacer()
                    Text(verbatim: previewScaleReadout ?? currentScaleSummary)
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(scaleSummaryColor)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(hoveringScaling ? Color.primary.opacity(0.06) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, -6)
            .padding(.vertical, -2)
            .onHover { hoveringScaling = $0 }
            .help(scalingExpanded ? "Hide UI size and Flexible HiDPI controls" : "Show UI size and Flexible HiDPI controls")

            if scalingExpanded {
                ScaleSliderView(
                    display: display,
                    busy: busy,
                    showHeader: false,
                    previewReadout: $previewScaleReadout
                ) { stop in
                    Task { await model.resolution.apply(stop, to: display) }
                }
                if !display.isBuiltin || model.hiDPI.isInstalled(display) {
                    sharpnessRow
                }
            }
        }
    }

    private var currentScaleSummary: String {
        guard let current = display.current else { return "" }
        if current.isHiDPI, display.nativeWidth > 0 {
            let percent = Int((Double(display.nativeWidth) / Double(current.width) * 100).rounded())
            return "\(current.width)×\(current.height) · \(percent)%"
        }
        return "\(current.width)×\(current.height) · 1x"
    }

    private var scaleSummaryColor: Color {
        if previewScaleReadout != nil { return Theme.accentText }
        if let current = display.current, !current.isHiDPI { return Theme.caution }
        return .secondary
    }

    private var header: some View {
        HStack(spacing: 10) {
            IconTile(systemName: display.isBuiltin ? "laptopcomputer" : "display", highlighted: display.isMain)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(display.displayName)
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                    if display.isMain {
                        Chip(text: "MAIN", accent: true)
                    }
                }
                HStack(spacing: 4) {
                    Text(verbatim: "\(display.nativeWidth)×\(display.nativeHeight) ·")
                    sizeMenu
                    Text(verbatim: trailingDetails)
                }
                .lineLimit(1)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            }
            Spacer()
            if busy { ProgressView().controlSize(.small) }
            PowerKey {
                Task { await model.blackOut.turnOff(display) }
            }
            .disabled(busy || !model.blackOut.isSupported || !model.blackOut.canTurnOff(display))
            .help(model.blackOut.canTurnOff(display)
                ? "Power off \(display.displayName) (BlackOut)"
                : "The last visible display can't be turned off")
        }
    }

    /// Screen size picker: EDID value, common sizes, or a custom diagonal.
    private var sizeMenu: some View {
        Menu {
            Button {
                model.setScreenSize(nil, for: display)
            } label: {
                let edid = display.edidDiagonalInches.map { " (\(ScreenGeometry.label($0)))" } ?? ""
                if display.hasCustomSize { Text("Automatic from EDID\(edid)") } else { Label("Automatic from EDID\(edid)", systemImage: "checkmark") }
            }
            Divider()
            ForEach(ScreenGeometry.presetDiagonals, id: \.self) { inches in
                Button {
                    model.setScreenSize(inches, for: display)
                } label: {
                    if display.hasCustomSize, let current = display.diagonalInches, abs(current - inches) < 0.05 {
                        Label(ScreenGeometry.label(inches), systemImage: "checkmark")
                    } else {
                        Text(ScreenGeometry.label(inches))
                    }
                }
            }
            Divider()
            Button("Custom…") {
                sizeText = display.diagonalInches.map { String(format: "%.1f", $0) } ?? ""
                editingSize = true
            }
        } label: {
            HStack(spacing: 3) {
                Text(verbatim: display.diagonalInches.map(ScreenGeometry.label) ?? "Size")
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
            }
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Screen size (diagonal). Change it if your monitor reports the wrong size; it sets PPI and the Recommended UI size.")
    }

    private var customSizeEditor: some View {
        HStack(spacing: 8) {
            Text("Diagonal")
                .font(.system(size: 13))
            TextField("27", text: $sizeText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 64)
                .onSubmit(saveCustomSize)
            Text("inches").font(.system(size: 13)).foregroundStyle(.secondary)
            Spacer()
            Button("Cancel") { editingSize = false }
            Button("Save", action: saveCustomSize)
                .keyboardShortcut(.defaultAction)
                .disabled(ScreenGeometry.parseDiagonal(sizeText) == nil)
        }
        .controlSize(.small)
    }

    private func saveCustomSize() {
        guard let inches = ScreenGeometry.parseDiagonal(sizeText) else { return }
        model.setScreenSize(inches, for: display)
        editingSize = false
    }

    private var trailingDetails: String {
        var parts: [String] = []
        if let ppi = display.pixelsPerInch { parts.append("\(ppi) PPI") }
        if let current = display.current, current.refreshRate > 0 { parts.append("\(Int(current.refreshRate.rounded())) Hz") }
        return parts.isEmpty ? "" : "· " + parts.joined(separator: " · ")
    }

    private var sharpnessRow: some View {
        let installed = model.hiDPI.isInstalled(display)
        return HStack(spacing: 10) {
            Image(systemName: display.isBuiltin ? "exclamationmark.triangle.fill" : (installed ? "checkmark.seal.fill" : "wand.and.stars"))
                .font(.system(size: 16))
                .foregroundStyle(display.isBuiltin ? AnyShapeStyle(Theme.caution) : (installed ? AnyShapeStyle(Theme.sage) : AnyShapeStyle(.secondary)))
            VStack(alignment: .leading, spacing: 2) {
                Text("Flexible HiDPI")
                    .font(.system(size: 13, weight: .medium))
                Text(verbatim: display.isBuiltin
                    ? "Installed on built-in display · disable to restore native brightness"
                    : (installed ? "On · \(display.stops.count) sizes" : "+\(model.hiDPI.ladderCount(for: display)) sizes"))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            // Both directions write to /Library/Displays, so both ask for the password (hence the ellipsis).
            Button(installed ? "Disable…" : "Enable…") {
                Task {
                    if installed {
                        await model.hiDPI.remove(for: display)
                    } else {
                        await model.hiDPI.install(for: display)
                    }
                }
            }
            .fixedSize()
            .disabled(busy)
            .help("Asks for your administrator password.")
        }
    }
}
