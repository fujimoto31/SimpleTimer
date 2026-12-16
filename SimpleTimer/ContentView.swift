import SwiftUI

struct ContentView: View {
    @StateObject private var timer = CountdownTimer(initialSeconds: 30 * 60)

    var body: some View {
        VStack(spacing: 48) {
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
                // ボタン3つ分の標準パディング（片側約12pt × 6箇所 = 72pt）と隙間(24pt)を差し引く
                let buttonHorizontalPadding: CGFloat = 24
                let availableWidth = max(0, geometry.size.width - (spacing * 2) - (buttonHorizontalPadding * 3))
                let unitWidth = availableWidth / 5

                HStack(spacing: spacing) {
                    Button { timer.start() } label: {
                        Text("Start")
                            .frame(width: unitWidth * 2, height: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .disabled(timer.isRunning || timer.remainingSeconds == 0)

                    Button { timer.pause() } label: {
                        Text("Pause")
                            .frame(width: unitWidth * 2, height: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .disabled(!timer.isRunning)

                    Button { timer.reset() } label: {
                        Text("Reset")
                            .lineLimit(1)
                            .minimumScaleFactor(0.7) // "Reset"の文字が狭い幅でも折り返さないように縮小許容
                            .frame(width: unitWidth * 1, height: 50)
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

            Spacer()
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
