import Foundation
import ActivityKit

enum LiveActivityManager {
    private static var currentActivity: Activity<PercentTrackAttributes>?

    static func start(fileDisplayName: String, percent: Double, colorHex: String, eta: Double?, stageDescription: String? = nil) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        // Already running — just update it instead of starting a duplicate.
        if let activity = currentActivity ?? Activity<PercentTrackAttributes>.activities.first {
            currentActivity = activity
            update(percent: percent, colorHex: colorHex, eta: eta, stageDescription: stageDescription)
            return
        }

        let attributes = PercentTrackAttributes(fileDisplayName: fileDisplayName)
        let state = PercentTrackAttributes.ContentState(
            percent: percent,
            barColorHex: colorHex,
            estimatedSecondsRemaining: eta,
            lastUpdated: Date(),
            stageDescription: stageDescription
        )
        do {
            currentActivity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil)
            )
        } catch {
            // Live Activities are best-effort; silently skip if the system declines.
        }
    }

    static func update(percent: Double, colorHex: String, eta: Double?, stageDescription: String? = nil) {
        guard let activity = currentActivity else { return }
        let state = PercentTrackAttributes.ContentState(
            percent: percent,
            barColorHex: colorHex,
            estimatedSecondsRemaining: eta,
            lastUpdated: Date(),
            stageDescription: stageDescription
        )
        Task {
            await activity.update(.init(state: state, staleDate: nil))
        }
    }

    static func end(finalPercent: Double, colorHex: String) {
        guard let activity = currentActivity else { return }
        let state = PercentTrackAttributes.ContentState(
            percent: finalPercent,
            barColorHex: colorHex,
            estimatedSecondsRemaining: 0,
            lastUpdated: Date(),
            stageDescription: nil
        )
        Task {
            await activity.end(.init(state: state, staleDate: nil), dismissalPolicy: .after(.now + 60))
        }
        currentActivity = nil
    }
}
