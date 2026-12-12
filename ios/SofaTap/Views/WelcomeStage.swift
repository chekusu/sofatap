import SwiftUI
import UIKit

// The Xcode target uses the asset catalog. The direct Swift compiler build
// bundles the same artwork as individual PNG files.
enum RemoteArtwork {
    static let brand = load("BrandMark", fallback: "sofa.fill")
    static let sofa = load("WelcomeSofa", fallback: "sofa.fill")
    static let computer = load("WelcomeComputer", fallback: "laptopcomputer")

    private static func load(_ name: String, fallback: String) -> UIImage {
        if let image = UIImage(named: name) { return image }
        if let file = Bundle.main.path(forResource: name, ofType: "png"),
           let image = UIImage(contentsOfFile: file) { return image }
        return UIImage(systemName: fallback) ?? UIImage()
    }
}

/// The stage has no controller or transport. Its practice surface uses the same
/// gesture recognizer and particle feedback as the connected remote.
struct WelcomeStage: View {
    let step: WelcomeStep
    let active: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var pointer = CGPoint.zero
    @State private var heldTilt: CGFloat?
    @State private var clicks = 0
    @State private var isDown = false
    @State private var appeared = false

    var body: some View {
        GeometryReader { geometry in
            let side = max(1, min(geometry.size.width, geometry.size.height))
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !active || reduceMotion)) { frame in
                let time: CGFloat = reduceMotion ? 0 : frame.date.timeIntervalSince(start)
                ZStack {
                    stageLighting(side: side, time: time)
                    switch step {
                    case .sofa:
                        sofa(side: side, time: time)
                    case .practice:
                        practice(side: side, time: time)
                    case .pair:
                        computer(side: side, time: time)
                    }
                }
                .frame(width: side, height: side)
                .scaleEffect(appeared || reduceMotion ? 1 : 0.84)
                .rotation3DEffect(.degrees(appeared || reduceMotion ? 0 : -18), axis: (x: 0.4, y: 1, z: 0))
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.8, bounce: 0.17)) { appeared = true }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: clicks)
        .accessibilityHidden(step != .practice)
    }

    private func stageLighting(side: CGFloat, time: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color(red: 0.075, green: 0.29, blue: 0.26),
                                              Color(red: 0.04, green: 0.18, blue: 0.17).opacity(0.5), .clear],
                                     center: .center, startRadius: 0, endRadius: side * 0.65))
                .frame(width: side * 1.3, height: side * 1.3)
            WelcomeOrbit(time: time)
                .frame(width: side, height: side)
            Ellipse()
                .fill(.black.opacity(0.65))
                .frame(width: side * (0.60 + 0.04 * sin(time * 1.45)), height: side * 0.058)
                .blur(radius: side * 0.036)
                .offset(y: side * 0.395)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func sofa(side: CGFloat, time: CGFloat) -> some View {
        let lift = sin(time * 1.45)
        return ZStack {
            Image(uiImage: RemoteArtwork.sofa)
                .resizable().scaledToFit()
                .frame(width: side * 0.86)
                .rotation3DEffect(.degrees(5 * sin(time * 0.86)), axis: (x: 0.2, y: 1, z: 0), perspective: 0.55)
                .offset(y: side * (0.005 - 0.015 * lift))
            // The dotted arc leads out of the phone, then loops over the left cushion.
            Canvas { context, size in
                var arc = Path()
                let source = CGPoint(x: side * 0.66, y: side * (0.38 - 0.015 * lift))
                let pulse = (time * 0.55).truncatingRemainder(dividingBy: 1)
                let radius = side * (0.017 + 0.063 * pulse)
                let ring = CGRect(x: source.x - radius, y: source.y - radius, width: 2 * radius, height: 2 * radius)
                context.stroke(Path(ellipseIn: ring), with: .color(Palette.mint.opacity(1 - pulse)), lineWidth: 1.4)
                context.fill(Path(ellipseIn: CGRect(x: source.x - 3, y: source.y - 3, width: 6, height: 6)),
                             with: .color(Palette.mint))
                arc.move(to: source)
                arc.addCurve(to: CGPoint(x: side * 0.31, y: side * 0.25),
                             control1: CGPoint(x: side * 0.54, y: side * 0.16),
                             control2: CGPoint(x: side * 0.48, y: side * 0.41))
                let style = StrokeStyle(lineWidth: side * 0.006, lineCap: .round,
                                        dash: [0.1, side * 0.019], dashPhase: time * side * 0.034)
                context.stroke(arc, with: .color(Palette.mint.opacity(0.72)), style: style)
            }.frame(width: side, height: side)
            WelcomePointer(time: time, steering: 0)
                .frame(width: side * 0.245, height: side * 0.245)
                .offset(x: side * (-0.215 + 0.022 * sin(time * 1.3)),
                        y: side * (-0.282 + 0.024 * sin(time * 1.75)))
        }
        .frame(width: side, height: side)
    }

    private func practice(side: CGFloat, time: CGFloat) -> some View {
        let width = side * 0.79
        let height = side * 0.69
        let shape = RoundedRectangle(cornerRadius: side * 0.105, style: .continuous)
        let x = heldTilt != nil ? pointer.x : 0.07 * sin(time * 1.58)
        let y = heldTilt != nil ? pointer.y : 0.045 * sin(time * 2.1)
        let tilt = reduceMotion ? 0 : (heldTilt ?? sin(time * 1.1))
        return ZStack {
            ZStack {
                shape.fill(LinearGradient(colors: [.gray, Palette.panel, .white, .gray, Palette.background],
                                          startPoint: .leading, endPoint: .trailing))
                    .offset(y: side * 0.026)
                shape.fill(Color(red: 0.033, green: 0.086, blue: 0.094))
                RadialGradient(colors: [Palette.mint.opacity(0.22), .clear],
                               center: UnitPoint(x: 0.5 + x, y: 0.5 + y),
                               startRadius: 0, endRadius: width * 0.58)
                    .clipShape(shape)
                contactHalo(time: time, center: UnitPoint(x: 0.5 + x, y: 0.5 + y))
                    .clipShape(shape)
                    .allowsHitTesting(false)
                TouchSurface(enabled: active, onMove: { dx, dy in
                    move(dx: dx / width, dy: dy / height)
                }, onLeftTap: click, onRightTap: click,
                onDraggingChanged: { isDown = $0 }, onScroll: { _ in },
                onInteractionBegan: {
                    guard heldTilt == nil else { return }
                    // Start at the pose on screen rather than jumping to center.
                    pointer = CGPoint(x: x, y: y)
                    heldTilt = tilt
                })
                    .clipShape(shape)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(String(localized: "电脑触控板"))
                    .accessibilityHint(String(localized: "在上方的触控板上试试。这里只是练习，不会操作电脑。"))
                    .accessibilityAction { click() }
                    .accessibilityIdentifier("onboardingPractice")
                shape.strokeBorder(LinearGradient(colors: [Palette.mint, .white.opacity(0.16), .gray, .white],
                                                  startPoint: .topLeading, endPoint: .bottomTrailing),
                                   lineWidth: max(1, side * 0.005))
                    .allowsHitTesting(false)
            }
            .frame(width: width, height: height)
            .rotation3DEffect(.degrees(26 + 3 * tilt), axis: (x: 1, y: 0, z: 0), perspective: 0.48)
            .rotationEffect(.degrees(-7 + 2 * tilt))
            .offset(y: side * 0.025)
            WelcomePointer(time: time, steering: x)
                .frame(width: side * 0.37, height: side * 0.37)
                .scaleEffect(isDown && !reduceMotion ? 0.88 : 1)
                .offset(x: width * x, y: height * y - side * 0.08)
                .allowsHitTesting(false)
        }
        .frame(width: side, height: side)
        .task(id: clicks) {
            guard clicks > 0 else { return }
            try? await Task.sleep(for: .milliseconds(125))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .spring(duration: 0.32, bounce: 0.35)) { isDown = false }
        }
    }

    private func contactHalo(time: CGFloat, center: UnitPoint) -> some View {
        Canvas { context, size in
            let origin = CGPoint(x: center.x * size.width, y: center.y * size.height)
            let speed: CGFloat = 0.44
            for offset in [CGFloat(0), 0.5] {
                let progress = (time * speed + offset).truncatingRemainder(dividingBy: 1)
                let radius = size.width * (0.06 + progress * 0.32)
                let bounds = CGRect(x: origin.x - radius, y: origin.y - radius,
                                    width: 2 * radius, height: 2 * radius)
                context.stroke(Path(ellipseIn: bounds), with: .color(Palette.mint.opacity(0.55 * (1 - progress))),
                               lineWidth: 1.6 - progress)
            }
        }
    }

    private func move(dx: CGFloat, dy: CGFloat) {
        pointer.x = min(0.37, max(-0.37, pointer.x + dx))
        pointer.y = min(0.34, max(-0.31, pointer.y + dy))
    }

    private func click() {
        clicks += 1
        isDown = true
    }

    private func computer(side: CGFloat, time: CGFloat) -> some View {
        let lift = sin(time * 1.45)
        return ZStack {
            Image(uiImage: RemoteArtwork.computer)
                .resizable().scaledToFit()
                .frame(width: side * 0.78)
            if !reduceMotion {
                let scan = sin(time * 2.1)
                Capsule()
                    .fill(LinearGradient(colors: [.clear, .white, Palette.mint, .white, .clear],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: side * 0.395, height: 2.5)
                    .shadow(color: Palette.mint, radius: 5)
                    .rotationEffect(.degrees(5 - 3 * scan))
                    .offset(x: side * (-0.091 - scan * 0.012), y: side * (-0.128 + scan * 0.157))
            }
        }
        .rotation3DEffect(.degrees(7 * sin(time * 0.92)), axis: (x: 0.15, y: 1, z: 0), perspective: 0.55)
        .offset(y: -side * (0.025 + 0.017 * lift))
    }
}

/// Sparse particles orbit in depth behind the illustration. Brightness and
/// apparent diameter vary with depth, without per-particle views or timers.
private struct WelcomeOrbit: View {
    let time: CGFloat

    var body: some View {
        Canvas { context, size in
            let side = size.width
            for index in 0..<64 {
                let seed = CGFloat(index)
                let angle = seed * 2.39996 + time * (0.13 + 0.04 * sin(seed))
                let depth = cos(angle)
                let radius = side * (0.40 + 0.12 * sin(seed * 17))
                let x = side * 0.5 + radius * sin(angle)
                let y = side * 0.5 + radius * (depth * 0.65 + sin(seed * 12) * 0.42)
                let light = (depth + 1) * 0.5
                let dot = side * (0.0015 + light * 0.0021)
                let rect = CGRect(x: x - dot, y: y - dot, width: dot * 2, height: dot * 2)
                context.fill(Path(ellipseIn: rect), with: .color(Palette.mint.opacity(0.1 + light * 0.55)))
            }
        }
    }
}
