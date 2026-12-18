import SwiftUI

/// Deterministic hole definition in normalized instantaneous-sphere-radius (`R`) coordinates.
struct PopHole: Sendable {
    let posX: CGFloat
    let posY: CGFloat
    let radX: CGFloat
    let radY: CGFloat
    let rot: CGFloat
    let start: Double
    let end: Double
    let grow: CGFloat
}

/// Deterministic curved arc wisp emitted along snapped liquid rims.
struct PopArcWisp: Sendable {
    let deg: CGFloat
    let span: CGFloat
    let rad: CGFloat
    let width: CGFloat
    let drift: CGFloat
    let start: Double
    let end: Double
    let isFront: Bool
}

/// Deterministic tangent-aligned droplet or pinpoint mist speck.
struct PopDroplet: Sendable {
    let deg: CGFloat
    let rad: CGFloat
    let drift: CGFloat
    let radX: CGFloat
    let radY: CGFloat
    let start: Double
    let end: Double
    let isFront: Bool
}

/// Pure timing, easing, and geometry helpers for the 360 ms two-layer hollow-sphere bubble pop.
enum SwipeClosePopMath {
    static let totalDurationMs: Double = 360
    static let reducedMotionDurationMs: Double = 150
    static let hapticDelayMs: Double = 75

    static func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
        Swift.min(Swift.max(value, lower), upper)
    }

    static func easeInCubic(_ value: Double) -> Double {
        value * value * value
    }

    static func easeOutCubic(_ value: Double) -> Double {
        let inv = 1 - value
        return 1 - inv * inv * inv
    }

    static func easeInOutCubic(_ value: Double) -> Double {
        value < 0.5 ? 4 * value * value * value : 1 - pow(-2 * value + 2, 3) / 2
    }

    static func easeOutQuad(_ value: Double) -> Double {
        let inv = 1 - value
        return 1 - inv * inv
    }

    static func easeInOutQuad(_ value: Double) -> Double {
        value < 0.5 ? 2 * value * value : 1 - pow(-2 * value + 2, 2) / 2
    }

    /// Relative bulb scale matching the v10 timeline (1.00 -> 1.07 -> 1.13 -> 1.11 -> 1.03 -> 1.02).
    static func scale(at elapsedMs: Double) -> CGFloat {
        let clampedMs = clamp(elapsedMs, min: 0, max: totalDurationMs)
        if clampedMs <= 60 {
            return CGFloat(1.00 + 0.13 * easeInOutQuad(clampedMs / 60))
        }
        if clampedMs <= 105 {
            return CGFloat(1.13 - 0.10 * easeInOutQuad((clampedMs - 60) / 45))
        }
        if clampedMs <= 195 {
            return CGFloat(1.03 - 0.01 * easeInOutQuad((clampedMs - 105) / 90))
        }
        return 1.02
    }

    /// `xmark` scales smoothly from 1.0 to 0.0 with `easeInCubic` over 0 to 45 ms.
    static func xmarkScale(at elapsedMs: Double) -> CGFloat {
        guard elapsedMs < 45 else { return 0 }
        let unit = clamp(elapsedMs / 45, min: 0, max: 1)
        return CGFloat(1 - easeInCubic(unit))
    }

    /// Combined two-layer film opacity fades smoothly from 1 to 0 over 276 to 314 ms.
    static func filmAlpha(at elapsedMs: Double) -> Double {
        if elapsedMs <= 276 { return 1 }
        if elapsedMs >= 314 { return 0 }
        return 1 - easeInOutQuad((elapsedMs - 276) / 38)
    }

    /// Horizontal teardrop tail factor (`1` at release -> `0` pure circle at 56 ms).
    static func horizontalTailFactor(at elapsedMs: Double) -> CGFloat {
        guard elapsedMs < 56 else { return 0 }
        let unit = clamp(elapsedMs / 56, min: 0, max: 1)
        return CGFloat(1 - easeInOutCubic(unit))
    }

    /// Vertical edge-attached neck factor (`1` anchored at edge -> `0` snapped free at 50 ms).
    static func verticalNeckFactor(at elapsedMs: Double) -> CGFloat {
        guard elapsedMs < 50 else { return 0 }
        let unit = clamp(elapsedMs / 50, min: 0, max: 1)
        return CGFloat(1 - easeInOutCubic(unit))
    }

    /// Each hole grows from 0 to 1.0 with `easeOutCubic` over `[t0, t1]`, then 1.0 to `grow` with `easeOutQuad`.
    static func holeScale(for hole: PopHole, at elapsedMs: Double) -> CGFloat {
        guard elapsedMs > hole.start else { return 0 }
        if elapsedMs < hole.end {
            let span = max(hole.end - hole.start, 1)
            return CGFloat(easeOutCubic((elapsedMs - hole.start) / span))
        }
        let span = max(totalDurationMs - hole.end, 1)
        let unit = clamp((elapsedMs - hole.end) / span, min: 0, max: 1)
        return 1 + (hole.grow - 1) * CGFloat(easeOutQuad(unit))
    }

    /// Fades/scales in over the first 14% of `[t0, t1]` and shrinks to 0 with `easeInCubic` over the final 52%.
    static func particleEnvelope(
        startMs: Double, endMs: Double, at elapsedMs: Double
    ) -> (scale: CGFloat, progress: CGFloat)? {
        guard elapsedMs > startMs, elapsedMs < endMs else { return nil }
        let unit = (elapsedMs - startMs) / max(endMs - startMs, 1)
        let fadeInEnd = 0.14
        let fadeOutStart = 0.48
        let envelope: Double
        if unit < fadeInEnd {
            envelope = easeOutQuad(unit / fadeInEnd)
        } else if unit > fadeOutStart {
            envelope = 1 - easeInCubic((unit - fadeOutStart) / (1 - fadeOutStart))
        } else {
            envelope = 1
        }
        guard envelope > 0.001 else { return nil }
        return (scale: CGFloat(envelope), progress: CGFloat(unit))
    }

    /// Floating teardrop centered on `bulbCenter` that smoothly becomes a pure circle as `tailFactor -> 0`.
    static func horizontalBubblePath(
        bulbCenter: CGPoint,
        radius: CGFloat,
        baseStretch: CGFloat,
        progress: CGFloat,
        tailFactor: CGFloat
    ) -> Path {
        guard tailFactor > 0.001 else {
            return Path(ellipseIn: CGRect(
                x: bulbCenter.x - radius,
                y: bulbCenter.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
        }
        let blend = 1 - tailFactor
        let currentStretch = baseStretch * tailFactor
        let totalHeight = radius * 2 + currentStretch
        let topY = bulbCenter.y + radius - totalHeight
        let teardropApex = max(4, radius * (0.48 - 0.16 * progress))
        // Keep the apex compact early so the tail retracts smoothly into the bulb without a peanut waist.
        let apexRadius = teardropApex + (radius - teardropApex) * blend * blend
        let apexCenterY = topY + apexRadius
        let waistY = apexCenterY + (bulbCenter.y - apexCenterY) * (0.52 - 0.18 * blend)
        let shoulderX = apexRadius + (radius - apexRadius) * blend * 0.72

        var path = Path()
        path.addArc(
            center: CGPoint(x: bulbCenter.x, y: apexCenterY),
            radius: apexRadius,
            startAngle: .degrees(-180),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: bulbCenter.x + radius, y: bulbCenter.y),
            control1: CGPoint(x: bulbCenter.x + shoulderX, y: waistY),
            control2: CGPoint(x: bulbCenter.x + radius, y: bulbCenter.y - radius * (0.55 + 0.05 * blend))
        )
        path.addArc(
            center: bulbCenter,
            radius: radius,
            startAngle: .degrees(0),
            endAngle: .degrees(180),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: bulbCenter.x - apexRadius, y: apexCenterY),
            control1: CGPoint(x: bulbCenter.x - radius, y: bulbCenter.y - radius * (0.55 + 0.05 * blend)),
            control2: CGPoint(x: bulbCenter.x - shoulderX, y: waistY)
        )
        path.closeSubpath()
        return path
    }

    /// Edge-attached teardrop anchored on `edge` that stays flush and thins cleanly before snapping free.
    static func verticalBubblePath(
        bulbCenter: CGPoint,
        edge: CloseSwipeEdge,
        radius: CGFloat,
        progress: CGFloat,
        neckFactor: CGFloat
    ) -> Path {
        let baseInwardReach = 12 + 44 * progress
        guard neckFactor > 0.001 else {
            return Path(ellipseIn: CGRect(
                x: bulbCenter.x - radius,
                y: bulbCenter.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
        }
        let shapeHeight = max(radius * 4.4, 60)
        // Stay anchored flush against the physical edge while thinning to a pinch, avoiding a floating flat cut.
        let anchorX = bulbCenter.x - baseInwardReach
        let shapeWidth = baseInwardReach + radius
        let fullNeckHalf = min(shapeHeight / 2, radius * (1.15 + 0.55 * progress))
        let neckHalf = fullNeckHalf * pow(neckFactor, 1.35)
        let pinchX = max(bulbCenter.x - radius * 1.15, anchorX + shapeWidth * 0.28)
        let arcHalfAngle = 104 + (170 - 104) * Double(1 - neckFactor)
        let arcRad = arcHalfAngle * .pi / 180
        let topTangent = CGPoint(
            x: bulbCenter.x + radius * CGFloat(cos(-arcRad)),
            y: bulbCenter.y + radius * CGFloat(sin(-arcRad))
        )
        let waistOffset = (bulbCenter.y - topTangent.y) * (0.28 + 0.72 * neckFactor)

        var path = Path()
        path.move(to: CGPoint(x: anchorX, y: bulbCenter.y - neckHalf))
        path.addCurve(
            to: topTangent,
            control1: CGPoint(x: anchorX, y: bulbCenter.y - neckHalf * 0.45),
            control2: CGPoint(x: pinchX, y: bulbCenter.y - waistOffset)
        )
        path.addArc(
            center: bulbCenter,
            radius: radius,
            startAngle: .degrees(-arcHalfAngle),
            endAngle: .degrees(arcHalfAngle),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: anchorX, y: bulbCenter.y + neckHalf),
            control1: CGPoint(x: pinchX, y: bulbCenter.y + waistOffset),
            control2: CGPoint(x: anchorX, y: bulbCenter.y + neckHalf * 0.45)
        )
        path.closeSubpath()

        if edge == .right {
            let mirror = CGAffineTransform(translationX: bulbCenter.x * 2, y: 0).scaledBy(x: -1, y: 1)
            return path.applying(mirror)
        }
        return path
    }

    /// Small rounded recoil stub flush on the vertical edge (11.8 × 32 pt at 42 ms, shrinking to 0 at 155 ms).
    static func verticalRecoilStub(
        edge: CloseSwipeEdge,
        containerWidth: CGFloat,
        centerY: CGFloat,
        elapsedMs: Double
    ) -> (path: Path, alpha: Double)? {
        guard elapsedMs >= 42, elapsedMs < 155 else { return nil }
        let unit = (elapsedMs - 42) / (155 - 42)
        let factor = 1 - easeOutCubic(unit)
        let width = 11.8 * CGFloat(factor)
        let height = 32.0 * CGFloat(factor)
        guard width > 0.2, height > 0.2 else { return nil }

        let halfH = height / 2
        let ellipseRect: CGRect
        switch edge {
        case .left:
            ellipseRect = CGRect(x: -width, y: centerY - halfH, width: width * 2, height: height)
        case .right:
            ellipseRect = CGRect(x: containerWidth - width, y: centerY - halfH, width: width * 2, height: height)
        }
        return (path: Path(ellipseIn: ellipseRect), alpha: factor)
    }
}

/// Exact RGBA palette matching the finalized v10 specification.
struct SwipeClosePopPalette: Sendable {
    let backInner: Color
    let backOuter: Color
    let frontInner: Color
    let frontOuter: Color
    let rimTopLeft: Color
    let rimMid: Color
    let rimBottom: Color
    let outerContrastRim: Color
    let ambientLiftTop: Color
    let ambientLiftBottom: Color
    let frontDroplet: Color
    let backDroplet: Color
    let rimDroplet: Color

    static func rgba(_ red: Double, _ green: Double, _ blue: Double, _ alpha: Double) -> Color {
        Color(.sRGB, red: red / 255, green: green / 255, blue: blue / 255, opacity: alpha)
    }

    static func resolved(colorScheme: ColorScheme, usesOpaqueFallback: Bool) -> SwipeClosePopPalette {
        if usesOpaqueFallback {
            if colorScheme == .dark {
                return SwipeClosePopPalette(
                    backInner: rgba(36, 63, 18, 0.95),
                    backOuter: rgba(36, 63, 18, 0.95),
                    frontInner: rgba(79, 127, 34, 1.0),
                    frontOuter: rgba(79, 127, 34, 1.0),
                    rimTopLeft: rgba(182, 232, 126, 0.88),
                    rimMid: rgba(182, 232, 126, 0.88),
                    rimBottom: rgba(182, 232, 126, 0.88),
                    outerContrastRim: rgba(14, 28, 8, 0.55),
                    ambientLiftTop: .clear,
                    ambientLiftBottom: .clear,
                    frontDroplet: rgba(79, 127, 34, 1.0),
                    backDroplet: rgba(40, 69, 18, 1.0),
                    rimDroplet: rgba(140, 199, 82, 1.0)
                )
            }
            return SwipeClosePopPalette(
                backInner: rgba(56, 92, 27, 0.95),
                backOuter: rgba(56, 92, 27, 0.95),
                frontInner: rgba(102, 157, 52, 1.0),
                frontOuter: rgba(102, 157, 52, 1.0),
                rimTopLeft: rgba(196, 236, 146, 0.90),
                rimMid: rgba(196, 236, 146, 0.90),
                rimBottom: rgba(196, 236, 146, 0.90),
                outerContrastRim: rgba(24, 48, 12, 0.45),
                ambientLiftTop: .clear,
                ambientLiftBottom: .clear,
                frontDroplet: rgba(102, 157, 52, 1.0),
                backDroplet: rgba(56, 92, 27, 1.0),
                rimDroplet: rgba(154, 212, 96, 1.0)
            )
        }

        if colorScheme == .dark {
            return SwipeClosePopPalette(
                backInner: rgba(56, 108, 32, 0.74),
                backOuter: rgba(68, 128, 38, 0.82),
                frontInner: rgba(102, 174, 46, 0.68),
                frontOuter: rgba(150, 226, 82, 0.90),
                rimTopLeft: rgba(208, 250, 158, 0.92),
                rimMid: rgba(208, 250, 158, 0.36),
                rimBottom: rgba(208, 250, 158, 0.58),
                outerContrastRim: rgba(20, 44, 10, 0.42),
                ambientLiftTop: rgba(226, 255, 194, 0.14),
                ambientLiftBottom: rgba(20, 48, 10, 0.08),
                frontDroplet: rgba(138, 212, 74, 0.95),
                backDroplet: rgba(66, 122, 36, 0.82),
                rimDroplet: rgba(182, 240, 120, 0.96)
            )
        }

        return SwipeClosePopPalette(
            backInner: rgba(64, 114, 30, 0.52),
            backOuter: rgba(54, 98, 24, 0.62),
            frontInner: rgba(102, 160, 48, 0.60),
            frontOuter: rgba(146, 206, 84, 0.86),
            rimTopLeft: rgba(214, 248, 172, 0.92),
            rimMid: rgba(214, 248, 172, 0.38),
            rimBottom: rgba(214, 248, 172, 0.62),
            outerContrastRim: rgba(28, 56, 12, 0.32),
            ambientLiftTop: rgba(232, 255, 206, 0.12),
            ambientLiftBottom: rgba(28, 58, 12, 0.06),
            frontDroplet: rgba(112, 176, 54, 0.90),
            backDroplet: rgba(58, 100, 26, 0.72),
            rimDroplet: rgba(154, 214, 92, 0.92)
        )
    }
}

/// Deterministic two-layer hollow-sphere rupture tables from the v10 specification.
enum SwipeClosePopTables {
    static let frontHoles: [PopHole] = [
        // Primary 8 ovals (visible at 105 ms)
        PopHole(posX: 0.04, posY: -0.10, radX: 0.21, radY: 0.16, rot: -0.08, start: 75, end: 114, grow: 2.05),
        PopHole(posX: -0.54, posY: 0.04, radX: 0.20, radY: 0.14, rot: 0.18, start: 78, end: 116, grow: 1.95),
        PopHole(posX: -0.34, posY: 0.16, radX: 0.16, radY: 0.12, rot: -0.22, start: 82, end: 118, grow: 2.00),
        PopHole(posX: 0.48, posY: 0.15, radX: 0.19, radY: 0.15, rot: -0.30, start: 79, end: 116, grow: 2.00),
        PopHole(posX: 0.03, posY: 0.40, radX: 0.17, radY: 0.16, rot: 0.10, start: 81, end: 118, grow: 2.15),
        PopHole(posX: 0.48, posY: 0.46, radX: 0.15, radY: 0.13, rot: 0.44, start: 84, end: 120, grow: 1.95),
        PopHole(posX: -0.06, posY: -0.56, radX: 0.11, radY: 0.08, rot: -0.12, start: 88, end: 124, grow: 2.35),
        PopHole(posX: -0.44, posY: 0.46, radX: 0.09, radY: 0.08, rot: -0.35, start: 90, end: 126, grow: 2.10),

        // Secondary interior holes (150-195 ms uneven web)
        PopHole(posX: -0.28, posY: -0.42, radX: 0.22, radY: 0.17, rot: 0.26, start: 116, end: 168, grow: 1.85),
        PopHole(posX: 0.34, posY: -0.34, radX: 0.20, radY: 0.15, rot: -0.28, start: 128, end: 184, grow: 1.80),
        PopHole(posX: -0.18, posY: -0.12, radX: 0.19, radY: 0.16, rot: 0.14, start: 122, end: 178, grow: 1.95),
        PopHole(posX: 0.26, posY: 0.04, radX: 0.18, radY: 0.15, rot: -0.18, start: 130, end: 186, grow: 1.90),
        PopHole(posX: -0.24, posY: 0.50, radX: 0.20, radY: 0.16, rot: 0.16, start: 136, end: 196, grow: 1.70),
        PopHole(posX: 0.28, posY: 0.56, radX: 0.18, radY: 0.14, rot: -0.22, start: 146, end: 206, grow: 1.55),
        PopHole(posX: -0.62, posY: -0.34, radX: 0.20, radY: 0.16, rot: 0.38, start: 138, end: 196, grow: 1.85),
        PopHole(posX: 0.66, posY: -0.26, radX: 0.19, radY: 0.15, rot: -0.42, start: 152, end: 210, grow: 1.75),

        // Asymmetric central clearing (delayed so 195 ms stays a lacy web)
        PopHole(posX: -0.10, posY: -0.12, radX: 0.44, radY: 0.36, rot: -0.16, start: 194, end: 268, grow: 1.48),
        PopHole(posX: 0.24, posY: 0.10, radX: 0.40, radY: 0.32, rot: 0.22, start: 198, end: 272, grow: 1.48),
        PopHole(posX: -0.20, posY: 0.28, radX: 0.38, radY: 0.30, rot: 0.12, start: 202, end: 274, grow: 1.42),
        PopHole(posX: 0.06, posY: -0.50, radX: 0.32, radY: 0.24, rot: -0.08, start: 204, end: 276, grow: 1.45),

        // Early outer rim bites (150-195 ms organic scallops)
        PopHole(posX: -0.50, posY: -0.86, radX: 0.20, radY: 0.15, rot: 0.48, start: 132, end: 218, grow: 1.72),
        PopHole(posX: 0.54, posY: -0.84, radX: 0.18, radY: 0.14, rot: -0.46, start: 148, end: 230, grow: 1.68),
        PopHole(posX: -0.96, posY: -0.04, radX: 0.16, radY: 0.18, rot: 0.10, start: 150, end: 232, grow: 1.78),
        PopHole(posX: 0.96, posY: 0.18, radX: 0.18, radY: 0.20, rot: -0.12, start: 146, end: 228, grow: 1.78),
        PopHole(posX: -0.86, posY: 0.52, radX: 0.20, radY: 0.16, rot: -0.42, start: 142, end: 226, grow: 1.75),
        PopHole(posX: 0.84, posY: 0.54, radX: 0.22, radY: 0.17, rot: 0.40, start: 162, end: 244, grow: 1.72),

        // Flank carving (195-245 ms sharp-tipped concave ribbons, fuller bottom arc)
        PopHole(posX: -0.88, posY: -0.48, radX: 0.28, radY: 0.24, rot: 0.42, start: 178, end: 256, grow: 1.55),
        PopHole(posX: 0.90, posY: -0.42, radX: 0.26, radY: 0.22, rot: -0.38, start: 184, end: 262, grow: 1.55),
        PopHole(posX: -0.92, posY: 0.26, radX: 0.26, radY: 0.22, rot: -0.24, start: 186, end: 264, grow: 1.58),
        PopHole(posX: 0.94, posY: -0.10, radX: 0.24, radY: 0.22, rot: 0.10, start: 182, end: 260, grow: 1.60),
        PopHole(posX: -0.20, posY: -0.96, radX: 0.26, radY: 0.18, rot: 0.16, start: 188, end: 266, grow: 1.68),
        PopHole(posX: 0.28, posY: -0.94, radX: 0.26, radY: 0.18, rot: -0.20, start: 196, end: 274, grow: 1.68),
        PopHole(posX: -0.60, posY: 0.80, radX: 0.28, radY: 0.22, rot: -0.38, start: 196, end: 276, grow: 1.58),
        PopHole(posX: 0.62, posY: 0.78, radX: 0.28, radY: 0.22, rot: 0.38, start: 202, end: 280, grow: 1.58),
        PopHole(posX: -0.28, posY: 0.72, radX: 0.22, radY: 0.16, rot: 0.26, start: 214, end: 288, grow: 1.55),
        PopHole(posX: 0.30, posY: 0.70, radX: 0.22, radY: 0.16, rot: -0.26, start: 218, end: 292, grow: 1.55),

        // Final sweep (dissolves bottom splash and last slivers by 312 ms)
        PopHole(posX: -0.02, posY: 0.94, radX: 0.30, radY: 0.20, rot: 0.04, start: 236, end: 308, grow: 1.72),
        PopHole(posX: -0.36, posY: 0.88, radX: 0.30, radY: 0.24, rot: 0.18, start: 238, end: 310, grow: 1.55),
        PopHole(posX: 0.36, posY: 0.86, radX: 0.30, radY: 0.24, rot: -0.18, start: 240, end: 312, grow: 1.55),
        PopHole(posX: -0.76, posY: -0.62, radX: 0.30, radY: 0.24, rot: 0.55, start: 232, end: 306, grow: 1.55),
        PopHole(posX: 0.76, posY: -0.58, radX: 0.30, radY: 0.24, rot: -0.55, start: 234, end: 308, grow: 1.55),
        PopHole(posX: 0.04, posY: -0.96, radX: 0.28, radY: 0.20, rot: 0.02, start: 234, end: 308, grow: 1.75),
        PopHole(posX: -0.82, posY: 0.58, radX: 0.30, radY: 0.24, rot: -0.50, start: 236, end: 310, grow: 1.55),
        PopHole(posX: 0.80, posY: 0.60, radX: 0.30, radY: 0.24, rot: 0.50, start: 238, end: 312, grow: 1.55)
    ]

    static let backHoles: [PopHole] = [
        PopHole(posX: -0.18, posY: -0.28, radX: 0.22, radY: 0.17, rot: 0.22, start: 114, end: 162, grow: 1.95),
        PopHole(posX: 0.22, posY: -0.18, radX: 0.20, radY: 0.16, rot: -0.26, start: 118, end: 166, grow: 1.95),
        PopHole(posX: -0.44, posY: 0.28, radX: 0.21, radY: 0.16, rot: 0.30, start: 120, end: 168, grow: 1.95),
        PopHole(posX: 0.32, posY: 0.34, radX: 0.20, radY: 0.16, rot: -0.18, start: 124, end: 172, grow: 1.90),
        PopHole(posX: -0.02, posY: 0.14, radX: 0.18, radY: 0.14, rot: 0.08, start: 128, end: 176, grow: 2.05),
        PopHole(posX: 0.54, posY: -0.12, radX: 0.20, radY: 0.16, rot: -0.36, start: 132, end: 182, grow: 1.85),
        PopHole(posX: -0.56, posY: -0.18, radX: 0.20, radY: 0.16, rot: 0.40, start: 134, end: 184, grow: 1.85),
        PopHole(posX: 0.08, posY: -0.58, radX: 0.22, radY: 0.17, rot: -0.10, start: 138, end: 188, grow: 1.90),
        PopHole(posX: -0.10, posY: 0.58, radX: 0.21, radY: 0.16, rot: 0.14, start: 144, end: 196, grow: 1.70),

        // Asymmetric central clearing
        PopHole(posX: 0.08, posY: -0.08, radX: 0.46, radY: 0.38, rot: 0.14, start: 188, end: 262, grow: 1.50),
        PopHole(posX: -0.24, posY: 0.14, radX: 0.42, radY: 0.34, rot: -0.20, start: 194, end: 266, grow: 1.48),
        PopHole(posX: 0.18, posY: 0.28, radX: 0.38, radY: 0.30, rot: -0.14, start: 198, end: 270, grow: 1.42),

        // Perimeter scallops (offset angles from front)
        PopHole(posX: -0.94, posY: -0.22, radX: 0.24, radY: 0.20, rot: 0.22, start: 146, end: 232, grow: 1.70),
        PopHole(posX: 0.94, posY: -0.16, radX: 0.24, radY: 0.20, rot: -0.20, start: 148, end: 234, grow: 1.70),
        PopHole(posX: -0.68, posY: -0.72, radX: 0.24, radY: 0.19, rot: 0.52, start: 158, end: 244, grow: 1.68),
        PopHole(posX: 0.72, posY: -0.66, radX: 0.24, radY: 0.19, rot: -0.50, start: 162, end: 248, grow: 1.68),
        PopHole(posX: -0.74, posY: 0.66, radX: 0.25, radY: 0.20, rot: -0.46, start: 170, end: 256, grow: 1.65),
        PopHole(posX: 0.72, posY: 0.68, radX: 0.25, radY: 0.20, rot: 0.46, start: 174, end: 260, grow: 1.65),
        PopHole(posX: -0.34, posY: -0.92, radX: 0.26, radY: 0.18, rot: 0.28, start: 166, end: 252, grow: 1.70),
        PopHole(posX: 0.36, posY: -0.90, radX: 0.26, radY: 0.18, rot: -0.28, start: 170, end: 256, grow: 1.70),
        PopHole(posX: -0.94, posY: 0.36, radX: 0.24, radY: 0.20, rot: -0.26, start: 176, end: 262, grow: 1.68),
        PopHole(posX: 0.92, posY: 0.38, radX: 0.24, radY: 0.20, rot: 0.26, start: 180, end: 266, grow: 1.68),
        PopHole(posX: -0.42, posY: 0.88, radX: 0.26, radY: 0.19, rot: -0.30, start: 204, end: 286, grow: 1.68),
        PopHole(posX: 0.44, posY: 0.86, radX: 0.26, radY: 0.19, rot: 0.30, start: 208, end: 290, grow: 1.68),

        // Final sweep
        PopHole(posX: 0.00, posY: 0.86, radX: 0.34, radY: 0.24, rot: 0.04, start: 228, end: 306, grow: 1.62),
        PopHole(posX: 0.00, posY: -0.92, radX: 0.32, radY: 0.22, rot: -0.04, start: 224, end: 302, grow: 1.68),
        PopHole(posX: -0.82, posY: 0.08, radX: 0.32, radY: 0.26, rot: 0.14, start: 226, end: 304, grow: 1.60),
        PopHole(posX: 0.82, posY: -0.08, radX: 0.32, radY: 0.26, rot: -0.14, start: 226, end: 304, grow: 1.60),
        PopHole(posX: -0.58, posY: -0.78, radX: 0.32, radY: 0.26, rot: 0.48, start: 228, end: 306, grow: 1.60),
        PopHole(posX: 0.58, posY: -0.76, radX: 0.32, radY: 0.26, rot: -0.48, start: 228, end: 306, grow: 1.60),
        PopHole(posX: -0.58, posY: 0.76, radX: 0.32, radY: 0.26, rot: -0.44, start: 230, end: 308, grow: 1.60),
        PopHole(posX: 0.58, posY: 0.76, radX: 0.32, radY: 0.26, rot: 0.44, start: 230, end: 308, grow: 1.60)
    ]

    static let arcWisps: [PopArcWisp] = [
        PopArcWisp(deg: 90, span: 0.34, rad: 0.94, width: 0.048, drift: 0.04, start: 222, end: 326, isFront: true),
        PopArcWisp(deg: 78, span: 0.26, rad: 0.84, width: 0.036, drift: 0.03, start: 220, end: 322, isFront: false),
        PopArcWisp(deg: 108, span: 0.28, rad: 0.88, width: 0.038, drift: 0.04, start: 226, end: 328, isFront: false),
        PopArcWisp(deg: 274, span: 0.30, rad: 0.96, width: 0.044, drift: 0.04, start: 218, end: 324, isFront: true),
        PopArcWisp(deg: 262, span: 0.24, rad: 0.86, width: 0.034, drift: 0.03, start: 216, end: 318, isFront: false),
        PopArcWisp(deg: 186, span: 0.28, rad: 0.97, width: 0.038, drift: 0.04, start: 212, end: 316, isFront: true),
        PopArcWisp(deg: 162, span: 0.22, rad: 0.90, width: 0.030, drift: 0.03, start: 216, end: 312, isFront: false),
        PopArcWisp(deg: 12, span: 0.24, rad: 0.94, width: 0.034, drift: 0.04, start: 214, end: 314, isFront: false),
        PopArcWisp(deg: 328, span: 0.26, rad: 0.96, width: 0.036, drift: 0.04, start: 216, end: 318, isFront: true),
        PopArcWisp(deg: 224, span: 0.22, rad: 0.92, width: 0.032, drift: 0.03, start: 218, end: 316, isFront: false)
    ]

    static let droplets: [PopDroplet] = [
        // Early rim flecks (150-195 ms, right beside first outer nicks)
        PopDroplet(deg: 196, rad: 1.08, drift: 0.05, radX: 0.048, radY: 0.020, start: 136, end: 256, isFront: true),
        PopDroplet(deg: 208, rad: 1.05, drift: 0.04, radX: 0.028, radY: 0.016, start: 142, end: 250, isFront: true),
        PopDroplet(deg: 24, rad: 1.07, drift: 0.05, radX: 0.036, radY: 0.018, start: 146, end: 264, isFront: true),
        PopDroplet(deg: 334, rad: 1.06, drift: 0.04, radX: 0.032, radY: 0.016, start: 150, end: 260, isFront: false),
        PopDroplet(deg: 120, rad: 1.06, drift: 0.05, radX: 0.034, radY: 0.018, start: 154, end: 270, isFront: false),
        PopDroplet(deg: 246, rad: 1.07, drift: 0.05, radX: 0.038, radY: 0.018, start: 160, end: 276, isFront: true),

        // Main perimeter arcs & droplets (245-340 ms, bright front)
        PopDroplet(deg: 4, rad: 0.96, drift: 0.06, radX: 0.060, radY: 0.030, start: 212, end: 350, isFront: true),
        PopDroplet(deg: 20, rad: 0.87, drift: 0.05, radX: 0.040, radY: 0.026, start: 218, end: 352, isFront: true),
        PopDroplet(deg: 38, rad: 0.99, drift: 0.07, radX: 0.064, radY: 0.028, start: 208, end: 356, isFront: true),
        PopDroplet(deg: 56, rad: 0.91, drift: 0.06, radX: 0.050, radY: 0.030, start: 216, end: 356, isFront: true),
        PopDroplet(deg: 72, rad: 0.96, drift: 0.05, radX: 0.078, radY: 0.038, start: 222, end: 358, isFront: true),
        PopDroplet(deg: 88, rad: 0.89, drift: 0.06, radX: 0.068, radY: 0.034, start: 226, end: 360, isFront: true),
        PopDroplet(deg: 102, rad: 0.99, drift: 0.07, radX: 0.082, radY: 0.036, start: 220, end: 360, isFront: true),
        PopDroplet(deg: 118, rad: 0.92, drift: 0.05, radX: 0.056, radY: 0.028, start: 216, end: 354, isFront: true),
        PopDroplet(deg: 136, rad: 0.98, drift: 0.06, radX: 0.062, radY: 0.026, start: 210, end: 350, isFront: true),
        PopDroplet(deg: 156, rad: 0.91, drift: 0.05, radX: 0.048, radY: 0.026, start: 216, end: 346, isFront: true),
        PopDroplet(deg: 174, rad: 0.99, drift: 0.06, radX: 0.064, radY: 0.028, start: 208, end: 354, isFront: true),
        PopDroplet(deg: 192, rad: 0.93, drift: 0.06, radX: 0.070, radY: 0.030, start: 204, end: 356, isFront: true),
        PopDroplet(deg: 212, rad: 0.97, drift: 0.07, radX: 0.060, radY: 0.030, start: 212, end: 354, isFront: true),
        PopDroplet(deg: 230, rad: 0.90, drift: 0.05, radX: 0.052, radY: 0.026, start: 214, end: 348, isFront: true),
        PopDroplet(deg: 252, rad: 0.98, drift: 0.06, radX: 0.066, radY: 0.028, start: 210, end: 358, isFront: true),
        PopDroplet(deg: 272, rad: 0.95, drift: 0.05, radX: 0.076, radY: 0.034, start: 214, end: 360, isFront: true),
        PopDroplet(deg: 292, rad: 0.91, drift: 0.06, radX: 0.056, radY: 0.028, start: 216, end: 354, isFront: true),
        PopDroplet(deg: 312, rad: 0.97, drift: 0.07, radX: 0.066, radY: 0.030, start: 208, end: 352, isFront: true),
        PopDroplet(deg: 334, rad: 0.92, drift: 0.05, radX: 0.054, radY: 0.026, start: 214, end: 348, isFront: true),
        PopDroplet(deg: 350, rad: 0.98, drift: 0.06, radX: 0.046, radY: 0.024, start: 220, end: 344, isFront: true),

        // Back-layer muted droplets (interleaved along perimeter + gentle inner scatter)
        PopDroplet(deg: 14, rad: 0.82, drift: 0.04, radX: 0.052, radY: 0.028, start: 206, end: 354, isFront: false),
        PopDroplet(deg: 34, rad: 0.76, drift: 0.04, radX: 0.044, radY: 0.026, start: 212, end: 348, isFront: false),
        PopDroplet(deg: 52, rad: 0.85, drift: 0.05, radX: 0.058, radY: 0.032, start: 208, end: 356, isFront: false),
        PopDroplet(deg: 68, rad: 0.74, drift: 0.04, radX: 0.050, radY: 0.030, start: 216, end: 358, isFront: false),
        PopDroplet(deg: 84, rad: 0.80, drift: 0.05, radX: 0.068, radY: 0.036, start: 212, end: 360, isFront: false),
        PopDroplet(deg: 108, rad: 0.78, drift: 0.04, radX: 0.060, radY: 0.032, start: 214, end: 358, isFront: false),
        PopDroplet(deg: 128, rad: 0.84, drift: 0.05, radX: 0.054, radY: 0.028, start: 208, end: 354, isFront: false),
        PopDroplet(deg: 148, rad: 0.77, drift: 0.04, radX: 0.044, radY: 0.026, start: 218, end: 346, isFront: false),
        PopDroplet(deg: 168, rad: 0.85, drift: 0.05, radX: 0.056, radY: 0.028, start: 206, end: 352, isFront: false),
        PopDroplet(deg: 186, rad: 0.74, drift: 0.04, radX: 0.046, radY: 0.026, start: 212, end: 350, isFront: false),
        PopDroplet(deg: 204, rad: 0.83, drift: 0.05, radX: 0.058, radY: 0.030, start: 204, end: 356, isFront: false),
        PopDroplet(deg: 224, rad: 0.76, drift: 0.04, radX: 0.048, radY: 0.028, start: 216, end: 348, isFront: false),
        PopDroplet(deg: 244, rad: 0.85, drift: 0.05, radX: 0.056, radY: 0.028, start: 210, end: 354, isFront: false),
        PopDroplet(deg: 264, rad: 0.80, drift: 0.04, radX: 0.060, radY: 0.030, start: 208, end: 358, isFront: false),
        PopDroplet(deg: 284, rad: 0.78, drift: 0.04, radX: 0.050, radY: 0.028, start: 214, end: 354, isFront: false),
        PopDroplet(deg: 304, rad: 0.85, drift: 0.05, radX: 0.056, radY: 0.028, start: 206, end: 350, isFront: false),
        PopDroplet(deg: 324, rad: 0.76, drift: 0.04, radX: 0.046, radY: 0.026, start: 216, end: 346, isFront: false),
        PopDroplet(deg: 344, rad: 0.84, drift: 0.05, radX: 0.052, radY: 0.026, start: 210, end: 352, isFront: false),

        // Fine pinpoint mist specks (295-340 ms, vanishing cleanly by 360 ms)
        PopDroplet(deg: 48, rad: 0.58, drift: 0.03, radX: 0.028, radY: 0.024, start: 248, end: 359, isFront: false),
        PopDroplet(deg: 94, rad: 0.64, drift: 0.03, radX: 0.036, radY: 0.028, start: 242, end: 360, isFront: true),
        PopDroplet(deg: 142, rad: 0.54, drift: 0.03, radX: 0.026, radY: 0.022, start: 252, end: 358, isFront: false),
        PopDroplet(deg: 198, rad: 0.62, drift: 0.03, radX: 0.030, radY: 0.024, start: 246, end: 359, isFront: false),
        PopDroplet(deg: 238, rad: 0.56, drift: 0.03, radX: 0.028, radY: 0.024, start: 250, end: 358, isFront: true),
        PopDroplet(deg: 288, rad: 0.64, drift: 0.03, radX: 0.032, radY: 0.026, start: 244, end: 360, isFront: false),
        PopDroplet(deg: 336, rad: 0.60, drift: 0.03, radX: 0.028, radY: 0.024, start: 248, end: 359, isFront: true),
        PopDroplet(deg: 78, rad: 1.07, drift: 0.04, radX: 0.034, radY: 0.026, start: 254, end: 360, isFront: true),
        PopDroplet(deg: 112, rad: 1.06, drift: 0.04, radX: 0.030, radY: 0.024, start: 256, end: 359, isFront: false),
        PopDroplet(deg: 266, rad: 1.06, drift: 0.04, radX: 0.034, radY: 0.026, start: 252, end: 360, isFront: true),
        PopDroplet(deg: 184, rad: 1.07, drift: 0.04, radX: 0.028, radY: 0.022, start: 258, end: 358, isFront: true),
        PopDroplet(deg: 16, rad: 1.06, drift: 0.04, radX: 0.028, radY: 0.022, start: 256, end: 358, isFront: false),
        PopDroplet(deg: 64, rad: 0.36, drift: 0.02, radX: 0.022, radY: 0.018, start: 240, end: 354, isFront: false),
        PopDroplet(deg: 222, rad: 0.34, drift: 0.02, radX: 0.022, radY: 0.018, start: 242, end: 352, isFront: false),
        PopDroplet(deg: 318, rad: 0.38, drift: 0.02, radX: 0.024, radY: 0.020, start: 244, end: 356, isFront: true),
        PopDroplet(deg: 162, rad: 0.40, drift: 0.02, radX: 0.020, radY: 0.016, start: 246, end: 354, isFront: false)
    ]
}

/// Renders the two-layer hollow-sphere rupture inside the overlay's full-screen coordinate space.
struct SwipeClosePopCanvas: View {
    let snapshot: CloseSwipeSnapshot
    let containerSize: CGSize
    let bulbCenter: CGPoint
    let elapsedMs: Double
    let colorScheme: ColorScheme
    let usesOpaqueFallback: Bool

    var body: some View {
        let clampedMs = SwipeClosePopMath.clamp(elapsedMs, min: 0, max: SwipeClosePopMath.totalDurationMs)
        let palette = SwipeClosePopPalette.resolved(
            colorScheme: colorScheme,
            usesOpaqueFallback: usesOpaqueFallback
        )
        let baseRadius = snapshot.diameter / 2
        let scale = SwipeClosePopMath.scale(at: clampedMs)
        let radius = baseRadius * scale
        let progress = CGFloat(snapshot.progress)
        let filmAlpha = SwipeClosePopMath.filmAlpha(at: clampedMs)

        Canvas(opaque: false, rendersAsynchronously: false) { context, size in
            // Clip cleanly to the physical screen bounds (vertical-mode edge recoil and droplets).
            context.clip(to: Path(CGRect(origin: .zero, size: size)))

            let bubblePath = makeBubblePath(radius: radius, progress: progress, elapsedMs: clampedMs)

            if filmAlpha > 0.001 {
                var filmContext = context
                filmContext.opacity = filmAlpha
                filmContext.drawLayer { combined in
                    // Back film layer with BACK_HOLES punched via `.destinationOut` at full layer opacity.
                    combined.drawLayer { layer in
                        let backGradient = Gradient(colors: [palette.backInner, palette.backOuter])
                        layer.fill(
                            bubblePath,
                            with: .radialGradient(
                                backGradient,
                                center: bulbCenter,
                                startRadius: 0,
                                endRadius: radius * 1.15
                            )
                        )
                        punchHoles(SwipeClosePopTables.backHoles, in: &layer, radius: radius, elapsedMs: clampedMs)
                    }

                    // Front film layer: undecorated radial gradient + faint uniform ambient lift +
                    // delicate directional Fresnel rim hairline, punched cleanly by FRONT_HOLES.
                    combined.drawLayer { layer in
                        let frontGradient = Gradient(colors: [palette.frontInner, palette.frontOuter])
                        layer.fill(
                            bubblePath,
                            with: .radialGradient(
                                frontGradient,
                                center: bulbCenter,
                                startRadius: 0,
                                endRadius: radius * 1.15
                            )
                        )

                        if !usesOpaqueFallback {
                            let liftGradient = Gradient(colors: [palette.ambientLiftTop, palette.ambientLiftBottom])
                            layer.fill(
                                bubblePath,
                                with: .linearGradient(
                                    liftGradient,
                                    startPoint: CGPoint(x: bulbCenter.x, y: bulbCenter.y - radius),
                                    endPoint: CGPoint(x: bulbCenter.x, y: bulbCenter.y + radius)
                                )
                            )
                        }

                        // Subtle outer contrast hairline (0.020 * R) and directional Fresnel rim (0.028 * R).
                        layer.stroke(
                            bubblePath,
                            with: .color(palette.outerContrastRim),
                            lineWidth: max(0.5, 0.020 * radius)
                        )
                        let rimGradient = Gradient(stops: [
                            .init(color: palette.rimTopLeft, location: 0.0),
                            .init(color: palette.rimMid, location: 0.48),
                            .init(color: palette.rimBottom, location: 1.0)
                        ])
                        layer.stroke(
                            bubblePath,
                            with: .linearGradient(
                                rimGradient,
                                startPoint: CGPoint(x: bulbCenter.x - radius, y: bulbCenter.y - radius),
                                endPoint: CGPoint(x: bulbCenter.x + radius, y: bulbCenter.y + radius)
                            ),
                            lineWidth: max(0.75, 0.028 * radius)
                        )

                        punchHoles(SwipeClosePopTables.frontHoles, in: &layer, radius: radius, elapsedMs: clampedMs)
                    }
                }
            }

            // Vertical-mode edge recoil stub (11.8 x 32 pt at 42 ms -> 0 at 155 ms).
            if let edge = snapshot.edge,
               let stub = SwipeClosePopMath.verticalRecoilStub(
                   edge: edge,
                   containerWidth: containerSize.width,
                   centerY: bulbCenter.y,
                   elapsedMs: clampedMs
               )
            {
                var stubContext = context
                stubContext.opacity = stub.alpha
                stubContext.drawLayer { layer in
                    layer.fill(stub.path, with: .color(palette.backOuter))
                    layer.fill(stub.path, with: .color(palette.frontOuter))
                    layer.stroke(stub.path, with: .color(palette.rimTopLeft), lineWidth: 0.75)
                }
            }

            // Back-tone wisps and droplets behind front-tone wisps and droplets.
            drawArcWisps(in: &context, isFront: false, radius: radius, elapsedMs: clampedMs, palette: palette)
            drawDroplets(in: &context, isFront: false, radius: radius, elapsedMs: clampedMs, palette: palette)
            drawArcWisps(in: &context, isFront: true, radius: radius, elapsedMs: clampedMs, palette: palette)
            drawDroplets(in: &context, isFront: true, radius: radius, elapsedMs: clampedMs, palette: palette)
        }
        .frame(width: containerSize.width, height: containerSize.height)
    }

    private func makeBubblePath(radius: CGFloat, progress: CGFloat, elapsedMs: Double) -> Path {
        if let edge = snapshot.edge {
            let neckFactor = SwipeClosePopMath.verticalNeckFactor(at: elapsedMs)
            return SwipeClosePopMath.verticalBubblePath(
                bulbCenter: bulbCenter,
                edge: edge,
                radius: radius,
                progress: progress,
                neckFactor: neckFactor
            )
        }
        let baseStretch = 8 + 26 * progress
        let tailFactor = SwipeClosePopMath.horizontalTailFactor(at: elapsedMs)
        return SwipeClosePopMath.horizontalBubblePath(
            bulbCenter: bulbCenter,
            radius: radius,
            baseStretch: baseStretch,
            progress: progress,
            tailFactor: tailFactor
        )
    }

    private func punchHoles(
        _ holes: [PopHole],
        in layer: inout GraphicsContext,
        radius: CGFloat,
        elapsedMs: Double
    ) {
        layer.blendMode = .destinationOut
        for hole in holes {
            let holeScale = SwipeClosePopMath.holeScale(for: hole, at: elapsedMs)
            guard holeScale > 0.001 else { continue }
            let radX = hole.radX * radius * holeScale
            let radY = hole.radY * radius * holeScale
            let centerX = bulbCenter.x + hole.posX * radius
            let centerY = bulbCenter.y + hole.posY * radius
            let rect = CGRect(x: -radX, y: -radY, width: radX * 2, height: radY * 2)
            let transform = CGAffineTransform(translationX: centerX, y: centerY).rotated(by: hole.rot)
            layer.fill(Path(ellipseIn: rect).applying(transform), with: .color(.black))
        }
    }

    private func drawArcWisps(
        in context: inout GraphicsContext,
        isFront: Bool,
        radius: CGFloat,
        elapsedMs: Double,
        palette: SwipeClosePopPalette
    ) {
        let baseColor = isFront ? palette.rimDroplet : palette.backDroplet
        for wisp in SwipeClosePopTables.arcWisps where wisp.isFront == isFront {
            guard let env = SwipeClosePopMath.particleEnvelope(
                startMs: wisp.start, endMs: wisp.end, at: elapsedMs
            ) else {
                continue
            }
            let driftFrac = CGFloat(SwipeClosePopMath.easeOutQuad(Double(env.progress)))
            let dist = (wisp.rad + wisp.drift * driftFrac) * radius
            let centerAngle = Double(wisp.deg) * .pi / 180
            let halfSpan = Double(wisp.span * 0.5 * env.scale)
            var path = Path()
            path.addArc(
                center: bulbCenter,
                radius: dist,
                startAngle: .radians(centerAngle - halfSpan),
                endAngle: .radians(centerAngle + halfSpan),
                clockwise: false
            )
            let lineWidth = max(0.4, wisp.width * radius * env.scale)
            context.stroke(
                path,
                with: .color(baseColor.opacity(Double(env.scale))),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
            )
        }
    }

    private func drawDroplets(
        in context: inout GraphicsContext,
        isFront: Bool,
        radius: CGFloat,
        elapsedMs: Double,
        palette: SwipeClosePopPalette
    ) {
        for droplet in SwipeClosePopTables.droplets where droplet.isFront == isFront {
            guard let env = SwipeClosePopMath.particleEnvelope(
                startMs: droplet.start, endMs: droplet.end, at: elapsedMs
            ) else {
                continue
            }
            let driftFrac = CGFloat(SwipeClosePopMath.easeOutQuad(Double(env.progress)))
            let dist = (droplet.rad + droplet.drift * driftFrac) * radius
            let angle = droplet.deg * .pi / 180
            let centerX = bulbCenter.x + cos(angle) * dist
            let centerY = bulbCenter.y + sin(angle) * dist
            let radX = droplet.radX * radius * env.scale
            let radY = droplet.radY * radius * env.scale
            guard radX > 0.1 || radY > 0.1 else { continue }

            let rect = CGRect(x: -radX, y: -radY, width: radX * 2, height: radY * 2)
            let transform = CGAffineTransform(translationX: centerX, y: centerY).rotated(by: angle + .pi / 2)
            let color: Color
            if !isFront {
                color = palette.backDroplet
            } else if droplet.rad > 1.0 {
                color = palette.rimDroplet
            } else {
                color = palette.frontDroplet
            }
            let opacity = min(1.0, Double(env.scale) * 1.15)
            context.fill(Path(ellipseIn: rect).applying(transform), with: .color(color.opacity(opacity)))
        }
    }
}
