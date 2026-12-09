import SwiftUI
import UIKit

/// 按键样式
struct CalcKey: View {
    enum Kind {
        case digit
        case function
        case op
        case equals
    }

    let title: String
    let kind: Kind
    var highlighted: Bool = false
    var fontSize: CGFloat = 30
    let size: CGSize
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: fontSize, weight: .medium, design: .rounded))
                .foregroundStyle(foregroundColor)
                .frame(width: size.width, height: size.height)
                .background(
                    RoundedRectangle(cornerRadius: size.height / 2.6, style: .continuous)
                        .fill(backgroundColor)
                )
                .contentShape(RoundedRectangle(cornerRadius: size.height / 2.6, style: .continuous))
        }
        .buttonStyle(KeyPressStyle())
    }

    private var backgroundColor: Color {
        switch kind {
        case .digit:
            return Palette.digitKey
        case .function:
            return Palette.functionKey
        case .op:
            return highlighted ? Palette.accent : Palette.operatorKey
        case .equals:
            return Palette.accent
        }
    }

    private var foregroundColor: Color {
        switch kind {
        case .digit, .function:
            return Palette.primaryText
        case .op:
            return highlighted ? Palette.inkOnAccent : Palette.accent
        case .equals:
            return Palette.inkOnAccent
        }
    }
}

/// 按下时轻微缩放，接近原生触感
struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// 触感反馈
enum Haptic {
    static func tap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }
}