import Foundation
import SwiftUI
import Combine
import UserNotifications

enum BarStyle: String, CaseIterable, Identifiable, Codable {
    case linear, circular, chunky, capsuleStack
    var id: String { rawValue }
    var label: String {
        switch self {
        case .linear: return "Linear"
        case .circular: return "Circular"
        case .chunky: return "Chunky"
        case .capsuleStack: return "Capsule Stack"
        }
    }
}

final class ProgressStore: ObservableObject {
    static let shared = ProgressStore()

    // MARK: Published state
    @Published var percent: Double = 0
    @Published var lastUpdated: Date?
    @Published var lastError: String?
    @Published var fileDisplayName: String = "No file selected"

    // MARK: Settings (persisted)
    @Published var barStyle: BarStyle = .linear { didSet { save() } }
    @Published var barColorHex: String = "#34C759" { didSet { save() } }
    @Published var pollIntervalSeconds: Double = 30 { didSet { save(); restartTimer() } }
    @Published var notifyAt100: Bool = true { didSet { save() } }

    var barColor: Color { Color(hex: barColorHex) }

    private var bookmarkData: Data?
    private var timer: Timer?
    private var hasFiredNotificationForCurrentReading = false
    private let defaults = UserDefaults.standard

    private init() {
        load()
    }

    // MARK: File selection

    func selectFile(url: URL) {
        guard url.startAccessingSecurityScopedResource() else {
            lastError = "Couldn't get permission for that file."
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let bookmark = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            self.bookmarkData = bookmark
            self.fileDisplayName = url.lastPathComponent
            defaults.set(bookmark, forKey: "fileBookmark")
            defaults.set(url.lastPathComponent, forKey: "fileDisplayName")
            readNow()
        } catch {
            lastError = "Bookmark failed: \(error.localizedDescription)"
        }
    }

    // MARK: Polling

    func start() {
        requestNotificationPermissionIfNeeded()
        restartTimer()
        readNow()
    }

    private func restartTimer() {
        timer?.invalidate()
        guard bookmarkData != nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: pollIntervalSeconds, repeats: true) { [weak self] _ in
            self?.readNow()
        }
    }

    func readNow() {
        guard let bookmarkData else { return }
        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            guard url.startAccessingSecurityScopedResource() else {
                lastError = "Lost access to file — reselect it."
                return
            }
            defer { url.stopAccessingSecurityScopedResource() }

            let raw = try String(contentsOf: url, encoding: .utf8)
            let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "%", with: "")
            guard let value = Double(cleaned) else {
                lastError = "File doesn't contain a plain number."
                return
            }
            let clamped = max(0, min(100, value))
            lastError = nil
            lastUpdated = Date()
            if clamped != percent {
                percent = clamped
            }
            if clamped >= 100 {
                fireCompletionNotificationIfNeeded()
            } else {
                hasFiredNotificationForCurrentReading = false
            }
        } catch {
            lastError = "Read failed: \(error.localizedDescription)"
        }
    }

    // MARK: Notifications

    private func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func fireCompletionNotificationIfNeeded() {
        guard notifyAt100, !hasFiredNotificationForCurrentReading else { return }
        hasFiredNotificationForCurrentReading = true
        let content = UNMutableNotificationContent()
        content.title = "100% reached 🎉"
        content.body = "\(fileDisplayName) just hit 100%."
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: Persistence

    private func save() {
        defaults.set(barStyle.rawValue, forKey: "barStyle")
        defaults.set(barColorHex, forKey: "barColorHex")
        defaults.set(pollIntervalSeconds, forKey: "pollIntervalSeconds")
        defaults.set(notifyAt100, forKey: "notifyAt100")
    }

    private func load() {
        if let raw = defaults.string(forKey: "barStyle"), let style = BarStyle(rawValue: raw) {
            barStyle = style
        }
        if let hex = defaults.string(forKey: "barColorHex") {
            barColorHex = hex
        }
        let interval = defaults.double(forKey: "pollIntervalSeconds")
        pollIntervalSeconds = interval > 0 ? interval : 30
        notifyAt100 = defaults.object(forKey: "notifyAt100") as? Bool ?? true
        bookmarkData = defaults.data(forKey: "fileBookmark")
        fileDisplayName = defaults.string(forKey: "fileDisplayName") ?? "No file selected"
    }
}

extension Color {
    init(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgb)
        let r = Double((rgb & 0xFF0000) >> 16) / 255
        let g = Double((rgb & 0x00FF00) >> 8) / 255
        let b = Double(rgb & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
