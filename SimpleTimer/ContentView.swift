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

            HStack(spacing: 12) {
                Button { timer.start() } label: {
                    Text("Start")
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(timer.isRunning || timer.remainingSeconds == 0)

                Button { timer.pause() } label: {
                    Text("Pause")
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(!timer.isRunning)

                Button { timer.reset() } label: {
                    Text("Reset")
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
                .buttonStyle(.bordered)
            }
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
