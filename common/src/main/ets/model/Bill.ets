/**
 * 账单相关数据模型。金额统一以「分」存储，避免浮点误差。
 */
export class BillType {
  static readonly EXPENSE: number = 0;
  static readonly INCOME: number = 1;
}

export class BillSource {
  static readonly MANUAL: number = 0;
  static readonly AUTO: number = 1;
}

export interface Bill {
  id: number;
  type: number;
  category: string;
  /** 金额，单位：分 */
  amount: number;
  note: string;
  merchant: string;
  timestamp: number;
  source: number;
  deleted: number;
}

export interface CategoryDef {
  name: string;
  icon: string;
}

export interface MonthSummary {
  /** 1-12 */
  month: number;
  /** 支出，单位：分 */
  expense: number;
  /** 收入，单位：分 */
  income: number;
}

export interface DaySummary {
  /** 1-31 */
  day: number;
  /** 支出，单位：分 */
  expense: number;
  /** 收入，单位：分 */
  income: number;
}

export interface SavingGoal {
  id: number;
  name: string;
  /** 目标金额，单位：分 */
  targetAmount: number;
  /** 已存金额，单位：分 */
  currentAmount: number;
  createdAt: number;
}

/** OCR 文本解析出的账单草稿（金额为元） */
export interface ParsedBill {
  amount: number;
  merchant: string;
  type: number;
  category: string;
}

/** 将分格式化为 "0.00" 元字符串 */
export function formatFen(fen: number): string {
  return (Math.abs(fen) / 100).toFixed(2);
}

/** 元转分 */
export function yuanToFen(yuan: number): number {
  return Math.round(yuan * 100);
}
