import SwiftUI

struct MouseSettingsView: View {
    @ObservedObject var environment: AppEnvironment
    @ObservedObject private var mouseSounds: MouseSoundService
    @ObservedObject private var cursorMovement: CursorMovementService

    init(environment: AppEnvironment) {
        self.environment = environment
        self._mouseSounds = ObservedObject(wrappedValue: environment.mouseSounds)
        self._cursorMovement = ObservedObject(wrappedValue: environment.cursorMovement)
    }

    var body: some View {
        Form {
            Section {
                Toggle("Play Mouse Click Sounds", isOn: Binding(
                    get: { mouseSounds.isEnabled },
                    set: mouseSounds.setEnabled
                ))

                Button {
                    mouseSounds.playClick()
                } label: {
                    Label("Preview Click Sound", systemImage: "speaker.wave.2")
                }
            } header: {
                Text("Sounds")
            }

            Section {
                Picker("Move cursor", selection: environment.cursorIntervalSelection) {
                    ForEach(CursorMovementInterval.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.menu)

                LabeledContent("Status", value: environment.cursorMovementStatus)
            } header: {
                Text("Cursor Simulation")
            } footer: {
                Text("MacTool moves the pointer by one pixel and restores its position at each interval.")
            }

            if !environment.accessibilityGranted {
                Section("Accessibility") {
                    Button {
                        environment.settingsTab = .permissions
                    } label: {
                        Label("Manage Accessibility Permission", systemImage: "lock.shield")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Mouse")
    }
}
