import AVFoundation

/// 音声ファイルを使わず、AVAudioEngine でビープ音を合成して一定時間鳴らす。
/// `.playback` カテゴリを使うため、消音スイッチがオンでも鳴る。
@MainActor
final class AlarmPlayer {
    private var engine: AVAudioEngine?
    private var stopWorkItem: DispatchWorkItem?

    func play(duration: TimeInterval, completion: @escaping @MainActor () -> Void) {
        stop()

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)

        let engine = AVAudioEngine()
        let format = engine.outputNode.inputFormat(forBus: 0)
        let sampleRate = format.sampleRate > 0 ? format.sampleRate : 44_100
        let monoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let source = Self.makeBeepSource(format: monoFormat)

        engine.attach(source)
        engine.connect(source, to: engine.mainMixerNode, format: monoFormat)

        do {
            try engine.start()
        } catch {
            completion()
            return
        }
        self.engine = engine

        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                self?.stop()
                completion()
            }
        }
        stopWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }

    /// 880Hz のビープを 0.25 秒鳴らして 0.25 秒休む、を繰り返す音源。
    /// レンダーブロックはオーディオスレッドで呼ばれるため、MainActor から切り離して生成する。
    nonisolated private static func makeBeepSource(format: AVAudioFormat) -> AVAudioSourceNode {
        let sampleRate = format.sampleRate
        let frequency = 880.0
        let beepPeriod = 0.5
        let beepOn = 0.25
        var frame: Int64 = 0

        return AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            for i in 0..<Int(frameCount) {
                let t = Double(frame) / sampleRate
                let isOn = t.truncatingRemainder(dividingBy: beepPeriod) < beepOn
                let sample = isOn ? Float(sin(2 * .pi * frequency * t) * 0.6) : 0
                for buffer in buffers {
                    buffer.mData?.assumingMemoryBound(to: Float.self)[i] = sample
                }
                frame += 1
            }
            return noErr
        }
    }

    func stop() {
        stopWorkItem?.cancel()
        stopWorkItem = nil
        engine?.stop()
        engine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
