import AppKit
import SwiftUI

struct TrayMenuView: View {
    @ObservedObject var environment: AppEnvironment
    @ObservedObject private var cursorMovement: CursorMovementService
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    init(environment: AppEnvironment) {
        self.environment = environment
        self._cursorMovement = ObservedObject(wrappedValue: environment.cursorMovement)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                TrayProgressIcon(cursorMovement: cursorMovement)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(!environment.accessibilityGranted || !cursorMovement.interval.isActive)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Cursor Movement")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(environment.cursorMovementStatus)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            Picker("Interval", selection: environment.cursorIntervalSelection) {
                ForEach(CursorMovementInterval.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.menu)

            if !environment.accessibilityGranted {
                Button("Manage Accessibility…") {
                    showSettings(.permissions)
                }
            }

            Divider()

            HStack {
                Button("Settings…") { showSettings() }
                    .keyboardShortcut(",")

                Spacer()

                Button("Quit MacTool") {
                    cursorMovement.cancelScheduling()
                    NSApp.terminate(nil)
                }
                .keyboardShortcut("q")
            }
        }
        .padding(16)
        .frame(width: 280)
        .onAppear(perform: environment.refreshSystemStatus)
    }

    private func showSettings(_ tab: SettingsTab? = nil) {
        if let tab {
            environment.settingsTab = tab
        }
        openWindow(id: "settings")
        if #available(macOS 14, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        dismiss()
    }
}
