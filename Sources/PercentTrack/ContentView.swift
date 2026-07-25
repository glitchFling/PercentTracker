import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var store: ProgressStore
    @State private var showingImporter = false
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                StyledProgressBar(style: store.barStyle, percent: store.percent, color: store.barColor)
                    .padding(.horizontal, store.barStyle == .circular ? 0 : 24)
                    .padding(.top, 20)

                VStack(spacing: 4) {
                    Text(store.fileDisplayName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let updated = store.lastUpdated {
                        Text("Updated \(updated.formatted(date: .omitted, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    if let error = store.lastError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Button {
                    showingImporter = true
                } label: {
                    Label("Choose File", systemImage: "doc.badge.plus")
                }
                .buttonStyle(.borderedProminent)

                Button {
                    store.readNow()
                } label: {
                    Label("Refresh Now", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)

                Spacer()
            }
            .padding()
            .navigationTitle("PercentTrack")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.plainText, .text, .item],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    store.selectFile(url: url)
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
                    .environmentObject(store)
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: ProgressStore
    @Environment(\.dismiss) private var dismiss

    private let intervalOptions: [Double] = [5, 15, 30, 60, 300, 900]

    var body: some View {
        NavigationStack {
            Form {
                Section("Progress Bar Style") {
                    Picker("Style", selection: $store.barStyle) {
                        ForEach(BarStyle.allCases) { style in
                            Text(style.label).tag(style)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()

                    ColorPicker("Bar Color", selection: Binding(
                        get: { store.barColor },
                        set: { store.barColorHex = $0.toHex() }
                    ))
                }

                Section("Polling") {
                    Picker("Check every", selection: $store.pollIntervalSeconds) {
                        ForEach(intervalOptions, id: \.self) { seconds in
                            Text(label(for: seconds)).tag(seconds)
                        }
                    }
                }

                Section("Notifications") {
                    Toggle("Notify when file hits 100%", isOn: $store.notifyAt100)
                }

                Section {
                    Text("The file is read locally on-device — no network needed. Foreground polling runs on the interval above. Background updates use iOS's best-effort BGTaskScheduler, which iOS may delay or skip depending on usage.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func label(for seconds: Double) -> String {
        switch seconds {
        case 5: return "5 seconds"
        case 15: return "15 seconds"
        case 30: return "30 seconds"
        case 60: return "1 minute"
        case 300: return "5 minutes"
        case 900: return "15 minutes"
        default: return "\(Int(seconds))s"
        }
    }
}

extension Color {
    func toHex() -> String {
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}
