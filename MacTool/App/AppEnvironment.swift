import SwiftUI

/// Composition root — wires concrete services for production.
@MainActor
final class AppEnvironment: ObservableObject {
    let settings: SettingsStoring
    let cursorMovement: CursorMovementService
    let permissions: PermissionsChecking
    let loginItem: LoginItemManaging
    let notch: NotchController
    let mouseSounds: MouseSoundService
    let keyboardSounds: KeyboardSoundService

    @Published var settingsTab: SettingsTab? = .general
    @Published private(set) var accessibilityGranted: Bool
    @Published private(set) var openAtLogin: Bool

    var cursorIntervalSelection: Binding<CursorMovementInterval> {
        Binding(
            get: { self.cursorMovement.interval },
            set: { interval in
                guard interval != self.cursorMovement.interval else { return }
                self.cursorMovement.setInterval(interval)
                if interval.isActive {
                    self.requestAccessibility()
                }
            }
        )
    }

    var cursorMovementStatus: String {
        guard cursorMovement.interval.isActive else { return "Off" }
        return accessibilityGranted ? "On" : "Accessibility permission required"
    }

    func refreshSystemStatus() {
        accessibilityGranted = permissions.currentStatus().accessibilityTrusted
        openAtLogin = loginItem.isEnabled
        notch.refreshPermission(isTrusted: accessibilityGranted)
        keyboardSounds.refreshPermission(isTrusted: accessibilityGranted)
    }

    func requestAccessibility() {
        permissions.requestAccessibilityPromptIfNeeded()
        refreshSystemStatus()
    }

    init(
        settings: SettingsStoring = UserDefaultsSettingsStore(),
        permissions: PermissionsChecking = PermissionsService(),
        nudger: MouseNudgePerforming = CGEventMouseNudger()
    ) {
        self.settings = settings
        self.permissions = permissions
        let login = LoginItemService(settings: settings)
        login.syncFromSystem()
        self.loginItem = login
        self.openAtLogin = login.isEnabled
        self.accessibilityGranted = permissions.currentStatus().accessibilityTrusted
        self.cursorMovement = CursorMovementService(settings: settings, nudger: nudger)
        self.notch = NotchController()
        self.mouseSounds = MouseSoundService(settings: settings)
        self.keyboardSounds = KeyboardSoundService(settings: settings)
    }
}
