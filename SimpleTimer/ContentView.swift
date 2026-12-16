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

            HStack(spacing: 16) {
                Button("Start") { timer.start() }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .disabled(timer.isRunning || timer.remainingSeconds == 0)

                Button("Pause") { timer.pause() }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .disabled(!timer.isRunning)

                Button("Reset") { timer.reset() }
                    .buttonStyle(.bordered)
            }
            .controlSize(.large)
            .font(.title3.weight(.semibold))

            Spacer()
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
