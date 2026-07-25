import { emitter } from '@kit.BasicServicesKit';
import { BillRepository, MonthSummary, formatFen } from '@ohos/common';
import { AppEvents } from '../utils/AppEvents';
import { Neo, NeoCard, NeoStackedCard } from '../view/NeoStyle';

interface MonthTarget {
  year: number;
  month: number;
}

interface SummaryRowParam {
  label: string;
  value: number;
  total: number;
  color: string;
  amountText: string;
}

/**
 * 账单页（新拟物风格）：年度汇总 + 按月账单列表。
 */
@Component
export struct BillPage {
  @State year: number = new Date().getFullYear();
  @State summaries: MonthSummary[] = [];

  private reload = () => {
    this.loadYear();
  };

  aboutToAppear(): void {
    this.loadYear();
    emitter.on({ eventId: AppEvents.BILL_CHANGED }, this.reload);
  }

  aboutToDisappear(): void {
    emitter.off(AppEvents.BILL_CHANGED, this.reload);
  }

  private async loadYear(): Promise<void> {
    const all = await BillRepository.yearSummaries(this.year);
    const now = new Date();
    const maxMonth = this.year === now.getFullYear() ? now.getMonth() + 1 : 12;
    this.summaries = all.filter((item: MonthSummary) => item.month <= maxMonth)
      .sort((a: MonthSummary, b: MonthSummary) => b.month - a.month);
  }

  private yearExpense(): number {
    let total = 0;
    this.summaries.forEach((item: MonthSummary) => total += item.expense);
    return total;
  }

  private yearIncome(): number {
    let total = 0;
    this.summaries.forEach((item: MonthSummary) => total += item.income);
    return total;
  }

  private openMonth(month: number): void {
    const target: MonthTarget = { year: this.year, month: month };
    emitter.emit({ eventId: AppEvents.OPEN_MONTH }, { data: target });
  }

  @Builder
  private headerCell(name: string) {
    Text(name)
      .fontSize(14)
      .fontWeight(FontWeight.Bold)
      .fontColor(Neo.TEXT_MAIN)
      .layoutWeight(1)
      .textAlign(TextAlign.Center)
  }

  // 注意：@Builder 参数必须用对象字面量按引用传递，否则状态变化不刷新
  @Builder
  private summaryRow($$: SummaryRowParam) {
    Row({ space: 8 }) {
      Text($$.label)
        .fontSize(12)
        .fontColor(Neo.TEXT_SUB)
        .width(60)
      Progress({ value: $$.value, total: $$.total > 0 ? $$.total : 1, type: ProgressType.Linear })
        .color($$.color)
        .backgroundColor(Neo.BG_SUNKEN)
        .layoutWeight(1)
        .height(10)
        .borderRadius(5)
      Text($$.amountText)
        .fontSize(12)
        .fontColor(Neo.TEXT_MAIN)
    }
    .width('100%')
  }

  build() {
    Column({ space: 14 }) {
      // 标题
      Text(`${this.year}年的账单`)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(Neo.TEXT_MAIN)
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ top: 10 })

      Scroll() {
        Column({ space: 14 }) {
          // 年度汇总卡（卡片堆叠）
          NeoStackedCard({ cardPadding: 18 }) {
            Column({ space: 12 }) {
              Row() {
                Text('本年结余')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Neo.TEXT_MAIN)
                Blank()
                Text(`${this.yearIncome() - this.yearExpense() < 0 ? '- ' : ''}¥${formatFen(this.yearIncome() - this.yearExpense())}`)
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Neo.EXPENSE)
              }
              .width('100%')

              this.summaryRow({
                label: '本年支出',
                value: this.yearExpense(),
                total: Math.max(this.yearExpense(), this.yearIncome()),
                color: Neo.ACCENT,
                amountText: `- ¥${formatFen(this.yearExpense())}`
              })
              this.summaryRow({
                label: '本年收入',
                value: this.yearIncome(),
                total: Math.max(this.yearExpense(), this.yearIncome()),
                color: Neo.EXPENSE,
                amountText: `+ ¥${formatFen(this.yearIncome())}`
              })
            }
            .width('100%')
          }

          // 账单列表标题
          Text('账单列表')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(Neo.TEXT_MAIN)
            .width('100%')
            .margin({ top: 2 })

          // 月度表格
          NeoCard({ cardPadding: 0 }) {
            Column() {
              // 表头
              Row() {
                this.headerCell('月')
                this.headerCell('支出')
                this.headerCell('收入')
                this.headerCell('结余')
              }
              .width('100%')
              .padding({ top: 12, bottom: 12 })
              .backgroundColor(Neo.BG_SUNKEN)
              .borderRadius({ topLeft: 20, topRight: 20 })

              ForEach(this.summaries, (item: MonthSummary) => {
                Column() {
                  Row() {
                    Text(`${item.month}月`)
                      .fontSize(14)
                      .fontColor(Neo.TEXT_MAIN)
                      .layoutWeight(1)
                      .textAlign(TextAlign.Center)
                    Text(`- ${formatFen(item.expense)}`)
                      .fontSize(14)
                      .fontColor(Neo.TEXT_MAIN)
                      .layoutWeight(1)
                      .textAlign(TextAlign.Center)
                    Text(`+ ${formatFen(item.income)}`)
                      .fontSize(14)
                      .fontColor(Neo.TEXT_MAIN)
                      .layoutWeight(1)
                      .textAlign(TextAlign.Center)
                    Row({ space: 4 }) {
                      Text(`${item.income - item.expense < 0 ? '-' : '+'} ${formatFen(item.income - item.expense)}`)
                        .fontSize(14)
                        .fontColor(Neo.TEXT_MAIN)
                      Text('›')
                        .fontSize(14)
                        .fontColor(Neo.TEXT_SUB)
                    }
                    .layoutWeight(1)
                    .justifyContent(FlexAlign.Center)
                  }
                  .width('100%')
                  .padding({ top: 13, bottom: 13 })

                  Divider()
                    .color('#D4DCE6')
                    .margin({ left: 12, right: 12 })
                }
                .width('100%')
                .onClick(() => this.openMonth(item.month))
                // key 携带数据：数值变化时强制重建行（同 key 复用会导致显示旧值）
              }, (item: MonthSummary) => `${item.month}_${item.expense}_${item.income}`)
            }
            .width('100%')
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 14 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Neo.BG)
  }
}
