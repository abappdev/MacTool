import Foundation

/// Persists user preferences across launches.
/// Protocol seam enables unit tests without touching UserDefaults.
protocol SettingsStoring: AnyObject {
    var cursorMovementIntervalRaw: String { get set }
    var openAtLoginEnabled: Bool { get set }
    var mouseClickSoundEnabled: Bool { get set }
    var keyboardSoundEnabled: Bool { get set }
    var keyboardSoundStyleRaw: String { get set }
    var keyboardSoundSemiSilent: Bool { get set }
}

enum SettingsKey {
    static let cursorMovementInterval = "cursorMovementInterval"
    static let mouseClickSound = "mouseClickSoundEnabled"
    static let keyboardSoundEnabled = "keyboardSoundEnabled"
    static let keyboardSoundStyle = "keyboardSoundStyle"
    static let keyboardSoundSemiSilent = "keyboardSoundSemiSilent"
    static let openAtLogin = "openAtLoginEnabled"
}

final class UserDefaultsSettingsStore: SettingsStoring {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var cursorMovementIntervalRaw: String {
        get {
            defaults.string(forKey: SettingsKey.cursorMovementInterval)
                ?? CursorMovementInterval.off.rawValue
        }
        set {
            defaults.set(newValue, forKey: SettingsKey.cursorMovementInterval)
        }
    }

    var mouseClickSoundEnabled: Bool {
        get { defaults.bool(forKey: SettingsKey.mouseClickSound) }
        set { defaults.set(newValue, forKey: SettingsKey.mouseClickSound) }
    }

    var keyboardSoundEnabled: Bool {
        get { defaults.bool(forKey: SettingsKey.keyboardSoundEnabled) }
        set { defaults.set(newValue, forKey: SettingsKey.keyboardSoundEnabled) }
    }

    var keyboardSoundStyleRaw: String {
        get { defaults.string(forKey: SettingsKey.keyboardSoundStyle) ?? "" }
        set { defaults.set(newValue, forKey: SettingsKey.keyboardSoundStyle) }
    }

    var keyboardSoundSemiSilent: Bool {
        get { defaults.bool(forKey: SettingsKey.keyboardSoundSemiSilent) }
        set { defaults.set(newValue, forKey: SettingsKey.keyboardSoundSemiSilent) }
    }

    var openAtLoginEnabled: Bool {
        get { defaults.bool(forKey: SettingsKey.openAtLogin) }
        set { defaults.set(newValue, forKey: SettingsKey.openAtLogin) }
    }
}
