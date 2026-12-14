import EyeRestCore
import SwiftUI

struct CheckinOverlayView: View {
    @ObservedObject var engine: AppEngine
    let isPrimaryScreen: Bool
    let keyboardGuardUntil: Date
    let onConfirm: () -> Void

    @State private var pulse = false

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 · EEEE"
        return f
    }()

    private var isGuarded: Bool {
        engine.now < keyboardGuardUntil
    }

    var body: some View {
        ZStack {
            VisualEffectView(material: .fullScreenUI, blendingMode: .behindWindow)

            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.07, blue: 0.14).opacity(0.94),
                    Color(red: 0.08, green: 0.07, blue: 0.12).opacity(0.95),
                    Color(red: 0.04, green: 0.05, blue: 0.09).opacity(0.97)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Warm sunrise ambient halo
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 0.99, green: 0.56, blue: 0.24).opacity(0.28), .clear],
                        center: .center,
                        startRadius: 20,
                        endRadius: 340
                    )
                )
                .frame(width: 760, height: 760)
                .scaleEffect(pulse ? 1.14 : 0.92)
                .blur(radius: 36)
                .allowsHitTesting(false)

            if isPrimaryScreen {
                VStack(spacing: 22) {
                    Text(Self.dateFormatter.string(from: engine.now))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.48))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(Color(red: 1.0, green: 0.66, blue: 0.30).opacity(0.14))
                                .overlay(Capsule().stroke(Color(red: 1.0, green: 0.72, blue: 0.38).opacity(0.28), lineWidth: 0.8))
                        )

                    ZStack {
                        Circle()
                            .stroke(Color(red: 1.0, green: 0.68, blue: 0.34).opacity(0.28), lineWidth: 1.5)
                            .frame(width: 108, height: 108)
                            .scaleEffect(pulse ? 1.08 : 0.94)

                        Circle()
                            .fill(AppAccents.checkinGradient.opacity(0.22))
                            .frame(width: 88, height: 88)

                        Image(systemName: "alarm.fill")
                            .font(.system(size: 38, weight: .semibold))
                            .foregroundStyle(AppAccents.checkinGradient)
                    }

                    VStack(spacing: 8) {
                        Text("该打卡了")
                            .font(.system(size: 54, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text(TimeFormatting.formatClockTimeWithSeconds(engine.now))
                            .font(.system(size: 28, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.76))
                    }

                    TactilePillButton(
                        title: "我打卡了",
                        icon: "checkmark.circle.fill",
                        gradient: AppAccents.checkinGradient,
                        isDarkSurface: true,
                        horizontalPadding: 38,
                        verticalPadding: 14,
                        fontSize: 17,
                        action: onConfirm
                    )
                    .padding(.top, 6)

                    Text(isGuarded ? "确认完成打卡后点击上方按钮" : "点击「我打卡了」或按回车关闭")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Color.white.opacity(0.50))
                }
                .padding(.horizontal, 64)
                .padding(.vertical, 46)
                .background(
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(Color.white.opacity(0.065))
                        .overlay(
                            RoundedRectangle(cornerRadius: 32, style: .continuous)
                                .stroke(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.22), Color.white.opacity(0.05)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 1.1
                                )
                        )
                        .shadow(color: .black.opacity(0.42), radius: 42, x: 0, y: 18)
                )
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "alarm.fill")
                        .font(.system(size: 38, weight: .medium))
                        .foregroundStyle(AppAccents.checkinGradient)
                    Text("该打卡了")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("请在主屏幕点击「我打卡了」")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.white.opacity(0.66))
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
