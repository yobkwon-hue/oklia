import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: OkliaStore
    @EnvironmentObject private var storeKit: StoreManager

    @State private var editingAlarm: WakeAlarm?
    @State private var isCreatingNewAlarm: Bool = false
    @State private var isShowingTagSheet: Bool = false

    var body: some View {
        let palette = store.palette

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: OkliaSpacing.md) {
                    topBar(palette: palette)
                    heroClockSection(palette: palette)
                    scheduleCardSection(palette: palette)
                    symmetricPairSection(palette: palette)
                    ledgerFooterSection(palette: palette)
                }
                .padding(.horizontal, OkliaSpacing.md)
                .padding(.top, OkliaSpacing.xs)
                .padding(.bottom, OkliaSpacing.xl)
            }
            .background(palette.appSurface.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $isCreatingNewAlarm) {
            AlarmEditorSheet(existingAlarm: nil)
                .environmentObject(store)
                .environmentObject(storeKit)
                .preferredColorScheme(store.appearance.colorScheme)
        }
        .sheet(item: $editingAlarm) { target in
            AlarmEditorSheet(existingAlarm: target)
                .environmentObject(store)
                .environmentObject(storeKit)
                .preferredColorScheme(store.appearance.colorScheme)
        }
        .sheet(isPresented: $isShowingTagSheet) {
            TagManagerSheet()
                .environmentObject(store)
                .environmentObject(storeKit)
                .preferredColorScheme(store.appearance.colorScheme)
        }
    }

    private func topBar(palette: OkliaPalette) -> some View {
        HStack(spacing: OkliaSpacing.xs) {
            Text(L10n.appName)
                .font(.title3.bold())
                .foregroundStyle(palette.primaryInk)

            if storeKit.isLifetimeUnlocked {
                Text(L10n.proBadge)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, OkliaSpacing.xs)
                    .padding(.vertical, OkliaSpacing.xxs)
                    .foregroundStyle(palette.primaryInk)
                    .overlay(
                        Capsule().stroke(palette.hairline, lineWidth: 0.5)
                    )
            }

            Spacer()

            Button {
                store.toggleTheme()
            } label: {
                Image(systemName: store.appearance == .darkroom ? "moon.fill" : "sun.max.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryInk)
                    .frame(minWidth: 44, minHeight: 44)
                    .background(palette.recessedWell)
                    .clipShape(Circle())
            }
            .accessibilityLabel(L10n.a11yToggleTheme)

            Button {
                if store.alarms.count >= 2 && !storeKit.isLifetimeUnlocked {
                    store.isShowingPaywall = true
                } else {
                    isCreatingNewAlarm = true
                }
            } label: {
                Text(L10n.addAlarm)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, OkliaSpacing.md)
                    .frame(minHeight: 44)
                    .background(palette.accentBackground)
                    .foregroundStyle(palette.accentForeground)
                    .clipShape(Capsule())
            }
        }
    }

    private func heroClockSection(palette: OkliaPalette) -> some View {
        let nextTuple = store.nextScheduledWakeTuple

        return VStack(alignment: .leading, spacing: OkliaSpacing.xs) {
            Text(nextTuple != nil ? L10n.nextWakePrefix : L10n.noActiveAlarms)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.secondaryInk)

            HStack(alignment: .firstTextBaseline) {
                Text(nextTuple?.alarm.formattedTime ?? "--:--")
                    .font(.system(.largeTitle, design: .default).weight(.bold))
                    .monospacedDigit()
                    .scaleEffect(1.25, anchor: .leading)
                    .foregroundStyle(palette.primaryInk)
                    .padding(.vertical, OkliaSpacing.xxs)

                Spacer()

                Button {
                    store.triggerAlarmNow(nextTuple?.alarm)
                } label: {
                    Text(L10n.triggerDemoRing)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, OkliaSpacing.sm)
                        .frame(minHeight: 44)
                        .foregroundStyle(palette.primaryInk)
                        .background(palette.cardSurface)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(palette.hairline, lineWidth: 0.5))
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.recessedWell)
                    Capsule()
                        .fill(palette.primaryInk)
                        .frame(width: nextTuple != nil ? geo.size.width : 0)
                }
            }
            .frame(height: 3)

            HStack {
                Text(L10n.armedEngineStatus)
                    .font(.caption)
                    .foregroundStyle(palette.secondaryInk)
                    .lineLimit(1)

                Spacer()

                Button {
                    store.audioEngine.toggleTenSecondSoundCheck()
                } label: {
                    Text(store.audioEngine.isPlayingPreview ? L10n.soundCheckStop : L10n.soundCheck10s)
                        .font(.caption.weight(.semibold))
                        .underline()
                        .foregroundStyle(palette.primaryInk)
                        .frame(minHeight: 44)
                }
            }
        }
    }

    private func scheduleCardSection(palette: OkliaPalette) -> some View {
        VStack(alignment: .leading, spacing: OkliaSpacing.xs) {
            HStack {
                Text(L10n.scheduleSectionTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.secondaryInk)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(L10n.freeTierFootnote)
                    .font(.caption2)
                    .foregroundStyle(palette.secondaryInk)
            }

            VStack(spacing: 0) {
                ForEach(Array(store.alarms.enumerated()), id: \.element.id) { index, alarm in
                    alarmRow(alarm: alarm, palette: palette)
                    if index < store.alarms.count - 1 {
                        Rectangle()
                            .fill(palette.hairline)
                            .frame(height: 0.5)
                    }
                }
            }
            .okliaCard(palette)
        }
    }

    private func alarmRow(alarm: WakeAlarm, palette: OkliaPalette) -> some View {
        HStack(alignment: .center, spacing: OkliaSpacing.sm) {
            Button {
                editingAlarm = alarm
            } label: {
                VStack(alignment: .leading, spacing: OkliaSpacing.xxs) {
                    HStack(alignment: .firstTextBaseline, spacing: OkliaSpacing.xs) {
                        Text(alarm.formattedTime)
                            .font(.title2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(palette.primaryInk.opacity(alarm.isEnabled ? 1.0 : 0.4))
                        Text(alarm.schedule.localizedTitle)
                            .font(.caption)
                            .foregroundStyle(palette.secondaryInk.opacity(alarm.isEnabled ? 1.0 : 0.4))
                    }

                    Text("\(alarm.missionKind.localizedTitle) · \(alarm.rampDuration.localizedTitle)")
                        .font(.caption)
                        .foregroundStyle(palette.secondaryInk.opacity(alarm.isEnabled ? 1.0 : 0.4))

                    if alarm.skipNextOccurrence {
                        Text(L10n.skipOnceActiveNote)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(palette.braunSignal)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .buttonStyle(.plain)

            VStack(alignment: .trailing, spacing: OkliaSpacing.xs) {
                Toggle(
                    "",
                    isOn: Binding(
                        get: { alarm.isEnabled },
                        set: { _ in store.toggleAlarmEnabled(id: alarm.id) }
                    )
                )
                .labelsHidden()
                .tint(palette.braunSignal)

                Button {
                    store.toggleSkipOnce(id: alarm.id)
                } label: {
                    Text(L10n.skipOnce)
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, OkliaSpacing.xs)
                        .frame(minHeight: 32)
                        .foregroundStyle(palette.secondaryInk)
                        .overlay(Capsule().stroke(palette.hairline, lineWidth: 0.5))
                }
            }
        }
        .padding(OkliaSpacing.md)
    }

    private func symmetricPairSection(palette: OkliaPalette) -> some View {
        HStack(spacing: OkliaSpacing.sm) {
            Button {
                isShowingTagSheet = true
            } label: {
                VStack(alignment: .leading, spacing: OkliaSpacing.sm) {
                    HStack {
                        Text(L10n.pairTagsTitle)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(palette.primaryInk)
                        Spacer()
                        Text("\(store.registeredTags.count)/\(storeKit.isLifetimeUnlocked ? 3 : 2)")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(palette.secondaryInk)
                    }
                    Spacer(minLength: 0)
                    Text("SHA-256")
                        .font(.headline.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryInk)
                    Text(L10n.pairTagsSubtitle)
                        .font(.caption2)
                        .foregroundStyle(palette.secondaryInk)
                        .lineLimit(2)
                }
                .padding(OkliaSpacing.md)
                .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
                .okliaCard(palette)
            }
            .buttonStyle(.plain)

            Button {
                if !storeKit.isLifetimeUnlocked {
                    store.isShowingPaywall = true
                } else {
                    store.isWakeRecheckEnabled.toggle()
                }
            } label: {
                VStack(alignment: .leading, spacing: OkliaSpacing.sm) {
                    HStack {
                        Text(L10n.pairRecheckTitle)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(palette.primaryInk)
                        Spacer()
                        Circle()
                            .fill(store.isWakeRecheckEnabled ? palette.braunSignal : palette.secondaryInk.opacity(0.4))
                            .frame(width: 8, height: 8)
                    }
                    Spacer(minLength: 0)
                    Text("T+5m")
                        .font(.headline.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryInk)
                    Text(store.isWakeRecheckEnabled ? L10n.pairRecheckOn : L10n.pairRecheckOff)
                        .font(.caption2)
                        .foregroundStyle(palette.secondaryInk)
                        .lineLimit(2)
                }
                .padding(OkliaSpacing.md)
                .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
                .okliaCard(palette)
            }
            .buttonStyle(.plain)
        }
    }

    private func ledgerFooterSection(palette: OkliaPalette) -> some View {
        VStack(spacing: OkliaSpacing.sm) {
            Rectangle()
                .fill(palette.hairline)
                .frame(height: 0.5)

            HStack {
                HStack(spacing: OkliaSpacing.xxs) {
                    Text(L10n.streakLabel)
                        .font(.caption)
                        .foregroundStyle(palette.secondaryInk)
                    Text("\(store.ledger.onTimeStreakDays)\(L10n.daysSuffix)")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryInk)
                }

                Spacer()

                HStack(spacing: OkliaSpacing.xxs) {
                    Text(L10n.emergencyLedgerLabel)
                        .font(.caption)
                        .foregroundStyle(palette.secondaryInk)
                    Text("\(store.ledger.emergencyHoldCount)\(L10n.countSuffix)")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryInk)
                }
            }

            if !storeKit.isLifetimeUnlocked {
                Button {
                    store.isShowingPaywall = true
                } label: {
                    HStack {
                        Text(L10n.paywallColOklia)
                            .font(.caption.weight(.semibold))
                        Spacer()
                        Text(storeKit.localizedDisplayPrice)
                            .font(.caption.weight(.bold))
                            .monospacedDigit()
                    }
                    .padding(.horizontal, OkliaSpacing.md)
                    .frame(minHeight: 44)
                    .foregroundStyle(palette.primaryInk)
                    .okliaCard(palette)
                }
                .accessibilityLabel(L10n.a11yOpenPaywall)
            }
        }
    }
}
