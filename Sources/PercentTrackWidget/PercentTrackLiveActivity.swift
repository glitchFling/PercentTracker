import ActivityKit
import WidgetKit
import SwiftUI

struct PercentTrackLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PercentTrackAttributes.self) { context in
            LockScreenView(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.85))
                .activitySystemActionForegroundColor(.white)

        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text("\(Int(context.state.percent))%")
                        .font(.title2.bold())
                        .foregroundStyle(Color(hex: context.state.barColorHex))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let eta = context.state.estimatedSecondsRemaining, eta > 0 {
                        Text(shortDuration(eta))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(value: context.state.percent, total: 100)
                        .tint(Color(hex: context.state.barColorHex))
                    Text(context.state.stageDescription ?? context.attributes.fileDisplayName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } compactLeading: {
                Text("\(Int(context.state.percent))%")
                    .font(.caption2.bold())
                    .foregroundStyle(Color(hex: context.state.barColorHex))
            } compactTrailing: {
                ProgressView(value: context.state.percent, total: 100)
                    .tint(Color(hex: context.state.barColorHex))
                    .frame(width: 20)
            } minimal: {
                ProgressView(value: context.state.percent, total: 100)
                    .tint(Color(hex: context.state.barColorHex))
            }
        }
    }
}

private struct LockScreenView: View {
    let attributes: PercentTrackAttributes
    let state: PercentTrackAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(state.stageDescription ?? attributes.fileDisplayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Text("\(Int(state.percent))%")
                    .font(.headline)
                    .foregroundStyle(Color(hex: state.barColorHex))
            }
            ProgressView(value: state.percent, total: 100)
                .tint(Color(hex: state.barColorHex))
            if let eta = state.estimatedSecondsRemaining, eta > 0 {
                Text("~\(shortDuration(eta)) remaining")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .foregroundStyle(.white)
    }
}

private func shortDuration(_ seconds: Double) -> String {
    let formatter = DateComponentsFormatter()
    formatter.allowedUnits = seconds < 60 ? [.second] : (seconds < 3600 ? [.minute] : [.hour, .minute])
    formatter.unitsStyle = .abbreviated
    formatter.maximumUnitCount = 1
    return formatter.string(from: seconds) ?? "\(Int(seconds))s"
}
