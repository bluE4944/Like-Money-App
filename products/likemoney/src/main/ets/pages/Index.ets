import { emitter } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { BillParser, ParsedBill } from '@ohos/common';
import { AppEvents } from '../utils/AppEvents';
import { ScreenOcr } from '../utils/ScreenOcr';
import { FloatBallService } from '../utils/FloatBallService';
import { AiService } from '../utils/AiService';
import { appNavStack, navPush } from '../utils/NavStack';
import { Neo } from '../view/NeoStyle';
import { DetailPage } from './DetailPage';
import { BillPage } from './BillPage';
import { RecordPage, RecordParams } from './RecordPage';
import { SettingsPage } from './SettingsPage';
import { RecognizedBillsPage } from './RecognizedBillsPage';
import { RecycleBinPage } from './RecycleBinPage';

interface TabItem {
  name: string;
}

/**
 * 主框架：Navigation 根容器，明细 ｜ ＋ ｜ 账单（新拟物风格）。
 */
@Entry
@Component
struct Index {
  @State currentTab: number = 0;

  private tabs: TabItem[] = [
    { name: '明细' },
    { name: '账单' }
  ];

  /** 闪控球点击：先截屏（画面仍是目标页面）→ 恢复主窗口 → OCR → 预填记账页 */
  private onFloatBallClick = async () => {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    // 先截屏，再把主窗口拉回前台（顺序反了会截到自己应用）
    let pixelMap = await ScreenOcr.captureScreen();
    await FloatBallService.restoreMainWindow();
    if (pixelMap === null) {
      pixelMap = await ScreenOcr.pickImage(context);
    }
    if (pixelMap === null) {
      return;
    }
    // 优先大模型识别（设置中启用并配置了 Key），失败降级本地 OCR
    let parsed: ParsedBill | null = null;
    if (AiService.isConfigured()) {
      this.getUIContext().getPromptAction().showToast({ message: 'AI 识别中...' });
      parsed = await AiService.recognizeBill(pixelMap);
    }
    if (parsed === null) {
      const text = await ScreenOcr.recognize(pixelMap);
      parsed = BillParser.parse(text);
    }
    if (parsed === null) {
      this.getUIContext().getPromptAction().showToast({ message: '未识别到账单信息，请手动记账' });
      navPush('RecordPage');
      return;
    }
    const params: RecordParams = {
      amount: parsed.amount,
      merchant: parsed.merchant,
      type: parsed.type,
      category: parsed.category,
      auto: true
    };
    navPush('RecordPage', params as Object);
  };

  private onOpenMonth = () => {
    this.currentTab = 0;
  };

  aboutToAppear(): void {
    emitter.on({ eventId: AppEvents.FLOAT_BALL_CLICK }, this.onFloatBallClick);
    emitter.on({ eventId: AppEvents.OPEN_MONTH }, this.onOpenMonth);
  }

  aboutToDisappear(): void {
    emitter.off(AppEvents.FLOAT_BALL_CLICK, this.onFloatBallClick);
    emitter.off(AppEvents.OPEN_MONTH, this.onOpenMonth);
  }

  /** Navigation 页面映射 */
  @Builder
  private pageMap(name: string, param: Object) {
    if (name === 'RecordPage') {
      RecordPage({ params: param as RecordParams })
    } else if (name === 'SettingsPage') {
      SettingsPage()
    } else if (name === 'RecognizedBillsPage') {
      RecognizedBillsPage()
    } else if (name === 'RecycleBinPage') {
      RecycleBinPage()
    }
  }

  @Builder
  private tabBarItem(index: number, item: TabItem) {
    Column() {
      Text(item.name)
        .fontSize(16)
        .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentTab === index ? Neo.ACCENT : Neo.TEXT_SUB)
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.currentTab = index;
    })
  }

  build() {
    Navigation(appNavStack) {
      Stack() {
        // 沉浸式背景：铺满状态栏/导航栏区域
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(Neo.BG)
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])

        Column() {
          // 内容区
          Stack() {
            Column() {
              DetailPage()
            }
            .visibility(this.currentTab === 0 ? Visibility.Visible : Visibility.Hidden)

            Column() {
              BillPage()
            }
            .visibility(this.currentTab === 1 ? Visibility.Visible : Visibility.Hidden)
          }
          .width('100%')
          .layoutWeight(1)

          // 底部 Tab 栏（中间凸起记账按钮）
          Stack({ alignContent: Alignment.Top }) {
            Row() {
              this.tabBarItem(0, this.tabs[0])
              // 中间占位
              Column() {
              }
              .layoutWeight(1)
              this.tabBarItem(1, this.tabs[1])
            }
            .width('100%')
            .height(56)
            .backgroundColor(Neo.BG)
            .borderRadius({ topLeft: 20, topRight: 20 })
            .shadow({ radius: 12, color: Neo.SHADOW_DARK, offsetY: -3 })

            // ＋ 记账按钮（浅色圆环 + 圆形凸起 + 高光点）
            Stack() {
              Column() {
                Text('＋')
                  .fontSize(32)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
              }
              .width(54)
              .height(54)
              .borderRadius(27)
              .justifyContent(FlexAlign.Center)
              .backgroundColor(Neo.ACCENT)
              // 阴影放在圆形元素上，避免方形光晕
              .shadow({ radius: 12, color: '#668FA8F0', offsetY: 5 })

              Column()
                .width(14)
                .height(14)
                .borderRadius(7)
                .backgroundColor('#59FFFFFF')
                .offset({ x: -12, y: -12 })
            }
            .width(66)
            .height(66)
            .borderRadius(33)
            .backgroundColor('#C6D2F8')
            .offset({ y: -24 })
            .onClick(() => navPush('RecordPage'))
          }
          .width('100%')
          .height(56)
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
    }
    .mode(NavigationMode.Stack)
    .navDestination(this.pageMap)
    .hideTitleBar(true)
    .hideToolBar(true)
    .width('100%')
    .height('100%')
  }
}
