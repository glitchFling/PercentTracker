import Foundation

enum BarStyle: String, CaseIterable, Identifiable, Codable {
    case linear, circular, chunky, capsuleStack
    case gradientWave, dashedSegments, battery, radialGauge, liquidFill, minimalLine, retroLCD

    var id: String { rawValue }

    var label: String {
        switch self {
        case .linear: return "Linear"
        case .circular: return "Circular"
        case .chunky: return "Chunky"
        case .capsuleStack: return "Capsule Stack"
        case .gradientWave: return "Gradient Wave"
        case .dashedSegments: return "Dashed Segments"
        case .battery: return "Battery"
        case .radialGauge: return "Radial Gauge"
        case .liquidFill: return "Liquid Fill"
        case .minimalLine: return "Minimal Line"
        case .retroLCD: return "Retro LCD"
        }
    }
}
