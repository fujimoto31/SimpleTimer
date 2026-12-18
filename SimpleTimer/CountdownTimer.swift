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

    /// 設定時間のうち経過した割合（0...1）。実行中は終了予定時刻から連続値で算出する。
    func elapsedFraction(at date: Date = Date()) -> Double {
        guard durationSeconds > 0 else { return 0 }
        let remaining = endDate.map { max(0, $0.timeIntervalSince(date)) } ?? Double(remainingSeconds)
        return min(1, max(0, 1 - remaining / Double(durationSeconds)))
    }

    /// Play / Pause の統合ボタン用。
    func toggle() {
        isRunning ? pause() : start()
    }

    /// 新しい時間で上書きし、すぐにカウントを開始する（実行中のタイマーは終了する）。
    func setAndStart(seconds: Int) {
        set(seconds: seconds)
        start()
    }

    /// 新しい時間で上書きするが、カウントは開始しない（終了音は止める）。
    func set(seconds: Int) {
        guard seconds > 0 else { return }
        stopTicking()
        alarm.stop()
        isFinished = false
        durationSeconds = seconds
        remainingSeconds = seconds
        setAutoLockDisabled(false)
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
        // カウント終了後は Auto-Lock を iPhone の設定時間に戻す。
        setAutoLockDisabled(false)
        // 終了音を5回鳴らす（停止ボタン・Reset で途中停止可能）。
        alarm.play(repeatCount: 5)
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
