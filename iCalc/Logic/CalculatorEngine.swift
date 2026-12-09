import Foundation
import Combine

/// 四则运算符
enum CalcOperator: String {
    case add = "+"
    case subtract = "−"
    case multiply = "×"
    case divide = "÷"

    func compute(_ lhs: Decimal, _ rhs: Decimal) -> Decimal? {
        switch self {
        case .add:
            return lhs + rhs
        case .subtract:
            return lhs - rhs
        case .multiply:
            return lhs * rhs
        case .divide:
            if rhs == 0 { return nil }
            var result = Decimal()
            var a = lhs
            var b = rhs
            NSDecimalDivide(&result, &a, &b, .plain)
            return result
        }
    }
}

/// 计算器核心状态机。全部运算基于 Decimal，避免 0.1 + 0.2 这类浮点误差。
final class CalculatorEngine: ObservableObject {

    /// 当前显示内容（已带千分位）
    @Published private(set) var display: String = "0"
    /// 显示区上方的小字：算式过程
    @Published private(set) var expression: String = ""
    /// 当前高亮的运算符
    @Published private(set) var activeOperator: CalcOperator?

    /// 正在输入的原始字符串（不含千分位）
    private var entry: String = "0"
    private var isTyping = false
    private var accumulator: Decimal = 0
    private var pending: CalcOperator?
    private var lastOperator: CalcOperator?
    private var lastOperand: Decimal?
    private var justEvaluated = false
    private var hasError = false

    /// AC / C 键的文案
    var clearLabel: String {
        (isTyping && !hasError) ? "C" : "AC"
    }

    // MARK: - 输入

    func inputDigit(_ digit: Int) {
        if hasError { resetAll() }
        startFreshIfNeeded()

        if !isTyping {
            entry = String(digit)
            isTyping = true
        } else if entry == "0" {
            entry = String(digit)
        } else if entry == "-0" {
            entry = "-" + String(digit)
        } else if digitCount(entry) < 12 {
            entry += String(digit)
        }
        display = group(entry)
    }

    func inputDot() {
        if hasError { resetAll() }
        startFreshIfNeeded()

        if !isTyping {
            entry = "0."
            isTyping = true
        } else if !entry.contains(".") {
            entry += "."
        }
        display = group(entry)
    }

    func toggleSign() {
        if hasError { return }
        if entry == "0" || entry == "0." { return }
        if entry.hasPrefix("-") {
            entry.removeFirst()
        } else {
            entry = "-" + entry
        }
        // 结果态下按 ± 后，再输入数字应该重新开始
        if justEvaluated { isTyping = false }
        display = group(entry)
    }

    func percent() {
        if hasError { return }
        let value = currentValue()

        // 与 iOS 计算器一致：加减法里 % 取"左操作数的百分比"，乘除法里 % 就是除以 100
        let base: Decimal
        switch pending {
        case .some(.add), .some(.subtract):
            base = divide(accumulator * value, 100)
        default:
            base = divide(value, 100)
        }

        entry = plain(base)
        isTyping = false
        justEvaluated = false
        display = group(entry)
    }

    private func divide(_ lhs: Decimal, _ rhs: Decimal) -> Decimal {
        if rhs == 0 { return 0 }
        var result = Decimal()
        var a = lhs
        var b = rhs
        NSDecimalDivide(&result, &a, &b, .plain)
        return result
    }

    func backspace() {
        if hasError {
            resetAll()
            return
        }
        guard isTyping, !justEvaluated else { return }
        if entry.count <= 1 || (entry.count == 2 && entry.hasPrefix("-")) {
            entry = "0"
            isTyping = false
        } else {
            entry.removeLast()
            if entry == "-" || entry.isEmpty {
                entry = "0"
                isTyping = false
            }
        }
        display = group(entry)
    }

    // MARK: - 运算

    func setOperator(_ op: CalcOperator) {
        if hasError { resetAll() }

        let value = currentValue()

        if let pendingOp = pending, isTyping {
            guard let result = pendingOp.compute(accumulator, value) else {
                fail()
                return
            }
            accumulator = result
            entry = plain(result)
        } else if pending == nil {
            accumulator = value
        }

        pending = op
        activeOperator = op
        isTyping = false
        justEvaluated = false
        expression = group(plain(accumulator)) + " " + op.rawValue
        display = group(plain(accumulator))
    }

    func equals() {
        if hasError {
            resetAll()
            return
        }

        // 连续按等号：重复上一次运算
        if pending == nil {
            guard justEvaluated, let lastOp = lastOperator, let operand = lastOperand else {
                isTyping = false
                justEvaluated = true
                return
            }
            guard let result = lastOp.compute(accumulator, operand) else {
                fail()
                return
            }
            expression = group(plain(accumulator)) + " " + lastOp.rawValue + " " + group(plain(operand)) + " ="
            accumulator = result
            entry = plain(result)
            display = group(entry)
            isTyping = false
            justEvaluated = true
            return
        }

        let op = pending!
        let value = currentValue()
        guard let result = op.compute(accumulator, value) else {
            fail()
            return
        }

        expression = group(plain(accumulator)) + " " + op.rawValue + " " + group(plain(value)) + " ="
        lastOperator = op
        lastOperand = value
        accumulator = result
        entry = plain(result)
        display = group(entry)
        pending = nil
        activeOperator = nil
        isTyping = false
        justEvaluated = true
    }

    func pressClear() {
        if isTyping && !hasError {
            // 正在输入：只清当前这一笔
            entry = "0"
            isTyping = false
            display = "0"
        } else {
            resetAll()
        }
    }

    var canCopy: Bool { !hasError }

    // MARK: - 内部

    private func startFreshIfNeeded() {
        guard justEvaluated else { return }
        expression = ""
        accumulator = 0
        pending = nil
        lastOperator = nil
        lastOperand = nil
        entry = "0"
        isTyping = false
        justEvaluated = false
    }

    private func currentValue() -> Decimal {
        var s = entry
        if s.hasSuffix(".") { s.removeLast() }
        if s.isEmpty || s == "-" { s = "0" }
        return Decimal(string: s, locale: Locale(identifier: "en_US_POSIX")) ?? 0
    }

    private func resetAll() {
        display = "0"
        expression = ""
        activeOperator = nil
        entry = "0"
        isTyping = false
        accumulator = 0
        pending = nil
        lastOperator = nil
        lastOperand = nil
        justEvaluated = false
        hasError = false
    }

    private func fail() {
        resetAll()
        display = "错误"
        hasError = true
    }

    private func digitCount(_ s: String) -> Int {
        s.reduce(0) { $1.isNumber ? $0 + 1 : $0 }
    }

    /// Decimal -> 可再次解析的纯数字串（无千分位）
    private func plain(_ value: Decimal) -> String {
        if value == 0 { return "0" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 12
        formatter.minimumFractionDigits = 0
        formatter.minimumIntegerDigits = 1
        if let s = formatter.string(from: NSDecimalNumber(decimal: value)) {
            return s
        }
        return "0"
    }

    /// 显示用格式化：科学计数法兜底 + 去尾零 + 千分位
    private func group(_ raw: String) -> String {
        var s = raw
        var sign = ""
        if s.hasPrefix("-") {
            sign = "-"
            s.removeFirst()
        }

        let doubleValue = Double(s) ?? 0
        let magnitude = abs(doubleValue)

        if magnitude != 0 && (magnitude >= 1e12 || magnitude < 1e-9) {
            return sign + String(format: "%.6e", doubleValue)
        }

        // 去掉末尾多余的 0，但保留用户刚输入的 "0." 这种状态
        if s.contains(".") && !s.hasSuffix(".") {
            while s.hasSuffix("0") {
                s.removeLast()
            }
            if s.hasSuffix(".") { s.removeLast() }
        }

        let parts = s.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        var integerPart = parts.first.map { String($0) } ?? "0"
        if integerPart.isEmpty { integerPart = "0" }
        var fractionPart = ""
        if parts.count > 1 {
            fractionPart = "." + String(parts[1])
        }

        var grouped = ""
        var counter = 0
        for character in integerPart.reversed() {
            if counter != 0 && counter % 3 == 0 {
                grouped.insert(",", at: grouped.startIndex)
            }
            grouped.insert(character, at: grouped.startIndex)
            counter += 1
        }

        return sign + grouped + fractionPart
    }
}