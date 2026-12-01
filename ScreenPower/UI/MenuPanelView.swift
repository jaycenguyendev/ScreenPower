import SwiftUI

struct MenuPanelView: View {
    let model: AppModel

    private var liveDisplays: [DisplayInfo] { model.registry.displays.filter(\.isViewable) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HeaderView(model: model, liveCount: liveDisplays.count)

            if !model.blackOut.isSupported {
                Label("Turning displays off isn't available on this Mac.", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.caution)
            }

            ForEach(liveDisplays) { display in
                DisplayCardView(model: model, display: display)
            }

            if !model.blackOut.offRecords.isEmpty {
                PoweredOffSection(model: model)
            }

            FooterView(model: model)
        }
        .padding(16)
        .frame(width: Theme.panelWidth)
        .fixedSize(horizontal: false, vertical: true)
        .tint(Theme.sage)
        .onAppear {
            model.brightness.refreshVisibleValues()
        }
    }
}

private struct HeaderView: View {
    let model: AppModel
    let liveCount: Int

    private var statusLine: String {
        let off = model.blackOut.offRecords.count
        let on = liveCount == 1 ? "1 display on" : "\(liveCount) displays on"
        return off == 0 ? on : "\(on) · \(off) off"
    }

    var body: some View {
        HStack(spacing: 10) {
            IconTile(systemName: "bolt.fill", highlighted: true, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text("ScreenPower")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Text(verbatim: statusLine)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            CircleIconButton(systemName: "arrow.clockwise") {
                model.registry.refresh()
                model.brightness.refreshVisibleValues()
            }
            .help("Refresh displays")
        }
    }
}

private struct PoweredOffSection: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("Powered off")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Chip(text: "\(model.blackOut.offRecords.count)")
            }
            ForEach(model.blackOut.offRecords) { record in
                let busy = model.blackOut.busy.contains(record.uuid)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        IconTile(systemName: "display", size: 28)
                            .opacity(0.6)
                        Text(record.name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        if busy { ProgressView().controlSize(.small) }
                        Button("Power On") {
                            Task { await model.blackOut.turnOn(record) }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(busy)
                        CircleIconButton(systemName: "xmark") {
                            model.blackOut.forget(record.uuid)
                        }
                        .disabled(busy)
                        .help("Forget this display without turning it on")
                    }
                    if let error = model.blackOut.errors[record.uuid] {
                        Text(error)
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .powerCard(dimmed: true)
            }
        }
    }
}

private struct FooterView: View {
    let model: AppModel

    @State private var settingsExpanded = false
    @State private var hoveringSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                Task { await model.blackOut.turnAllOn() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "power")
                    Text("Power on all displays")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("⌃⌥⌘0")
                        .font(.system(size: 12).monospacedDigit())
                        .opacity(0.8)
                }
                .foregroundStyle(Theme.cream)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(Theme.ctaFill))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .help("⌃⌥⌘B powers off the display under the pointer.")

            VStack(alignment: .leading, spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { settingsExpanded.toggle() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        Text("Settings")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .rotationEffect(.degrees(settingsExpanded ? 90 : 0))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(hoveringSettings ? Color.primary.opacity(0.06) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, -6)
                .onHover { hoveringSettings = $0 }

                if settingsExpanded || model.launchAtLoginError != nil {
                    settingsList
                }
            }
            .powerCard()

            HStack {
                Button("Power All On & Quit") { model.quit(turningDisplaysOn: true) }
                Spacer()
                Button("Quit") { model.quit(turningDisplaysOn: false) }
                    .keyboardShortcut("q")
            }
            .controlSize(.small)
        }
        .font(.system(size: 13))
    }

    private var settingsList: some View {
        VStack(alignment: .leading, spacing: 8) {
            settingRow("Sync brightness across displays", isOn: Binding(
                get: { model.brightness.syncEnabled },
                set: { model.brightness.setSyncEnabled($0) }
            ))
            .help(syncTooltip)

            settingRow("Keep powered-off displays off after restart", isOn: Binding(
                get: { model.blackOut.keepOffAfterRestart },
                set: { model.blackOut.keepOffAfterRestart = $0 }
            ))

            settingRow("Launch at login", isOn: Binding(
                get: { model.launchAtLogin },
                set: { model.setLaunchAtLogin($0) }
            ))
            if let error = model.launchAtLoginError {
                Text(error).font(.system(size: 12)).foregroundStyle(.red)
            }
        }
    }

    private func settingRow(_ title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title).font(.system(size: 13))
            Spacer()
            Toggle(title, isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
        }
    }

    private var syncTooltip: String {
        guard let leader = model.brightness.syncLeader else {
            return "Secondary displays follow the primary display's brightness while keeping each monitor's manual offset."
        }
        if leader.isBuiltin {
            return "Other displays follow \(leader.displayName) (keyboard brightness keys or slider) while keeping each monitor's manual offset."
        }
        return "Other displays follow \(leader.displayName). Adjust any secondary display to calibrate and remember its offset."
    }
}
