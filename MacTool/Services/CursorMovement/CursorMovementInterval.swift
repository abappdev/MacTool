import Foundation

/// Supported nudge intervals for the Cursor Movement feature.
enum CursorMovementInterval: String, CaseIterable, Identifiable, Codable {
    case off
    case every30Seconds
    case every1Minute
    case every2Minutes
    case every5Minutes
    case every10Minutes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Off"
        case .every30Seconds: return "Every 30 seconds"
        case .every1Minute: return "Every 1 minute"
        case .every2Minutes: return "Every 2 minutes"
        case .every5Minutes: return "Every 5 minutes"
        case .every10Minutes: return "Every 10 minutes"
        }
    }

    /// `nil` means the scheduler should be stopped.
    var timeInterval: TimeInterval? {
        switch self {
        case .off: return nil
        case .every30Seconds: return 30
        case .every1Minute: return 60
        case .every2Minutes: return 120
        case .every5Minutes: return 300
        case .every10Minutes: return 600
        }
    }

    var isActive: Bool { timeInterval != nil }
}
