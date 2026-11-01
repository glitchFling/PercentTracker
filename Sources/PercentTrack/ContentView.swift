import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var store: ProgressStore
    @State private var showingImporter = false
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                VStack(spacing: 10) {
                    StyledProgressBar(style: store.barStyle, percent: store.percent, color: store.barColor)
                        .padding(.horizontal, store.barStyle == .circular ? 0 : 24)

                    // Circular style already shows its own percentage in the center.
                    if store.barStyle != .circular {
                        Text("\(Int(store.percent))%")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(store.barColor)
                    }

                    if let eta = store.estimatedSecondsRemaining, eta > 0 {
                        Text("~\(formatted(eta)) remaining")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let description = store.currentStageDescription {
                        Text(description)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        if let stage = store.currentStageNumber, let total = store.totalStages {
                            Text("Stage \(stage) of \(total)")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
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
                switch result {
                case .success(let urls):
                    guard let url = urls.first else {
                        store.lastError = "No file was returned by the picker."
                        return
                    }
                    store.selectFile(url: url)
                case .failure(let error):
                    store.lastError = "File picker failed: \(error.localizedDescription)"
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
                    .environmentObject(store)
            }
        }
    }

    private func formatted(_ seconds: Double) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = seconds < 60 ? [.second] : (seconds < 3600 ? [.minute, .second] : [.hour, .minute])
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        return formatter.string(from: seconds) ?? "\(Int(seconds))s"
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: ProgressStore
    @Environment(\.dismiss) private var dismiss

    private let intervalOptions: [Double] = [5, 15, 30, 60, 300, 900]
    private let customSentinel: Double = -1

    @State private var isCustom = false
    @State private var customMillisecondsText = ""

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
                    Toggle("Auto-refresh", isOn: $store.autoRefreshEnabled)

                    if store.isLowBatteryOverrideActive {
                        Label("Battery below 20% — auto-refresh temporarily held to at least 30s", systemImage: "battery.25")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }

                    Picker("Check every", selection: Binding(
                        get: { isCustom ? customSentinel : store.pollIntervalSeconds },
                        set: { newValue in
                            if newValue == customSentinel {
                                isCustom = true
                                customMillisecondsText = String(Int(store.pollIntervalSeconds * 1000))
                            } else {
                                isCustom = false
                                store.pollIntervalSeconds = newValue
                            }
                        }
                    )) {
                        ForEach(intervalOptions, id: \.self) { seconds in
                            Text(label(for: seconds)).tag(seconds)
                        }
                        Text("Custom…").tag(customSentinel)
                    }
                    .disabled(!store.autoRefreshEnabled)

                    if isCustom {
                        HStack {
                            TextField("Milliseconds", text: $customMillisecondsText)
                                .keyboardType(.numberPad)
                                .onChange(of: customMillisecondsText) { _, newText in
                                    if let ms = Double(newText), ms >= 100 {
                                        store.pollIntervalSeconds = ms / 1000
                                    }
                                }
                            Text("ms")
                                .foregroundStyle(.secondary)
                        }
                        .disabled(!store.autoRefreshEnabled)

                        Text("Minimum 100ms. Very short intervals drain battery faster.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Notifications") {
                    Toggle("Notify when file hits 100%", isOn: $store.notifyAt100)
                }

                Section {
                    Text("The file is read locally on-device — no network needed. Foreground polling runs on the interval above. Background updates use iOS's best-effort BGTaskScheduler, which iOS may delay or skip depending on usage. The \"time remaining\" estimate is a rough projection based on recent progress — it isn't exact, especially early on or if progress is uneven.")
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
            .onAppear {
                isCustom = !intervalOptions.contains(store.pollIntervalSeconds)
                if isCustom {
                    customMillisecondsText = String(Int(store.pollIntervalSeconds * 1000))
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
