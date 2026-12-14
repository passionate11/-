import EyeRestCore
import SwiftUI

struct RestOverlayView: View {
    @ObservedObject var engine: AppEngine
    let isPrimaryScreen: Bool
    let keyboardGuardUntil: Date
    let onFinish: () -> Void
    let onSnooze: () -> Void
    let onExtend: () -> Void
    let onSkip: () -> Void
    let onYieldBackgroundTap: () -> Void

    @State private var breathingExpanded = false
    @State private var orbDrift = false

    private var palette: RestThemePalette {
        RestThemePalette.palette(for: engine.settings.restStyle)
    }

    private var session: ActiveRestSession? {
        engine.activeRest
    }

    private var remaining: TimeInterval {
        session?.remaining(at: engine.now) ?? 0
    }

    private var progress: Double {
        session?.progress(at: engine.now) ?? 0
    }

    private var isKeyboardGuarded: Bool {
        engine.now < keyboardGuardUntil
    }

    private var stages: [RestStage] {
        guard let kind = session?.kind else { return [] }
        return RestStageLibrary.stages(for: kind, settings: engine.settings)
    }

    private var activeStageIndex: Int {
        guard let session, !stages.isEmpty else { return 0 }
        let elapsed = max(0, session.totalDuration - remaining)
        let ratio = min(0.999, max(0, elapsed / max(1, session.totalDuration)))
        return min(stages.count - 1, Int(floor(ratio * Double(stages.count))))
    }

    private var stageLocalProgress: Double {
        guard let session, !stages.isEmpty else { return 0 }
        let elapsed = max(0, session.totalDuration - remaining)
        let ratio = min(0.999, max(0, elapsed / max(1, session.totalDuration)))
        let count = Double(stages.count)
        let start = Double(activeStageIndex) / count
        let end = Double(activeStageIndex + 1) / count
        return min(1, max(0.06, (ratio - start) / max(0.001, end - start)))
    }

    var body: some View {
        ZStack {
            atmosphericBackdrop
                .contentShape(Rectangle())
                .onTapGesture {
                    if !engine.settings.restWindowTopmost {
                        onYieldBackgroundTap()
                    }
                }

            if isPrimaryScreen {
                primaryCard
            } else {
                secondaryAmbientView
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                breathingExpanded = true
            }
            withAnimation(.easeInOut(duration: 9.0).repeatForever(autoreverses: true)) {
                orbDrift = true
            }
        }
    }

    // MARK: - Layered Atmospheric Mesh Backdrop

    private var atmosphericBackdrop: some View {
        GeometryReader { geo in
            ZStack {
                VisualEffectView(
                    material: palette.isDark ? .fullScreenUI : .hudWindow,
                    blendingMode: .behindWindow
                )

                LinearGradient(
                    colors: [
                        palette.backdropTop.opacity(0.86),
                        palette.backdropMid.opacity(0.88),
                        palette.backdropBottom.opacity(0.92)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Drifting organic light orbs (3-point atmospheric illumination)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.orbPrimary.opacity(palette.isDark ? 0.30 : 0.28), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 360
                        )
                    )
                    .frame(width: 720, height: 720)
                    .position(
                        x: geo.size.width * (orbDrift ? 0.28 : 0.22),
                        y: geo.size.height * (orbDrift ? 0.24 : 0.30)
                    )
                    .blur(radius: 40)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.orbSecondary.opacity(palette.isDark ? 0.24 : 0.24), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 340
                        )
                    )
                    .frame(width: 680, height: 680)
                    .position(
                        x: geo.size.width * (orbDrift ? 0.76 : 0.82),
                        y: geo.size.height * (orbDrift ? 0.74 : 0.66)
                    )
                    .blur(radius: 44)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.orbWarm.opacity(palette.isDark ? 0.16 : 0.22), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 280
                        )
                    )
                    .frame(width: 560, height: 560)
                    .position(
                        x: geo.size.width * (orbDrift ? 0.74 : 0.68),
                        y: geo.size.height * (orbDrift ? 0.22 : 0.28)
                    )
                    .blur(radius: 36)

                // Subtle twilight stardust accents for pixel window theme
                if palette.style == .pixel {
                    Canvas { ctx, size in
                        let seeds: [(CGFloat, CGFloat, CGFloat)] = [
                            (0.12, 0.16, 2.5), (0.24, 0.11, 2.0), (0.82, 0.14, 3.0),
                            (0.88, 0.28, 2.0), (0.16, 0.78, 2.2), (0.85, 0.82, 2.5),
                            (0.68, 0.12, 1.8), (0.35, 0.86, 2.0)
                        ]
                        for (rx, ry, r) in seeds {
                            let rect = CGRect(x: size.width * rx, y: size.height * ry, width: r, height: r)
                            ctx.fill(Path(rect), with: .color(.white.opacity(0.32)))
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Primary Interactive Sanctuary Card

    private var primaryCard: some View {
        let kind = session?.kind ?? .eye
        let currentStage = stages.indices.contains(activeStageIndex) ? stages[activeStageIndex] : nil
        let nextStage = stages.indices.contains(activeStageIndex + 1) ? stages[activeStageIndex + 1] : nil

        return VStack(spacing: 22) {
            // Top eyebrow row
            HStack {
                HStack(spacing: 7) {
                    ZStack {
                        Circle()
                            .fill(palette.accent.opacity(0.18))
                        Image(systemName: kind.symbolName)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.accent)
                    }
                    .frame(width: 24, height: 24)

                    Text("\(Brand.name) · \(engine.settings.restStyle.title)")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.secondaryText)
                }

                Spacer()

                if isKeyboardGuarded {
                    HStack(spacing: 5) {
                        Image(systemName: "hand.raised.fill")
                            .font(.system(size: 10.5))
                        Text("防误触保护")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(palette.secondaryText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4.5)
                    .background(
                        Capsule()
                            .fill(palette.primaryText.opacity(palette.isDark ? 0.09 : 0.06))
                    )
                } else {
                    Text("⏎ 完成 · S 推迟 · Esc 跳过")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.secondaryText.opacity(0.76))
                }
            }

            // Editorial title & calm subtitle
            VStack(spacing: 8) {
                Text(headlineText(for: kind))
                    .font(.system(size: 32, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.primaryText)

                Text(currentStage?.message ?? subtitleText(for: kind))
                    .font(.system(size: 15))
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .frame(maxWidth: 480)
            }

            // Sculpted Breathing Halo + Dual-Tone Gradient Countdown Ring
            ZStack {
                // Outer soft breathing aura
                Circle()
                    .fill(palette.accent.opacity(palette.isDark ? 0.14 : 0.12))
                    .frame(width: 248, height: 248)
                    .scaleEffect(breathingExpanded ? 1.07 : 0.94)
                    .blur(radius: 14)

                // Outer delicate breathing orbit ring
                Circle()
                    .stroke(palette.accent.opacity(palette.isDark ? 0.24 : 0.22), lineWidth: 1.2)
                    .frame(width: 242, height: 242)
                    .scaleEffect(breathingExpanded ? 1.04 : 0.96)

                // Inner subtle glass disc behind countdown
                Circle()
                    .fill(palette.primaryText.opacity(palette.isDark ? 0.04 : 0.03))
                    .frame(width: 204, height: 204)

                GradientProgressRing(
                    progress: progress,
                    gradient: palette.accentGradient,
                    trackColor: palette.primaryText.opacity(palette.isDark ? 0.10 : 0.08),
                    lineWidth: 8,
                    glowColor: palette.accent
                )
                .frame(width: 218, height: 218)
                .animation(.linear(duration: 0.9), value: remaining)

                VStack(spacing: 8) {
                    Text(TimeFormatting.formatDuration(remaining))
                        .font(.system(size: 56, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)

                    HStack(spacing: 6) {
                        Circle()
                            .fill(palette.accent)
                            .frame(width: 6, height: 6)
                            .scaleEffect(breathingExpanded ? 1.35 : 0.72)
                        Text(breathingExpanded ? "深吸气 · 放松眼周" : "缓呼气 · 看向远处")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(palette.secondaryText)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(palette.primaryText.opacity(palette.isDark ? 0.07 : 0.05))
                    )
                }
            }
            .frame(width: 256, height: 256)

            // Stage or suggestion module
            if (kind == .stand || kind == .eyeExercise), let currentStage {
                standStageCard(current: currentStage, next: nextStage)
            } else if let currentStage {
                eyeSuggestionPill(stage: currentStage)
            }

            // Action bar
            HStack(spacing: 11) {
                TactilePillButton(
                    title: "完成",
                    icon: "checkmark",
                    gradient: palette.accentGradient,
                    isDarkSurface: palette.isDark,
                    horizontalPadding: 22,
                    verticalPadding: 10.5,
                    fontSize: 13.5,
                    action: onFinish
                )

                TactilePillButton(
                    title: kind == .eyeExercise ? "稍后 10 分钟" : "稍后 5 分钟",
                    icon: "clock.arrow.circlepath",
                    tint: palette.primaryText,
                    isDarkSurface: palette.isDark,
                    horizontalPadding: 16,
                    verticalPadding: 10.5,
                    fontSize: 13.5,
                    action: onSnooze
                )

                TactilePillButton(
                    title: "延长 1 分钟",
                    icon: "plus",
                    tint: palette.primaryText,
                    isDarkSurface: palette.isDark,
                    horizontalPadding: 16,
                    verticalPadding: 10.5,
                    fontSize: 13.5,
                    action: onExtend
                )

                TactilePillButton(
                    title: "跳过本次",
                    icon: "forward.end",
                    tint: palette.secondaryText,
                    isDarkSurface: palette.isDark,
                    horizontalPadding: 15,
                    verticalPadding: 10.5,
                    fontSize: 13.5,
                    action: onSkip
                )
            }
            .padding(.top, 2)

            if !engine.settings.restWindowTopmost {
                Text("非置顶模式 · 点击背景空白或切换应用可暂时收起")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.secondaryText.opacity(0.68))
            }
        }
        .padding(.horizontal, 38)
        .padding(.vertical, 30)
        .frame(width: 660)
        .background(
            RoundedRectangle(cornerRadius: palette.cornerRadius, style: .continuous)
                .fill(palette.cardTint)
                .overlay(
                    RoundedRectangle(cornerRadius: palette.cornerRadius, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [palette.cardTopBorder, palette.cardBottomBorder],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: palette.style == .pixel ? 1.8 : 1.1
                        )
                )
                .shadow(
                    color: Color.black.opacity(palette.isDark ? 0.42 : 0.12),
                    radius: 40,
                    x: 0,
                    y: 18
                )
        )
    }

    // MARK: - Secondary Monitor Cohesive Ambient View

    private var secondaryAmbientView: some View {
        let kind = session?.kind ?? .eye
        return VStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(palette.accent.opacity(0.22), lineWidth: 1.5)
                    .frame(width: 148, height: 148)
                    .scaleEffect(breathingExpanded ? 1.06 : 0.94)

                GradientProgressRing(
                    progress: progress,
                    gradient: palette.accentGradient,
                    trackColor: palette.primaryText.opacity(0.08),
                    lineWidth: 5,
                    glowColor: palette.accent
                )
                .frame(width: 126, height: 126)

                VStack(spacing: 4) {
                    Image(systemName: kind.symbolName)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(palette.accent)
                    Text(TimeFormatting.formatDuration(remaining))
                        .font(.system(size: 28, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                }
            }

            Text(secondaryHint(for: kind))
                .font(.system(size: 15.5, weight: .medium))
                .foregroundStyle(palette.secondaryText)
        }
    }

    // MARK: - Suggestion & Stand Timeline

    private func eyeSuggestionPill(stage: RestStage) -> some View {
        HStack(spacing: 11) {
            ZStack {
                Circle()
                    .fill(palette.accent.opacity(0.16))
                Image(systemName: stage.symbolName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(palette.accent)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text("阶段 \(activeStageIndex + 1)/\(stages.count) · \(stage.title)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.secondaryText)
                Text(stage.suggestion)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .frame(maxWidth: 540)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(palette.primaryText.opacity(palette.isDark ? 0.07 : 0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(palette.cardTopBorder.opacity(0.45), lineWidth: 0.8)
                )
        )
    }

    private func standStageCard(current: RestStage, next: RestStage?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(Array(stages.enumerated()), id: \.offset) { idx, st in
                    HStack(spacing: 4) {
                        if idx < activeStageIndex {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                        }
                        Text(st.title)
                            .font(.system(size: 11, weight: idx == activeStageIndex ? .semibold : .medium))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(
                                idx == activeStageIndex
                                    ? AnyShapeStyle(palette.accentGradient)
                                    : AnyShapeStyle(
                                        idx < activeStageIndex
                                            ? palette.accent.opacity(0.22)
                                            : palette.primaryText.opacity(palette.isDark ? 0.08 : 0.06)
                                    )
                            )
                    )
                    .foregroundStyle(idx == activeStageIndex ? Color.white : palette.secondaryText)
                }
                Spacer()
                Text("\(activeStageIndex + 1)/\(stages.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
            }

            Text("现在：\(current.suggestion)")
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(palette.primaryText)

            if let next {
                Text("下一步：\(next.title) · \(next.suggestion)")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.primaryText.opacity(0.10))
                    Capsule()
                        .fill(palette.accentGradient)
                        .frame(width: max(8, geo.size.width * CGFloat(stageLocalProgress)))
                }
            }
            .frame(height: 4.5)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(maxWidth: 550)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(palette.primaryText.opacity(palette.isDark ? 0.075 : 0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(palette.cardTopBorder.opacity(0.45), lineWidth: 0.8)
                )
        )
    }

    private func secondaryHint(for kind: ReminderKind) -> String {
        switch kind {
        case .stand: "站起来舒展一下 · 离开屏幕"
        case .eyeExercise: "闭上双眼做眼保健操 · 听提示音换节"
        case .eye: "抬头看向 6 米外 · 让双眼放松"
        }
    }

    private func headlineText(for kind: ReminderKind) -> String {
        switch kind {
        case .stand:
            let hasCustom = !RestStageLibrary.parseCustomStages(engine.settings.standCustomStagesText).isEmpty
            let name = hasCustom ? "自定义阶段" : engine.settings.standRoutine.title
            return "站立活动 · \(name)"
        case .eyeExercise:
            return "眼保健操 · 四节护眼"
        case .eye:
            return engine.settings.eyeMode == .pomodoro ? "番茄休息时间" : "抬头看向 6 米外"
        }
    }

    private func subtitleText(for kind: ReminderKind) -> String {
        switch kind {
        case .stand:
            return "\(engine.settings.standRoutine.summary) \(engine.settings.standIntensity.suffix)"
        case .eyeExercise:
            return "闭上双眼跟着节奏轻柔按揉，听见轻提示音自动切换下一节。"
        case .eye:
            return engine.settings.eyeMode == .pomodoro
                ? "站起来喝水走几步，下一轮专注会更轻松。"
                : "让眼睛从屏幕焦距里出来，听见轻提示音再回来。"
        }
    }
}
