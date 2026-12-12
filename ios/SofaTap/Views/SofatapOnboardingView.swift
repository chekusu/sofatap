import SwiftUI

enum WelcomeStep: Int, CaseIterable {
    case sofa, practice, pair

    var title: String {
        switch self {
        case .sofa: String(localized: "坐在沙发上，")
        case .practice: String(localized: "滑动移动光标，")
        case .pair: String(localized: "连接你的电脑")
        }
    }

    var accent: String? {
        switch self {
        case .sofa: String(localized: "也能操控电脑。")
        case .practice: String(localized: "轻点就是单击。")
        case .pair: nil
        }
    }

    var detail: AttributedString {
        switch self {
        case .sofa:
            return AttributedString(String(localized: "用 iPhone 当触控板和键盘，选电影、搜片名都不用起身。"))
        case .practice:
            return AttributedString(String(localized: "在上方的触控板上试试。这里只是练习，不会操作电脑。"))
        case .pair:
            var text = AttributedString(String(localized: "在电脑上打开 sofatap.app，安装并启动接收器。让两台设备连上同一网络，再扫描电脑上的二维码。"))
            if let domain = text.range(of: "sofatap.app") {
                text[domain].link = URL(string: "https://sofatap.app/#download")
            }
            return text
        }
    }

    var action: String {
        switch self {
        case .sofa: String(localized: "试试手势")
        case .practice: String(localized: "继续")
        case .pair: String(localized: "扫描二维码")
        }
    }
}

struct SofatapOnboardingView: View {
    let onSkip: () -> Void
    let onScan: () -> Void
    var isCovered = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.scenePhase) private var scenePhase
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 40
    @State private var step = WelcomeStep.sofa
    @State private var movingForward = true
    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 660
            let stageHeight = artHeight(in: geometry.size, compact: compact)
            VStack(spacing: 0) {
                header
                // The UIKit trackpad needs uninterrupted vertical touches, even
                // when Dynamic Type makes the instructions longer than a screen.
                WelcomeStage(step: step, active: scenePhase == .active && !isCovered)
                    .frame(height: stageHeight)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .gesture(pageSwipe, including: step == .practice ? .subviews : .all)
                    .id(step)
                    .transition(artTransition)
                instructions(height: max(0, geometry.size.height - 58 - stageHeight), compact: compact)
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.background.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: step)
        .accessibilityAction(.escape) {
            if step == .sofa { onSkip() } else { go(-1) }
        }
    }

    private func instructions(height: CGFloat, compact: Bool) -> some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: compact ? 6 : 12)
                    copy
                        .id(step)
                        .transition(.opacity)
                        .padding(.horizontal, 24)
                    Spacer(minLength: compact ? 14 : 24)
                    progress
                    actions
                        .padding(.horizontal, 24)
                        .padding(.top, compact ? 14 : 26)
                        .padding(.bottom, compact ? 8 : 14)
                }
                .frame(minHeight: height)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .onChange(of: step) { _, newStep in
                scroller.scrollTo(newStep, anchor: .top)
                titleFocused = true
            }
        }
    }

    private func artHeight(in size: CGSize, compact: Bool) -> CGFloat {
        let fraction: CGFloat = typeSize.isAccessibilitySize ? 0.32 : (compact ? 0.45 : 0.50)
        return min(size.width, size.height * fraction, 500)
    }

    private var header: some View {
        HStack(spacing: 7) {
            Image(uiImage: RemoteArtwork.brand)
                .resizable().scaledToFit().frame(width: 35, height: 35)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)
            Text(verbatim: "Sofatap")
                .font(.system(.title3, design: .rounded, weight: .bold))
                .lineLimit(1)
            Spacer()
            Button(action: onSkip) {
                Text(String(localized: "跳过"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.horizontal, 8)
                    .frame(minWidth: 48, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("onboardingSkip")
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, 22)
        .frame(height: 58)
    }

    private var artTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        let sign: CGFloat = movingForward == (layoutDirection == .leftToRight) ? 1 : -1
        return .asymmetric(
            insertion: .offset(x: sign * 100, y: 8).combined(with: .scale(scale: 0.78)).combined(with: .opacity),
            removal: .offset(x: -sign * 95, y: -6).combined(with: .scale(scale: 0.84)).combined(with: .opacity)
        )
    }

    private var copy: some View {
        VStack(spacing: 15) {
            VStack(spacing: 0) {
                Text(step.title)
                if let accent = step.accent {
                    Text(accent)
                        .foregroundStyle(LinearGradient(colors: [Palette.mint, Color(red: 0.39, green: 0.91, blue: 0.77)],
                                                        startPoint: .leading, endPoint: .trailing))
                }
            }
            .font(.system(size: headlineSize, weight: .bold, design: .rounded))
            .minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.8)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($titleFocused)
            .accessibilityIdentifier("onboardingTitle")
            Text(step.detail)
                .font(.body)
                .lineSpacing(4)
                .foregroundStyle(Color(white: 0.74))
                .frame(maxWidth: 365)
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(Rectangle())
        .simultaneousGesture(pageSwipe)
    }

    private var pageSwipe: some Gesture {
        DragGesture(minimumDistance: 30).onEnded { value in
            let dx = value.translation.width
            guard abs(dx) > abs(value.translation.height) else { return }
            go((dx < 0) == (layoutDirection == .leftToRight) ? 1 : -1)
        }
    }

    private var progress: some View {
        HStack(spacing: 7) {
            ForEach(WelcomeStep.allCases, id: \.self) { item in
                Capsule()
                    .fill(item == step ? Palette.mint : Color.white.opacity(0.23))
                    .frame(width: item == step ? 24 : 7, height: 7)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(format: String(localized: "第 %1$lld 页，共 %2$lld 页"),
                                   Int64(step.rawValue + 1), Int64(WelcomeStep.allCases.count)))
        .accessibilityAdjustableAction { direction in
            go(direction == .increment ? 1 : -1)
        }
    }

    private var actions: some View {
        HStack(spacing: 12) {
            if step != .sofa {
                Button { go(-1) } label: {
                    Image(systemName: "arrow.backward")
                        .font(.title3.weight(.semibold))
                        .frame(width: 60, height: 60)
                        .foregroundStyle(.white)
                        .background(Palette.elevated, in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.1)))
                }
                .accessibilityLabel(String(localized: "上一步"))
                .accessibilityIdentifier("onboardingBack")
                .transition(.scale.combined(with: .opacity))
            }
            Button {
                if step == .pair { onScan() } else { go(1) }
            } label: {
                HStack(spacing: 10) {
                    if step == .pair { Image(systemName: "qrcode.viewfinder") }
                    Text(step.action)
                    if step != .pair { Image(systemName: "arrow.forward") }
                }
                .font(.system(.headline, design: .rounded, weight: .bold))
                .foregroundStyle(Palette.background)
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, minHeight: 60)
                .background(Palette.mint, in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.25), lineWidth: 1))
            }
            .accessibilityIdentifier(step == .pair ? "onboardingScan" : "onboardingNext")
        }
        .buttonStyle(.plain)
        .frame(maxWidth: 430)
    }

    private func go(_ offset: Int) {
        guard let next = WelcomeStep(rawValue: step.rawValue + offset) else { return }
        movingForward = offset > 0
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.54, bounce: 0.10)) {
            step = next
        }
    }
}
