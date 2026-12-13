import SwiftUI

struct KeyboardSettingsView: View {
    @ObservedObject var environment: AppEnvironment
    @ObservedObject var sounds: KeyboardSoundService

    var body: some View {
        Form {
            Section {
                Toggle("Play Keyboard Click Sounds", isOn: $sounds.isEnabled)

                Picker("Switch", selection: $sounds.switchSound) {
                    ForEach(KeyboardSwitchSound.allCases) { sound in
                        Text(sound.title).tag(sound)
                    }
                }

                Toggle("Semi-silent", isOn: $sounds.isSemiSilent)
                    .help("Softens the attack and shortens the sound")

                Button(action: sounds.playClick) {
                    Label("Preview Switch Sound", systemImage: "speaker.wave.2")
                }
            } header: {
                Text("Sounds")
            } footer: {
                Text("Semi-silent makes the selected switch softer and shorter.")
            }

            if sounds.isEnabled, !environment.accessibilityGranted {
                Section {
                    Button("Manage Accessibility Permission…") {
                        environment.settingsTab = .permissions
                    }
                } footer: {
                    Text("Allow Accessibility to hear keyboard clicks while using other apps.")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Keyboard")
    }
}
