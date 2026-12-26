import Foundation
import AVFoundation
import AudioToolbox

@MainActor
final class AlarmAudioEngine: ObservableObject {
    @Published private(set) var isPlayingAlarm: Bool = false
    @Published private(set) var isPlayingPreview: Bool = false

    private var player: AVAudioPlayer?
    private var rampTimer: Timer?
    private var previewStopWorkItem: DispatchWorkItem?
    private var currentRampSeconds: Int = 30
    private var rampElapsed: Double = 0

    init() {
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            Task { @MainActor in
                self?.handleInterruption(note)
            }
        }
    }

    func startAlarmLoop(ramp: VolumeRampDuration) {
        stopPreview()
        configurePlaybackSession()
        currentRampSeconds = ramp.rawValue
        rampElapsed = 0

        guard let url = Bundle.main.url(forResource: "oklia_braun_pulse", withExtension: "wav") else {
            isPlayingAlarm = true
            AudioServicesPlayAlertSound(SystemSoundID(1005))
            return
        }

        do {
            let audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer.numberOfLoops = -1
            audioPlayer.volume = ramp == .instant ? 1.0 : 0.12
            audioPlayer.prepareToPlay()
            audioPlayer.play()
            player = audioPlayer
            isPlayingAlarm = true
            startVolumeRampIfNeeded(ramp: ramp)
        } catch {
            isPlayingAlarm = true
            AudioServicesPlayAlertSound(SystemSoundID(1005))
        }
    }

    func resumeAlarmIfInterrupted() {
        guard isPlayingAlarm else { return }
        configurePlaybackSession()
        if let player, !player.isPlaying {
            player.play()
        }
    }

    func stopAlarm() {
        rampTimer?.invalidate()
        rampTimer = nil
        if isPlayingAlarm {
            player?.stop()
            player = nil
            isPlayingAlarm = false
        }
    }

    func toggleTenSecondSoundCheck() {
        if isPlayingPreview {
            stopPreview()
            return
        }
        guard !isPlayingAlarm else { return }
        configurePlaybackSession()
        guard let url = Bundle.main.url(forResource: "oklia_braun_pulse", withExtension: "wav"),
              let audioPlayer = try? AVAudioPlayer(contentsOf: url) else {
            AudioServicesPlayAlertSound(SystemSoundID(1005))
            return
        }
        audioPlayer.numberOfLoops = 0
        audioPlayer.volume = 0.85
        audioPlayer.play()
        player = audioPlayer
        isPlayingPreview = true

        let item = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.stopPreview()
            }
        }
        previewStopWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 10.0, execute: item)
    }

    func stopPreview() {
        previewStopWorkItem?.cancel()
        previewStopWorkItem = nil
        if isPlayingPreview {
            player?.stop()
            player = nil
            isPlayingPreview = false
        }
    }

    private func startVolumeRampIfNeeded(ramp: VolumeRampDuration) {
        rampTimer?.invalidate()
        guard ramp != .instant else { return }
        let total = Double(max(1, ramp.rawValue))
        rampTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let player = self.player, self.isPlayingAlarm else { return }
                self.rampElapsed += 0.5
                let fraction = min(1.0, self.rampElapsed / total)
                player.volume = Float(0.12 + 0.88 * fraction)
                if fraction >= 1.0 {
                    self.rampTimer?.invalidate()
                    self.rampTimer = nil
                }
            }
        }
    }

    private func configurePlaybackSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.duckOthers])
        try? session.setActive(true, options: [])
    }

    private func handleInterruption(_ notification: Notification) {
        guard isPlayingAlarm else { return }
        if let info = notification.userInfo,
           let typeVal = info[AVAudioSessionInterruptionTypeKey] as? UInt,
           let type = AVAudioSession.InterruptionType(rawValue: typeVal),
           type == .ended {
            resumeAlarmIfInterrupted()
        }
    }
}
