import SwiftUI

struct NotchGraphic: View {
    let size: CGSize
    var hardwareInset: CGFloat = 0
    @ObservedObject var animation: NotchAnimationState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let cameraClearance: Float = 8

    private var effectsHeight: CGFloat {
        size.height - hardwareInset
    }

    var body: some View {
        let shape = NotchSilhouette(cornerScale: effectsHeight)
        let playback = animation.current
        let isExpanded = hardwareInset == 0 || playback != nil

        ZStack(alignment: .top) {
            shape.fill(.black)

            if let playback {
                if reduceMotion {
                    effectArea {
                        effectLabel(playback.effect)
                    }
                } else {
                    effectArea {
                        TimelineView(.animation) { context in
                            let progress = playback.progress(at: context.date)
                            ZStack {
                                if #available(macOS 14, *) {
                                    Rectangle().fill(ShaderLibrary.notchShortcut(
                                        .float2(CGSize(width: size.width, height: effectsHeight)),
                                        .float(Float(progress)),
                                        .float(playback.effect.effectIndex),
                                        .float(hardwareInset == 0 ? cameraClearance : 0)
                                    ))
                                }

                                effectLabel(playback.effect, progress: progress)
                            }
                        }
                    }
                }
            }

            if hardwareInset == 0 {
                SimulatedCameraLens()
                    .frame(width: 13, height: 13)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: size.width, height: isExpanded ? size.height : hardwareInset)
        .clipShape(shape)
        .frame(width: size.width, height: size.height, alignment: .top)
    }

    private func effectArea<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(width: size.width, height: effectsHeight)
            .padding(.top, hardwareInset)
    }

    @ViewBuilder
    private func effectLabel(_ effect: NotchAnimationState.Effect, progress: Double? = nil) -> some View {
        switch effect {
        case .shortcut(let shortcut):
            let opacity = progress.map { min(1, $0 * 12, (1 - $0) * 6) } ?? 1
            label(shortcut.title) {
                if let progress {
                    NotchShortcutGlyph(shortcut: shortcut, progress: progress)
                } else {
                    Image(systemName: shortcut.symbol)
                }
            }
            .opacity(opacity)

        case .modifier(let modifier):
            label(modifier == .capsLock ? "Caps ON" : modifier.title) {
                Image(systemName: modifier.symbol)
            }
        }
    }

    private func label<Glyph: View>(_ title: String, @ViewBuilder glyph: () -> Glyph) -> some View {
        HStack(spacing: hardwareInset == 0 ? 46 : 14) {
            glyph()
                .frame(width: 18, height: 17)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityHidden(true)

            Text(title)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.system(size: 11, weight: .semibold, design: .rounded))
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
    }
}

private struct NotchShortcutGlyph: View {
    let shortcut: NotchShortcut
    let progress: Double

    var body: some View {
        switch shortcut {
        case .cut:
            let snip = ease(from: 0.08, to: 0.23) - 0.65 * ease(from: 0.28, to: 0.47)
            ZStack {
                ScissorBlade()
                    .stroke(style: StrokeStyle(lineWidth: 1.15, lineCap: .round, lineJoin: .round))
                    .rotationEffect(.degrees(16 * snip))
                ScissorBlade()
                    .stroke(style: StrokeStyle(lineWidth: 1.15, lineCap: .round, lineJoin: .round))
                    .scaleEffect(x: 1, y: -1)
                    .rotationEffect(.degrees(-16 * snip))
            }
            .frame(width: 16, height: 15)

        case .copy:
            let separation = ease(from: 0.10, to: 0.41)
            ZStack {
                Image(systemName: "document")
                    .opacity(1 - 0.45 * separation)
                    .offset(x: -2.4 * separation, y: 1.4 * separation)
                Image(systemName: "document")
                    .opacity(separation)
                    .offset(x: 2.8 * separation, y: -1.7 * separation)
            }
            .font(.system(size: 10, weight: .semibold))

        case .paste:
            let landed = ease(from: 0.12, to: 0.44)
            ZStack {
                Image(systemName: "clipboard")
                    .font(.system(size: 13, weight: .semibold))
                Image(systemName: "document.fill")
                    .font(.system(size: 6, weight: .semibold))
                    .offset(y: -6 + landed * 7)
                    .opacity(ease(from: 0.03, to: 0.15) * (1 - 0.58 * landed))
            }
        }
    }

    private func ease(from start: Double, to end: Double) -> Double {
        let t = min(1, max(0, (progress - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }
}

private struct ScissorBlade: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addEllipse(in: CGRect(
                x: rect.minX + rect.width * 0.09,
                y: rect.minY + rect.height * 0.60,
                width: rect.width * 0.22,
                height: rect.height * 0.23
            ))
            path.move(to: CGPoint(x: rect.minX + rect.width * 0.30, y: rect.minY + rect.height * 0.64))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.91, y: rect.minY + rect.height * 0.27))
        }
    }
}

private struct SimulatedCameraLens: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Color(white: 0.045))
                .overlay {
                    Circle().strokeBorder(Color(white: 0.20), lineWidth: 0.65)
                }

            Circle()
                .fill(RadialGradient(
                    colors: [Color(red: 0.12, green: 0.21, blue: 0.30), Color(white: 0.01)],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 7
                ))
                .padding(2.3)

            Circle()
                .fill(Color(red: 0.43, green: 0.60, blue: 0.72).opacity(0.65))
                .frame(width: 1.8, height: 1.8)
                .offset(x: -1.5, y: -1.6)
        }
    }
}

private struct NotchSilhouette: Shape {
    let cornerScale: CGFloat

    func path(in rect: CGRect) -> Path {
        let shoulder = min(rect.height, cornerScale) * 0.24
        let corner = min(rect.height, cornerScale) * 0.44
        let left = rect.minX + shoulder
        let right = rect.maxX - shoulder
        let top = rect.minY
        let bottom = rect.maxY

        return Path { path in
            path.move(to: CGPoint(x: rect.minX, y: top))
            path.addLine(to: CGPoint(x: rect.maxX, y: top))
            path.addCurve(
                to: CGPoint(x: right, y: top + shoulder),
                control1: CGPoint(x: rect.maxX - shoulder * 0.60, y: top),
                control2: CGPoint(x: right, y: top + shoulder * 0.40)
            )
            path.addLine(to: CGPoint(x: right, y: bottom - corner))
            path.addCurve(
                to: CGPoint(x: right - corner, y: bottom),
                control1: CGPoint(x: right, y: bottom - corner * 0.22),
                control2: CGPoint(x: right - corner * 0.22, y: bottom)
            )
            path.addLine(to: CGPoint(x: left + corner, y: bottom))
            path.addCurve(
                to: CGPoint(x: left, y: bottom - corner),
                control1: CGPoint(x: left + corner * 0.22, y: bottom),
                control2: CGPoint(x: left, y: bottom - corner * 0.22)
            )
            path.addLine(to: CGPoint(x: left, y: top + shoulder))
            path.addCurve(
                to: CGPoint(x: rect.minX, y: top),
                control1: CGPoint(x: left, y: top + shoulder * 0.40),
                control2: CGPoint(x: rect.minX + shoulder * 0.60, y: top)
            )
            path.closeSubpath()
        }
    }
}
