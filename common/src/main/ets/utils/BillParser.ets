import { BillType, ParsedBill } from '../model/Bill';

interface CategoryKeyword {
  category: string;
  keywords: string;
}

interface AmountHit {
  amount: number;
  lineIndex: number;
}

const EXPENSE_RULES: CategoryKeyword[] = [
  { category: '餐饮', keywords: '餐|饭|美食|外卖|饿了么|美团|咖啡|奶茶|肯德基|麦当劳|粉|面|烤' },
  { category: '购物', keywords: '淘宝|京东|拼多多|天猫|购物|超市|便利店|山姆' },
  { category: '交通', keywords: '地铁|公交|打车|滴滴|加油|火车|高铁|机票|停车' },
  { category: '通讯', keywords: '话费|流量|移动|联通|电信|宽带' },
  { category: '娱乐', keywords: '电影|游戏|KTV|爱奇艺|腾讯视频|会员' },
  { category: '住房', keywords: '房租|物业|水费|电费|燃气' },
  { category: '医疗', keywords: '医院|药店|挂号|体检' }
];

const INCOME_RULES: CategoryKeyword[] = [
  { category: '工资', keywords: '工资|薪资|奖金' },
  { category: '红包', keywords: '红包' },
  { category: '理财', keywords: '利息|理财|分红|基金' },
  { category: '报销', keywords: '报销' }
];

/** 账单详情页「账单分类」标签值 → 本地分类 */
const BILL_CATEGORY_RULES: CategoryKeyword[] = [
  { category: '餐饮', keywords: '餐饮|美食|食品|吃' },
  { category: '购物', keywords: '购物|电商|超市' },
  { category: '服饰', keywords: '服饰|服装|鞋帽' },
  { category: '美容', keywords: '美妆|美容|个护' },
  { category: '交通', keywords: '交通|出行|旅行|车票|机票' },
  { category: '通讯', keywords: '通讯|话费' },
  { category: '娱乐', keywords: '娱乐|休闲|游戏|电影|文教' },
  { category: '住房', keywords: '住房|物业|居家' },
  { category: '医疗', keywords: '医疗|健康' },
  { category: '教育', keywords: '教育|培训|学习' },
  { category: '日用', keywords: '日用|生活服务|生活' }
];

/** 交易成功锚点（注意排除「支付时间/付款方式」等标签） */
const SUCCESS_ANCHOR = /(支付成功|付款成功|交易成功|收款成功|转入成功|转出到账成功|退款成功)/;

/** OCR 文本解析出的账单草稿（金额为元） */
export interface ParsedTransaction extends ParsedBill {
  /** 从文本中提取到的交易时间（毫秒时间戳），未识别为 0 */
  time: number;
}

/**
 * 将 OCR 识别出的屏幕文本解析为账单草稿。
 * 支持版式：微信支付成功页、支付宝支付消息列表、支付宝/微信账单详情页。
 */
export class BillParser {
  /**
   * @returns 解析成功返回 ParsedBill，无法识别金额时返回 null
   */
  static parse(text: string): ParsedBill | null {
    return BillParser.parseTransaction(text);
  }

  /**
   * 完整解析：金额 / 商户 / 收支类型 / 分类 / 交易时间。
   */
  static parseTransaction(text: string): ParsedTransaction | null {
    const lines = text.split(/\r?\n/)
      .map((line: string) => line.trim())
      .filter((line: string) => line.length > 0);
    const anchor = lines.findIndex((line: string) => SUCCESS_ANCHOR.test(line));
    const hit = BillParser.extractAmount(lines, anchor);
    if (hit.amount <= 0) {
      return null;
    }
    const type = BillParser.guessType(lines, hit.lineIndex, anchor, text);
    const parsed: ParsedTransaction = {
      amount: hit.amount,
      merchant: BillParser.extractMerchant(lines, hit.lineIndex),
      type: type,
      category: BillParser.guessCategory(text, type),
      time: BillParser.extractTime(text)
    };
    return parsed;
  }

  /**
   * 提取金额：以「支付成功/交易成功」等锚点行为中心，在上下 3 行窗口内找金额，
   * 避免误抓「本月支出」「支付时间」里的数字。
   */
  private static extractAmount(lines: string[], anchor: number): AmountHit {
    const start = anchor >= 0 ? Math.max(0, anchor - 3) : 0;
    const end = anchor >= 0 ? Math.min(lines.length, anchor + 4) : lines.length;

    // 1) 窗口内带 ¥ / ￥ 符号的金额，如 ¥ 65.10
    for (let i = start; i < end; i++) {
      const match = lines[i].match(/[¥￥]\s*([\d,]+\.\d{1,2})/);
      if (match !== null) {
        return { amount: BillParser.toNumber(match[1]), lineIndex: i };
      }
    }
    // 2) 窗口内的独立金额行（可带正负号），如 -20.00
    for (let i = start; i < end; i++) {
      const match = lines[i].match(/^[+-]?\s*([\d,]+\.\d{2})$/);
      if (match !== null) {
        return { amount: BillParser.toNumber(match[1]), lineIndex: i };
      }
    }
    // 3) 窗口内任意两位小数（排除含日期/时间的行）
    for (let i = start; i < end; i++) {
      if (BillParser.hasDateOrTime(lines[i])) {
        continue;
      }
      const match = lines[i].match(/([\d,]+\.\d{2})/);
      if (match !== null) {
        return { amount: BillParser.toNumber(match[1]), lineIndex: i };
      }
    }
    return { amount: 0, lineIndex: -1 };
  }

  private static hasDateOrTime(line: string): boolean {
    return /\d{4}[-/年]\d{1,2}|\d{1,2}[:：]\d{2}/.test(line);
  }

  private static toNumber(raw: string): number {
    const value = parseFloat(raw.replace(/,/g, ''));
    return isNaN(value) ? 0 : value;
  }

  /**
   * 提取商户：先取「商户全称/收款方全称」标签值，
   * 否则取金额行上方最近的标题行（支付页的商户名总是在金额上方）。
   */
  private static extractMerchant(lines: string[], amountLine: number): string {
    if (amountLine < 0) {
      return '';
    }
    for (let i = amountLine - 1; i >= Math.max(0, amountLine - 4); i--) {
      if (BillParser.isMerchantLine(lines[i])) {
        return lines[i];
      }
    }
    const label = /(?:商户全称|商户名称|收款方全称|收款方|对方)[:：]?\s*([^\s,，。\n]{2,20})/.exec(lines.join('\n'));
    if (label !== null) {
      return label[1];
    }
    return '';
  }

  /** 判断是否商户标题行（排除锚点、标签、金额、日期时间等） */
  private static isMerchantLine(line: string): boolean {
    if (line.length < 2 || line.length > 24) {
      return false;
    }
    if (SUCCESS_ANCHOR.test(line)) {
      return false;
    }
    if (/(时间|方式|机构|奖励|详情|账单|消息|说明|全称|分类|标签|备注|管理|更多|查看|领取|到账|返回|收入|支出|统计|增长|账户|积分|解锁|贴纸|收款|付款)/.test(line)) {
      return false;
    }
    if (/[¥￥]|\d+\.\d{2}/.test(line) || BillParser.hasDateOrTime(line)) {
      return false;
    }
    return true;
  }

  /** 提取交易时间（如 2026-07-22 13:45），返回毫秒时间戳，未识别返回 0 */
  private static extractTime(text: string): number {
    const match = text.match(/(\d{4})[-/年](\d{1,2})[-/月](\d{1,2})[日号]?\s*(\d{1,2})?[:：]?(\d{2})?(?::?(\d{2}))?/);
    if (match === null || match.length < 4) {
      return 0;
    }
    const year = parseInt(match[1]);
    const month = parseInt(match[2]);
    const day = parseInt(match[3]);
    if (year < 2000 || month < 1 || month > 12 || day < 1 || day > 31) {
      return 0;
    }
    const hour = match.length > 4 && match[4] !== undefined && match[4].length > 0 ? parseInt(match[4]) : 12;
    const minute = match.length > 5 && match[5] !== undefined && match[5].length > 0 ? parseInt(match[5]) : 0;
    return new Date(year, month - 1, day, hour, minute).getTime();
  }

  /**
   * 收支判断：金额行正负号 > 锚点行语义 > 全文关键词。
   * 避免列表页里「转入账户/入账」等干扰误判为收入。
   */
  private static guessType(lines: string[], amountLine: number, anchorLine: number, text: string): number {
    if (amountLine >= 0) {
      const amountText = lines[amountLine];
      if (/^\s*\+/.test(amountText)) {
        return BillType.INCOME;
      }
      if (/^\s*-/.test(amountText)) {
        return BillType.EXPENSE;
      }
    }
    if (anchorLine >= 0) {
      const anchorText = lines[anchorLine];
      if (/(收款成功|转入成功|退款成功)/.test(anchorText)) {
        return BillType.INCOME;
      }
      if (/(付款成功|支付成功|转出)/.test(anchorText)) {
        return BillType.EXPENSE;
      }
    }
    if (/(已收款|已入账|入账成功|退款成功|已退款|工资到账)/.test(text)) {
      return BillType.INCOME;
    }
    return BillType.EXPENSE;
  }

  private static guessCategory(text: string, type: number): string {
    // 优先账单详情页的「账单分类」标签值
    const label = text.match(/账单分类\s*([^\s>›\n]{2,8})/);
    if (label !== null) {
      for (let i = 0; i < BILL_CATEGORY_RULES.length; i++) {
        const rule = BILL_CATEGORY_RULES[i];
        if (new RegExp(rule.keywords).test(label[1])) {
          return rule.category;
        }
      }
    }
    const rules = type === BillType.INCOME ? INCOME_RULES : EXPENSE_RULES;
    for (let i = 0; i < rules.length; i++) {
      const rule = rules[i];
      if (new RegExp(rule.keywords).test(text)) {
        return rule.category;
      }
    }
    return '其他';
  }
}
