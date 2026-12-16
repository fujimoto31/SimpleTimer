import Foundation
import UIKit

/// カウントダウンの状態と Auto-Lock 制御を管理する。
@MainActor
final class CountdownTimer: ObservableObject {
    /// Reset で戻る時間。Dial Picker の Set で上書きされる。
    @Published private(set) var durationSeconds: Int
    @Published private(set) var remainingSeconds: Int
    @Published private(set) var isRunning = false
    @Published private(set) var isFinished = false

    /// カウント終了予定時刻。Timer の誤差が蓄積しないよう、残り時間はここから算出する。
    private var endDate: Date?
    private var ticker: Timer?
    private let alarm = AlarmPlayer()

    init(initialSeconds: Int) {
        self.durationSeconds = initialSeconds
        self.remainingSeconds = initialSeconds
    }

    /// 1時間未満は「MM:SS」、1時間以上は「H:MM:SS」。
    var formattedTime: String {
        let h = remainingSeconds / 3600
        let m = remainingSeconds % 3600 / 60
        let s = remainingSeconds % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%02d:%02d", m, s)
    }

    /// Play / Pause の統合ボタン用。
    func toggle() {
        isRunning ? pause() : start()
    }

    /// 新しい時間で上書きし、すぐにカウントを開始する（実行中のタイマーは終了する）。
    func setAndStart(seconds: Int) {
        guard seconds > 0 else { return }
        stopTicking()
        alarm.stop()
        isFinished = false
        durationSeconds = seconds
        remainingSeconds = seconds
        start()
    }

    func start() {
        guard !isRunning, remainingSeconds > 0 else { return }
        alarm.stop()
        isFinished = false
        endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        isRunning = true
        setAutoLockDisabled(true)

        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }

    func pause() {
        guard isRunning else { return }
        updateRemaining()
        stopTicking()
        setAutoLockDisabled(false)
    }

    func reset() {
        stopTicking()
        alarm.stop()
        isFinished = false
        remainingSeconds = durationSeconds
        setAutoLockDisabled(false)
    }

    private func tick() {
        updateRemaining()
        if remainingSeconds == 0 {
            finish()
        }
    }

    private func updateRemaining() {
        guard let endDate else { return }
        let left = endDate.timeIntervalSinceNow
        remainingSeconds = max(0, Int(left.rounded(.up)))
    }

    private func finish() {
        stopTicking()
        isFinished = true
        // 5秒間アラームを鳴らし、鳴り終わったら Auto-Lock を再有効化する。
        alarm.play(duration: 5) { [weak self] in
            self?.setAutoLockDisabled(false)
        }
    }

    private func stopTicking() {
        ticker?.invalidate()
        ticker = nil
        endDate = nil
        isRunning = false
    }

    private func setAutoLockDisabled(_ disabled: Bool) {
        UIApplication.shared.isIdleTimerDisabled = disabled
    }
}
