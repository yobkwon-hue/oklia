import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: OkliaStore
    @State private var currentStep: Int = 1

    var body: some View {
        let palette = store.palette

        VStack(alignment: .leading, spacing: OkliaSpacing.lg) {
            HStack {
                HStack(spacing: OkliaSpacing.xs) {
                    ForEach(1...3, id: \.self) { idx in
                        Capsule()
                            .fill(palette.primaryInk.opacity(currentStep == idx ? 1.0 : 0.25))
                            .frame(width: currentStep == idx ? 28 : 8, height: 4)
                    }
                }
                Spacer()
                Text("\(currentStep) / 3")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(palette.secondaryInk)
            }
            .padding(.top, OkliaSpacing.md)

            Spacer()

            Group {
                if currentStep == 1 {
                    VStack(alignment: .leading, spacing: OkliaSpacing.md) {
                        Text(L10n.onboardingStep1Title)
                            .font(.title.bold())
                            .foregroundStyle(palette.primaryInk)
                        Text(L10n.onboardingStep1Body)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryInk)

                        Button {
                            store.audioEngine.toggleTenSecondSoundCheck()
                        } label: {
                            Text(store.audioEngine.isPlayingPreview ? L10n.soundCheckStop : L10n.soundCheck10s)
                                .font(.footnote.weight(.semibold))
                                .padding(.horizontal, OkliaSpacing.md)
                                .frame(minHeight: 44)
                                .foregroundStyle(palette.primaryInk)
                                .okliaCard(palette)
                        }
                    }
                } else if currentStep == 2 {
                    VStack(alignment: .leading, spacing: OkliaSpacing.md) {
                        Text(L10n.onboardingStep2Title)
                            .font(.title.bold())
                            .foregroundStyle(palette.primaryInk)
                        Text(L10n.onboardingStep2Body)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryInk)

                        VStack(spacing: OkliaSpacing.xs) {
                            ForEach(store.registeredTags) { tag in
                                HStack {
                                    Text(tag.slot.localizedTitle)
                                        .font(.footnote.weight(.medium))
                                        .foregroundStyle(palette.primaryInk)
                                    Spacer()
                                    Text(tag.shortPreview)
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(palette.secondaryInk)
                                }
                                .padding(OkliaSpacing.md)
                                .okliaCard(palette)
                            }
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: OkliaSpacing.md) {
                        Text("06:30")
                            .font(.largeTitle.bold())
                            .monospacedDigit()
                            .foregroundStyle(palette.primaryInk)
                        Text(L10n.onboardingStep3Title)
                            .font(.title.bold())
                            .foregroundStyle(palette.primaryInk)
                        Text(L10n.onboardingStep3Body)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryInk)
                    }
                }
            }

            Spacer()

            Button {
                advanceStep()
            } label: {
                Text(currentStep < 3 ? L10n.onboardingNext : L10n.onboardingStart)
                    .font(.callout.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(palette.accentBackground)
                    .foregroundStyle(palette.accentForeground)
                    .clipShape(Capsule())
            }
            .padding(.bottom, OkliaSpacing.lg)
        }
        .padding(.horizontal, OkliaSpacing.md)
    }

    private func advanceStep() {
        store.audioEngine.stopPreview()
        if currentStep == 1 {
            Task {
                await store.scheduler.requestPermissions()
            }
            currentStep = 2
        } else if currentStep == 2 {
            currentStep = 3
        } else {
            store.hasCompletedOnboarding = true
            Task {
                await store.scheduler.syncScheduledAlarms(store.alarms)
            }
        }
    }
}
