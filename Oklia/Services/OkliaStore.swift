import Foundation
import SwiftUI
import UIKit

@MainActor
final class OkliaStore: ObservableObject {
    @Published var alarms: [WakeAlarm] = [] {
        didSet { saveCodable(alarms, key: Keys.alarms) }
    }
    @Published var registeredTags: [RegisteredWakeTag] = [] {
        didSet { saveCodable(registeredTags, key: Keys.tags) }
    }
    @Published var ledger: WakeLedger = WakeLedger() {
        didSet { saveCodable(ledger, key: Keys.ledger) }
    }
    @Published var appearance: AppearancePreference = .darkroom {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance) }
    }
    @Published var hasCompletedOnboarding: Bool = false {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.onboarded) }
    }
    @Published var isWakeRecheckEnabled: Bool = false {
        didSet { UserDefaults.standard.set(isWakeRecheckEnabled, forKey: Keys.recheckEnabled) }
    }

    @Published var activeRingingAlarm: WakeAlarm?
    @Published var isShowingWakeRecheck: Bool = false
    @Published var isShowingPaywall: Bool = false
    @Published var lastMismatchBanner: Bool = false

    private enum Keys {
        static let alarms = "oklia.v1.alarms"
        static let tags = "oklia.v1.tags"
        static let ledger = "oklia.v1.ledger"
        static let appearance = "oklia.v1.appearance"
        static let onboarded = "oklia.v1.onboarded"
        static let recheckEnabled = "oklia.v1.recheck"
    }

    private var clockMonitorTimer: Timer?
    private var lastTriggeredMinuteStamp: String = ""

    let audioEngine = AlarmAudioEngine()
    let scheduler = AlarmSchedulerService()
    let nfcScanner = NFCTagScannerService()

    init() {
        alarms = Self.loadCodable([WakeAlarm].self, key: Keys.alarms) ?? WakeAlarm.defaultPresets()
        registeredTags = Self.loadCodable([RegisteredWakeTag].self, key: Keys.tags) ?? RegisteredWakeTag.defaultDemoTags()
        ledger = Self.loadCodable(WakeLedger.self, key: Keys.ledger) ?? WakeLedger()
        if let rawTheme = UserDefaults.standard.string(forKey: Keys.appearance),
           let parsed = AppearancePreference(rawValue: rawTheme) {
            appearance = parsed
        }
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Keys.onboarded)
        isWakeRecheckEnabled = UserDefaults.standard.bool(forKey: Keys.recheckEnabled)

        wireNotificationCallbacks()
        startForegroundMinuteMonitor()
        Task {
            await scheduler.syncScheduledAlarms(alarms)
        }
    }

    var palette: OkliaPalette {
        OkliaPalette(isDark: appearance == .darkroom)
    }

    var nextScheduledWakeTuple: (alarm: WakeAlarm, fireDate: Date)? {
        let now = Date()
        return alarms
            .compactMap { alarm -> (WakeAlarm, Date)? in
                guard let next = alarm.nextTriggerDate(after: now) else { return nil }
                return (alarm, next)
            }
            .min(by: { $0.1 < $1.1 })
    }

    func toggleTheme() {
        appearance = (appearance == .darkroom) ? .galleryLight : .darkroom
    }

    func upsertAlarm(_ alarm: WakeAlarm) {
        if let idx = alarms.firstIndex(where: { $0.id == alarm.id }) {
            alarms[idx] = alarm
        } else {
            alarms.append(alarm)
        }
        Task { await scheduler.syncScheduledAlarms(alarms) }
    }

    func deleteAlarm(id: UUID) {
        alarms.removeAll { $0.id == id }
        Task { await scheduler.syncScheduledAlarms(alarms) }
    }

    func toggleAlarmEnabled(id: UUID) {
        guard let idx = alarms.firstIndex(where: { $0.id == id }) else { return }
        alarms[idx].isEnabled.toggle()
        if !alarms[idx].isEnabled {
            alarms[idx].skipNextOccurrence = false
        }
        UISelectionFeedbackGenerator().selectionChanged()
        Task { await scheduler.syncScheduledAlarms(alarms) }
    }

    func toggleSkipOnce(id: UUID) {
        guard let idx = alarms.firstIndex(where: { $0.id == id }) else { return }
        alarms[idx].isEnabled = true
        alarms[idx].skipNextOccurrence.toggle()
        UISelectionFeedbackGenerator().selectionChanged()
        Task { await scheduler.syncScheduledAlarms(alarms) }
    }

    func registerTag(slot: WakeTagSlot, kind: MissionKind, rawPayload: String) {
        let digest = BarcodeNormalizer.hashPayload(rawPayload)
        let entry = RegisteredWakeTag(
            id: UUID(),
            slot: slot,
            kind: kind,
            sha256Hash: digest,
            shortPreview: BarcodeNormalizer.shortDigest(digest),
            updatedAt: Date()
        )
        if let idx = registeredTags.firstIndex(where: { $0.slot == slot }) {
            registeredTags[idx] = entry
        } else {
            registeredTags.append(entry)
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func triggerAlarmNow(_ alarm: WakeAlarm? = nil) {
        let target = alarm ?? nextScheduledWakeTuple?.alarm ?? alarms.first ?? WakeAlarm.defaultPresets()[0]
        isShowingWakeRecheck = false
        lastMismatchBanner = false
        activeRingingAlarm = target
        audioEngine.startAlarmLoop(ramp: target.rampDuration)
    }

    /// Matches scanned raw barcode or NFC UID against ANY registered wake tag (Primary, Wallet Backup, or Pro Extra).
    func verifyScannedPayload(_ rawPayload: String) -> Bool {
        let candidateHash = BarcodeNormalizer.hashPayload(rawPayload)
        if registeredTags.contains(where: { $0.sha256Hash == candidateHash }) {
            completeMissionCleanly()
            return true
        } else {
            lastMismatchBanner = true
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            return false
        }
    }

    func completeSimulatorRegisteredTagMatch() {
        completeMissionCleanly()
    }

    func completeMissionCleanly() {
        audioEngine.stopAlarm()
        let finishedAlarm = activeRingingAlarm
        activeRingingAlarm = nil
        lastMismatchBanner = false

        let stamp = Self.dayStamp(for: Date())
        if ledger.lastCompletedDayStamp != stamp {
            ledger.onTimeStreakDays += 1
            ledger.lastCompletedDayStamp = stamp
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        if let id = finishedAlarm?.id,
           let idx = alarms.firstIndex(where: { $0.id == id }),
           alarms[idx].skipNextOccurrence {
            alarms[idx].skipNextOccurrence = false
        }

        Task {
            await scheduler.syncScheduledAlarms(alarms)
            if isWakeRecheckEnabled {
                await scheduler.scheduleWakeRecheck(afterMinutes: 5)
                isShowingWakeRecheck = true
            }
        }
    }

    func completeEmergencySixtySecondHold() {
        audioEngine.stopAlarm()
        activeRingingAlarm = nil
        lastMismatchBanner = false
        ledger.emergencyHoldCount += 1
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        Task {
            await scheduler.syncScheduledAlarms(alarms)
        }
    }

    func confirmAwakeFromRecheck() {
        isShowingWakeRecheck = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        Task {
            await scheduler.cancelWakeRecheck()
        }
    }

    func escalateMissedRecheck() {
        isShowingWakeRecheck = false
        Task {
            await scheduler.cancelWakeRecheck()
        }
        triggerAlarmNow(nil)
    }

    private func wireNotificationCallbacks() {
        scheduler.onAlarmNotificationOpened = { [weak self] alarmID in
            guard let self else { return }
            let matched = self.alarms.first(where: { $0.id == alarmID })
            if self.activeRingingAlarm == nil {
                self.triggerAlarmNow(matched)
            }
        }
        scheduler.onRecheckNotificationOpened = { [weak self] in
            guard let self else { return }
            if self.activeRingingAlarm == nil {
                self.isShowingWakeRecheck = true
            }
        }
    }

    private func startForegroundMinuteMonitor() {
        clockMonitorTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkCurrentMinuteForDueAlarm()
            }
        }
    }

    private func checkCurrentMinuteForDueAlarm() {
        guard activeRingingAlarm == nil else { return }
        let now = Date()
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day, .weekday, .hour, .minute, .second], from: now)
        guard let hour = comps.hour, let minute = comps.minute, let weekday = comps.weekday, (comps.second ?? 0) < 12 else { return }
        let minuteStamp = "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)-\(hour):\(minute)"
        guard minuteStamp != lastTriggeredMinuteStamp else { return }

        for idx in alarms.indices {
            let alarm = alarms[idx]
            guard alarm.isEnabled,
                  alarm.hour == hour,
                  alarm.minute == minute,
                  alarm.schedule.calendarWeekdays.contains(weekday) else { continue }

            lastTriggeredMinuteStamp = minuteStamp
            if alarm.skipNextOccurrence {
                alarms[idx].skipNextOccurrence = false
                Task { await scheduler.syncScheduledAlarms(alarms) }
            } else {
                triggerAlarmNow(alarm)
            }
            break
        }
    }

    private static func dayStamp(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)"
    }

    private func saveCodable<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private static func loadCodable<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
