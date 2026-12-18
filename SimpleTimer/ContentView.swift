import SwiftUI

struct ContentView: View {
    /// UserDefaults に保存するデフォルト時間（秒）のキーと、未保存時の初期値（30分）。
    static let defaultDurationKey = "defaultDurationSeconds"
    static let fallbackDurationSeconds = 30 * 60

    @StateObject private var timer: CountdownTimer
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    // Dial Picker で選択中の時間（初期値は保存済みのデフォルト時間）
    @State private var pickedHours: Int
    @State private var pickedMinutes: Int
    @State private var pickedSeconds: Int
    /// 「Set as default」のチェック状態。アプリを閉じても保持する。
    @AppStorage("setsAsDefault") private var setsAsDefault = false
    @State private var showsOverwriteConfirm = false
    /// タイマー停止中に Dial Picker が編集されたか。Play でその時間から開始するために使う。
    @State private var isPickerEdited = false

    init() {
        let saved = UserDefaults.standard.integer(forKey: Self.defaultDurationKey)
        let seconds = saved > 0 ? saved : Self.fallbackDurationSeconds
        _timer = StateObject(wrappedValue: CountdownTimer(initialSeconds: seconds))
        _pickedHours = State(initialValue: seconds / 3600)
        _pickedMinutes = State(initialValue: seconds % 3600 / 60)
        _pickedSeconds = State(initialValue: seconds % 60)
    }

    private var pickedTotalSeconds: Int {
        pickedHours * 3600 + pickedMinutes * 60 + pickedSeconds
    }

    /// 横向き（高さが compact）のときは Dial Picker / Set を隠して時間表示を優先する。
    private var isLandscape: Bool { verticalSizeClass == .compact }

    /// 停止中に Picker が編集されていれば、Play はその時間で開始する。
    private var playsPickedTime: Bool {
        !timer.isRunning && isPickerEdited && pickedTotalSeconds > 0
    }

    var body: some View {
        ZStack {
            ProgressBackdrop(timer: timer)
                .ignoresSafeArea()

            GeometryReader { geometry in
                VStack(spacing: 20) {
                    Spacer(minLength: 0)

                    timeDisplay
                    controlButtons

                    Spacer(minLength: 0)

                    if !isLandscape {
                        pickerGroup
                    }
                }
                .padding(.horizontal)
                .padding(.top)
                // Dial Picker / Set の塊は下寄せ。下マージンは画面全体の約2.5%。
                .padding(.bottom, isLandscape ? 16 : geometry.size.height * 0.005)
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .onChange(of: pickedTotalSeconds) {
            if !timer.isRunning { isPickerEdited = true }
        }
        .onChange(of: timer.isRunning) { _, running in
            if running { isPickerEdited = false }
        }
        .alert("End Current Timer?", isPresented: $showsOverwriteConfirm) {
            Button("Yes", role: .destructive) {
                saveDefaultIfNeeded()
                timer.setAndStart(seconds: pickedTotalSeconds)
            }
            Button("No", role: .cancel) {}
        } message: {
            Text("The current timer will be ended and restarted with the new time.")
        }
    }

    private var timeDisplay: some View {
        Text(timer.formattedTime)
            .font(.system(size: 96, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .foregroundStyle(timer.isFinished ? .red : .primary)
            .accessibilityLabel("残り時間 \(timer.formattedTime)")
    }

    private var controlButtons: some View {
        GeometryReader { geometry in
            let spacing: CGFloat = 12
            // ボタン2つ分の標準パディング（片側約12pt × 4箇所）と隙間を差し引く
            let buttonHorizontalPadding: CGFloat = 24
            let availableWidth = max(0, geometry.size.width - spacing - (buttonHorizontalPadding * 2))
            let unitWidth = availableWidth / 5

            HStack(spacing: spacing) {
                if timer.isFinished {
                    // カウント終了後は Play の位置に停止ボタン。ビープ音を止め、Reset と同じ動作をする。
                    Button { timer.reset() } label: {
                        Image(systemName: "stop.fill")
                            .frame(width: unitWidth * 4, height: 100)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .accessibilityLabel("Stop")
                } else {
                    // Start / Pause 統合ボタン：停止中は Play、起動中は Pause アイコン
                    Button(action: playPause) {
                        Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                            .frame(width: unitWidth * 4, height: 100)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(timer.isRunning ? .orange : .green)
                    .disabled(!timer.isRunning && !playsPickedTime && timer.remainingSeconds == 0)
                    .accessibilityLabel(timer.isRunning ? "Pause" : "Start")
                }

                Button { timer.reset() } label: {
                    Text("Reset")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7) // "Reset"の文字が狭い幅でも折り返さないように縮小許容
                        .frame(width: unitWidth * 1, height: 100)
                }
                .buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 114)
        .buttonBorderShape(.roundedRectangle(radius: 14))
        .font(.title2.weight(.semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.75)
    }

    private var pickerGroup: some View {
        VStack(spacing: 12) {
            DialPicker(hours: $pickedHours, minutes: $pickedMinutes, seconds: $pickedSeconds)

            Button {
                if timer.isRunning {
                    showsOverwriteConfirm = true
                } else if timer.isFinished {
                    // 終了音の鳴動中（終了後）は、音を止めて時間をセットするだけ。開始は Play で行う。
                    saveDefaultIfNeeded()
                    timer.set(seconds: pickedTotalSeconds)
                    isPickerEdited = false
                } else {
                    saveDefaultIfNeeded()
                    timer.setAndStart(seconds: pickedTotalSeconds)
                }
            } label: {
                Text("Set")
                    .offset(y: -14) // 下部に重ねる「Set as default」と重ならないよう少し上へ
                    .frame(maxWidth: .infinity, minHeight: 100)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            .font(.title2.weight(.semibold))
            .disabled(pickedTotalSeconds == 0)
            .overlay(alignment: .bottom) {
                // Set ボタンの上に重ねて表示。タップはチェックの切り替えのみで、Set は実行しない。
                DefaultCheckbox(isOn: $setsAsDefault)
                    .padding(.bottom, 14)
            }

            // ブランド表記。Set as default（.title3）の一段階下のサイズ。
            Text("J-App Studio")
                .font(.headline)
                .foregroundStyle(Color.black.opacity(0.45))
                .padding(.top, 28)
                .accessibilityAddTraits(.isStaticText)
        }
        .onChange(of: setsAsDefault) { _, checked in
            // チェックを入れた時点の Dial Picker の時間をデフォルトとして保存する
            if checked { saveDefaultIfNeeded() }
        }
    }

    /// チェックが入っていれば、Dial Picker の時間を次回起動時のデフォルトとして保存する。
    private func saveDefaultIfNeeded() {
        guard setsAsDefault, pickedTotalSeconds > 0 else { return }
        UserDefaults.standard.set(pickedTotalSeconds, forKey: Self.defaultDurationKey)
    }

    private func playPause() {
        if playsPickedTime {
            timer.setAndStart(seconds: pickedTotalSeconds)
        } else {
            timer.toggle()
        }
    }
}

/// 背面全体を使い、設定時間のうち経過した割合を「満ちていく液面」として描く。
/// 液面の高さが経過率、色は経過とともに深い青から紫・紅へ移ろう。
private struct ProgressBackdrop: View {
    @ObservedObject var timer: CountdownTimer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !timer.isRunning || reduceMotion)) { context in
            let fraction = timer.elapsedFraction(at: context.date)
            let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate

            Canvas { ctx, size in
                draw(in: &ctx, size: size, fraction: fraction, phase: phase)
            }
        }
        .accessibilityHidden(true)
    }

    private func draw(in ctx: inout GraphicsContext, size: CGSize, fraction: Double, phase: Double) {
        guard fraction > 0, size.width > 0 else { return }

        let hue = 0.58 + 0.30 * fraction // 青 → 紫 → 紅
        let level = size.height * (1 - fraction)
        // 空・満杯の端では波を穏やかにして、縁がはみ出さないようにする
        let calm = min(1, fraction * 8, (1 - fraction) * 8 + 0.15)

        // 奥から手前へ3枚の波。奥ほど淡く、ゆっくり、波長が長い。
        let layers: [(amp: Double, wavelength: Double, speed: Double, offset: Double, opacity: Double)] = [
            (18, 1.4, 0.35, 0.0, 0.18),
            (12, 0.9, -0.55, 1.7, 0.24),
            (8, 0.6, 0.8, 3.1, 0.32),
        ]

        for (i, layer) in layers.enumerated() {
            let amplitude = layer.amp * calm
            let wavelength = size.width * layer.wavelength
            let shift = phase * layer.speed + layer.offset
            let baseY = level + Double(i) * 6 * calm

            var path = Path()
            path.move(to: CGPoint(x: 0, y: size.height))
            for x in stride(from: 0.0, through: size.width, by: 4) {
                let y = baseY + amplitude * sin(2 * .pi * x / wavelength + shift)
                path.addLine(to: CGPoint(x: x, y: y))
            }
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.closeSubpath()

            let top = Color(hue: hue.truncatingRemainder(dividingBy: 1), saturation: 0.55, brightness: 0.95)
            let bottom = Color(hue: (hue + 0.08).truncatingRemainder(dividingBy: 1), saturation: 0.8, brightness: 0.55)
            ctx.opacity = layer.opacity
            ctx.fill(path, with: .linearGradient(
                Gradient(colors: [top, bottom]),
                startPoint: CGPoint(x: 0, y: level - layer.amp),
                endPoint: CGPoint(x: size.width * 0.3, y: size.height)
            ))
        }
    }
}

/// チェックマーク付きの「Set as default」トグル。
private struct DefaultCheckbox: View {
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            Label("Set as default", systemImage: isOn ? "checkmark.square.fill" : "square")
                .font(.headline.weight(.medium))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Set ボタン（青）の上に載るため白系で表示する
        .foregroundStyle(Color.white.opacity(isOn ? 1 : 0.8))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// iPhone 標準タイマーと同様の「時間・分・秒」ホイール。
private struct DialPicker: View {
    @Binding var hours: Int
    @Binding var minutes: Int
    @Binding var seconds: Int

    var body: some View {
        HStack(spacing: 0) {
            DialColumn(value: $hours, range: 0..<24, unit: "hours")
            DialColumn(value: $minutes, range: 0..<60, unit: "min")
            DialColumn(value: $seconds, range: 0..<60, unit: "sec")
        }
        .frame(height: 180)
    }
}

private struct DialColumn: View {
    @Binding var value: Int
    let range: Range<Int>
    let unit: String

    var body: some View {
        Picker(unit, selection: $value) {
            ForEach(range, id: \.self) { n in
                // 数字は列の中央より左寄せ、単位ラベルを右側に固定表示する
                Text("\(n)")
                    .monospacedDigit()
                    .frame(width: 36, alignment: .trailing)
                    .offset(x: -20)
            }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
        .overlay {
            // 列を左右半分に分け、単位ラベルは中央のすぐ右から始める
            HStack(spacing: 0) {
                Color.clear
                Text(unit)
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 8)
            }
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity)
        .clipped()
        .accessibilityLabel(unit)
    }
}

#Preview {
    ContentView()
}
