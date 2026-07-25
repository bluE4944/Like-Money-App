import { DaySummary, formatFen } from '@ohos/common';
import { Neo } from './NeoStyle';

interface DayCell {
  /** 0 表示空白占位 */
  day: number;
  key: string;
}

/**
 * 月历组件（新拟物风格）：月份切换、选日、每日收支金额与淡色标记。
 */
@Component
export struct MonthCalendar {
  @Prop year: number = 2026;
  @Prop month: number = 1;
  @Prop selectedDay: number = 1;
  /** 当月有账单日期的收支汇总 */
  @Prop daySummaries: DaySummary[] = [];
  onSelectDay: (day: number) => void = () => {};
  onMonthChange: (year: number, month: number) => void = () => {};

  private weekDays: string[] = ['日', '一', '二', '三', '四', '五', '六'];

  private buildCells(): DayCell[] {
    const cells: DayCell[] = [];
    const firstWeekDay = new Date(this.year, this.month - 1, 1).getDay();
    const daysInMonth = new Date(this.year, this.month, 0).getDate();
    for (let i = 0; i < firstWeekDay; i++) {
      cells.push({ day: 0, key: `blank_${i}` });
    }
    for (let d = 1; d <= daysInMonth; d++) {
      cells.push({ day: d, key: `day_${d}` });
    }
    return cells;
  }

  private shiftMonth(delta: number): void {
    let y = this.year;
    let m = this.month + delta;
    if (m > 12) {
      m = 1;
      y += 1;
    } else if (m < 1) {
      m = 12;
      y -= 1;
    }
    this.onMonthChange(y, m);
  }

  private summaryOf(day: number): DaySummary | undefined {
    return this.daySummaries.find((item: DaySummary) => item.day === day);
  }

  private expenseOf(day: number): number {
    const summary = this.summaryOf(day);
    return summary === undefined ? 0 : summary.expense;
  }

  private incomeOf(day: number): number {
    const summary = this.summaryOf(day);
    return summary === undefined ? 0 : summary.income;
  }

  private cellBg(day: number): string {
    if (this.selectedDay === day) {
      return Neo.BG_SUNKEN;
    }
    if (this.summaryOf(day) !== undefined) {
      // 有记账的日期：淡色标记
      return '#99DDE3EB';
    }
    return '#00000000';
  }

  /** 月份切换按钮（统一的圆形新拟物按钮） */
  @Builder
  private shiftButton(symbol: string, delta: number) {
    Column() {
      Text(symbol)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(Neo.ACCENT)
    }
    .width(32)
    .height(32)
    .borderRadius(16)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Neo.BG)
    .shadow({ radius: 6, color: Neo.SHADOW_DARK, offsetX: 3, offsetY: 3 })
    .onClick(() => this.shiftMonth(delta))
  }

  @Builder
  private dayCell(cell: DayCell) {
    if (cell.day === 0) {
      Column() {
      }.width('100%').height(48)
    } else {
      Column() {
        Text(cell.day.toString())
          .fontSize(13)
          .fontWeight(this.selectedDay === cell.day ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.selectedDay === cell.day ? Neo.ACCENT : Neo.TEXT_MAIN)
        if (this.expenseOf(cell.day) > 0) {
          Text(`-${formatFen(this.expenseOf(cell.day))}`)
            .fontSize(7)
            .fontColor(Neo.EXPENSE)
        }
        if (this.incomeOf(cell.day) > 0) {
          Text(`+${formatFen(this.incomeOf(cell.day))}`)
            .fontSize(7)
            .fontColor(Neo.INCOME)
        }
      }
      .width('100%')
      .height(48)
      .justifyContent(FlexAlign.Center)
      // 选中日：凹陷效果；有账单日：淡色标记
      .backgroundColor(this.cellBg(cell.day))
      .borderRadius(12)
      .shadow(this.selectedDay === cell.day ?
        { radius: 4, color: '#1AA3B1C1', offsetX: 1, offsetY: 1 } :
        { radius: 0, color: '#00000000' })
      .onClick(() => this.onSelectDay(cell.day))
    }
  }

  build() {
    Column() {
      // 月份切换
      Row() {
        this.shiftButton('‹', -1)
        Blank()
        Text(`${this.year}年${this.month}月`)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(Neo.TEXT_MAIN)
        Blank()
        this.shiftButton('›', 1)
      }
      .width('100%')
      .margin({ bottom: 8 })

      // 星期表头
      Row() {
        ForEach(this.weekDays, (name: string) => {
          Text(name)
            .fontSize(12)
            .fontColor(Neo.TEXT_SUB)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
        }, (name: string) => name)
      }
      .width('100%')
      .margin({ bottom: 4 })

      // 日期网格
      Grid() {
        ForEach(this.buildCells(), (cell: DayCell) => {
          GridItem() {
            this.dayCell(cell)
          }
        }, (cell: DayCell) => cell.key)
      }
      .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
      .columnsGap(4)
      .rowsGap(4)
      .width('100%')
    }
    .width('100%')
  }
}
