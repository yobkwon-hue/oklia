import SwiftUI

struct WakeMissionFullScreenView: View {
    @EnvironmentObject private var store: OkliaStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let alarm: WakeAlarm

    @State private var selectedTab: MissionKind = .barcode
    @State private var isEmergencyHoldMode: Bool = false
    @State private var isTorchEnabled: Bool = false

    // 60-second continuous hold state
    @State private var isPressingHoldRing: Bool = false
    @State private var holdElapsedSeconds: Double = 0.0
    @State private var showHoldResetWarning: Bool = false
    @State private var holdTimer: Timer?

    private let requiredHoldSeconds: Double = 60.0

    var body: some View {
        let palette = OkliaPalette(isDark: true)

        VStack(spacing: OkliaSpacing.md) {
            topHeaderBar(palette: palette)

            if isEmergencyHoldMode {
                emergencyHoldWorkspace(palette: palette)
            } else {
                missionScannerWorkspace(palette: palette)
            }
        }
        .padding(.horizontal, OkliaSpacing.md)
        .padding(.vertical, OkliaSpacing.sm)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.appSurface.ignoresSafeArea())
        .onAppear {
            selectedTab = alarm.missionKind
        }
        .onDisappear {
            holdTimer?.invalidate()
            _ = TorchController.setRearTorch(enabled: false)
        }
    }

    private func topHeaderBar(palette: OkliaPalette) -> some View {
        HStack {
            Button {
                stopHoldTimerAndReset(warn: false)
                isEmergencyHoldMode.toggle()
            } label: {
                Text(isEmergencyHoldMode ? L10n.ringBackToScanner : L10n.ringEmergencyButton)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, OkliaSpacing.sm)
                    .frame(minHeight: 44)
                    .background(isEmergencyHoldMode ? palette.recessedWell : palette.danger.opacity(0.16))
                    .foregroundStyle(isEmergencyHoldMode ? palette.primaryInk : palette.danger)
                    .clipShape(Capsule())
            }

            Spacer()

            Text("\(alarm.formattedTime) · \(L10n.ringHeaderTitle)")
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(palette.primaryInk)

            Spacer()

            if !isEmergencyHoldMode && selectedTab == .barcode {
                Button {
                    isTorchEnabled = TorchController.setRearTorch(enabled: !isTorchEnabled)
                } label: {
                    Text(isTorchEnabled ? L10n.ringTorchOn : L10n.ringTorchOff)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, OkliaSpacing.sm)
                        .frame(minHeight: 44)
                        .background(isTorchEnabled ? palette.primaryInk : palette.recessedWell)
                        .foregroundStyle(isTorchEnabled ? palette.appSurface : palette.primaryInk)
                        .clipShape(Capsule())
                }
            }
        }
    }

    private func missionScannerWorkspace(palette: OkliaPalette) -> some View {
        VStack(spacing: OkliaSpacing.md) {
            Picker(L10n.editorMissionSection, selection: $selectedTab) {
                ForEach(MissionKind.allCases) { kind in
                    Text(kind.localizedTitle).tag(kind)
                }
            }
            .pickerStyle(.segmented)

            if store.lastMismatchBanner {
                Text(L10n.ringMismatchWarning)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.danger)
                    .padding(.vertical, OkliaSpacing.xxs)
            }

            if selectedTab == .barcode {
                ZStack {
                    BarcodeScannerContainerView(palette: palette) { rawCode in
                        _ = store.verifyScannedPayload(rawCode)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(palette.hairline, lineWidth: 1)
                    )

                    // Precision Braun Reticle + Laser Line
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(palette.primaryInk.opacity(0.65), lineWidth: 1.5)
                        .frame(width: 224, height: 132)
                        .overlay(
                            Rectangle()
                                .fill(palette.braunSignal)
                                .frame(height: 2)
                                .padding(.horizontal, OkliaSpacing.sm)
                        )
                        .allowsHitTesting(false)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Text(L10n.ringBarcodeGuide)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(palette.secondaryInk)

                #if targetEnvironment(simulator)
                Button {
                    store.completeSimulatorRegisteredTagMatch()
                } label: {
                    Text(L10n.ringSimMatchButton)
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(palette.accentBackground)
                        .foregroundStyle(palette.accentForeground)
                        .clipShape(Capsule())
                }
                #endif
            } else {
                VStack(spacing: OkliaSpacing.lg) {
                    Spacer()
                    Image(systemName: "wave.3.right.circle.fill")
                        .font(.largeTitle)
                        .imageScale(.large)
                        .foregroundStyle(palette.primaryInk)
                        .accessibilityHidden(true)

                    Text(L10n.ringNFCReadyTitle)
                        .font(.title3.bold())
                        .foregroundStyle(palette.primaryInk)

                    Text(L10n.ringNFCReadyBody)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(palette.secondaryInk)
                        .padding(.horizontal, OkliaSpacing.md)

                    Spacer()

                    Button {
                        if store.nfcScanner.isHardwareAvailable {
                            store.nfcScanner.beginSixtySecondScan(alertMessage: L10n.ringNFCPromptAlert) { uid in
                                if let uid {
                                    let matched = store.verifyScannedPayload(uid)
                                    if !matched {
                                        store.audioEngine.resumeAlarmIfInterrupted()
                                    }
                                } else {
                                    store.audioEngine.resumeAlarmIfInterrupted()
                                }
                            }
                        } else {
                            store.completeSimulatorRegisteredTagMatch()
                        }
                    } label: {
                        Text(L10n.ringNFCStartButton)
                            .font(.callout.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(palette.accentBackground)
                            .foregroundStyle(palette.accentForeground)
                            .clipShape(Capsule())
                    }
                }
                .padding(OkliaSpacing.md)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .okliaCard(palette)
            }
        }
    }

    private func emergencyHoldWorkspace(palette: OkliaPalette) -> some View {
        let progress = min(1.0, holdElapsedSeconds / requiredHoldSeconds)

        return VStack(spacing: OkliaSpacing.lg) {
            Spacer()

            Text(L10n.holdBadge)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, OkliaSpacing.sm)
                .padding(.vertical, OkliaSpacing.xxs)
                .background(palette.danger.opacity(0.16))
                .foregroundStyle(palette.danger)
                .clipShape(Capsule())

            Text(L10n.holdTitle)
                .font(.title3.bold())
                .foregroundStyle(palette.primaryInk)

            Text(L10n.holdBody)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(palette.secondaryInk)
                .padding(.horizontal, OkliaSpacing.md)

            ZStack {
                Circle()
                    .stroke(palette.recessedWell, lineWidth: 10)
                    .frame(width: 196, height: 196)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(palette.danger, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 196, height: 196)
                    .animation(reduceMotion ? nil : .linear(duration: 0.08), value: progress)

                VStack(spacing: OkliaSpacing.xxs) {
                    Text(String(format: "%.1fs", holdElapsedSeconds))
                        .font(.title.bold())
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryInk)
                    Text("/ 60s")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryInk)
                }
            }
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressingHoldRing {
                            beginContinuousHold()
                        }
                    }
                    .onEnded { _ in
                        if holdElapsedSeconds < requiredHoldSeconds {
                            stopHoldTimerAndReset(warn: true)
                        }
                    }
            )
            .accessibilityLabel(L10n.holdTitle)
            .accessibilityHint(L10n.holdInstruction)

            Text(showHoldResetWarning ? L10n.holdResetAlert : L10n.holdInstruction)
                .font(.footnote.weight(.medium))
                .foregroundStyle(showHoldResetWarning ? palette.danger : palette.secondaryInk)

            Spacer()
        }
    }

    private func beginContinuousHold() {
        isPressingHoldRing = true
        showHoldResetWarning = false
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        holdTimer?.invalidate()
        holdTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            Task { @MainActor in
                guard isPressingHoldRing else { return }
                holdElapsedSeconds += 0.1
                if holdElapsedSeconds >= requiredHoldSeconds {
                    holdTimer?.invalidate()
                    holdTimer = nil
                    isPressingHoldRing = false
                    store.completeEmergencySixtySecondHold()
                }
            }
        }
    }

    private func stopHoldTimerAndReset(warn: Bool) {
        holdTimer?.invalidate()
        holdTimer = nil
        isPressingHoldRing = false
        holdElapsedSeconds = 0.0
        if warn {
            showHoldResetWarning = true
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}
