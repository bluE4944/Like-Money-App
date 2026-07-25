import { Bill, BillConstants, BillType, formatFen } from '@ohos/common';
import { Neo, NeoCard } from './NeoStyle';

function formatTime(timestamp: number): string {
  const d = new Date(timestamp);
  const hour = d.getHours().toString().padStart(2, '0');
  const minute = d.getMinutes().toString().padStart(2, '0');
  return `${hour}:${minute}`;
}

function formatDateTime(timestamp: number): string {
  const d = new Date(timestamp);
  return `${d.getMonth() + 1}月${d.getDate()}日 ${formatTime(timestamp)}`;
}

/**
 * 账单列表项（新拟物卡片）。
 */
@Component
export struct BillListItem {
  @Prop bill: Bill = {
    id: 0,
    type: 0,
    category: '',
    amount: 0,
    note: '',
    merchant: '',
    timestamp: 0,
    source: 0,
    deleted: 0
  };
  /** 是否显示日期（跨天列表场景） */
  showDate: boolean = false;
  onLongPress: (bill: Bill) => void = () => {};

  build() {
    NeoCard({ cardPadding: 12, radius: 16 }) {
      Row({ space: 10 }) {
        Column() {
          Text(BillConstants.findCategoryIcon(this.bill.category, this.bill.type === BillType.INCOME))
            .fontSize(20)
        }
        .width(42)
        .height(42)
        .borderRadius(21)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(Neo.BG_SUNKEN)

        Column({ space: 2 }) {
          Text(this.bill.category)
            .fontSize(15)
            .fontColor(Neo.TEXT_MAIN)
            .fontWeight(FontWeight.Medium)
          Text(this.bill.note.length > 0 ? this.bill.note :
            (this.bill.merchant.length > 0 ? this.bill.merchant :
              (this.showDate ? formatDateTime(this.bill.timestamp) : formatTime(this.bill.timestamp))))
            .fontSize(12)
            .fontColor(Neo.TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        if (this.bill.source === 1) {
          Text('自动')
            .fontSize(10)
            .fontColor(Neo.ACCENT)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .backgroundColor(Neo.BG_SUNKEN)
            .borderRadius(6)
        }

        Text(`${this.bill.type === BillType.EXPENSE ? '-' : '+'}¥${formatFen(this.bill.amount)}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.bill.type === BillType.EXPENSE ? Neo.EXPENSE : Neo.INCOME)
      }
      .width('100%')
      .gesture(
        LongPressGesture()
          .onAction(() => this.onLongPress(this.bill))
      )
    }
  }
}
