/**
 * 金额表达式工具：支持 "12.5+3-2" 形式的连加连减。
 */
export class AmountUtil {
  /**
   * 计算表达式结果（元），非法输入返回 0。
   */
  static evaluate(expr: string): number {
    if (expr.length === 0) {
      return 0;
    }
    let total = 0;
    let current = '';
    let operator = 1;
    let hasNumber = false;
    for (let i = 0; i < expr.length; i++) {
      const ch = expr.charAt(i);
      if ((ch >= '0' && ch <= '9') || ch === '.') {
        current += ch;
      } else if (ch === '+' || ch === '-') {
        const value = current.length > 0 ? parseFloat(current) : 0;
        if (!isNaN(value)) {
          total += operator * value;
          hasNumber = true;
        }
        current = '';
        operator = ch === '+' ? 1 : -1;
      }
    }
    const last = current.length > 0 ? parseFloat(current) : 0;
    if (!isNaN(last)) {
      total += operator * last;
      hasNumber = true;
    }
    if (!hasNumber) {
      return 0;
    }
    return Math.max(0, Math.round(total * 100) / 100);
  }

  /** 追加按键到表达式，返回新表达式 */
  static appendKey(expr: string, key: string): string {
    if (key >= '0' && key <= '9') {
      // 单个数字段最多两位小数
      const segments = expr.split(/[+-]/);
      const last = segments[segments.length - 1];
      const dotIndex = last.indexOf('.');
      if (dotIndex >= 0 && last.length - dotIndex > 2) {
        return expr;
      }
      return expr + key;
    }
    if (key === '.') {
      const segments = expr.split(/[+-]/);
      const last = segments[segments.length - 1];
      if (last.indexOf('.') >= 0) {
        return expr;
      }
      return expr.length === 0 || /[+-]$/.test(expr) ? expr + '0.' : expr + '.';
    }
    // + / -
    if (expr.length === 0 || /[+-]$/.test(expr)) {
      return expr;
    }
    if (/\.$/.test(expr)) {
      return expr + '0' + key;
    }
    return expr + key;
  }

  /** 删除一个字符 */
  static backspace(expr: string): string {
    return expr.length > 0 ? expr.substring(0, expr.length - 1) : expr;
  }
}
