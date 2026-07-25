import { Bill, BillSource, BillType } from '../model/Bill';

/** 喵喵分类 → 本地分类的别名映射（其余未匹配的落入「其他」） */
const EXPENSE_ALIAS: Map<string, string> = new Map([
  ['饮品', '餐饮'],
  ['社交', '其他']
]);

const EXPENSE_NAMES: string[] = [
  '餐饮', '购物', '日用', '交通', '蔬菜', '水果', '零食', '运动',
  '娱乐', '通讯', '服饰', '美容', '住房', '医疗', '教育', '其他'
];

const INCOME_NAMES: string[] = ['工资', '红包', '转账', '退款', '理财', '兼职', '报销', '其他'];

/**
 * CSV 账单导入解析（纯文本处理，可离线单测）。
 * 支持两种格式：
 * 1. 本应用导出：日期,类型,分类,金额(元),备注,商户（如 2026-07-22,支出,餐饮,12.00,备注,商户）
 * 2. 喵喵记账导出：分类,时间,金额,账户,账本,货币,备注（如 餐饮,2026.05.15 19:08:20,-12,,默认账本,人民币,豌杂面）
 */
export class BillImporter {
  /** 解析整个 CSV 文本，返回账单列表（金额单位：分） */
  static parseCsv(text: string): Bill[] {
    const bills: Bill[] = [];
    const lines = text.split(/\r?\n/);
    // 0 未知 / 1 本应用 / 2 喵喵
    let format = 0;
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i].trim();
      if (line.length === 0) {
        continue;
      }
      const cols = BillImporter.parseCsvLine(line);
      if (cols.length < 3) {
        continue;
      }
      // 表头识别
      if (cols[0] === '日期' && cols[1] === '类型') {
        format = 1;
        continue;
      }
      if (cols[0] === '分类' && cols[1] === '时间') {
        format = 2;
        continue;
      }
      let bill: Bill | null = null;
      if (format === 2 || (format === 0 && BillImporter.looksLikeMiaoRow(cols))) {
        bill = BillImporter.parseMiaoRow(cols);
      } else {
        bill = BillImporter.parseOwnRow(cols);
      }
      if (bill !== null) {
        bills.push(bill);
      }
    }
    return bills;
  }

  /** 支持带引号的 CSV 字段（双引号转义为两个引号） */
  private static parseCsvLine(line: string): string[] {
    const cols: string[] = [];
    let current = '';
    let inQuotes = false;
    for (let i = 0; i < line.length; i++) {
      const ch = line[i];
      if (inQuotes) {
        if (ch === '"') {
          if (i + 1 < line.length && line[i + 1] === '"') {
            current += '"';
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          current += ch;
        }
      } else if (ch === '"') {
        inQuotes = true;
      } else if (ch === ',') {
        cols.push(current);
        current = '';
      } else {
        current += ch;
      }
    }
    cols.push(current);
    return cols;
  }

  /** 喵喵行特征：第 2 列为点号日期 2026.05.15 */
  private static looksLikeMiaoRow(cols: string[]): boolean {
    return /^\d{4}\.\d{1,2}\.\d{1,2}/.test(cols[1]);
  }

  /** 本应用格式：日期,类型,分类,金额(元),备注,商户 */
  private static parseOwnRow(cols: string[]): Bill | null {
    const dateParts = cols[0].split('-');
    if (dateParts.length !== 3) {
      return null;
    }
    const amount = parseFloat(cols[3]);
    if (isNaN(amount) || amount <= 0) {
      return null;
    }
    const bill: Bill = {
      id: 0,
      type: cols[1] === '收入' ? BillType.INCOME : BillType.EXPENSE,
      category: cols[2].length > 0 ? cols[2] : '其他',
      amount: Math.round(amount * 100),
      note: cols.length > 4 ? cols[4] : '',
      merchant: cols.length > 5 ? cols[5] : '',
      timestamp: new Date(parseInt(dateParts[0]), parseInt(dateParts[1]) - 1,
        parseInt(dateParts[2]), 12).getTime(),
      source: BillSource.MANUAL,
      deleted: 0
    };
    return bill;
  }

  /** 喵喵格式：分类,时间,金额,账户,账本,货币,备注（负数=支出，正数=收入） */
  private static parseMiaoRow(cols: string[]): Bill | null {
    const timeMatch = cols[1].match(/(\d{4})\.(\d{1,2})\.(\d{1,2})\s+(\d{1,2})?[:：]?(\d{2})?[:：]?(\d{2})?/);
    if (timeMatch === null) {
      return null;
    }
    const amountRaw = parseFloat(cols[2]);
    if (isNaN(amountRaw) || amountRaw === 0) {
      return null;
    }
    const type = amountRaw < 0 ? BillType.EXPENSE : BillType.INCOME;
    const year = parseInt(timeMatch[1]);
    const month = parseInt(timeMatch[2]);
    const day = parseInt(timeMatch[3]);
    if (year < 2000 || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    const hour = timeMatch[4] !== undefined && timeMatch[4].length > 0 ? parseInt(timeMatch[4]) : 12;
    const minute = timeMatch[5] !== undefined && timeMatch[5].length > 0 ? parseInt(timeMatch[5]) : 0;
    const second = timeMatch[6] !== undefined && timeMatch[6].length > 0 ? parseInt(timeMatch[6]) : 0;
    const note = cols.length > 6 ? cols[6].trim() : '';
    const bill: Bill = {
      id: 0,
      type: type,
      category: BillImporter.mapCategory(cols[0].trim(), type),
      amount: Math.round(Math.abs(amountRaw) * 100),
      note: note,
      merchant: '',
      timestamp: new Date(year, month - 1, day, hour, minute, second).getTime(),
      source: BillSource.MANUAL,
      deleted: 0
    };
    return bill;
  }

  /** 分类名归一：本地存在直接用，别名映射其次，否则「其他」 */
  private static mapCategory(name: string, type: number): string {
    const list = type === BillType.INCOME ? INCOME_NAMES : EXPENSE_NAMES;
    if (list.indexOf(name) >= 0) {
      return name;
    }
    if (type === BillType.EXPENSE) {
      const alias = EXPENSE_ALIAS.get(name);
      if (alias !== undefined) {
        return alias;
      }
    }
    return '其他';
  }
}
