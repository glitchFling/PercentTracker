import Foundation
import BackgroundTasks

/// iOS gives no guaranteed background timer. This is best-effort: iOS decides
/// when (or whether) to actually run it based on usage patterns. The in-app
/// Timer in ProgressStore is what does the reliable work while the app is open;
/// this just gives a chance at picking up a 100% notification while backgrounded.
enum BackgroundRefresh {
    static let identifier = "com.glitch.percenttrack.refresh"

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: max(ProgressStore.shared.pollIntervalSeconds, 15 * 60))
        try? BGTaskScheduler.shared.submit(request)
    }

    static func handle(task: BGAppRefreshTask, store: ProgressStore) {
        schedule() // reschedule next one
        task.expirationHandler = { }
        store.readNow()
        task.setTaskCompleted(success: true)
    }
}
