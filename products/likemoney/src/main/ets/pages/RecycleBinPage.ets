import { emitter } from '@kit.BasicServicesKit';
import { Bill, BillRepository } from '@ohos/common';
import { AppEvents } from '../utils/AppEvents';
import { navBack } from '../utils/NavStack';
import { Neo } from '../view/NeoStyle';
import { BillListItem } from '../view/BillListItem';

/**
 * 回收站：已删除账单，可恢复或彻底删除。
 */
@Component
export struct RecycleBinPage {
  @State bills: Bill[] = [];

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.bills = await BillRepository.listDeletedBills();
  }

  private showActions(bill: Bill): void {
    this.getUIContext().showAlertDialog({
      title: '回收站',
      message: `${bill.category} 账单`,
      autoCancel: true,
      primaryButton: {
        value: '恢复',
        action: () => {
          BillRepository.restoreBill(bill.id).then(() => {
            emitter.emit({ eventId: AppEvents.BILL_CHANGED });
            this.load();
          });
        }
      },
      secondaryButton: {
        value: '彻底删除',
        fontColor: Neo.EXPENSE,
        action: () => {
          BillRepository.deleteBillForever(bill.id).then(() => {
            this.load();
          });
        }
      }
    });
  }

  build() {
    NavDestination() {
      Stack() {
        // 沉浸式背景：铺满状态栏/导航栏区域
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(Neo.BG)
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])

        Column({ space: 10 }) {
        Row() {
          Text('‹')
            .fontSize(20)
            .fontColor(Neo.TEXT_MAIN)
            .padding({ left: 10, right: 10 })
            .onClick(() => navBack())
          Blank()
          Text('回收站')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(Neo.TEXT_MAIN)
          Blank()
          Text('  ')
            .fontSize(20)
        }
        .width('100%')
        .padding({ left: 8, right: 12, top: 4, bottom: 4 })

        if (this.bills.length === 0) {
          Column({ space: 8 }) {
            Text('🗑️')
              .fontSize(44)
              .opacity(0.5)
            Text('回收站是空的')
              .fontSize(14)
              .fontColor(Neo.TEXT_SUB)
            Text('长按账单可恢复或彻底删除')
              .fontSize(12)
              .fontColor(Neo.TEXT_SUB)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 10 }) {
            ForEach(this.bills, (bill: Bill) => {
              ListItem() {
                BillListItem({
                  bill: bill,
                  showDate: true,
                  onLongPress: (target: Bill) => this.showActions(target)
                })
              }
            }, (bill: Bill) => bill.id.toString())
          }
          .layoutWeight(1)
          .padding({ left: 14, right: 14 })
          .scrollBar(BarState.Off)
        }
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Neo.BG)
    }
    .hideTitleBar(true)
  }
}
