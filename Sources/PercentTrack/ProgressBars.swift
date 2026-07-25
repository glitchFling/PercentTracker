import SwiftUI

struct StyledProgressBar: View {
    let style: BarStyle
    let percent: Double // 0...100
    let color: Color

    var body: some View {
        switch style {
        case .linear: LinearBar(percent: percent, color: color)
        case .circular: CircularBar(percent: percent, color: color)
        case .chunky: ChunkyBar(percent: percent, color: color)
        case .capsuleStack: CapsuleStackBar(percent: percent, color: color)
        case .gradientWave: GradientWaveBar(percent: percent, color: color)
        case .dashedSegments: DashedSegmentsBar(percent: percent, color: color)
        case .battery: BatteryBar(percent: percent, color: color)
        case .radialGauge: RadialGaugeBar(percent: percent, color: color)
        case .liquidFill: LiquidFillBar(percent: percent, color: color)
        case .minimalLine: MinimalLineBar(percent: percent, color: color)
        case .retroLCD: RetroLCDBar(percent: percent, color: color)
        }
    }
}

private struct LinearBar: View {
    let percent: Double
    let color: Color
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.gray.opacity(0.2))
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(percent / 100))
                    .animation(.easeOut(duration: 0.4), value: percent)
            }
        }
        .frame(height: 22)
    }
}

private struct CircularBar: View {
    let percent: Double
    let color: Color
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.gray.opacity(0.2), lineWidth: 16)
            Circle()
                .trim(from: 0, to: CGFloat(percent / 100))
                .stroke(color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: percent)
            Text("\(Int(percent))%")
                .font(.title.bold())
        }
        .frame(width: 180, height: 180)
    }
}

private struct ChunkyBar: View {
    let percent: Double
    let color: Color
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.gray.opacity(0.15))
                RoundedRectangle(cornerRadius: 10)
                    .fill(color.gradient)
                    .frame(width: geo.size.width * CGFloat(percent / 100))
                    .animation(.easeOut(duration: 0.4), value: percent)
                Text("\(Int(percent))%")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.leading, 10)
            }
        }
        .frame(height: 40)
    }
}

private struct CapsuleStackBar: View {
    let percent: Double
    let color: Color
    private let segments = 10
    var body: some View {
        let filled = Int((percent / 100) * Double(segments))
        HStack(spacing: 4) {
            ForEach(0..<segments, id: \.self) { i in
                Capsule()
                    .fill(i < filled ? color : Color.gray.opacity(0.2))
                    .frame(height: 24)
                    .animation(.easeOut(duration: 0.3), value: percent)
            }
        }
    }
}

private struct GradientWaveBar: View {
    let percent: Double
    let color: Color
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.gray.opacity(0.15))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.5), color, color.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geo.size.width * CGFloat(percent / 100))
                    .animation(.easeOut(duration: 0.4), value: percent)
            }
        }
        .frame(height: 22)
    }
}

private struct DashedSegmentsBar: View {
    let percent: Double
    let color: Color
    private let segments = 24
    var body: some View {
        let filled = Int((percent / 100) * Double(segments))
        HStack(spacing: 3) {
            ForEach(0..<segments, id: \.self) { i in
                Rectangle()
                    .fill(i < filled ? color : Color.gray.opacity(0.2))
                    .frame(width: 4, height: 20)
                    .animation(.easeOut(duration: 0.25), value: percent)
            }
        }
    }
}

private struct BatteryBar: View {
    let percent: Double
    let color: Color
    var body: some View {
        HStack(spacing: 3) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.gray.opacity(0.4), lineWidth: 2)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .padding(3)
                        .frame(width: max(0, geo.size.width * CGFloat(percent / 100)))
                        .animation(.easeOut(duration: 0.4), value: percent)
                }
            }
            .frame(height: 36)
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.gray.opacity(0.4))
                .frame(width: 4, height: 14)
        }
    }
}

private struct RadialGaugeBar: View {
    let percent: Double
    let color: Color
    private let startAngle = 135.0
    private let sweep = 270.0
    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: sweep / 360)
                .stroke(Color.gray.opacity(0.2), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(startAngle))
            Circle()
                .trim(from: 0, to: (percent / 100) * (sweep / 360))
                .stroke(color, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(startAngle))
                .animation(.easeOut(duration: 0.4), value: percent)
            Text("\(Int(percent))%")
                .font(.title2.bold())
        }
        .frame(width: 170, height: 170)
    }
}

private struct LiquidFillBar: View {
    let percent: Double
    let color: Color
    var body: some View {
        ZStack {
            Circle().stroke(Color.gray.opacity(0.2), lineWidth: 2)
            GeometryReader { geo in
                let fillHeight = geo.size.height * CGFloat(percent / 100)
                Rectangle()
                    .fill(color.opacity(0.85))
                    .frame(height: fillHeight)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .clipShape(Circle())
                    .animation(.easeOut(duration: 0.5), value: percent)
            }
            Text("\(Int(percent))%")
                .font(.title2.bold())
                .foregroundStyle(percent > 55 ? .white : .primary)
        }
        .frame(width: 170, height: 170)
    }
}

private struct MinimalLineBar: View {
    let percent: Double
    let color: Color
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Color.gray.opacity(0.15)).frame(height: 2)
                Rectangle()
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(percent / 100), height: 2)
                    .animation(.easeOut(duration: 0.4), value: percent)
            }
        }
        .frame(height: 2)
    }
}

private struct RetroLCDBar: View {
    let percent: Double
    let color: Color
    private let segments = 20
    var body: some View {
        let filled = Int((percent / 100) * Double(segments))
        VStack(spacing: 6) {
            HStack(spacing: 2) {
                ForEach(0..<segments, id: \.self) { i in
                    Rectangle()
                        .fill(i < filled ? color : color.opacity(0.12))
                        .frame(width: 10, height: 22)
                }
            }
            .padding(6)
            .background(Color.black)
            .cornerRadius(4)
            Text(String(format: "%02d%%", Int(percent)))
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(color)
        }
    }
}
