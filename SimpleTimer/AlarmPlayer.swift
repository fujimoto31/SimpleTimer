import AVFoundation

/// バンドルした終了音（Sounds/mixkit-christmas-reveal-tones-2988.wav）を指定回数だけ鳴らす。
/// `.playback` カテゴリを使うため、消音スイッチがオンでも鳴る。
@MainActor
final class AlarmPlayer {
    private static let soundURL = Bundle.main.url(
        forResource: "mixkit-christmas-reveal-tones-2988", withExtension: "wav"
    )

    private var player: AVAudioPlayer?
    private var stopWorkItem: DispatchWorkItem?

    /// 終了音を `repeatCount` 回再生する。鳴り終わる前でも `stop()` で即座に止まる。
    func play(repeatCount: Int) {
        stop()
        guard repeatCount > 0, let url = Self.soundURL,
              let player = try? AVAudioPlayer(contentsOf: url) else { return }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)

        player.numberOfLoops = repeatCount - 1 // 初回 + ループ回数 = 合計 repeatCount 回
        guard player.play() else { return }
        self.player = player

        // 再生し終えたらオーディオセッションを解放し、他アプリの音声を戻す。
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.stop() }
        }
        stopWorkItem = work
        DispatchQueue.main.asyncAfter(
            deadline: .now() + player.duration * Double(repeatCount) + 0.2, execute: work
        )
    }

    func stop() {
        stopWorkItem?.cancel()
        stopWorkItem = nil
        guard let player else { return }
        player.stop()
        self.player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
