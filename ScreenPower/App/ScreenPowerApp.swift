import SwiftUI

@main
struct ScreenPowerApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            MenuPanelView(model: model)
        } label: {
            // A slashed bolt while ScreenPower has a display powered off.
            Image(systemName: model.blackOut.offRecords.isEmpty ? "bolt.fill" : "bolt.slash.fill")
        }
        .menuBarExtraStyle(.window)
    }
}
