import AppKit
import EyeRestCore

@MainActor
public enum MenuBarIconRenderer {
    public enum VisualState: Hashable {
        case normal(step: Int)     // 0...24 quantized progress
        case resting(ReminderKind)
        case paused
        case idle
        case lightDistraction
    }

    private struct CacheKey: Hashable {
        let style: MenuBarIconStyle
        let state: VisualState
    }

    private static var cache: [CacheKey: NSImage] = [:]

    public static func icon(style: MenuBarIconStyle, state: VisualState) -> NSImage {
        let key = CacheKey(style: style, state: state)
        if let cached = cache[key] {
            return cached
        }
        let image = render(style: style, state: state)
        cache[key] = image
        return image
    }

    public static func previewImage(style: MenuBarIconStyle) -> NSImage {
        icon(style: style, state: .normal(step: 16))
    }

    private static func render(style: MenuBarIconStyle, state: VisualState) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setStroke()
            NSColor.black.setFill()

            switch state {
            case .paused:
                drawPausedGlyph(in: rect)
            case .idle:
                drawIdleGlyph(in: rect)
            case .resting(.stand):
                drawStandActiveGlyph(in: rect)
            case .resting(.eye), .resting(.eyeExercise):
                drawEyeRestingGlyph(in: rect)
            case .lightDistraction:
                drawLightDistractionGlyph(style: style, in: rect)
            case .normal(let step):
                switch style {
                case .ring:
                    drawBreathingRing(progress: CGFloat(step) / 24.0, in: rect)
                case .calmLid:
                    drawCalmClosedEye(in: rect)
                case .leaf:
                    drawMinimalLeaf(in: rect)
                case .horizon:
                    drawZenHorizon(in: rect)
                }
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    // MARK: - 1. Minimal Breathing Progress Ring

    private static func drawBreathingRing(progress: CGFloat, in rect: NSRect) {
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius: CGFloat = 6.5

        // Subtle translucent base track
        let track = NSBezierPath()
        track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
        track.lineWidth = 1.45
        NSColor.black.withAlphaComponent(0.32).setStroke()
        track.stroke()

        // Crisp clockwise progress arc starting from 12 o'clock (90° in Cocoa coords)
        let clamped = max(0.08, min(1.0, progress))
        let startAngle: CGFloat = 90
        let endAngle: CGFloat = 90 - 360 * clamped
        let arc = NSBezierPath()
        arc.appendArc(withCenter: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
        arc.lineWidth = 1.85
        arc.lineCapStyle = .round
        NSColor.black.setStroke()
        arc.stroke()

        // Calm center breathing dot
        let dotR: CGFloat = 2.0
        let dot = NSBezierPath(ovalIn: NSRect(x: center.x - dotR, y: center.y - dotR, width: dotR * 2, height: dotR * 2))
        NSColor.black.setFill()
        dot.fill()
    }

    // MARK: - 2. Serene Closed Eye (Relaxed Eyelid)

    private static func drawCalmClosedEye(in rect: NSRect) {
        let cx = rect.midX
        let cy = rect.midY + 0.8

        // Gentle downward-curving relaxed eyelid arc
        let lid = NSBezierPath()
        lid.move(to: NSPoint(x: cx - 6.6, y: cy + 1.6))
        lid.curve(
            to: NSPoint(x: cx + 6.6, y: cy + 1.6),
            controlPoint1: NSPoint(x: cx - 3.0, y: cy - 3.6),
            controlPoint2: NSPoint(x: cx + 3.0, y: cy - 3.6)
        )
        lid.lineWidth = 1.7
        lid.lineCapStyle = .round
        NSColor.black.setStroke()
        lid.stroke()

        // Three delicate minimal downward lashes
        let lashes: [(NSPoint, NSPoint)] = [
            (NSPoint(x: cx - 3.6, y: cy - 1.5), NSPoint(x: cx - 4.7, y: cy - 3.7)),
            (NSPoint(x: cx, y: cy - 2.4), NSPoint(x: cx, y: cy - 4.9)),
            (NSPoint(x: cx + 3.6, y: cy - 1.5), NSPoint(x: cx + 4.7, y: cy - 3.7))
        ]
        for (start, end) in lashes {
            let p = NSBezierPath()
            p.move(to: start)
            p.line(to: end)
            p.lineWidth = 1.35
            p.lineCapStyle = .round
            p.stroke()
        }
    }

    // MARK: - 3. Minimal Pine / Botanical Leaf

    private static func drawMinimalLeaf(in rect: NSRect) {
        let leaf = NSBezierPath()
        leaf.move(to: NSPoint(x: 3.4, y: 3.6))
        leaf.curve(
            to: NSPoint(x: 14.6, y: 14.6),
            controlPoint1: NSPoint(x: 3.2, y: 11.4),
            controlPoint2: NSPoint(x: 8.6, y: 15.0)
        )
        leaf.curve(
            to: NSPoint(x: 3.4, y: 3.6),
            controlPoint1: NSPoint(x: 14.8, y: 8.6),
            controlPoint2: NSPoint(x: 11.2, y: 3.4)
        )
        leaf.close()
        leaf.lineWidth = 1.55
        leaf.lineJoinStyle = .round
        NSColor.black.setStroke()
        leaf.stroke()

        // Central vein + tiny stem
        let vein = NSBezierPath()
        vein.move(to: NSPoint(x: 2.4, y: 2.6))
        vein.curve(
            to: NSPoint(x: 11.4, y: 11.4),
            controlPoint1: NSPoint(x: 5.5, y: 5.5),
            controlPoint2: NSPoint(x: 8.5, y: 8.5)
        )
        vein.lineWidth = 1.35
        vein.lineCapStyle = .round
        vein.stroke()
    }

    // MARK: - 4. Zen Horizon (Look Far Away)

    private static func drawZenHorizon(in rect: NSRect) {
        let cx = rect.midX
        let horizonY: CGFloat = 6.0

        // Rising half-sun arc
        let sun = NSBezierPath()
        sun.appendArc(withCenter: NSPoint(x: cx, y: horizonY), radius: 3.8, startAngle: 0, endAngle: 180)
        sun.lineWidth = 1.55
        sun.lineCapStyle = .round
        NSColor.black.setStroke()
        sun.stroke()

        // Three delicate radiating sunrise rays (45°, 90°, 135°)
        let rayAngles: [CGFloat] = [42, 90, 138]
        for deg in rayAngles {
            let rad = deg * .pi / 180.0
            let r1: CGFloat = 5.6
            let r2: CGFloat = 7.4
            let ray = NSBezierPath()
            ray.move(to: NSPoint(x: cx + cos(rad) * r1, y: horizonY + sin(rad) * r1))
            ray.line(to: NSPoint(x: cx + cos(rad) * r2, y: horizonY + sin(rad) * r2))
            ray.lineWidth = 1.4
            ray.lineCapStyle = .round
            ray.stroke()
        }

        // Main horizon line
        let line1 = NSBezierPath()
        line1.move(to: NSPoint(x: 2.0, y: horizonY))
        line1.line(to: NSPoint(x: 16.0, y: horizonY))
        line1.lineWidth = 1.55
        line1.lineCapStyle = .round
        line1.stroke()

        // Gentle water reflection line beneath
        let line2 = NSBezierPath()
        line2.move(to: NSPoint(x: 5.0, y: 3.0))
        line2.line(to: NSPoint(x: 13.0, y: 3.0))
        line2.lineWidth = 1.35
        line2.lineCapStyle = .round
        NSColor.black.withAlphaComponent(0.50).setStroke()
        line2.stroke()
    }

    // MARK: - State Overlays (Paused / Idle / Resting / Light Distraction)

    private static func drawPausedGlyph(in rect: NSRect) {
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let ring = NSBezierPath()
        ring.appendArc(withCenter: center, radius: 6.5, startAngle: 0, endAngle: 360)
        ring.lineWidth = 1.45
        NSColor.black.withAlphaComponent(0.45).setStroke()
        ring.stroke()

        let bar1 = NSBezierPath(roundedRect: NSRect(x: center.x - 2.6, y: center.y - 3.0, width: 1.7, height: 6.0), xRadius: 0.8, yRadius: 0.8)
        let bar2 = NSBezierPath(roundedRect: NSRect(x: center.x + 0.9, y: center.y - 3.0, width: 1.7, height: 6.0), xRadius: 0.8, yRadius: 0.8)
        NSColor.black.setFill()
        bar1.fill()
        bar2.fill()
    }

    private static func drawIdleGlyph(in rect: NSRect) {
        // Minimal crescent moon for idle/away
        let path = NSBezierPath()
        let center = NSPoint(x: rect.midX + 0.5, y: rect.midY)
        path.appendArc(withCenter: center, radius: 5.8, startAngle: 48, endAngle: 302)
        path.curve(
            to: NSPoint(x: center.x + 5.8 * cos(48 * .pi / 180), y: center.y + 5.8 * sin(48 * .pi / 180)),
            controlPoint1: NSPoint(x: center.x - 1.2, y: center.y - 2.2),
            controlPoint2: NSPoint(x: center.x - 1.2, y: center.y + 2.2)
        )
        path.close()
        path.lineWidth = 1.5
        path.lineJoinStyle = .round
        NSColor.black.withAlphaComponent(0.72).setStroke()
        path.stroke()
    }

    private static func drawEyeRestingGlyph(in rect: NSRect) {
        // Concentric calm breathing double ring
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let outer = NSBezierPath()
        outer.appendArc(withCenter: center, radius: 6.6, startAngle: 0, endAngle: 360)
        outer.lineWidth = 1.4
        NSColor.black.withAlphaComponent(0.45).setStroke()
        outer.stroke()

        let inner = NSBezierPath(ovalIn: NSRect(x: center.x - 3.4, y: center.y - 3.4, width: 6.8, height: 6.8))
        NSColor.black.setFill()
        inner.fill()
    }

    private static func drawStandActiveGlyph(in rect: NSRect) {
        // Clean upward chevron inside calm ring (stand up!)
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let ring = NSBezierPath()
        ring.appendArc(withCenter: center, radius: 6.5, startAngle: 0, endAngle: 360)
        ring.lineWidth = 1.5
        NSColor.black.setStroke()
        ring.stroke()

        let chevron = NSBezierPath()
        chevron.move(to: NSPoint(x: center.x - 2.8, y: center.y - 1.2))
        chevron.line(to: NSPoint(x: center.x, y: center.y + 2.2))
        chevron.line(to: NSPoint(x: center.x + 2.8, y: center.y - 1.2))
        chevron.lineWidth = 1.65
        chevron.lineCapStyle = .round
        chevron.lineJoinStyle = .round
        chevron.stroke()
    }

    private static func drawLightDistractionGlyph(style: MenuBarIconStyle, in rect: NSRect) {
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let dashed = NSBezierPath()
        dashed.appendArc(withCenter: center, radius: 6.5, startAngle: 0, endAngle: 360)
        let pattern: [CGFloat] = [2.6, 2.2]
        dashed.setLineDash(pattern, count: 2, phase: 0)
        dashed.lineWidth = 1.55
        dashed.lineCapStyle = .round
        NSColor.black.withAlphaComponent(0.75).setStroke()
        dashed.stroke()

        let dot = NSBezierPath(ovalIn: NSRect(x: center.x - 1.6, y: center.y - 1.6, width: 3.2, height: 3.2))
        NSColor.black.withAlphaComponent(0.65).setFill()
        dot.fill()
    }
}
