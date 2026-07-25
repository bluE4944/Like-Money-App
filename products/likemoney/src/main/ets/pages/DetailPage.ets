import { emitter } from '@kit.BasicServicesKit';
import { Bill, BillRepository, DaySummary, Settings, formatFen } from '@ohos/common';
import { AppEvents } from '../utils/AppEvents';
import { navPush } from '../utils/NavStack';
import { Neo, NeoStackedCard } from '../view/NeoStyle';
import { MonthCalendar } from '../view/MonthCalendar';
import { BillListItem } from '../view/BillListItem';

/**
 * 明细页（新拟物风格）：月历 + 当日账单。
 */
@Component
export struct DetailPage {
  @State viewYear: number = new Date().getFullYear();
  @State viewMonth: number = new Date().getMonth() + 1;
  @State selectedDay: number = new Date().getDate();
  @State dayBills: Bill[] = [];
  @State daySummaries: DaySummary[] = [];
  @State monthExpense: number = 0;
  @State monthIncome: number = 0;
  @State ledgerName: string = '默认账本';

  private reload = () => {
    this.loadAll();
  };

  private onOpenMonth = (eventData: emitter.GenericEventData<MonthTarget>) => {
    if (eventData.data !== undefined && eventData.data !== null) {
      this.viewYear = eventData.data.year;
      this.viewMonth = eventData.data.month;
      this.loadAll();
    }
  };

  aboutToAppear(): void {
    this.ledgerName = Settings.ledgerName;
    this.loadAll();
    emitter.on({ eventId: AppEvents.BILL_CHANGED }, this.reload);
    emitter.on({ eventId: AppEvents.OPEN_MONTH }, this.onOpenMonth);
  }

  aboutToDisappear(): void {
    emitter.off(AppEvents.BILL_CHANGED, this.reload);
    emitter.off(AppEvents.OPEN_MONTH, this.onOpenMonth);
  }

  private async loadAll(): Promise<void> {
    this.daySummaries = await BillRepository.daySummariesInMonth(this.viewYear, this.viewMonth);
    // 月汇总与日历同源：直接由每日汇总累加
    let expense = 0;
    let income = 0;
    this.daySummaries.forEach((item: DaySummary) => {
      expense += item.expense;
      income += item.income;
    });
    this.monthExpense = expense;
    this.monthIncome = income;
    await this.loadDayBills();
  }

  private async loadDayBills(): Promise<void> {
    const start = new Date(this.viewYear, this.viewMonth - 1, this.selectedDay).getTime();
    const end = new Date(this.viewYear, this.viewMonth - 1, this.selectedDay + 1).getTime();
    this.dayBills = await BillRepository.listBillsByDay(start, end);
  }

  private onMonthChange(year: number, month: number): void {
    this.viewYear = year;
    this.viewMonth = month;
    const daysInMonth = new Date(year, month, 0).getDate();
    if (this.selectedDay > daysInMonth) {
      this.selectedDay = daysInMonth;
    }
    this.loadAll();
  }

  private onSelectDay(day: number): void {
    this.selectedDay = day;
    this.loadDayBills();
  }

  private confirmDelete(bill: Bill): void {
    this.getUIContext().showAlertDialog({
      title: '删除账单',
      message: `确定删除这笔${bill.category}账单吗？（将进入回收站）`,
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Neo.EXPENSE,
        action: () => {
          BillRepository.softDeleteBill(bill.id).then(() => {
            emitter.emit({ eventId: AppEvents.BILL_CHANGED });
          });
        }
      }
    });
  }

  build() {
    Column({ space: 14 }) {
      // 顶部：账本 + 设置入口
      Row() {
        Text(this.ledgerName)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Neo.TEXT_MAIN)
        Blank()
        Text('⚙️')
          .fontSize(18)
          .padding(4)
          .onClick(() => navPush('SettingsPage'))
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 4 })

      Scroll() {
        Column({ space: 14 }) {
          // 日历卡片（卡片堆叠）
          NeoStackedCard({ cardPadding: 14 }) {
            Column() {
              MonthCalendar({
                year: this.viewYear,
                month: this.viewMonth,
                selectedDay: this.selectedDay,
                daySummaries: this.daySummaries,
                onSelectDay: (day: number) => this.onSelectDay(day),
                onMonthChange: (year: number, month: number) => this.onMonthChange(year, month)
              })

              Divider()
                .margin({ top: 10, bottom: 10 })
                .color('#D4DCE6')

              // 注意：直接内联读取 @State，不要用带参 @Builder（按值传递不刷新）
              Row() {
                Column({ space: 4 }) {
                  Text('本月收入')
                    .fontSize(12)
                    .fontColor(Neo.TEXT_SUB)
                  Text(`¥${formatFen(this.monthIncome)}`)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Neo.TEXT_MAIN)
                }
                .layoutWeight(1)

                Column({ space: 4 }) {
                  Text('本月支出')
                    .fontSize(12)
                    .fontColor(Neo.TEXT_SUB)
                  Text(`¥${formatFen(this.monthExpense)}`)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Neo.TEXT_MAIN)
                }
                .layoutWeight(1)
              }
              .width('100%')
            }
            .width('100%')
          }

          // 当日账单
          if (this.dayBills.length === 0) {
            Column({ space: 8 }) {
              Text('🧾')
                .fontSize(40)
                .opacity(0.5)
              Text('当前选择日期没有账单记录')
                .fontSize(13)
                .fontColor(Neo.TEXT_SUB)
            }
            .width('100%')
            .padding({ top: 60, bottom: 60 })
            .justifyContent(FlexAlign.Center)
          } else {
            Column({ space: 10 }) {
              ForEach(this.dayBills, (bill: Bill) => {
                BillListItem({
                  bill: bill,
                  onLongPress: (target: Bill) => this.confirmDelete(target)
                })
              }, (bill: Bill) => bill.id.toString())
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

interface MonthTarget {
  year: number;
  month: number;
}
