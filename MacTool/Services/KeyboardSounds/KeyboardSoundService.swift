import AppKit
import AVFoundation
import Combine

enum KeyboardSwitchSound: String, CaseIterable, Identifiable {
    case red
    case blue
    case brown

    var id: Self { self }

    var title: String {
        switch self {
        case .red: return "Red · Linear"
        case .blue: return "Blue · Clicky"
        case .brown: return "Brown · Tactile"
        }
    }

    private struct Strike {
        let delay: Double
        let pitch: Double
        let decay: Double
        let level: Double
        let noise: Double
    }

    private var strikes: [Strike] {
        switch self {
        case .red:
            return [Strike(delay: 0, pitch: 520, decay: 0.014, level: 0.48, noise: 0.24)]
        case .blue:
            return [
                Strike(delay: 0, pitch: 2_750, decay: 0.006, level: 0.48, noise: 0.42),
                Strike(delay: 0.009, pitch: 760, decay: 0.012, level: 0.33, noise: 0.30)
            ]
        case .brown:
            return [
                Strike(delay: 0, pitch: 970, decay: 0.009, level: 0.25, noise: 0.28),
                Strike(delay: 0.006, pitch: 620, decay: 0.015, level: 0.39, noise: 0.31)
            ]
        }
    }

    func audioData(semiSilent: Bool) -> Data {
        let sampleRate: UInt32 = 44_100
        let frameCount = Int(Double(sampleRate) * 0.11)
        let byteCount = UInt32(frameCount * MemoryLayout<Int16>.size)
        var wave = Data("RIFF".utf8)
        wave.appendLittleEndian(36 + byteCount)
        wave.append(contentsOf: "WAVEfmt ".utf8)
        wave.appendLittleEndian(UInt32(16))
        wave.appendLittleEndian(UInt16(1)) // Linear PCM
        wave.appendLittleEndian(UInt16(1)) // Mono
        wave.appendLittleEndian(sampleRate)
        wave.appendLittleEndian(sampleRate * 2)
        wave.appendLittleEndian(UInt16(2)) // Bytes per frame
        wave.appendLittleEndian(UInt16(16))
        wave.append(contentsOf: "data".utf8)
        wave.appendLittleEndian(byteCount)

        let strikes = self.strikes
        let damping = semiSilent ? 0.56 : 1.0
        let pitchScale = semiSilent ? 0.78 : 1.0
        let outputLevel = semiSilent ? 0.36 : 0.75
        var random: UInt32 = 0x91B3C2D7
        var smoothedNoise = 0.0

        for frame in 0..<frameCount {
            let time = Double(frame) / Double(sampleRate)
            random = random &* 1_664_525 &+ 1_013_904_223
            let noise = Double(random >> 8) / Double(1 << 23) - 1
            smoothedNoise += (noise - smoothedNoise) * 0.33
            let texture = semiSilent ? smoothedNoise : noise

            var sample = 0.0
            for strike in strikes where time >= strike.delay {
                let elapsed = time - strike.delay
                let phase = elapsed * strike.pitch * pitchScale * 2 * .pi
                let vibration = sin(phase) + 0.28 * sin(phase * 1.71)
                let envelope = min(1, elapsed / 0.00065) * exp(-elapsed / (strike.decay * damping))
                sample += (vibration * (1 - strike.noise) + texture * strike.noise) * envelope * strike.level
            }
            wave.appendLittleEndian(Int16(clamping: Int(sample * outputLevel * Double(Int16.max))))
        }
        return wave
    }
}

private extension Data {
    mutating func appendLittleEndian<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { append(contentsOf: $0) }
    }
}

@MainActor
final class KeyboardSoundService: ObservableObject {
    @Published var isEnabled: Bool {
        didSet {
            settings.keyboardSoundEnabled = isEnabled
            updateMonitors()
            if !isEnabled { stopPlayback() }
        }
    }

    @Published var switchSound: KeyboardSwitchSound {
        didSet {
            settings.keyboardSoundStyleRaw = switchSound.rawValue
            stopPlayback()
        }
    }

    @Published var isSemiSilent: Bool {
        didSet {
            settings.keyboardSoundSemiSilent = isSemiSilent
            stopPlayback()
        }
    }

    private let settings: SettingsStoring
    private var isStarted = false
    private var canMonitorGlobally = false
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var players: [AVAudioPlayer] = []
    private var nextVoice = 0

    init(settings: SettingsStoring) {
        self.settings = settings
        isEnabled = settings.keyboardSoundEnabled
        switchSound = KeyboardSwitchSound(rawValue: settings.keyboardSoundStyleRaw) ?? .red
        isSemiSilent = settings.keyboardSoundSemiSilent
    }

    func start() {
        isStarted = true
        updateMonitors()
    }

    func stop() {
        isStarted = false
        updateMonitors()
        stopPlayback()
    }

    func refreshPermission(isTrusted: Bool) {
        canMonitorGlobally = isTrusted
        updateMonitors()
    }

    func playClick() {
        if players.isEmpty {
            let data = switchSound.audioData(semiSilent: isSemiSilent)
            players = (0..<4).compactMap { _ in
                guard let player = try? AVAudioPlayer(data: data), player.prepareToPlay() else { return nil }
                return player
            }
        }

        guard !players.isEmpty else { return }

        let player = players[nextVoice]
        nextVoice = (nextVoice + 1) % players.count
        player.currentTime = 0
        player.play()
    }

    private func stopPlayback() {
        players.forEach { $0.stop() }
        players.removeAll()
        nextVoice = 0
    }

    private func updateMonitors() {
        let shouldMonitor = isStarted && isEnabled
        if shouldMonitor, localMonitor == nil {
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                if !event.isARepeat {
                    self?.playClick()
                }
                return event
            }
        } else if !shouldMonitor, let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }

        if shouldMonitor, canMonitorGlobally, globalMonitor == nil {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
                if !event.isARepeat {
                    self?.playClick()
                }
            }
        } else if (!shouldMonitor || !canMonitorGlobally), let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
    }
}
