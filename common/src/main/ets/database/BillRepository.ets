import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Bill, BillType, DaySummary, MonthSummary, SavingGoal } from '../model/Bill';
import { Logger } from '../utils/Logger';

const TAG = 'BillRepository';
const STORE_NAME = 'likemoney.db';
const TABLE_BILLS = 'bills';
const TABLE_GOALS = 'saving_goals';

const SQL_CREATE_BILLS = 'CREATE TABLE IF NOT EXISTS bills (' +
  'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
  'type INTEGER NOT NULL,' +
  'category TEXT NOT NULL,' +
  'amount INTEGER NOT NULL,' +
  'note TEXT,' +
  'merchant TEXT,' +
  'timestamp INTEGER NOT NULL,' +
  'source INTEGER NOT NULL DEFAULT 0,' +
  'deleted INTEGER NOT NULL DEFAULT 0)';

const SQL_CREATE_GOALS = 'CREATE TABLE IF NOT EXISTS saving_goals (' +
  'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
  'name TEXT NOT NULL,' +
  'targetAmount INTEGER NOT NULL,' +
  'currentAmount INTEGER NOT NULL DEFAULT 0,' +
  'createdAt INTEGER NOT NULL)';

const logger = new Logger();

/**
 * 账单与攒钱目标的数据仓库，基于 relationalStore(SQLite)。
 */
export class BillRepository {
  private static store: relationalStore.RdbStore | null = null;

  static async init(context: common.Context): Promise<void> {
    if (BillRepository.store !== null) {
      return;
    }
    const config: relationalStore.StoreConfig = {
      name: STORE_NAME,
      securityLevel: relationalStore.SecurityLevel.S1
    };
    try {
      const store = await relationalStore.getRdbStore(context, config);
      await store.executeSql(SQL_CREATE_BILLS);
      await store.executeSql(SQL_CREATE_GOALS);
      BillRepository.store = store;
      logger.info(TAG, 'database initialized');
    } catch (err) {
      logger.error(TAG, `init database failed: ${JSON.stringify(err)}`);
    }
  }

  private static getStore(): relationalStore.RdbStore | null {
    if (BillRepository.store === null) {
      logger.error(TAG, 'database not initialized');
    }
    return BillRepository.store;
  }

  // ---------- 账单 ----------

  static async insertBill(bill: Bill): Promise<number> {
    const store = BillRepository.getStore();
    if (store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'type': bill.type,
      'category': bill.category,
      'amount': Math.round(bill.amount),
      'note': bill.note,
      'merchant': bill.merchant,
      'timestamp': Math.round(bill.timestamp),
      'source': bill.source,
      'deleted': bill.deleted
    };
    try {
      return await store.insert(TABLE_BILLS, bucket);
    } catch (err) {
      logger.error(TAG, `insertBill failed: ${JSON.stringify(err)}`);
      return -1;
    }
  }

  /** 软删除（进入回收站） */
  static async softDeleteBill(id: number): Promise<void> {
    await BillRepository.executeDml(
      'UPDATE bills SET deleted = 1 WHERE id = ?', [id]);
  }

  static async restoreBill(id: number): Promise<void> {
    await BillRepository.executeDml(
      'UPDATE bills SET deleted = 0 WHERE id = ?', [id]);
  }

  static async deleteBillForever(id: number): Promise<void> {
    await BillRepository.executeDml('DELETE FROM bills WHERE id = ?', [id]);
  }

  private static async executeDml(sql: string, args: relationalStore.ValueType[]): Promise<void> {
    const store = BillRepository.getStore();
    if (store === null) {
      return;
    }
    try {
      await store.executeSql(sql, args);
    } catch (err) {
      logger.error(TAG, `executeDml failed: ${JSON.stringify(err)}`);
    }
  }

  private static async queryBills(sql: string, args: relationalStore.ValueType[]): Promise<Bill[]> {
    const result: Bill[] = [];
    const store = BillRepository.getStore();
    if (store === null) {
      return result;
    }
    try {
      const rs = await store.querySql(sql, args);
      while (rs.goToNextRow()) {
        result.push(BillRepository.rowToBill(rs));
      }
      rs.close();
    } catch (err) {
      logger.error(TAG, `queryBills failed: ${JSON.stringify(err)}`);
    }
    return result;
  }

  private static rowToBill(rs: relationalStore.ResultSet): Bill {
    const bill: Bill = {
      id: rs.getLong(rs.getColumnIndex('id')),
      type: rs.getLong(rs.getColumnIndex('type')),
      category: rs.getString(rs.getColumnIndex('category')),
      amount: rs.getLong(rs.getColumnIndex('amount')),
      note: rs.getString(rs.getColumnIndex('note')) ?? '',
      merchant: rs.getString(rs.getColumnIndex('merchant')) ?? '',
      timestamp: rs.getLong(rs.getColumnIndex('timestamp')),
      source: rs.getLong(rs.getColumnIndex('source')),
      deleted: rs.getLong(rs.getColumnIndex('deleted'))
    };
    return bill;
  }

  /** 某天的账单（dayStart 含，dayEnd 不含） */
  static listBillsByDay(dayStart: number, dayEnd: number): Promise<Bill[]> {
    return BillRepository.queryBills(
      'SELECT * FROM bills WHERE deleted = 0 AND timestamp >= ? AND timestamp < ? ORDER BY timestamp DESC',
      [dayStart, dayEnd]);
  }

  /** 全部账单（用于导出） */
  static listAllBills(): Promise<Bill[]> {
    return BillRepository.queryBills(
      'SELECT * FROM bills WHERE deleted = 0 ORDER BY timestamp DESC', []);
  }

  /** 自动识别产生的账单 */
  static listAutoBills(): Promise<Bill[]> {
    return BillRepository.queryBills(
      'SELECT * FROM bills WHERE deleted = 0 AND source = 1 ORDER BY timestamp DESC', []);
  }

  /** 回收站 */
  static listDeletedBills(): Promise<Bill[]> {
    return BillRepository.queryBills(
      'SELECT * FROM bills WHERE deleted = 1 ORDER BY timestamp DESC', []);
  }

  /** 某月有账单的日期（1-31） */
  static async dayMarksInMonth(year: number, month: number): Promise<number[]> {
    const range = BillRepository.monthRange(year, month);
    const bills = await BillRepository.queryBills(
      'SELECT * FROM bills WHERE deleted = 0 AND timestamp >= ? AND timestamp < ?',
      [range[0], range[1]]);
    const days = new Set<number>();
    bills.forEach((bill: Bill) => {
      days.add(new Date(bill.timestamp).getDate());
    });
    const result: number[] = [];
    days.forEach((day: number) => result.push(day));
    return result;
  }

  /** 某月每天的收支汇总（分），仅包含有账单的日期 */
  static async daySummariesInMonth(year: number, month: number): Promise<DaySummary[]> {
    const range = BillRepository.monthRange(year, month);
    const bills = await BillRepository.queryBills(
      'SELECT * FROM bills WHERE deleted = 0 AND timestamp >= ? AND timestamp < ?',
      [range[0], range[1]]);
    const map = new Map<number, DaySummary>();
    bills.forEach((bill: Bill) => {
      const day = new Date(bill.timestamp).getDate();
      let summary = map.get(day);
      if (summary === undefined) {
        summary = { day: day, expense: 0, income: 0 };
        map.set(day, summary);
      }
      if (bill.type === BillType.EXPENSE) {
        summary.expense += bill.amount;
      } else {
        summary.income += bill.amount;
      }
    });
    const result: DaySummary[] = [];
    map.forEach((value: DaySummary) => result.push(value));
    return result;
  }

  /** 某月收支汇总（分） */
  static async monthSummary(year: number, month: number): Promise<MonthSummary> {
    const summaries = await BillRepository.rangeSummary(year, month, month);
    logger.info(TAG, `monthSummary ${year}-${month}: ${JSON.stringify(summaries)}`);
    return summaries[0];
  }

  /** 某年 12 个月的收支汇总 */
  static async yearSummaries(year: number): Promise<MonthSummary[]> {
    return BillRepository.rangeSummary(year, 1, 12);
  }

  private static async rangeSummary(year: number, fromMonth: number, toMonth: number): Promise<MonthSummary[]> {
    const start = new Date(year, fromMonth - 1, 1).getTime();
    const end = new Date(year, toMonth, 1).getTime();
    const bills = await BillRepository.queryBills(
      'SELECT * FROM bills WHERE deleted = 0 AND timestamp >= ? AND timestamp < ?',
      [start, end]);
    logger.info(TAG, `rangeSummary ${year} ${fromMonth}-${toMonth}: bills=${bills.length}`);
    // 与 daySummariesInMonth 相同的按需建组模式
    const map = new Map<number, MonthSummary>();
    bills.forEach((bill: Bill) => {
      const month = new Date(bill.timestamp).getMonth() + 1;
      let summary = map.get(month);
      if (summary === undefined) {
        summary = { month: month, expense: 0, income: 0 };
        map.set(month, summary);
      }
      if (bill.type === BillType.EXPENSE) {
        summary.expense += bill.amount;
      } else {
        summary.income += bill.amount;
      }
    });
    // 补齐区间内无账单的月份
    const result: MonthSummary[] = [];
    for (let m = fromMonth; m <= toMonth; m++) {
      const summary = map.get(m);
      result.push(summary === undefined ? { month: m, expense: 0, income: 0 } : summary);
    }
    return result;
  }

  /** 记账统计：记账天数 / 总笔数 */
  static async recordStats(): Promise<number[]> {
    const bills = await BillRepository.queryBills(
      'SELECT * FROM bills WHERE deleted = 0', []);
    const days = new Set<string>();
    bills.forEach((bill: Bill) => {
      const d = new Date(bill.timestamp);
      days.add(`${d.getFullYear()}-${d.getMonth()}-${d.getDate()}`);
    });
    return [days.size, bills.length];
  }

  private static monthRange(year: number, month: number): number[] {
    return [new Date(year, month - 1, 1).getTime(), new Date(year, month, 1).getTime()];
  }

  // ---------- 攒钱目标 ----------

  static async insertGoal(goal: SavingGoal): Promise<number> {
    const store = BillRepository.getStore();
    if (store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'name': goal.name,
      'targetAmount': Math.round(goal.targetAmount),
      'currentAmount': Math.round(goal.currentAmount),
      'createdAt': Math.round(goal.createdAt)
    };
    try {
      return await store.insert(TABLE_GOALS, bucket);
    } catch (err) {
      logger.error(TAG, `insertGoal failed: ${JSON.stringify(err)}`);
      return -1;
    }
  }

  static async listGoals(): Promise<SavingGoal[]> {
    const result: SavingGoal[] = [];
    const store = BillRepository.getStore();
    if (store === null) {
      return result;
    }
    try {
      const rs = await store.querySql('SELECT * FROM saving_goals ORDER BY createdAt DESC', []);
      while (rs.goToNextRow()) {
        const goal: SavingGoal = {
          id: rs.getLong(rs.getColumnIndex('id')),
          name: rs.getString(rs.getColumnIndex('name')),
          targetAmount: rs.getLong(rs.getColumnIndex('targetAmount')),
          currentAmount: rs.getLong(rs.getColumnIndex('currentAmount')),
          createdAt: rs.getLong(rs.getColumnIndex('createdAt'))
        };
        result.push(goal);
      }
      rs.close();
    } catch (err) {
      logger.error(TAG, `listGoals failed: ${JSON.stringify(err)}`);
    }
    return result;
  }

  /** 调整目标已存金额（delta 单位：分，可为负） */
  static async changeGoalAmount(id: number, delta: number): Promise<void> {
    await BillRepository.executeDml(
      'UPDATE saving_goals SET currentAmount = MAX(0, currentAmount + ?) WHERE id = ?',
      [Math.round(delta), id]);
  }

  static async deleteGoal(id: number): Promise<void> {
    await BillRepository.executeDml('DELETE FROM saving_goals WHERE id = ?', [id]);
  }
}
