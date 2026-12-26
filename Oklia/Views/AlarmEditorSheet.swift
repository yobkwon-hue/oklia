import SwiftUI

struct AlarmEditorSheet: View {
    @EnvironmentObject private var store: OkliaStore
    @EnvironmentObject private var storeKit: StoreManager
    @Environment(\.dismiss) private var dismiss

    let existingAlarm: WakeAlarm?

    @State private var selectedDate: Date = Date()
    @State private var schedule: RepeatSchedulePreset = .weekdays
    @State private var missionKind: MissionKind = .barcode
    @State private var rampDuration: VolumeRampDuration = .thirtySeconds

    var body: some View {
        let palette = store.palette

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: OkliaSpacing.md) {
                    DatePicker(
                        L10n.editorTimeSection,
                        selection: $selectedDate,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .okliaCard(palette)

                    VStack(alignment: .leading, spacing: OkliaSpacing.xs) {
                        Text(L10n.editorRepeatSection)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.secondaryInk)
                        Picker(L10n.editorRepeatSection, selection: $schedule) {
                            ForEach(RepeatSchedulePreset.allCases) { item in
                                Text(item.localizedTitle).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    VStack(alignment: .leading, spacing: OkliaSpacing.xs) {
                        Text(L10n.editorMissionSection)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.secondaryInk)
                        Picker(L10n.editorMissionSection, selection: $missionKind) {
                            ForEach(MissionKind.allCases) { item in
                                Text(item.localizedTitle).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    VStack(alignment: .leading, spacing: OkliaSpacing.xs) {
                        Text(L10n.editorRampSection)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.secondaryInk)
                        Picker(L10n.editorRampSection, selection: $rampDuration) {
                            ForEach(VolumeRampDuration.allCases) { item in
                                Text(item.localizedTitle).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    Button {
                        saveCurrentAlarm()
                    } label: {
                        Text(L10n.editorSave)
                            .font(.callout.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(palette.accentBackground)
                            .foregroundStyle(palette.accentForeground)
                            .clipShape(Capsule())
                    }
                    .padding(.top, OkliaSpacing.xs)

                    if let existingAlarm, store.alarms.count > 1 {
                        Button(role: .destructive) {
                            store.deleteAlarm(id: existingAlarm.id)
                            dismiss()
                        } label: {
                            Text(L10n.editorDelete)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(palette.danger)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                }
                .padding(OkliaSpacing.md)
            }
            .background(palette.appSurface.ignoresSafeArea())
            .navigationTitle(existingAlarm == nil ? L10n.editorNewTitle : L10n.editorEditTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.commonClose) {
                        dismiss()
                    }
                }
            }
            .onAppear(perform: hydrateInitialValues)
        }
    }

    private func hydrateInitialValues() {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        if let existingAlarm {
            comps.hour = existingAlarm.hour
            comps.minute = existingAlarm.minute
            schedule = existingAlarm.schedule
            missionKind = existingAlarm.missionKind
            rampDuration = existingAlarm.rampDuration
        } else {
            comps.hour = 6
            comps.minute = 45
        }
        selectedDate = Calendar.current.date(from: comps) ?? Date()
    }

    private func saveCurrentAlarm() {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: selectedDate)
        let h = comps.hour ?? 6
        let m = comps.minute ?? 30

        let updated = WakeAlarm(
            id: existingAlarm?.id ?? UUID(),
            hour: h,
            minute: m,
            schedule: schedule,
            missionKind: missionKind,
            rampDuration: rampDuration,
            isEnabled: true,
            skipNextOccurrence: false
        )
        store.upsertAlarm(updated)
        dismiss()
    }
}
