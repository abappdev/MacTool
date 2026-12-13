import AppKit
import Combine

/// Plays an optional sound for each mouse button press without changing the event.
@MainActor
final class MouseSoundService: ObservableObject {
    @Published private(set) var isEnabled: Bool

    private let settings: SettingsStoring
    private let sound = NSSound(named: NSSound.Name("Tink"))
    private var monitors: [Any] = []

    init(settings: SettingsStoring) {
        self.settings = settings
        isEnabled = settings.mouseClickSoundEnabled
    }

    func start() {
        guard isEnabled, monitors.isEmpty else { return }

        let buttons: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        let local = NSEvent.addLocalMonitorForEvents(matching: buttons) { [weak self] event in
            self?.playClick()
            return event
        }
        let global = NSEvent.addGlobalMonitorForEvents(matching: buttons) { [weak self] _ in
            self?.playClick()
        }
        monitors = [local, global].compactMap { $0 }
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        settings.mouseClickSoundEnabled = enabled

        if enabled {
            start()
        } else {
            stop()
        }
    }

    func stop() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
        sound?.stop()
    }

    func playClick() {
        guard let sound else { return }

        if sound.isPlaying {
            sound.stop()
        }
        sound.play()
    }
}
