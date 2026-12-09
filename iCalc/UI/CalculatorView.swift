import SwiftUI
import UIKit

struct CalculatorView: View {
    @StateObject private var engine = CalculatorEngine()

    private let gap: CGFloat = 12
    private let sidePadding: CGFloat = 16

    var body: some View {
        GeometryReader { geo in
            let keyWidth = max(0, (geo.size.width - sidePadding * 2 - gap * 3) / 4)
            let keyHeight = min(keyWidth * 0.94, (geo.size.height * 0.55 - gap * 4) / 5)

            VStack(spacing: 0) {
                displayArea
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)

                keypad(keyWidth: keyWidth, keyHeight: keyHeight)
                    .padding(.bottom, 6)
            }
            .padding(.horizontal, sidePadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Palette.background.ignoresSafeArea())
    }

    // MARK: - 显示区

    private var displayArea: some View {
        VStack(alignment: .trailing, spacing: 10) {
            HStack(spacing: 12) {
                if !engine.expression.isEmpty {
                    Text(engine.expression)
                        .font(.system(size: 17, weight: .regular, design: .rounded))
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.opacity)
                } else {
                    Spacer(minLength: 0)
                }

                Button {
                    engine.backspace()
                } label: {
                    Image(systemName: "delete.left")
                        .font(.system(size: 18, weight: .regular))
                        .foregroundStyle(Palette.secondaryText)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .opacity(engine.display == "0" ? 0.35 : 1)
            }

            Text(engine.display)
                .font(.system(size: 78, weight: .light, design: .rounded).monospacedDigit())
                .foregroundStyle(Palette.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.35)
                .contentTransition(.numericText())
                .animation(.easeOut(duration: 0.2), value: engine.display)
                .frame(maxWidth: .infinity, alignment: .trailing)

            Rectangle()
                .fill(Palette.accent.opacity(0.55))
                .frame(height: 1)
                .padding(.top, 2)
        }
        .padding(.bottom, 14)
    }

    // MARK: - 键盘

    private func keypad(keyWidth: CGFloat, keyHeight: CGFloat) -> some View {
        VStack(spacing: gap) {
            HStack(spacing: gap) {
                key(engine.clearLabel, kind: .function, width: keyWidth, height: keyHeight, size: 24) {
                    engine.pressClear()
                }
                key("±", kind: .function, width: keyWidth, height: keyHeight, size: 24) {
                    engine.toggleSign()
                }
                key("%", kind: .function, width: keyWidth, height: keyHeight, size: 24) {
                    engine.percent()
                }
                key("÷", kind: .op, width: keyWidth, height: keyHeight,
                    highlighted: engine.activeOperator == .divide) {
                    engine.setOperator(.divide)
                }
            }

            HStack(spacing: gap) {
                numberKey(7, keyWidth, keyHeight)
                numberKey(8, keyWidth, keyHeight)
                numberKey(9, keyWidth, keyHeight)
                key("×", kind: .op, width: keyWidth, height: keyHeight,
                    highlighted: engine.activeOperator == .multiply) {
                    engine.setOperator(.multiply)
                }
            }

            HStack(spacing: gap) {
                numberKey(4, keyWidth, keyHeight)
                numberKey(5, keyWidth, keyHeight)
                numberKey(6, keyWidth, keyHeight)
                key("−", kind: .op, width: keyWidth, height: keyHeight,
                    highlighted: engine.activeOperator == .subtract) {
                    engine.setOperator(.subtract)
                }
            }

            HStack(spacing: gap) {
                numberKey(1, keyWidth, keyHeight)
                numberKey(2, keyWidth, keyHeight)
                numberKey(3, keyWidth, keyHeight)
                key("+", kind: .op, width: keyWidth, height: keyHeight,
                    highlighted: engine.activeOperator == .add) {
                    engine.setOperator(.add)
                }
            }

            HStack(spacing: gap) {
                key("0", kind: .digit, width: keyWidth * 2 + gap, height: keyHeight, size: 30) {
                    engine.inputDigit(0)
                    Haptic.tap()
                }
                key(".", kind: .digit, width: keyWidth, height: keyHeight, size: 30) {
                    engine.inputDot()
                    Haptic.tap()
                }
                key("=", kind: .equals, width: keyWidth, height: keyHeight, size: 30) {
                    engine.equals()
                    Haptic.success()
                }
            }
        }
        .animation(.easeOut(duration: 0.18), value: engine.activeOperator?.rawValue ?? "")
    }

    private func numberKey(_ value: Int, _ width: CGFloat, _ height: CGFloat) -> some View {
        key(String(value), kind: .digit, width: width, height: height, size: 30) {
            engine.inputDigit(value)
            Haptic.tap()
        }
    }

    private func key(_ title: String,
                     kind: CalcKey.Kind,
                     width: CGFloat,
                     height: CGFloat,
                     size: CGFloat = 30,
                     highlighted: Bool = false,
                     action: @escaping () -> Void) -> some View {
        CalcKey(title: title,
                kind: kind,
                highlighted: highlighted,
                fontSize: size,
                size: CGSize(width: width, height: height),
                action: action)
    }
}