import AppKit
import Combine
import SwiftUI

enum NotchStyle: String, CaseIterable, Identifiable, Codable {
    case compact, classic, wide

    var id: Self { self }
    var title: String { rawValue.capitalized }

    var size: CGSize {
        switch self {
        case .compact: return CGSize(width: 152, height: 26)
        case .classic: return CGSize(width: 190, height: 32)
        case .wide: return CGSize(width: 238, height: 36)
        }
    }
}

enum NotchDisplayMode: String, CaseIterable, Identifiable, Codable {
    case one, all, selected

    var id: Self { self }

    var title: String {
        switch self {
        case .one: return "One Display"
        case .all: return "All Displays"
        case .selected: return "Selected Displays"
        }
    }
}

enum NotchShortcut: String, CaseIterable, Identifiable, Codable {
    case cut = "x"
    case copy = "c"
    case paste = "v"

    var id: Self { self }

    var title: String {
        switch self {
        case .cut: return "Cut"
        case .copy: return "Copy"
        case .paste: return "Paste"
        }
    }

    var symbol: String {
        switch self {
        case .cut: return "scissors"
        case .copy: return "document.on.document"
        case .paste: return "clipboard"
        }
    }

    var effectIndex: Float {
        switch self {
        case .cut: return 0
        case .copy: return 1
        case .paste: return 2
        }
    }

    init?(event: NSEvent) {
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift, .function])
        guard !event.isARepeat, modifiers == .command, let key = event.charactersIgnoringModifiers else {
            return nil
        }
        self.init(rawValue: key.lowercased())
    }
}

struct NotchPreferences: Codable {
    var isEnabled = false
    var style: NotchStyle = .classic
    var displayMode: NotchDisplayMode = .one
    var singleDisplay: String?
    var selectedDisplays: Set<String> = []
    var shortcuts = Set(NotchShortcut.allCases)
}

struct NotchDisplay: Identifiable, Equatable {
    let id: String
    let name: String
    let isPrimary: Bool
}

@MainActor
final class NotchAnimationState: ObservableObject {
    struct Pulse {
        let shortcut: NotchShortcut
        let startedAt = Date()
    }

    static let duration: TimeInterval = 1.15

    @Published private(set) var pulse: Pulse?
    private var clearTask: Task<Void, Never>?

    func play(_ shortcut: NotchShortcut) {
        clearTask?.cancel()
        pulse = Pulse(shortcut: shortcut)
        clearTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.duration))
            guard !Task.isCancelled else { return }
            self?.pulse = nil
        }
    }
}

@MainActor
final class NotchController: NSObject, ObservableObject {
    @Published var preferences: NotchPreferences {
        didSet {
            if let data = try? JSONEncoder().encode(preferences) {
                defaults.set(data, forKey: preferencesKey)
            }
            updateOverlays()
        }
    }

    @Published private(set) var displays: [NotchDisplay] = []

    private let defaults: UserDefaults
    private let preferencesKey = "notch.preferences"
    private let animation = NotchAnimationState()
    private var panels: [String: NSPanel] = [:]
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var canMonitorGlobally = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: preferencesKey),
           let saved = try? JSONDecoder().decode(NotchPreferences.self, from: data) {
            preferences = saved
        } else {
            preferences = NotchPreferences()
        }
        super.init()

        let notifications = NotificationCenter.default
        notifications.addObserver(
            self, selector: #selector(updateOverlays),
            name: NSApplication.didChangeScreenParametersNotification, object: nil
        )
    }

    func start() {
        updateOverlays()
    }

    func refreshPermission(isTrusted: Bool) {
        canMonitorGlobally = isTrusted
        updateMonitors()
    }

    @objc private func updateOverlays() {
        let screens = NSScreen.screens.compactMap { screen in
            Self.displayID(for: screen).map { (id: $0, screen: screen) }
        }
        let primary = screens.first?.id
        let connected = screens.map {
            NotchDisplay(id: $0.id, name: $0.screen.localizedName, isPrimary: $0.id == primary)
        }
        if connected != displays {
            displays = connected
        }

        let targets = screens.filter { screen in
            guard preferences.isEnabled else { return false }
            switch preferences.displayMode {
            case .one: return screen.id == (preferences.singleDisplay ?? primary)
            case .all: return true
            case .selected: return preferences.selectedDisplays.contains(screen.id)
            }
        }
        let targetIDs = Set(targets.map(\.id))
        for id in Set(panels.keys).subtracting(targetIDs) {
            panels.removeValue(forKey: id)?.orderOut(nil)
        }

        for (id, screen) in targets {
            let panel = panels[id] ?? makePanel()
            let style = preferences.style
            let inset = screen.safeAreaInsets.top
            let cutoutWidth: CGFloat
            if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
                cutoutWidth = max(0, right.minX - left.maxX)
            } else {
                cutoutWidth = 0
            }
            let size = CGSize(width: max(style.size.width, cutoutWidth), height: style.size.height + inset)
            let graphic = NotchGraphic(size: size, hardwareInset: inset, animation: animation)
            if let hostingView = panel.contentView as? NSHostingView<NotchGraphic> {
                hostingView.rootView = graphic
            } else {
                panel.contentView = NSHostingView(rootView: graphic)
            }
            panel.setFrame(NSRect(
                x: screen.frame.midX - size.width / 2,
                y: screen.frame.maxY - size.height,
                width: size.width,
                height: size.height
            ), display: true)
            if !panel.isVisible {
                panel.orderFrontRegardless()
            }
            panels[id] = panel
        }
        updateMonitors()
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isExcludedFromWindowsMenu = true
        panel.isMovable = false
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        return panel
    }

    private func updateMonitors() {
        let enabled = !panels.isEmpty && !preferences.shortcuts.isEmpty
        if enabled, localMonitor == nil {
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.handleShortcut(event)
                return event
            }
        } else if !enabled, let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }

        if enabled, canMonitorGlobally, globalMonitor == nil {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.handleShortcut(event)
            }
        } else if (!enabled || !canMonitorGlobally), let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
    }

    private func handleShortcut(_ event: NSEvent) {
        guard let shortcut = NotchShortcut(event: event), preferences.shortcuts.contains(shortcut) else { return }
        animation.play(shortcut)
    }

    private static func displayID(for screen: NSScreen) -> String? {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        guard let number = screen.deviceDescription[key] as? NSNumber else { return nil }
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue() else {
            return number.stringValue
        }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
