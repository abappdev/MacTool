import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case mouse
    case keyboard
    case notch
    case permissions

    var id: Self { self }

    var title: String {
        switch self {
        case .general: return "General"
        case .mouse: return "Mouse"
        case .keyboard: return "Keyboard"
        case .notch: return "Not.ch"
        case .permissions: return "Permissions"
        }
    }

    var systemImage: String {
        switch self {
        case .general: return "gearshape"
        case .mouse: return "computermouse"
        case .keyboard: return "keyboard"
        case .notch: return "display"
        case .permissions: return "lock.shield"
        }
    }
}

struct SettingsRootView: View {
    @ObservedObject var environment: AppEnvironment
    @State private var loginError: String?

    var body: some View {
        NavigationSplitView {
            List(SettingsTab.allCases, selection: $environment.settingsTab) { tab in
                Label(tab.title, systemImage: tab.systemImage)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 185, ideal: 200, max: 250)
        } detail: {
            switch environment.settingsTab ?? .general {
            case .general:
                generalSettings
            case .mouse:
                MouseSettingsView(environment: environment)
            case .keyboard:
                KeyboardSettingsView(environment: environment, sounds: environment.keyboardSounds)
            case .notch:
                NotchSettingsView(environment: environment, notch: environment.notch)
            case .permissions:
                PermissionsSettingsView(environment: environment)
            }
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 610, minHeight: 370)
        .onAppear(perform: environment.refreshSystemStatus)
    }

    private var generalSettings: some View {
        Form {
            Section {
                Toggle("Open at Login", isOn: Binding(
                    get: { environment.openAtLogin },
                    set: { enabled in
                        do {
                            try environment.loginItem.setEnabled(enabled)
                            loginError = enabled && !environment.loginItem.isEnabled
                                ? "Allow MacTool in Login Items & Extensions to finish enabling this setting."
                                : nil
                        } catch {
                            loginError = error.localizedDescription
                        }
                        environment.refreshSystemStatus()
                    }
                ))
                LabeledContent("Login Items") {
                    Button("Open System Settings…", action: environment.permissions.openLoginItemsSettings)
                }
            } header: {
                Text("Startup")
            } footer: {
                Text("Start MacTool automatically when you log in to this Mac.")
            }

            if let loginError {
                Section {
                    Label(loginError, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("General")
    }
}
