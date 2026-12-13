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

enum NotchModifier: String, CaseIterable, Identifiable, Codable {
    case shift, capsLock

    var id: Self { self }

    var title: String {
        switch self {
        case .shift: return "Shift"
        case .capsLock: return "Caps Lock"
        }
    }

    var symbol: String {
        switch self {
        case .shift: return "shift.fill"
        case .capsLock: return "capslock.fill"
        }
    }

    var flag: NSEvent.ModifierFlags {
        switch self {
        case .shift: return .shift
        case .capsLock: return .capsLock
        }
    }

    var effectIndex: Float {
        switch self {
        case .shift: return 3
        case .capsLock: return 4
        }
    }

    var loopDuration: TimeInterval {
        switch self {
        case .shift: return 1.35
        case .capsLock: return 2.6
        }
    }

    static func active(in flags: NSEvent.ModifierFlags, enabled: Set<Self>) -> Self? {
        allCases.first { enabled.contains($0) && flags.contains($0.flag) }
    }
}

struct NotchPreferences: Codable {
    var isEnabled = false
    var style: NotchStyle = .classic
    var displayMode: NotchDisplayMode = .one
    var singleDisplay: String?
    var selectedDisplays: Set<String> = []
    var shortcuts = Set(NotchShortcut.allCases)
    private var modifierAnimations: Set<NotchModifier>?

    var modifiers: Set<NotchModifier> {
        get { modifierAnimations ?? Set(NotchModifier.allCases) }
        set { modifierAnimations = newValue }
    }
}

struct NotchDisplay: Identifiable, Equatable {
    let id: String
    let name: String
    let isPrimary: Bool
}

@MainActor
final class NotchAnimationState: ObservableObject {
    enum Effect: Equatable {
        case shortcut(NotchShortcut)
        case modifier(NotchModifier)

        var effectIndex: Float {
            switch self {
            case .shortcut(let shortcut): return shortcut.effectIndex
            case .modifier(let modifier): return modifier.effectIndex
            }
        }
    }

    struct Playback {
        let effect: Effect
        let startedAt = Date()

        func progress(at date: Date) -> Double {
            let elapsed = max(0, date.timeIntervalSince(startedAt))
            switch effect {
            case .shortcut:
                return min(1, elapsed / NotchAnimationState.duration)
            case .modifier(let modifier):
                return elapsed.truncatingRemainder(dividingBy: modifier.loopDuration) / modifier.loopDuration
            }
        }
    }

    nonisolated static let duration: TimeInterval = 1.15

    @Published private(set) var pulse: Playback?
    @Published private(set) var heldEffect: Playback?
    private var clearTask: Task<Void, Never>?

    var current: Playback? { pulse ?? heldEffect }

    func play(_ shortcut: NotchShortcut) {
        play(.shortcut(shortcut), duration: Self.duration)
    }

    func preview(_ modifier: NotchModifier) {
        play(.modifier(modifier), duration: modifier.loopDuration)
    }

    func hold(_ modifier: NotchModifier?) {
        let effect = modifier.map(Effect.modifier)
        guard heldEffect?.effect != effect else { return }
        heldEffect = effect.map { Playback(effect: $0) }
    }

    private func play(_ effect: Effect, duration: TimeInterval) {
        clearTask?.cancel()
        pulse = Playback(effect: effect)
        clearTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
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
    private var modifierTask: Task<Void, Never>?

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
            let hardwareCutout: CGFloat
            if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea,
               !left.isEmpty, !right.isEmpty {
                hardwareCutout = max(0, right.minX - left.maxX)
            } else {
                hardwareCutout = 0
            }
            let inset = hardwareCutout > 0 ? screen.safeAreaInsets.top : 0
            let width = inset > 0 ? max(style.size.width, hardwareCutout + 18) : style.size.width
            let size = CGSize(width: width, height: style.size.height + inset)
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
        updateModifierTracking()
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

    private func updateModifierTracking() {
        guard !panels.isEmpty, !preferences.modifiers.isEmpty else {
            modifierTask?.cancel()
            modifierTask = nil
            animation.hold(nil)
            return
        }

        sampleModifiers()
        guard modifierTask == nil else { return }
        // Read aggregate modifier state so a missed key release cannot leave the overlay active.
        modifierTask = Task { [weak self] in
            while !Task.isCancelled, self != nil {
                try? await Task.sleep(for: .milliseconds(50), tolerance: .milliseconds(10))
                guard !Task.isCancelled else { return }
                self?.sampleModifiers()
            }
        }
    }

    private func sampleModifiers() {
        animation.hold(NotchModifier.active(in: NSEvent.modifierFlags, enabled: preferences.modifiers))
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
