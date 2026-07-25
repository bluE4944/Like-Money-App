import { Bill, BillRepository } from '@ohos/common';
import { navBack } from '../utils/NavStack';
import { Neo } from '../view/NeoStyle';
import { BillListItem } from '../view/BillListItem';

/**
 * 已识别账单列表（自动记账产生）。
 */
@Component
export struct RecognizedBillsPage {
  @State bills: Bill[] = [];

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.bills = await BillRepository.listAutoBills();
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
          Text('已识别账单')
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
            Text('🧾')
              .fontSize(44)
              .opacity(0.5)
            Text('暂无已识别账单')
              .fontSize(14)
              .fontColor(Neo.TEXT_SUB)
            Text('开启桌面闪控球，付款后点击小球即可自动记账')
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
                BillListItem({ bill: bill, showDate: true })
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
