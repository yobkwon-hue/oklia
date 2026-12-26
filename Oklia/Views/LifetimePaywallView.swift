import SwiftUI

struct LifetimePaywallView: View {
    @EnvironmentObject private var store: OkliaStore
    @EnvironmentObject private var storeKit: StoreManager
    @Environment(\.dismiss) private var dismiss

    @State private var isShowingLegalSheet: Bool = false

    var body: some View {
        let palette = store.palette

        VStack(alignment: .leading, spacing: OkliaSpacing.md) {
            // Mandatory Review Gate 1: Immediate Top-Right Close ('X') with >=44pt touch target
            HStack {
                Text(L10n.appName)
                    .font(.headline.bold())
                    .foregroundStyle(palette.primaryInk)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(palette.primaryInk)
                        .frame(minWidth: 44, minHeight: 44)
                        .background(palette.recessedWell)
                        .clipShape(Circle())
                }
                .accessibilityLabel(L10n.commonClose)
            }

            Text(L10n.paywallHeadline)
                .font(.title2.bold())
                .foregroundStyle(palette.primaryInk)

            Text(L10n.paywallSubheadline)
                .font(.footnote)
                .foregroundStyle(palette.secondaryInk)

            // Mandatory Review Gate 2: Transparent Comparison Table (Subscription Apps vs One-Time Lifetime)
            VStack(spacing: 0) {
                comparisonRow(
                    left: L10n.paywallColSubscription,
                    right: L10n.paywallColOklia,
                    isHeader: true,
                    palette: palette
                )
                Rectangle().fill(palette.hairline).frame(height: 0.5)
                comparisonRow(left: L10n.paywallRow1Sub, right: L10n.paywallRow1Oklia, isHeader: false, palette: palette)
                Rectangle().fill(palette.hairline).frame(height: 0.5)
                comparisonRow(left: L10n.paywallRow2Sub, right: L10n.paywallRow2Oklia, isHeader: false, palette: palette)
                Rectangle().fill(palette.hairline).frame(height: 0.5)
                comparisonRow(left: L10n.paywallRow3Sub, right: L10n.paywallRow3Oklia, isHeader: false, palette: palette)
            }
            .okliaCard(palette)

            Spacer(minLength: OkliaSpacing.sm)

            // Mandatory Review Gate 3: Localized displayPrice CTA
            Button {
                guard !storeKit.isLifetimeUnlocked else {
                    dismiss()
                    return
                }
                Task {
                    let ok = await storeKit.purchaseLifetime()
                    if ok {
                        store.isWakeRecheckEnabled = true
                        dismiss()
                    }
                }
            } label: {
                HStack(spacing: OkliaSpacing.xs) {
                    if storeKit.isPurchasing {
                        ProgressView()
                            .tint(palette.accentForeground)
                    }
                    Text(
                        storeKit.isLifetimeUnlocked
                            ? L10n.paywallUnlockedLabel
                            : (L10n.paywallBuyPrefix + storeKit.localizedDisplayPrice)
                    )
                    .font(.callout.weight(.semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(palette.accentBackground)
                .foregroundStyle(palette.accentForeground)
                .clipShape(Capsule())
            }
            .disabled(storeKit.isPurchasing)

            // Mandatory Review Gate 4 & 5: Non-auto-renew disclosure, Restore Purchases, and Offline EULA/Privacy Sheet
            Text(L10n.paywallNoAutoRenew)
                .font(.caption2)
                .multilineTextAlignment(.center)
                .foregroundStyle(palette.secondaryInk)
                .frame(maxWidth: .infinity)

            HStack(spacing: OkliaSpacing.md) {
                Button {
                    Task {
                        await storeKit.restorePurchases()
                        if storeKit.isLifetimeUnlocked {
                            dismiss()
                        }
                    }
                } label: {
                    Text(L10n.paywallRestore)
                        .font(.caption.weight(.semibold))
                        .underline()
                        .foregroundStyle(palette.primaryInk)
                        .frame(minHeight: 44)
                }

                Spacer()

                Button {
                    isShowingLegalSheet = true
                } label: {
                    Text(L10n.paywallLegalButton)
                        .font(.caption)
                        .underline()
                        .foregroundStyle(palette.secondaryInk)
                        .frame(minHeight: 44)
                }
            }
        }
        .padding(OkliaSpacing.md)
        .background(palette.appSurface.ignoresSafeArea())
        .sheet(isPresented: $isShowingLegalSheet) {
            LegalPrivacySummarySheet()
                .environmentObject(store)
                .preferredColorScheme(store.appearance.colorScheme)
        }
    }

    private func comparisonRow(left: String, right: String, isHeader: Bool, palette: OkliaPalette) -> some View {
        HStack(alignment: .top, spacing: OkliaSpacing.sm) {
            Text(left)
                .font(isHeader ? .caption.weight(.semibold) : .caption)
                .foregroundStyle(palette.secondaryInk)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(right)
                .font(isHeader ? .caption.weight(.bold) : .caption.weight(.semibold))
                .foregroundStyle(palette.primaryInk)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(OkliaSpacing.sm)
        .background(isHeader ? palette.recessedWell : Color.clear)
    }
}

struct LegalPrivacySummarySheet: View {
    @EnvironmentObject private var store: OkliaStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let palette = store.palette

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: OkliaSpacing.md) {
                    Text(L10n.legalItem1)
                        .font(.footnote)
                        .foregroundStyle(palette.primaryInk)
                    Text(L10n.legalItem2)
                        .font(.footnote)
                        .foregroundStyle(palette.primaryInk)
                    Text(L10n.legalItem3)
                        .font(.footnote)
                        .foregroundStyle(palette.primaryInk)
                }
                .padding(OkliaSpacing.md)
            }
            .background(palette.appSurface.ignoresSafeArea())
            .navigationTitle(L10n.legalSheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.commonClose) {
                        dismiss()
                    }
                }
            }
        }
    }
}
