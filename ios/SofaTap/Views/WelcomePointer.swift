import SwiftUI

/// Orthographic projection of a rounded, extruded pointer. Each section of
/// the bevel has its own Z, so the illuminated edge changes as the pointer turns.
struct WelcomePointer: View {
    let time: CGFloat
    let steering: CGFloat

    private static let outline: Path = {
        var path = Path()
        path.move(to: CGPoint(x: 10, y: 17))
        path.addQuadCurve(to: CGPoint(x: 22, y: 8), control: CGPoint(x: 8, y: 1))
        path.addLine(to: CGPoint(x: 87, y: 40))
        path.addQuadCurve(to: CGPoint(x: 86, y: 54), control: CGPoint(x: 101, y: 48))
        path.addLine(to: CGPoint(x: 65, y: 60))
        path.addLine(to: CGPoint(x: 81, y: 80))
        path.addQuadCurve(to: CGPoint(x: 78, y: 93), control: CGPoint(x: 87, y: 88))
        path.addQuadCurve(to: CGPoint(x: 65, y: 92), control: CGPoint(x: 70, y: 100))
        path.addLine(to: CGPoint(x: 48, y: 71))
        path.addLine(to: CGPoint(x: 35, y: 86))
        path.addQuadCurve(to: CGPoint(x: 22, y: 82), control: CGPoint(x: 24, y: 98))
        path.closeSubpath()
        return path
    }()

    var body: some View {
        Canvas { context, size in
            let yaw = CGFloat(-0.38 + 0.24 * sin(time * 1.25)) + steering
            let pitch = CGFloat(0.34 + 0.16 * sin(time * 1.75))
            let roll = CGFloat(-0.12 + 0.12 * sin(time * 1.12))
            let scale = size.width / 112
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            context.rotate(by: .radians(roll))

            // Rotate a section around X, then Y, and project its XY coordinates.
            func section(z: CGFloat, inset: CGFloat = 0) -> Path {
                let s = 1 - inset
                let a = cos(yaw) * s
                let c = sin(yaw) * sin(pitch) * s
                let d = cos(pitch) * s
                let transform = CGAffineTransform(a: a, b: 0, c: c, d: d,
                                                  tx: z * sin(yaw) * cos(pitch) - 50 * (a + c),
                                                  ty: -z * sin(pitch) - 50 * d)
                return Self.outline.applying(transform)
            }

            let edge = Gradient(colors: [Color(red: 0.08, green: 0.39, blue: 0.34),
                                         Palette.mint, Color(red: 0.18, green: 0.60, blue: 0.53),
                                         Color(red: 0.06, green: 0.28, blue: 0.26), .white, Palette.mint])
            let metal = GraphicsContext.Shading.linearGradient(edge, startPoint: CGPoint(x: -38, y: -8),
                                                                endPoint: CGPoint(x: 43, y: 4))
            for z in -12...9 {
                context.fill(section(z: CGFloat(z)), with: metal)
            }
            let rim = Gradient(colors: [.white, Palette.mint, .white, Color(red: 0.25, green: 0.78, blue: 0.64)])
            context.fill(section(z: 10), with: .linearGradient(rim, startPoint: CGPoint(x: -26, y: -36),
                                                               endPoint: CGPoint(x: 21, y: 44)))
            let face = section(z: 12, inset: 0.045)
            let pearl = Gradient(colors: [.white, Color(red: 0.86, green: 1, blue: 0.94),
                                          Color(red: 0.52, green: 0.96, blue: 0.80)])
            context.fill(face, with: .linearGradient(pearl, startPoint: CGPoint(x: -30 + yaw * 25, y: -20),
                                                    endPoint: CGPoint(x: 34, y: 53)))
            context.stroke(face, with: .color(.white.opacity(0.87)), lineWidth: 1.25)
        }
        .shadow(color: .black.opacity(0.4), radius: 8, x: 3, y: 10)
        .accessibilityHidden(true)
    }
}
