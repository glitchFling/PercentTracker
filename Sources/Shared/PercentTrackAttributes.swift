import Foundation
import ActivityKit

struct PercentTrackAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var percent: Double
        var barColorHex: String
        var estimatedSecondsRemaining: Double?
        var lastUpdated: Date
        var stageDescription: String?
    }

    var fileDisplayName: String
}
