import SwiftUI

struct TagManagerSheet: View {
    @EnvironmentObject private var store: OkliaStore
    @EnvironmentObject private var storeKit: StoreManager
    @Environment(\.dismiss) private var dismiss

    @State private var activeBarcodeRegistrationSlot: WakeTagSlot?

    var body: some View {
        let palette = store.palette

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: OkliaSpacing.md) {
                    ForEach(WakeTagSlot.allCases) { slot in
                        slotCard(slot: slot, palette: palette)
                    }

                    Text(L10n.tagsMifareFootnote)
                        .font(.caption)
                        .foregroundStyle(palette.secondaryInk)
                        .padding(.top, OkliaSpacing.xs)
                }
                .padding(OkliaSpacing.md)
            }
            .background(palette.appSurface.ignoresSafeArea())
            .navigationTitle(L10n.tagsSheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.commonClose) {
                        dismiss()
                    }
                }
            }
            .sheet(item: $activeBarcodeRegistrationSlot) { slot in
                BarcodeRegistrationScannerSheet(slot: slot)
                    .environmentObject(store)
            }
        }
    }

    private func slotCard(slot: WakeTagSlot, palette: OkliaPalette) -> some View {
        let existing = store.registeredTags.first(where: { $0.slot == slot })
        let locked = slot.requiresPro && !storeKit.isLifetimeUnlocked

        return VStack(alignment: .leading, spacing: OkliaSpacing.sm) {
            HStack {
                Text(slot.localizedTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryInk)
                Spacer()
                if locked {
                    Text(L10n.proBadge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(palette.braunSignal)
                }
            }

            if let existing {
                Text("SHA-256 · \(existing.shortPreview)")
                    .font(.caption.monospaced())
                    .foregroundStyle(palette.secondaryInk)
            } else {
                Text(L10n.tagsNotSet)
                    .font(.caption)
                    .foregroundStyle(palette.secondaryInk)
            }

            HStack(spacing: OkliaSpacing.xs) {
                Button {
                    if locked {
                        dismiss()
                        store.isShowingPaywall = true
                    } else {
                        if BarcodeScannerContainerView.isCameraScanningAvailable {
                            activeBarcodeRegistrationSlot = slot
                        } else {
                            store.registerTag(slot: slot, kind: .barcode, rawPayload: "0885123456789-\(slot.rawValue)")
                        }
                    }
                } label: {
                    Text(L10n.tagsRegisterBarcode)
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(palette.recessedWell)
                        .foregroundStyle(palette.primaryInk)
                        .clipShape(Capsule())
                }

                Button {
                    if locked {
                        dismiss()
                        store.isShowingPaywall = true
                    } else if store.nfcScanner.isHardwareAvailable {
                        store.nfcScanner.beginSixtySecondScan(alertMessage: L10n.ringNFCPromptAlert) { uid in
                            if let uid {
                                store.registerTag(slot: slot, kind: .nfc, rawPayload: uid)
                            }
                        }
                    } else {
                        store.registerTag(slot: slot, kind: .nfc, rawPayload: "NFC-SIM-\(slot.rawValue)")
                    }
                } label: {
                    Text(L10n.tagsRegisterNFC)
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(palette.recessedWell)
                        .foregroundStyle(palette.primaryInk)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(OkliaSpacing.md)
        .okliaCard(palette)
    }
}

struct BarcodeRegistrationScannerSheet: View {
    @EnvironmentObject private var store: OkliaStore
    @Environment(\.dismiss) private var dismiss

    let slot: WakeTagSlot

    var body: some View {
        let palette = OkliaPalette(isDark: true)

        NavigationStack {
            ZStack {
                BarcodeScannerContainerView(palette: palette) { payload in
                    store.registerTag(slot: slot, kind: .barcode, rawPayload: payload)
                    dismiss()
                }
                .ignoresSafeArea()
            }
            .navigationTitle(slot.localizedTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.commonCancel) {
                        dismiss()
                    }
                }
            }
        }
    }
}
