import AppKit
import SwiftUI

@main
struct MacToolApp: App {
    @NSApplicationDelegateAdaptor(MacToolAppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("MacTool", systemImage: "cursorarrow") {
            TrayMenuView(environment: appDelegate.environment)
        }
        .menuBarExtraStyle(.window)

        Window("MacTool Settings", id: "settings") {
            SettingsRootView(environment: appDelegate.environment)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 720, height: 460)
    }
}

@MainActor
final class MacToolAppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()

    func applicationDidFinishLaunching(_ notification: Notification) {
        environment.refreshSystemStatus()
        environment.notch.start()
        environment.mouseSounds.start()
        environment.keyboardSounds.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        environment.mouseSounds.stop()
        environment.keyboardSounds.stop()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        environment.refreshSystemStatus()
    }
}
