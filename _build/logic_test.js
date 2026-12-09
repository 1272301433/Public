// CalculatorEngine 的逻辑等价移植，仅用于验证状态机行为（不参与 App 构建）
function round12(x) {
  if (!isFinite(x)) return x;
  return Math.round(x * 1e12) / 1e12;
}

class Engine {
  constructor() {
    this.entry = '0';
    this.display = '0';
    this.expression = '';
    this.activeOperator = null;
    this.isTyping = false;
    this.accumulator = 0;
    this.pending = null;
    this.lastOperator = null;
    this.lastOperand = null;
    this.justEvaluated = false;
    this.hasError = false;
  }

  get clearLabel() {
    return (this.isTyping && !this.hasError) ? 'C' : 'AC';
  }

  startFreshIfNeeded() {
    if (!this.justEvaluated) return;
    this.expression = '';
    this.accumulator = 0;
    this.pending = null;
    this.lastOperator = null;
    this.lastOperand = null;
    this.entry = '0';
    this.isTyping = false;
    this.justEvaluated = false;
  }

  plain(v) {
    if (v === 0) return '0';
    let s = round12(v).toFixed(12).replace(/0+$/, '').replace(/\.$/, '');
    if (s === '-0') s = '0';
    return s;
  }

  group(raw) {
    let s = raw, sign = '';
    if (s.startsWith('-')) { sign = '-'; s = s.slice(1); }
    const d = parseFloat(s) || 0;
    const mag = Math.abs(d);
    if (mag !== 0 && (mag >= 1e12 || mag < 1e-9)) return sign + d.toExponential(6);
    if (s.includes('.') && !s.endsWith('.')) {
      while (s.endsWith('0')) s = s.slice(0, -1);
      if (s.endsWith('.')) s = s.slice(0, -1);
    }
    const parts = s.split('.');
    let intPart = parts[0] || '0';
    const frac = parts.length > 1 ? '.' + parts[1] : '';
    let grouped = '', c = 0;
    for (let i = intPart.length - 1; i >= 0; i--) {
      if (c !== 0 && c % 3 === 0) grouped = ',' + grouped;
      grouped = intPart[i] + grouped;
      c++;
    }
    return sign + grouped + frac;
  }

  currentValue() {
    let s = this.entry;
    if (s.endsWith('.')) s = s.slice(0, -1);
    if (s === '' || s === '-') s = '0';
    const v = parseFloat(s);
    return isNaN(v) ? 0 : v;
  }

  inputDigit(d) {
    if (this.hasError) this.resetAll();
    this.startFreshIfNeeded();
    if (!this.isTyping) { this.entry = String(d); this.isTyping = true; }
    else if (this.entry === '0') this.entry = String(d);
    else if (this.entry === '-0') this.entry = '-' + String(d);
    else if (this.entry.replace(/\D/g, '').length < 12) this.entry += String(d);
    this.display = this.group(this.entry);
  }

  inputDot() {
    if (this.hasError) this.resetAll();
    this.startFreshIfNeeded();
    if (!this.isTyping) { this.entry = '0.'; this.isTyping = true; }
    else if (!this.entry.includes('.')) this.entry += '.';
    this.display = this.group(this.entry);
  }

  toggleSign() {
    if (this.hasError) return;
    if (this.entry === '0' || this.entry === '0.') return;
    this.entry = this.entry.startsWith('-') ? this.entry.slice(1) : '-' + this.entry;
    if (this.justEvaluated) this.isTyping = false;
    this.display = this.group(this.entry);
  }

  percent() {
    if (this.hasError) return;
    const value = this.currentValue();
    let base;
    if (this.pending === '+' || this.pending === '-') base = round12(this.accumulator * value / 100);
    else base = round12(value / 100);
    this.entry = this.plain(base);
    this.isTyping = false;
    this.justEvaluated = false;
    this.display = this.group(this.entry);
  }

  backspace() {
    if (this.hasError) { this.resetAll(); return; }
    if (!this.isTyping || this.justEvaluated) return;
    if (this.entry.length <= 1 || (this.entry.length === 2 && this.entry.startsWith('-'))) {
      this.entry = '0'; this.isTyping = false;
    } else {
      this.entry = this.entry.slice(0, -1);
      if (this.entry === '-' || this.entry === '') { this.entry = '0'; this.isTyping = false; }
    }
    this.display = this.group(this.entry);
  }

  compute(lhs, op, rhs) {
    switch (op) {
      case '+': return round12(lhs + rhs);
      case '−': return round12(lhs - rhs);
      case '×': return round12(lhs * rhs);
      case '÷': return rhs === 0 ? null : round12(lhs / rhs);
    }
  }

  setOperator(op) {
    if (this.hasError) this.resetAll();
    const value = this.currentValue();
    if (this.pending && this.isTyping) {
      const r = this.compute(this.accumulator, this.pending, value);
      if (r === null) { this.fail(); return; }
      this.accumulator = r;
      this.entry = this.plain(r);
    } else if (this.pending === null) {
      this.accumulator = value;
    }
    this.pending = op;
    this.activeOperator = op;
    this.isTyping = false;
    this.justEvaluated = false;
    this.expression = this.group(this.plain(this.accumulator)) + ' ' + op;
    this.display = this.group(this.plain(this.accumulator));
  }

  equals() {
    if (this.hasError) { this.resetAll(); return; }
    if (this.pending === null) {
      if (!(this.justEvaluated && this.lastOperator && this.lastOperand !== null)) {
        this.isTyping = false; this.justEvaluated = true; return;
      }
      const r = this.compute(this.accumulator, this.lastOperator, this.lastOperand);
      if (r === null) { this.fail(); return; }
      this.expression = this.group(this.plain(this.accumulator)) + ' ' + this.lastOperator + ' ' + this.group(this.plain(this.lastOperand)) + ' =';
      this.accumulator = r;
      this.entry = this.plain(r);
      this.display = this.group(this.entry);
      this.isTyping = false;
      this.justEvaluated = true;
      return;
    }
    const op = this.pending;
    const value = this.currentValue();
    const result = this.compute(this.accumulator, op, value);
    if (result === null) { this.fail(); return; }
    this.expression = this.group(this.plain(this.accumulator)) + ' ' + op + ' ' + this.group(this.plain(value)) + ' =';
    this.lastOperator = op;
    this.lastOperand = value;
    this.accumulator = result;
    this.entry = this.plain(result);
    this.display = this.group(this.entry);
    this.pending = null;
    this.activeOperator = null;
    this.isTyping = false;
    this.justEvaluated = true;
  }

  pressClear() {
    if (this.isTyping && !this.hasError) {
      this.entry = '0'; this.isTyping = false; this.display = '0';
    } else this.resetAll();
  }

  resetAll() {
    this.display = '0'; this.expression = ''; this.activeOperator = null;
    this.entry = '0'; this.isTyping = false; this.accumulator = 0;
    this.pending = null; this.lastOperator = null; this.lastOperand = null;
    this.justEvaluated = false; this.hasError = false;
  }

  fail() {
    this.resetAll();
    this.display = '错误';
    this.hasError = true;
  }
}

// ---- 用例 ----
const cases = [];
function fresh() { return new Engine(); }
function tap(e, seq) { for (const s of seq) { if (typeof s === 'number') e.inputDigit(s); else if (s === '.') e.inputDot(); else if (s === '=') e.equals(); else if (s === '%') e.percent(); else if (s === '±') e.toggleSign(); else if (s === 'C') e.pressClear(); else if (s === '<') e.backspace(); else e.setOperator(s); } }

let pass = 0, failCount = 0;
function check(name, seq, expectedDisplay, expectedExpr) {
  const e = fresh(); tap(e, seq);
  const ok = e.display === expectedDisplay && (expectedExpr === undefined || e.expression === expectedExpr);
  if (ok) pass++; else failCount++;
  console.log((ok ? 'PASS ' : 'FAIL ') + name + '  -> display[' + e.display + '] expr[' + e.expression + ']' + (ok ? '' : '  期望 display[' + expectedDisplay + ']' + (expectedExpr !== undefined ? ' expr[' + expectedExpr + ']' : '')));
}

check('1,2,3,4 千分位', [1, 2, 3, 4], '1,234');
check('2+3=', [2, '+', 3, '='], '5', '2 + 3 =');
check('0.1+0.2=', [0, '.', 1, '+', 0, '.', 2, '='], '0.3');
check('5÷0=', [5, '÷', 0, '='], '错误');
check('连按等号重复运算', [2, '+', 3, '=', '='], '8');
check('9 取负', [9, '±'], '-9');
check('100+20%= (iOS 语义)', [1, 0, 0, '+', 2, 0, '%', '='], '120');
check('50%', [5, 0, '%'], '0.5');
check('清空键行为', [7, 'C'], '0');
check('除不尽', [1, '÷', 3, '='], '0.333333333333');
check('小数退格', [1, 2, '.', 3, 4, 5, '<'], '12.34');
check('连算 2+3+4=', [2, '+', 3, '+', 4, '='], '9');
check('大数千分位', [1, 0, 0, 0, 0, 0, 0], '1,000,000');
check('结果后输入数字重新开始', [2, '+', 3, '=', 7], '7');
check('0.5×4=', [0, '.', 5, '×', 4, '='], '2');

console.log('\n通过 ' + pass + ' / ' + (pass + failCount));
process.exit(failCount === 0 ? 0 : 1);