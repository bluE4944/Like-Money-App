import { emitter } from '@kit.BasicServicesKit';
import {
  AmountUtil,
  Bill,
  BillConstants,
  BillSource,
  BillRepository,
  BillType,
  CategoryDef,
  Settings,
  yuanToFen
} from '@ohos/common';
import { AppEvents } from '../utils/AppEvents';
import { FloatBallService } from '../utils/FloatBallService';
import { navBack } from '../utils/NavStack';
import { Neo, NeoStackedCard } from '../view/NeoStyle';
import { CategoryGrid } from '../view/CategoryGrid';
import { NumberKeyboard } from '../view/NumberKeyboard';

/** 自动记账链路传入的预填参数 */
export interface RecordParams {
  amount?: number;
  merchant?: string;
  type?: number;
  category?: string;
  auto?: boolean;
}

/**
 * 记账页（新拟物风格）：分类选择 + 备注 + 自定义数字键盘。
 */
@Component
export struct RecordPage {
  /** Navigation 跳转参数（pageMap 传入） */
  params: RecordParams | null = null;
  @State billType: number = BillType.EXPENSE;
  @State categories: CategoryDef[] = BillConstants.EXPENSE_CATEGORIES;
  @State selectedCategory: string = BillConstants.EXPENSE_CATEGORIES[0].name;
  @State expr: string = '';
  @State note: string = '';
  @State merchant: string = '';
  @State isAuto: boolean = false;
  @State selectedDate: Date = new Date();

  aboutToAppear(): void {
    const params = this.params;
    if (params === null) {
      return;
    }
    if (params.type !== undefined && params.type === BillType.INCOME) {
      this.switchType(BillType.INCOME);
    }
    if (params.category !== undefined && params.category.length > 0) {
      this.selectedCategory = params.category;
    }
    if (params.amount !== undefined && params.amount > 0) {
      this.expr = params.amount.toFixed(2);
    }
    if (params.merchant !== undefined && params.merchant.length > 0) {
      this.merchant = params.merchant;
      this.note = params.merchant;
    }
    this.isAuto = params.auto === true;
  }

  private switchType(type: number): void {
    this.billType = type;
    this.categories = type === BillType.EXPENSE ?
      BillConstants.EXPENSE_CATEGORIES : BillConstants.INCOME_CATEGORIES;
    this.selectedCategory = this.categories[0].name;
  }

  private dateLabel(): string {
    const now = new Date();
    if (this.selectedDate.getFullYear() === now.getFullYear() &&
      this.selectedDate.getMonth() === now.getMonth() &&
      this.selectedDate.getDate() === now.getDate()) {
      return '今天';
    }
    return `${this.selectedDate.getMonth() + 1}月${this.selectedDate.getDate()}日`;
  }

  private onKey(key: string): void {
    if (key === 'done') {
      this.save();
      return;
    }
    if (key === 'del') {
      this.expr = AmountUtil.backspace(this.expr);
      return;
    }
    if (key === 'date') {
      this.pickDate();
      return;
    }
    this.expr = AmountUtil.appendKey(this.expr, key);
  }

  private pickDate(): void {
    this.getUIContext().showDatePickerDialog({
      start: new Date('2000-01-01'),
      end: new Date('2100-12-31'),
      selected: this.selectedDate,
      onDateAccept: (value: Date) => {
        const now = new Date();
        this.selectedDate = new Date(value.getFullYear(), value.getMonth(), value.getDate(),
          now.getHours(), now.getMinutes());
      }
    });
  }

  private async save(): Promise<void> {
    const amount = AmountUtil.evaluate(this.expr);
    if (amount <= 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入金额' });
      return;
    }
    const bill: Bill = {
      id: 0,
      type: this.billType,
      category: this.selectedCategory,
      amount: yuanToFen(amount),
      note: this.note,
      merchant: this.merchant,
      timestamp: this.selectedDate.getTime(),
      source: this.isAuto ? BillSource.AUTO : BillSource.MANUAL,
      deleted: 0
    };
    const id = await BillRepository.insertBill(bill);
    if (id >= 0) {
      emitter.emit({ eventId: AppEvents.BILL_CHANGED });
      // 自动记账成功后在闪控球上展示摘要
      if (this.isAuto) {
        const icon = this.billType === BillType.EXPENSE ? '💸' : '💰';
        FloatBallService.updateSummary(`${icon}¥${amount.toFixed(2)}`, this.selectedCategory);
      }
      this.getUIContext().getPromptAction().showToast({
        message: this.isAuto ? '自动记账成功' : '记账成功'
      });
      navBack();
    } else {
      this.getUIContext().getPromptAction().showToast({ message: '保存失败，请重试' });
    }
  }

  @Builder
  private typeTab(name: string, type: number) {
    Text(name)
      .fontSize(15)
      .fontWeight(this.billType === type ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(this.billType === type ? Neo.ACCENT : Neo.TEXT_SUB)
      .padding({ left: 28, right: 28, top: 8, bottom: 8 })
      .backgroundColor(this.billType === type ? Neo.BG : '#00000000')
      .borderRadius(16)
      .shadow(this.billType === type ?
        { radius: 6, color: Neo.SHADOW_DARK, offsetX: 3, offsetY: 3 } :
        { radius: 0, color: '#00000000' })
      .animation({ duration: 200, curve: Curve.EaseInOut })
      .onClick(() => this.switchType(type))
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

        Column() {
        // 顶部栏
        Row() {
          Text('‹')
            .fontSize(20)
            .fontColor(Neo.TEXT_MAIN)
            .padding({ left: 10, right: 10 })
            .onClick(() => navBack())
          Blank()
          Text(Settings.ledgerName)
            .fontSize(14)
            .fontColor(Neo.TEXT_SUB)
        }
        .width('100%')
        .padding({ left: 8, right: 16, top: 4, bottom: 2 })

        Scroll() {
          Column({ space: 10 }) {
            // 收支切换（凹陷滑槽 + 选中凸起）
            Row({ space: 6 }) {
              this.typeTab('支出', BillType.EXPENSE)
              this.typeTab('收入', BillType.INCOME)
            }
            .justifyContent(FlexAlign.Center)
            .padding(4)
            .backgroundColor(Neo.BG_SUNKEN)
            .borderRadius(20)
            .margin({ top: 2 })

            if (this.isAuto) {
              Text('已自动识别屏幕账单，请确认后完成记账')
                .fontSize(12)
                .fontColor(Neo.ACCENT)
            }

            // 分类网格
            CategoryGrid({
              categories: this.categories,
              selected: this.selectedCategory,
              onSelect: (name: string) => {
                this.selectedCategory = name;
              }
            })

            // 金额条（卡片堆叠）
            NeoStackedCard({ cardPadding: 12, radius: 20 }) {
              Row({ space: 10 }) {
                Text('💰')
                  .fontSize(20)

                TextInput({ placeholder: '点击输入备注...', text: this.note })
                  .fontSize(14)
                  .fontColor(Neo.TEXT_MAIN)
                  .placeholderColor(Neo.TEXT_SUB)
                  .backgroundColor('#00000000')
                  .layoutWeight(1)
                  .onChange((value: string) => {
                    this.note = value;
                  })

                Text(`¥${this.expr.length > 0 ? this.expr : '0.00'}`)
                  .fontSize(19)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Neo.TEXT_MAIN)
                  .maxLines(1)
              }
              .width('100%')
            }
          }
          .width('100%')
          .padding({ left: 12, right: 12 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)

        // 数字键盘
        NumberKeyboard({
          dateLabel: this.dateLabel(),
          onKey: (key: string) => this.onKey(key)
        })
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
  }
}
