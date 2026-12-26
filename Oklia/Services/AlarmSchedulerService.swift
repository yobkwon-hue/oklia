import Foundation
import UserNotifications
#if canImport(AlarmKit)
import AlarmKit
#endif

@MainActor
final class AlarmSchedulerService: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published private(set) var notificationsAuthorized: Bool = false
    var onAlarmNotificationOpened: ((UUID?) -> Void)?
    var onRecheckNotificationOpened: (() -> Void)?

    private let alarmCategoryID = "OKLIA_WAKE_MISSION"
    private let recheckCategoryID = "OKLIA_WAKE_RECHECK"

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        registerCategories()
        Task {
            await refreshAuthorizationStatus()
        }
    }

    func requestPermissions() async {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        notificationsAuthorized = granted

        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            _ = try? await AlarmManager.shared.requestAuthorization()
        }
        #endif
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationsAuthorized = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
    }

    /// Schedules stacked 30-second Time-Sensitive notification bursts within Apple's 64-notification ceiling.
    func syncScheduledAlarms(_ alarms: [WakeAlarm]) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let alarmIDsToCancel = pending
            .map(\.identifier)
            .filter { $0.hasPrefix("oklia.alarm.") }
        center.removePendingNotificationRequests(withIdentifiers: alarmIDsToCancel)

        let enabledAlarms = alarms.filter(\.isEnabled)
        guard !enabledAlarms.isEmpty else { return }

        // Reserve 6 slots for T+5m Wake Recheck; distribute up to 56 slots across active alarms.
        let burstsPerAlarm = max(4, min(14, 56 / enabledAlarms.count))
        let now = Date()

        for alarm in enabledAlarms {
            guard let firstFire = alarm.nextTriggerDate(after: now) else { continue }
            for burstIdx in 0..<burstsPerAlarm {
                let fireDate = firstFire.addingTimeInterval(Double(burstIdx) * 26.0)
                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: fireDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)

                let content = UNMutableNotificationContent()
                content.title = L10n.alarmNotifTitle
                content.body = L10n.alarmNotifBody
                content.categoryIdentifier = alarmCategoryID
                content.userInfo = ["alarmID": alarm.id.uuidString]
                content.sound = UNNotificationSound(named: UNNotificationSoundName("oklia_braun_pulse.wav"))
                content.interruptionLevel = .timeSensitive

                let identifier = "oklia.alarm.\(alarm.id.uuidString).\(burstIdx)"
                let req = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
                try? await center.add(req)
            }
        }
    }

    func scheduleWakeRecheck(afterMinutes minutes: Int = 5) async {
        await cancelWakeRecheck()
        let center = UNUserNotificationCenter.current()
        let baseDate = Date().addingTimeInterval(Double(minutes * 60))

        for idx in 0..<3 {
            let fireDate = baseDate.addingTimeInterval(Double(idx) * 30.0)
            let interval = max(1.0, fireDate.timeIntervalSinceNow)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)

            let content = UNMutableNotificationContent()
            content.title = L10n.recheckNotifTitle
            content.body = idx == 0 ? L10n.recheckNotifBody : L10n.alarmNotifBody
            content.categoryIdentifier = recheckCategoryID
            content.sound = UNNotificationSound(
                named: UNNotificationSoundName(idx == 0 ? "oklia_recheck_ping.wav" : "oklia_braun_pulse.wav")
            )
            content.interruptionLevel = .timeSensitive

            let req = UNNotificationRequest(identifier: "oklia.recheck.\(idx)", content: content, trigger: trigger)
            try? await center.add(req)
        }
    }

    func cancelWakeRecheck() async {
        let ids = (0..<4).map { "oklia.recheck.\($0)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ids)
    }

    private func registerCategories() {
        let alarmCat = UNNotificationCategory(identifier: alarmCategoryID, actions: [], intentIdentifiers: [], options: [.customDismissAction])
        let recheckCat = UNNotificationCategory(identifier: recheckCategoryID, actions: [], intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([alarmCat, recheckCat])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let cat = notification.request.content.categoryIdentifier
        let alarmStr = notification.request.content.userInfo["alarmID"] as? String
        Task { @MainActor in
            if cat == self.recheckCategoryID {
                self.onRecheckNotificationOpened?()
            } else if cat == self.alarmCategoryID {
                self.onAlarmNotificationOpened?(alarmStr.flatMap(UUID.init(uuidString:)))
            }
        }
        completionHandler([.banner, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let cat = response.notification.request.content.categoryIdentifier
        let alarmStr = response.notification.request.content.userInfo["alarmID"] as? String
        Task { @MainActor in
            if cat == self.recheckCategoryID {
                self.onRecheckNotificationOpened?()
            } else {
                self.onAlarmNotificationOpened?(alarmStr.flatMap(UUID.init(uuidString:)))
            }
        }
        completionHandler()
    }
}
