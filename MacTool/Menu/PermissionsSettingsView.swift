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
                Text("Allow MacTool in System Settings → Privacy & Security → Accessibility so it can move the pointer.")
            }

            Section {
                Button("Open Input Monitoring Settings…", action: environment.permissions.openInputMonitoringSettings)
            } header: {
                Text("Input Monitoring")
            } footer: {
                Text("MacTool does not require Input Monitoring or read your keyboard or mouse input.")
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
