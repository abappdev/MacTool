import SwiftUI

struct PermissionsSettingsView: View {
    @ObservedObject var environment: AppEnvironment

    var body: some View {
        Form {
            Section {
                LabeledContent("Access", value: environment.accessibilityGranted ? "Granted" : "Required")

                if !environment.accessibilityGranted {
                    Button("Request Access…", action: environment.requestAccessibility)
                }

                Button("Open Accessibility Settings…", action: environment.permissions.openAccessibilitySettings)
            } header: {
                Text("Accessibility")
            } footer: {
                Text("Allow MacTool in System Settings → Privacy & Security → Accessibility for Cursor Movement, keyboard click sounds in other apps, and system-wide Not.ch shortcut animations.")
            }

            Section {
                Button("Open Input Monitoring Settings…", action: environment.permissions.openInputMonitoringSettings)
            } header: {
                Text("Input Monitoring")
            } footer: {
                Text("Not.ch uses Accessibility for shortcut animations. Input Monitoring is optional.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Permissions")
        .toolbar {
            Button(action: environment.refreshSystemStatus) {
                Label("Refresh Permission Status", systemImage: "arrow.clockwise")
            }
            .help("Refresh Permission Status")
        }
    }
}
