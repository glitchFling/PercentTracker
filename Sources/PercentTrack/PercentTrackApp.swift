import SwiftUI
import BackgroundTasks
import UserNotifications

@main
struct PercentTrackApp: App {
    @StateObject private var store = ProgressStore.shared

    init() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: "com.glitch.percenttrack.refresh",
            using: nil
        ) { task in
            BackgroundRefresh.handle(task: task as! BGAppRefreshTask, store: ProgressStore.shared)
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onAppear {
                    store.start()
                    BackgroundRefresh.schedule()
                }
        }
    }
}
