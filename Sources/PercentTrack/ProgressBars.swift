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
