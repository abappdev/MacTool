import SwiftUI

struct NotchSettingsView: View {
    @ObservedObject var environment: AppEnvironment
    @ObservedObject var notch: NotchController
    @StateObject private var demo = NotchAnimationState()

    var body: some View {
        Form {
            styleSection
            monitorsSection
            shortcutSection
        }
        .formStyle(.grouped)
        .navigationTitle("Not.ch")
    }

    private var styleSection: some View {
        Section("Notch Style") {
            Toggle("Show Not.ch", isOn: $notch.preferences.isEnabled)

            Picker("Style", selection: $notch.preferences.style) {
                ForEach(NotchStyle.allCases) { style in
                    Text(style.title).tag(style)
                }
            }
            .pickerStyle(.menu)

            VStack(spacing: 0) {
                NotchGraphic(size: notch.preferences.style.size, animation: demo)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .background {
                        LinearGradient(
                            colors: [Color(red: 0.23, green: 0.28, blue: 0.48),
                                     Color(red: 0.12, green: 0.17, blue: 0.28)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                    .frame(height: 82)
                    .clipShape(.rect(cornerRadius: 8))
                    .accessibilityLabel("\(notch.preferences.style.title) notch preview")

                HStack {
                    ForEach(NotchShortcut.allCases) { shortcut in
                        Button {
                            demo.play(shortcut)
                        } label: {
                            Label(shortcut.title, systemImage: shortcut.symbol)
                        }
                        .help("Preview the \(shortcut.title) animation")
                    }
                }
                .padding(.top, 10)

                HStack {
                    ForEach(NotchModifier.allCases) { modifier in
                        Button {
                            demo.preview(modifier)
                        } label: {
                            Label(modifier.title, systemImage: modifier.symbol)
                        }
                        .help("Preview the \(modifier.title) animation")
                    }
                }
                .padding(.top, 6)
            }
            .padding(.vertical, 6)
        }
    }

    private var monitorsSection: some View {
        Section {
            Picker("Show on", selection: $notch.preferences.displayMode) {
                ForEach(NotchDisplayMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }

            switch notch.preferences.displayMode {
            case .one:
                Picker("Display", selection: $notch.preferences.singleDisplay) {
                    Text("Primary Display").tag(nil as String?)
                    ForEach(notch.displays) { display in
                        Text(displayTitle(display)).tag(Optional(display.id))
                    }
                    if let id = notch.preferences.singleDisplay,
                       !notch.displays.contains(where: { $0.id == id }) {
                        Text("Disconnected Display").tag(Optional(id))
                    }
                }
            case .all:
                LabeledContent("Connected", value: notch.displays.count.formatted())
            case .selected:
                ForEach(notch.displays) { display in
                    Toggle(displayTitle(display), isOn: selection(for: display))
                }

                if !notch.displays.contains(where: { notch.preferences.selectedDisplays.contains($0.id) }) {
                    Text("Select a connected display to show the notch.")
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Monitors")
        } footer: {
            Text("The notch sits at the top of each chosen display. Clicks pass through to the menu bar.")
        }
    }

    private var shortcutSection: some View {
        Section {
            ForEach(NotchShortcut.allCases) { shortcut in
                Toggle(isOn: selection(for: shortcut)) {
                    LabeledContent {
                        Text("⌘\(shortcut.rawValue.uppercased())")
                            .monospaced()
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Command \(shortcut.rawValue.uppercased())")
                    } label: {
                        Label(shortcut.title, systemImage: shortcut.symbol)
                    }
                }
            }

            ForEach(NotchModifier.allCases) { modifier in
                Toggle(isOn: selection(for: modifier)) {
                    LabeledContent {
                        Text(modifier == .shift ? "While held" : "While on")
                            .foregroundStyle(.secondary)
                    } label: {
                        Label(modifier.title, systemImage: modifier.symbol)
                    }
                }
            }

            if !environment.accessibilityGranted, !notch.preferences.shortcuts.isEmpty {
                Button("Manage Accessibility Permission…") {
                    environment.settingsTab = .permissions
                }
            }
        } header: {
            Text("Keyboard Shortcut Animations")
        } footer: {
            Text("Allow Accessibility for Cut, Copy, and Paste animations while using other apps.")
        }
    }

    private func displayTitle(_ display: NotchDisplay) -> String {
        display.isPrimary ? "\(display.name) (Primary)" : display.name
    }

    private func selection(for display: NotchDisplay) -> Binding<Bool> {
        Binding {
            notch.preferences.selectedDisplays.contains(display.id)
        } set: { isSelected in
            if isSelected {
                notch.preferences.selectedDisplays.insert(display.id)
            } else {
                notch.preferences.selectedDisplays.remove(display.id)
            }
        }
    }

    private func selection(for shortcut: NotchShortcut) -> Binding<Bool> {
        Binding {
            notch.preferences.shortcuts.contains(shortcut)
        } set: { isSelected in
            if isSelected {
                notch.preferences.shortcuts.insert(shortcut)
            } else {
                notch.preferences.shortcuts.remove(shortcut)
            }
        }
    }

    private func selection(for modifier: NotchModifier) -> Binding<Bool> {
        Binding {
            notch.preferences.modifiers.contains(modifier)
        } set: { isSelected in
            if isSelected {
                notch.preferences.modifiers.insert(modifier)
            } else {
                notch.preferences.modifiers.remove(modifier)
            }
        }
    }
}
