import Foundation

enum L10n {
    static func tr(_ key: String, default defaultValue: String) -> String {
        let localized = NSLocalizedString(key, bundle: .main, value: defaultValue, comment: "")
        return localized
    }

    static var appName: String { tr("app.name", default: "Oklia") }
    static var proBadge: String { tr("app.pro_badge", default: "LIFETIME PRO") }
    static var freeTierFootnote: String { tr("app.free_footnote", default: "0 Ads · 0 Tracking · 100% On-Device") }
    static var themeDarkroom: String { tr("theme.darkroom", default: "Darkroom") }
    static var themeGalleryLight: String { tr("theme.gallery_light", default: "Gallery Light") }
    static var addAlarm: String { tr("dashboard.add_alarm", default: "+ Alarm") }
    static var nextWakePrefix: String { tr("dashboard.next_wake_prefix", default: "NEXT WAKE") }
    static var noActiveAlarms: String { tr("dashboard.no_active_alarms", default: "NO ACTIVE ALARMS") }
    static var armedEngineStatus: String { tr("dashboard.armed_status", default: "Time-Sensitive & AlarmKit Armed") }
    static var soundCheck10s: String { tr("dashboard.sound_check", default: "10s Sound Check") }
    static var soundCheckStop: String { tr("dashboard.sound_check_stop", default: "Stop Sound Check") }
    static var triggerDemoRing: String { tr("dashboard.ring_demo", default: "Ring Demo") }
    static var scheduleSectionTitle: String { tr("dashboard.schedule_section", default: "Wake Schedule") }
    static var skipOnce: String { tr("dashboard.skip_once", default: "Skip 1x") }
    static var skipOnceActiveNote: String { tr("dashboard.skip_once_active", default: "Skipping next · Auto-resumes") }
    static var pairTagsTitle: String { tr("dashboard.pair_tags_title", default: "Wake Tags") }
    static var pairTagsSubtitle: String { tr("dashboard.pair_tags_subtitle", default: "Primary + Wallet Backup") }
    static var pairRecheckTitle: String { tr("dashboard.pair_recheck_title", default: "Wake Recheck") }
    static var pairRecheckOn: String { tr("dashboard.pair_recheck_on", default: "T+5m anti-back-to-bed active") }
    static var pairRecheckOff: String { tr("dashboard.pair_recheck_off", default: "Off · Tap to arm check") }
    static var streakLabel: String { tr("dashboard.streak_label", default: "On-Time Streak") }
    static var emergencyLedgerLabel: String { tr("dashboard.emergency_label", default: "Emergency Holds") }
    static var daysSuffix: String { tr("unit.days", default: "d") }
    static var countSuffix: String { tr("unit.count", default: "") }
    static var scheduleEveryday: String { tr("schedule.everyday", default: "Every day") }
    static var scheduleWeekdays: String { tr("schedule.weekdays", default: "Weekdays (Mon–Fri)") }
    static var scheduleWeekends: String { tr("schedule.weekends", default: "Weekends (Sat–Sun)") }
    static var missionBarcode: String { tr("mission.kind_barcode", default: "Barcode Scan") }
    static var missionNFC: String { tr("mission.kind_nfc", default: "NFC Tag Scan") }
    static var rampInstant: String { tr("ramp.instant", default: "Instant 100%") }
    static var ramp30s: String { tr("ramp.30s", default: "30s Fade-In") }
    static var ramp60s: String { tr("ramp.60s", default: "60s Fade-In") }
    static var editorNewTitle: String { tr("editor.new_title", default: "New Wake Alarm") }
    static var editorEditTitle: String { tr("editor.edit_title", default: "Edit Wake Alarm") }
    static var editorTimeSection: String { tr("editor.time_section", default: "Wake Time") }
    static var editorRepeatSection: String { tr("editor.repeat_section", default: "Repeat Cycle") }
    static var editorMissionSection: String { tr("editor.mission_section", default: "Dismissal Mission") }
    static var editorRampSection: String { tr("editor.ramp_section", default: "Volume Ramp") }
    static var editorSave: String { tr("editor.save", default: "Save Alarm") }
    static var editorDelete: String { tr("editor.delete", default: "Delete Alarm") }
    static var commonClose: String { tr("common.close", default: "Close") }
    static var commonCancel: String { tr("common.cancel", default: "Cancel") }
    static var tagsSheetTitle: String { tr("tags.sheet_title", default: "Registered Wake Tags") }
    static var tagsPrimaryTitle: String { tr("tags.primary_title", default: "1. Primary Bathroom Barcode (Free)") }
    static var tagsBackupTitle: String { tr("tags.backup_title", default: "2. Wallet Travel Backup Tag (Free)") }
    static var tagsExtraTitle: String { tr("tags.extra_title", default: "3. Extra Room Preset Tag (Pro)") }
    static var tagsRegisterBarcode: String { tr("tags.register_barcode", default: "Scan Barcode to Register") }
    static var tagsRegisterNFC: String { tr("tags.register_nfc", default: "Scan NFC Tag to Register") }
    static var tagsNotSet: String { tr("tags.not_set", default: "Not registered yet (Demo hash ready)") }
    static var tagsMifareFootnote: String { tr("tags.mifare_note", default: "Legacy MIFARE Classic fobs are ignored by iOS hardware; standard product barcodes, NTAG stickers, or ISO-14443 cards work best.") }
    static var ringHeaderTitle: String { tr("ring.header_title", default: "WAKE MISSION") }
    static var ringEmergencyButton: String { tr("ring.emergency_btn", default: "60s Hold") }
    static var ringBackToScanner: String { tr("ring.back_to_scanner", default: "Back to Scanner") }
    static var ringTorchOn: String { tr("ring.torch_on", default: "Torch On") }
    static var ringTorchOff: String { tr("ring.torch_off", default: "Torch Off") }
    static var ringBarcodeGuide: String { tr("ring.barcode_guide", default: "Align your registered bathroom barcode or wallet backup barcode inside the frame.") }
    static var ringCameraFallbackHint: String { tr("ring.camera_fallback_hint", default: "Camera unavailable in Simulator — use hardware device or tap simulator match test below.") }
    static var ringSimMatchButton: String { tr("ring.sim_match_btn", default: "Verify Registered Tag (Simulator Test)") }
    static var ringNFCReadyTitle: String { tr("ring.nfc_ready_title", default: "Reached Your NFC Tag?") }
    static var ringNFCReadyBody: String { tr("ring.nfc_ready_body", default: "iOS CoreNFC enforces a 60-second timeout. Tap below once you arrive at your tag to start scanning.") }
    static var ringNFCStartButton: String { tr("ring.nfc_start_btn", default: "At Tag — Start 60s NFC Scan") }
    static var ringNFCPromptAlert: String { tr("ring.nfc_prompt_alert", default: "Hold the top edge of iPhone near your registered NFC tag.") }
    static var ringMismatchWarning: String { tr("ring.mismatch_warning", default: "Code does not match your registered wake tag.") }
    static var holdBadge: String { tr("hold.badge", default: "EMERGENCY OVERRIDE") }
    static var holdTitle: String { tr("hold.title", default: "60-Second Continuous Hold") }
    static var holdBody: String { tr("hold.body", default: "Use only when traveling or after discarding a package. Lifting your finger for even 0.1s resets progress to 0.0s and records an honest bypass.") }
    static var holdInstruction: String { tr("hold.instruction", default: "Press and hold the ring without lifting") }
    static var holdResetAlert: String { tr("hold.reset_alert", default: "Finger lifted — reset to 0.0s") }
    static var recheckBadge: String { tr("recheck.badge", default: "T+5M WAKE RECHECK") }
    static var recheckTitle: String { tr("recheck.title", default: "Still out of bed?") }
    static var recheckBody: String { tr("recheck.body", default: "Confirm before the timer reaches zero or your full wake alarm re-ignites immediately.") }
    static var recheckConfirmButton: String { tr("recheck.confirm_btn", default: "Confirm I Am Awake") }
    static var recheckNotifTitle: String { tr("recheck.notif_title", default: "Oklia Wake Recheck") }
    static var recheckNotifBody: String { tr("recheck.notif_body", default: "Tap within 60 seconds to confirm you are still awake.") }
    static var alarmNotifTitle: String { tr("alarm.notif_title", default: "Oklia Wake Mission") }
    static var alarmNotifBody: String { tr("alarm.notif_body", default: "Scan your registered barcode or NFC tag to stop the alarm.") }
    static var paywallHeadline: String { tr("paywall.headline", default: "Own Your Mornings.\nZero Subscriptions.") }
    static var paywallSubheadline: String { tr("paywall.subheadline", default: "Core alarms, barcode wake missions, and wallet backup tags are free forever. Unlock every studio safety feature once.") }
    static var paywallColSubscription: String { tr("paywall.col_sub", default: "Typical Alarm Subscriptions") }
    static var paywallColOklia: String { tr("paywall.col_oklia", default: "Oklia Lifetime") }
    static var paywallRow1Sub: String { tr("paywall.row1_sub", default: "$65.99 / year recurring") }
    static var paywallRow1Oklia: String { tr("paywall.row1_oklia", default: "One-time purchase forever") }
    static var paywallRow2Sub: String { tr("paywall.row2_sub", default: "6 AM full-screen ad bombs") }
    static var paywallRow2Oklia: String { tr("paywall.row2_oklia", default: "Zero ads · Zero tracking") }
    static var paywallRow3Sub: String { tr("paywall.row3_sub", default: "Horoscopes & 230 MB bloat") }
    static var paywallRow3Oklia: String { tr("paywall.row3_oklia", default: "Multi-Tag · T+5m Recheck · Ramp") }
    static var paywallBuyPrefix: String { tr("paywall.buy_prefix", default: "Unlock Lifetime — ") }
    static var paywallFallbackPrice: String { tr("paywall.fallback_price", default: "$9.99") }
    static var paywallUnlockedLabel: String { tr("paywall.unlocked_label", default: "Lifetime Pro Active") }
    static var paywallNoAutoRenew: String { tr("paywall.no_autorenew", default: "One-time non-consumable purchase · No auto-renewal · Family Sharing supported") }
    static var paywallRestore: String { tr("paywall.restore", default: "Restore Purchases") }
    static var paywallLegalButton: String { tr("paywall.legal_btn", default: "Terms (EULA) & On-Device Privacy") }
    static var legalSheetTitle: String { tr("legal.sheet_title", default: "Standard EULA & 100% On-Device Privacy") }
    static var legalItem1: String { tr("legal.item1", default: "1. Zero Data Collection: Oklia has no accounts, no external servers, no ad SDKs, and zero analytics trackers.") }
    static var legalItem2: String { tr("legal.item2", default: "2. Local SHA-256 Hashes Only: Scanned barcodes and NFC UIDs never query online product databases; only salted SHA-256 hashes stay in local UserDefaults.") }
    static var legalItem3: String { tr("legal.item3", default: "3. Lifetime Non-Consumable Terms: Governed by Apple's Standard Licensed Application End User License Agreement (EULA). Billed once with zero recurring fees.") }
    static var onboardingStep1Title: String { tr("onboarding.step1_title", default: "Breaks Through Focus\nWithout Battery Drain") }
    static var onboardingStep1Body: String { tr("onboarding.step1_body", default: "Native AlarmKit and stacked Time-Sensitive bursts wake you reliably without 24/7 silent audio background hacks. Test the pulse sound right now.") }
    static var onboardingStep2Title: String { tr("onboarding.step2_title", default: "Primary Barcode +\nWallet Backup Safety Net") }
    static var onboardingStep2Body: String { tr("onboarding.step2_body", default: "Register a bathroom barcode plus a wallet backup card so hotel travel or tossing an empty tube never locks you out.") }
    static var onboardingStep3Title: String { tr("onboarding.step3_title", default: "Quiet Editorial Mornings.\nZero Ad Bombs.") }
    static var onboardingStep3Body: String { tr("onboarding.step3_body", default: "The instant you scan, the alarm stops cleanly into pure darkroom calm.") }
    static var onboardingNext: String { tr("onboarding.next", default: "Continue") }
    static var onboardingStart: String { tr("onboarding.start", default: "Enter Oklia") }
    static var a11yToggleTheme: String { tr("a11y.toggle_theme", default: "Switch dark and light editorial theme") }
    static var a11yOpenPaywall: String { tr("a11y.open_paywall", default: "View Oklia Lifetime Pro details") }
}
