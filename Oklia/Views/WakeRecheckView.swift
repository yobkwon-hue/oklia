import SwiftUI

struct WakeRecheckView: View {
    @EnvironmentObject private var store: OkliaStore
    @State private var secondsRemaining: Int = 60
    @State private var countdownTimer: Timer?

    var body: some View {
        let palette = OkliaPalette(isDark: true)

        VStack(spacing: OkliaSpacing.lg) {
            Text(L10n.recheckBadge)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, OkliaSpacing.md)
                .padding(.vertical, OkliaSpacing.xs)
                .foregroundStyle(palette.primaryInk)
                .overlay(Capsule().stroke(palette.hairline, lineWidth: 0.5))
                .padding(.top, OkliaSpacing.xl)

            Spacer()

            Text("\(secondsRemaining)s")
                .font(.system(.largeTitle, design: .default).weight(.bold))
                .monospacedDigit()
                .scaleEffect(1.35)
                .foregroundStyle(palette.primaryInk)

            Text(L10n.recheckTitle)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(palette.primaryInk)

            Text(L10n.recheckBody)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(palette.secondaryInk)
                .padding(.horizontal, OkliaSpacing.lg)

            Spacer()

            Button {
                countdownTimer?.invalidate()
                store.confirmAwakeFromRecheck()
            } label: {
                Text(L10n.recheckConfirmButton)
                    .font(.callout.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(palette.accentBackground)
                    .foregroundStyle(palette.accentForeground)
                    .clipShape(Capsule())
            }
            .padding(.bottom, OkliaSpacing.xl)
        }
        .padding(.horizontal, OkliaSpacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.appSurface.ignoresSafeArea())
        .onAppear {
            secondsRemaining = 60
            countdownTimer?.invalidate()
            countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                Task { @MainActor in
                    if secondsRemaining > 1 {
                        secondsRemaining -= 1
                    } else {
                        countdownTimer?.invalidate()
                        store.escalateMissedRecheck()
                    }
                }
            }
        }
        .onDisappear {
            countdownTimer?.invalidate()
        }
    }
}
