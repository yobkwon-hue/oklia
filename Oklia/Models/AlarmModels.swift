import Foundation
import CryptoKit

enum MissionKind: String, Codable, CaseIterable, Identifiable {
    case barcode
    case nfc

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .barcode: return L10n.missionBarcode
        case .nfc: return L10n.missionNFC
        }
    }
}

enum RepeatSchedulePreset: String, Codable, CaseIterable, Identifiable {
    case everyday
    case weekdays
    case weekends

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .everyday: return L10n.scheduleEveryday
        case .weekdays: return L10n.scheduleWeekdays
        case .weekends: return L10n.scheduleWeekends
        }
    }

    /// Apple Calendar weekday integers: 1 = Sunday ... 7 = Saturday
    var calendarWeekdays: Set<Int> {
        switch self {
        case .everyday: return Set(1...7)
        case .weekdays: return [2, 3, 4, 5, 6]
        case .weekends: return [1, 7]
        }
    }
}

enum VolumeRampDuration: Int, Codable, CaseIterable, Identifiable {
    case instant = 0
    case thirtySeconds = 30
    case sixtySeconds = 60

    var id: Int { rawValue }

    var localizedTitle: String {
        switch self {
        case .instant: return L10n.rampInstant
        case .thirtySeconds: return L10n.ramp30s
        case .sixtySeconds: return L10n.ramp60s
        }
    }
}

enum WakeTagSlot: String, Codable, CaseIterable, Identifiable {
    case primary
    case walletBackup
    case extraPro

    var id: String { rawValue }

    var requiresPro: Bool {
        self == .extraPro
    }

    var localizedTitle: String {
        switch self {
        case .primary: return L10n.tagsPrimaryTitle
        case .walletBackup: return L10n.tagsBackupTitle
        case .extraPro: return L10n.tagsExtraTitle
        }
    }
}

struct RegisteredWakeTag: Codable, Identifiable, Equatable {
    var id: UUID
    var slot: WakeTagSlot
    var kind: MissionKind
    var sha256Hash: String
    var shortPreview: String
    var updatedAt: Date

    static func defaultDemoTags() -> [RegisteredWakeTag] {
        let pHash = BarcodeNormalizer.hashPayload("0885123456789")
        let bHash = BarcodeNormalizer.hashPayload("NFC-WALLET-BACKUP-01")
        return [
            RegisteredWakeTag(
                id: UUID(),
                slot: .primary,
                kind: .barcode,
                sha256Hash: pHash,
                shortPreview: BarcodeNormalizer.shortDigest(pHash),
                updatedAt: Date()
            ),
            RegisteredWakeTag(
                id: UUID(),
                slot: .walletBackup,
                kind: .nfc,
                sha256Hash: bHash,
                shortPreview: BarcodeNormalizer.shortDigest(bHash),
                updatedAt: Date()
            )
        ]
    }
}

struct WakeAlarm: Codable, Identifiable, Equatable {
    var id: UUID
    var hour: Int
    var minute: Int
    var schedule: RepeatSchedulePreset
    var missionKind: MissionKind
    var rampDuration: VolumeRampDuration
    var isEnabled: Bool
    var skipNextOccurrence: Bool

    var formattedTime: String {
        String(format: "%02d:%02d", hour, minute)
    }

    func nextTriggerDate(after reference: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard isEnabled else { return nil }
        let allowedWeekdays = schedule.calendarWeekdays
        var foundCount = 0
        let requiredIndex = skipNextOccurrence ? 2 : 1

        for dayOffset in 0..<15 {
            guard let candidateDay = calendar.date(byAdding: .day, value: dayOffset, to: reference) else { continue }
            let weekday = calendar.component(.weekday, from: candidateDay)
            guard allowedWeekdays.contains(weekday) else { continue }

            var comps = calendar.dateComponents([.year, .month, .day], from: candidateDay)
            comps.hour = hour
            comps.minute = minute
            comps.second = 0

            guard let fireDate = calendar.date(from: comps), fireDate > reference else { continue }
            foundCount += 1
            if foundCount == requiredIndex {
                return fireDate
            }
        }
        return nil
    }

    static func defaultPresets() -> [WakeAlarm] {
        [
            WakeAlarm(
                id: UUID(),
                hour: 6,
                minute: 30,
                schedule: .weekdays,
                missionKind: .barcode,
                rampDuration: .thirtySeconds,
                isEnabled: true,
                skipNextOccurrence: false
            ),
            WakeAlarm(
                id: UUID(),
                hour: 7,
                minute: 30,
                schedule: .weekends,
                missionKind: .nfc,
                rampDuration: .sixtySeconds,
                isEnabled: false,
                skipNextOccurrence: false
            )
        ]
    }
}

struct WakeLedger: Codable, Equatable {
    var onTimeStreakDays: Int = 0
    var emergencyHoldCount: Int = 0
    var lastCompletedDayStamp: String = ""
}

enum BarcodeNormalizer {
    private static let localPepper = "com.yobkwonhue.oklia.v1.ondevice"

    /// Apple VisionKit reports 12-digit UPC-A codes as 13-digit EAN-13 prefixed with '0'.
    /// Normalizing numeric 13-digit leading-zero codes ensures identical hashes across VisionKit and AVFoundation.
    static func canonicalPayload(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count == 13,
           trimmed.first == "0",
           trimmed.allSatisfy({ $0.isNumber }) {
            return String(trimmed.dropFirst())
        }
        return trimmed
    }

    static func hashPayload(_ raw: String) -> String {
        let canonical = canonicalPayload(raw)
        let input = Data((localPepper + "|" + canonical).utf8)
        let digest = SHA256.hash(data: input)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    static func shortDigest(_ fullHex: String) -> String {
        guard fullHex.count >= 12 else { return fullHex }
        return "\(fullHex.prefix(6))…\(fullHex.suffix(4))"
    }
}
