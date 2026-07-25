import Foundation
import SwiftUI
import Combine
import UserNotifications

final class ProgressStore: ObservableObject {
    static let shared = ProgressStore()

    // MARK: Published state
    @Published var percent: Double = 0
    @Published var lastUpdated: Date?
    @Published var lastError: String?
    @Published var fileDisplayName: String = "No file selected"
    @Published var estimatedSecondsRemaining: Double?

    // MARK: Settings (persisted)
    @Published var barStyle: BarStyle = .linear { didSet { save() } }
    @Published var barColorHex: String = "#34C759" { didSet { save() } }
    @Published var pollIntervalSeconds: Double = 30 { didSet { save(); restartTimer() } }
    @Published var notifyAt100: Bool = true { didSet { save() } }
    @Published var autoRefreshEnabled: Bool = true { didSet { save(); restartTimer() } }

    var barColor: Color { Color(hex: barColorHex) }

    private var bookmarkData: Data?
    private var timer: Timer?
    private var hasFiredNotificationForCurrentReading = false
    private let defaults = UserDefaults.standard
    private var previousReading: (percent: Double, date: Date)?
    private var smoothedRatePerSecond: Double? // percent per second, exponentially smoothed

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
        guard autoRefreshEnabled, bookmarkData != nil else { return }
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
            updateEstimate(newPercent: clamped, at: Date())
            if clamped != percent {
                percent = clamped
            }
            if clamped >= 100 {
                LiveActivityManager.end(finalPercent: clamped, colorHex: barColorHex)
            } else {
                LiveActivityManager.start(fileDisplayName: fileDisplayName, percent: clamped, colorHex: barColorHex, eta: estimatedSecondsRemaining)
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

    // MARK: Estimate

    /// Rough, not-perfect: smooths the rate of change between readings and
    /// projects it forward to 100%. Resets whenever progress goes backward
    /// or stalls, and hides itself when there isn't enough signal yet.
    private func updateEstimate(newPercent: Double, at date: Date) {
        defer { previousReading = (newPercent, date) }

        guard let previous = previousReading else {
            estimatedSecondsRemaining = nil
            return
        }
        let deltaTime = date.timeIntervalSince(previous.date)
        let deltaPercent = newPercent - previous.percent

        guard deltaTime > 0 else { return }

        guard deltaPercent > 0 else {
            // No forward progress since last read — don't guess.
            estimatedSecondsRemaining = nil
            smoothedRatePerSecond = nil
            return
        }

        let instantRate = deltaPercent / deltaTime
        let alpha = 0.4 // smoothing factor — favors recent rate but isn't jumpy
        let rate = smoothedRatePerSecond.map { $0 * (1 - alpha) + instantRate * alpha } ?? instantRate
        smoothedRatePerSecond = rate

        if rate > 0, newPercent < 100 {
            estimatedSecondsRemaining = (100 - newPercent) / rate
        } else {
            estimatedSecondsRemaining = newPercent >= 100 ? 0 : nil
        }
    }

    // MARK: Persistence

    private func save() {
        defaults.set(barStyle.rawValue, forKey: "barStyle")
        defaults.set(barColorHex, forKey: "barColorHex")
        defaults.set(pollIntervalSeconds, forKey: "pollIntervalSeconds")
        defaults.set(notifyAt100, forKey: "notifyAt100")
        defaults.set(autoRefreshEnabled, forKey: "autoRefreshEnabled")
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
        autoRefreshEnabled = defaults.object(forKey: "autoRefreshEnabled") as? Bool ?? true
        bookmarkData = defaults.data(forKey: "fileBookmark")
        fileDisplayName = defaults.string(forKey: "fileDisplayName") ?? "No file selected"
    }
}
