import SwiftUI

struct ContentView: View {
    @StateObject private var timer = CountdownTimer(initialSeconds: 30 * 60)

    // Dial Picker で選択中の時間（初期値はタイマーと同じ 30分）
    @State private var pickedHours = 0
    @State private var pickedMinutes = 30
    @State private var pickedSeconds = 0
    @State private var showsOverwriteConfirm = false

    private var pickedTotalSeconds: Int {
        pickedHours * 3600 + pickedMinutes * 60 + pickedSeconds
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Text(timer.formattedTime)
                .font(.system(size: 96, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .foregroundStyle(timer.isFinished ? .red : .primary)
                .accessibilityLabel("残り時間 \(timer.formattedTime)")

            GeometryReader { geometry in
                let spacing: CGFloat = 12
                // ボタン2つ分の標準パディング（片側約12pt × 4箇所）と隙間を差し引く
                let buttonHorizontalPadding: CGFloat = 24
                let availableWidth = max(0, geometry.size.width - spacing - (buttonHorizontalPadding * 2))
                let unitWidth = availableWidth / 5

                HStack(spacing: spacing) {
                    // Start / Pause 統合ボタン：停止中は Play、起動中は Pause アイコン
                    Button { timer.toggle() } label: {
                        Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                            .frame(width: unitWidth * 4, height: 100)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(timer.isRunning ? .orange : .green)
                    .disabled(!timer.isRunning && timer.remainingSeconds == 0)
                    .accessibilityLabel(timer.isRunning ? "Pause" : "Start")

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
            .frame(height: 54)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            .font(.title2.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.75)

            VStack(spacing: 16) {
                DialPicker(hours: $pickedHours, minutes: $pickedMinutes, seconds: $pickedSeconds)

                Button {
                    if timer.isRunning {
                        showsOverwriteConfirm = true
                    } else {
                        timer.setAndStart(seconds: pickedTotalSeconds)
                    }
                } label: {
                    Text("Set")
                        .frame(maxWidth: .infinity, minHeight: 100)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 14))
                .font(.title2.weight(.semibold))
                .disabled(pickedTotalSeconds == 0)
            }

            Spacer()
        }
        .padding()
        .alert("End Current Timer?", isPresented: $showsOverwriteConfirm) {
            Button("Yes", role: .destructive) {
                timer.setAndStart(seconds: pickedTotalSeconds)
            }
            Button("No", role: .cancel) {}
        } message: {
            Text("The current timer will be ended and restarted with the new time.")
        }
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
