import SwiftUI

@main
struct MacToolApp: App {
    @StateObject private var environment = AppEnvironment()

    var body: some Scene {
        MenuBarExtra("MacTool", systemImage: "cursorarrow") {
            TrayMenuView(environment: environment)
        }
        .menuBarExtraStyle(.window)

        Window("MacTool Settings", id: "settings") {
            SettingsRootView(environment: environment)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 720, height: 460)
    }
}
