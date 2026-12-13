import AppKit
import SwiftUI

struct TrayMenuView: View {
    @ObservedObject var environment: AppEnvironment
    @ObservedObject private var cursorMovement: CursorMovementService
    @ObservedObject private var keyboardSounds: KeyboardSoundService
    @ObservedObject private var mouseSounds: MouseSoundService
    @ObservedObject private var notch: NotchController
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    init(environment: AppEnvironment) {
        self.environment = environment
        self._cursorMovement = ObservedObject(wrappedValue: environment.cursorMovement)
        self._keyboardSounds = ObservedObject(wrappedValue: environment.keyboardSounds)
        self._mouseSounds = ObservedObject(wrappedValue: environment.mouseSounds)
        self._notch = ObservedObject(wrappedValue: environment.notch)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            keyboardSection
            Divider()
            mouseSection
            Divider()
            notchSection
        }
        .padding(16)
        .frame(width: 316)
        .onAppear(perform: environment.refreshSystemStatus)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image("MenuBarMark")
                .accessibilityHidden(true)
            Text("MacTool")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 12)

            Button {
                showSettings()
            } label: {
                Image(systemName: "gearshape")
            }
            .accessibilityLabel("Open MacTool Settings")
            .help("Open MacTool Settings")
            .keyboardShortcut(",")

            Button("Quit") {
                cursorMovement.cancelScheduling()
                NSApp.terminate(nil)
            }
            .accessibilityLabel("Quit MacTool")
            .keyboardShortcut("q")
        }
        .controlSize(.small)
    }

    private var keyboardSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                sectionTitle("Keyboard", systemImage: "keyboard")
                Spacer()
                Toggle("Sound", isOn: $keyboardSounds.isEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .fixedSize()
                    .accessibilityLabel("Keyboard Sounds")
            }

            HStack(spacing: 6) {
                ForEach(KeyboardSwitchSound.allCases) { sound in
                    let selected = keyboardSounds.switchSound == sound
                    Button {
                        keyboardSounds.switchSound = sound
                        if keyboardSounds.isEnabled {
                            keyboardSounds.playClick()
                        }
                    } label: {
                        Label {
                            Text(sound.rawValue.capitalized)
                        } icon: {
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle.fill")
                                .foregroundStyle(switchColor(sound))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel(sound.title)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .controlSize(.small)

            if keyboardSounds.isEnabled, !environment.accessibilityGranted {
                permissionButton("Allow Accessibility for Keyboard Sounds")
            }
        }
    }

    private var mouseSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                sectionTitle("Mouse", systemImage: "computermouse")
                Spacer()
                Toggle("Sound", isOn: Binding(
                    get: { mouseSounds.isEnabled },
                    set: mouseSounds.setEnabled
                ))
                .toggleStyle(.switch)
                .controlSize(.small)
                .fixedSize()
                .accessibilityLabel("Mouse Sounds")
            }

            HStack(spacing: 8) {
                Picker("Cursor movement", selection: environment.cursorIntervalSelection) {
                    ForEach(CursorMovementInterval.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .controlSize(.small)

                if cursorMovement.interval.isActive, environment.accessibilityGranted {
                    TrayProgressIcon(cursorMovement: cursorMovement)
                        .foregroundStyle(.secondary)
                }
            }

            if cursorMovement.interval.isActive, !environment.accessibilityGranted {
                permissionButton("Allow Accessibility for Cursor Movement")
            }
        }
    }

    private var notchSection: some View {
        HStack {
            sectionTitle("Not.ch", systemImage: "display")
            Spacer()
            Toggle("Show Not.ch", isOn: $notch.preferences.isEnabled)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }

    private func sectionTitle(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.subheadline.weight(.semibold))
            .accessibilityAddTraits(.isHeader)
    }

    private func permissionButton(_ title: String) -> some View {
        Button(title) {
            showSettings(.permissions)
        }
        .controlSize(.small)
    }

    private func switchColor(_ sound: KeyboardSwitchSound) -> Color {
        switch sound {
        case .red: return .red
        case .blue: return .blue
        case .brown: return .brown
        }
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
