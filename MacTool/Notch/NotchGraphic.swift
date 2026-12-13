import SwiftUI

struct NotchGraphic: View {
    let size: CGSize
    var hardwareInset: CGFloat = 0
    @ObservedObject var animation: NotchAnimationState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NotchSilhouette()
            .fill(.black)
            .frame(height: animation.pulse == nil && hardwareInset > 0 ? hardwareInset : size.height)
            .overlay {
                if let pulse = animation.pulse {
                    if reduceMotion {
                        shortcutLabel(pulse.shortcut)
                            .padding(.top, hardwareInset)
                    } else {
                        TimelineView(.animation) { context in
                            let progress = min(1, max(0, context.date.timeIntervalSince(pulse.startedAt)
                                / NotchAnimationState.duration))
                            ZStack {
                                if #available(macOS 14, *) {
                                    NotchSilhouette().fill(ShaderLibrary.notchShortcut(
                                        .float2(size),
                                        .float(Float(progress)),
                                        .float(pulse.shortcut.effectIndex)
                                    ))
                                }

                                shortcutLabel(pulse.shortcut)
                                    .padding(.top, hardwareInset)
                                    .opacity(min(1, progress * 18, (1 - progress) * 5))
                            }
                        }
                    }
                }
            }
            .frame(width: size.width, height: size.height, alignment: .top)
    }

    private func shortcutLabel(_ shortcut: NotchShortcut) -> some View {
        Label(shortcut.title, systemImage: shortcut.symbol)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
    }
}

private struct NotchSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        let shoulder = rect.height * 0.24
        let corner = rect.height * 0.42

        return Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX - shoulder, y: rect.minY + shoulder),
                control: CGPoint(x: rect.maxX - shoulder, y: rect.minY)
            )
            path.addLine(to: CGPoint(x: rect.maxX - shoulder, y: rect.maxY - corner))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX - shoulder - corner, y: rect.maxY),
                control: CGPoint(x: rect.maxX - shoulder, y: rect.maxY)
            )
            path.addLine(to: CGPoint(x: rect.minX + shoulder + corner, y: rect.maxY))
            path.addQuadCurve(
                to: CGPoint(x: rect.minX + shoulder, y: rect.maxY - corner),
                control: CGPoint(x: rect.minX + shoulder, y: rect.maxY)
            )
            path.addLine(to: CGPoint(x: rect.minX + shoulder, y: rect.minY + shoulder))
            path.addQuadCurve(
                to: CGPoint(x: rect.minX, y: rect.minY),
                control: CGPoint(x: rect.minX + shoulder, y: rect.minY)
            )
            path.closeSubpath()
        }
    }
}
