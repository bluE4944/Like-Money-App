# 鸿蒙桌面闪控球 + 屏幕截图 + OCR 记账方案

## 一、整体架构概述

制作一个"桌面闪控球识别屏幕记账"应用，核心涉及三大技术模块的联动：<rsup>1</rsup><rsup>2</rsup>

```
┌─────────────────────────────────────────────────────┐
│  闪控球 (FloatingBall)  ←→  闪控窗 (FloatView)       │
│  悬浮在桌面/应用上方，点击触发记账动作                  │
├─────────────────────────────────────────────────────┤
│  屏幕截图 (screenshot)                               │
│  捕获当前屏幕内容（支付页面/短信/账单）                 │
├─────────────────────────────────────────────────────┤
│  OCR文字识别 (textRecognition)                       │
│  从截图中提取交易金额、商户名、时间等信息                │
└─────────────────────────────────────────────────────┘
```

**适用场景**：在 HarmonyOS 官方文档中，闪控球"账单记录"是被明确列出的合法场景之一。

---

## 二、关键技术栈与版本要求

| 技术模块              | Kit                                     | 最低API版本 | 说明                                    |
| --------------------- | --------------------------------------- | ----------- | --------------------------------------- |
| 闪控球 <rsup>3</rsup> | `@kit.ArkUI`（floatingBall）            | API 20+     | 悬浮小球，支持点击交互                  |
| 闪控窗 <rsup>1</rsup> | `@kit.ArkUI`（floatView）               | API 20+     | 可承载自定义UI的悬浮窗口 <rsup>4</rsup> |
| 屏幕截图              | `@kit.ArkUI`（screenshot）              | API 12+     | 全屏/区域截图                           |
| OCR识别               | `@kit.CoreVisionKit`（textRecognition） | API 10+     | 端侧离线文字识别                        |
| 关系型数据库          | `@kit.ArkData`（relationalStore）       | -           | 存储账单数据                            |

---

## 三、完整实现方案

### 3.1 权限配置

在 `module.json5` 中声明所需权限：

```json5
// entry/src/main/module.json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.USE_FLOAT_BALL",
        "reason": "$string:float_ball_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      },
      {
        "name": "ohos.permission.CUSTOM_SCREEN_CAPTURE",
        "reason": "$string:screen_capture_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

在 `entry/src/main/resources/base/profile/acls.json` 中配置 ACL 受限权限：

```json5
{
  "acls": [
    {
      "allowed-acls": [
        "ohos.permission.USE_FLOAT_BALL",
        "ohos.permission.CUSTOM_SCREEN_CAPTURE"
      ]
    }
  ]
}
```

> **注意**：`CUSTOM_SCREEN_CAPTURE` 属于受限权限，需要通过 ACL 方式声明，且仅限手机设备。

---

### 3.2 闪控球实现（核心入口）

闪控球支持四种模板，推荐使用 **EMPHATIC** 模板，包含图标+标题+内容，且支持动态更新。<rsup>5</rsup>

```typescript
// entry/src/main/ets/services/FloatingBallService.ets
import { floatingBall } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'FloatingBallService';

export class FloatingBallService {
  private ballController: floatingBall.FloatingBallController | null = null;
  private windowStage: window.WindowStage | null = null;

  /**
   * 初始化并显示闪控球
   */
  async startFloatingBall(windowStage: window.WindowStage): Promise<void> {
    this.windowStage = windowStage;

    try {
      // 1. 判断设备是否支持闪控球
      const isSupported = floatingBall.isFloatingBallSupported();
      if (!isSupported) {
        hilog.error(0x0000, TAG, '当前设备不支持闪控球');
        return;
      }

      // 2. 创建闪控球控制器（EMPHATIC 模板：图标 + 标题 + 内容）
      this.ballController = await floatingBall.createFloatingBallController(
        floatingBall.FloatingBallType.EMPHATIC
      );

      // 3. 配置闪控球内容
      const config: floatingBall.FloatingBallConfig = {
        icon: $r('app.media.ic_account_book'), // 记账图标
        title: '记账助手',
        content: '点击识别账单',
      };

      // 4. 注册点击事件回调
      this.ballController.on('click', () => {
        this.onBallClicked();
      });

      // 5. 启动闪控球
      await this.ballController.start(config);
      hilog.info(0x0000, TAG, '闪控球启动成功');

    } catch (err) {
      const error = err as BusinessError;
      hilog.error(0x0000, TAG, `闪控球启动失败: ${error.code}, ${error.message}`);
    }
  }

  /**
   * 闪控球点击处理：触发截图+OCR流程
   */
  private onBallClicked(): void {
    hilog.info(0x0000, TAG, '用户点击了闪控球，开始截图识别');

    // 方案A：点击后直接截图（当前屏幕内容）
    // 方案B：先恢复主窗口，让用户确认截图区域
    // 这里推荐使用闪控窗联动方案
    this.showFloatViewWithOCR();
  }

  /**
   * 更新闪控球内容（识别完成后展示摘要）
   */
  updateContent(title: string, content: string): void {
    if (this.ballController) {
      const config: floatingBall.FloatingBallConfig = {
        title: title,
        content: content,
      };
      this.ballController.update(config);
    }
  }

  /**
   * 停止闪控球
   */
  async stopFloatingBall(): Promise<void> {
    if (this.ballController) {
      await this.ballController.stop();
      this.ballController = null;
    }
  }
}
```

---

### 3.3 闪控窗联动（展开可交互UI）

闪控球点击后可展开为**闪控窗**，在其中显示截图预览、OCR 结果和记账表单。<rsup>1</rsup>

```typescript
// entry/src/main/ets/services/FloatViewService.ets
import { floatView, floatingBall } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'FloatViewService';

export class FloatViewService {
  private floatViewController: floatView.FloatViewController | null = null;

  /**
   * 创建闪控窗并与闪控球绑定
   */
  async createAndBind(
    ballController: floatingBall.FloatingBallController
  ): Promise<void> {
    try {
      // 1. 创建闪控窗控制器
      this.floatViewController = await floatView.createFloatViewController();

      // 2. 将闪控窗与闪控球绑定（点击球展开为窗，点缩小按钮收起为球）
      await this.floatViewController.bind(ballController);

      // 3. 设置闪控窗中加载的页面
      await this.floatViewController.setContent(
        'pages/FloatViewOCRPage' // 闪控窗内置UI页面
      );

      hilog.info(0x0000, TAG, '闪控窗创建并绑定成功');
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(0x0000, TAG, `闪控窗创建失败: ${error.code}`);
    }
  }

  /**
   * 销毁闪控窗
   */
  async destroy(): Promise<void> {
    if (this.floatViewController) {
      await this.floatViewController.destroy();
      this.floatViewController = null;
    }
  }
}
```

---

### 3.4 屏幕截图服务

```typescript
// entry/src/main/ets/services/ScreenshotService.ets
import { screenshot } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'ScreenshotService';

export class ScreenshotService {
  /**
   * 全屏截图，返回 PixelMap 供 OCR 使用
   * @param excludeWindowIds 需要排除的窗口ID（如闪控球自身窗口）
   */
  async captureScreen(excludeWindowIds?: number[]): Promise<image.PixelMap | null> {
    try {
      const captureOption: screenshot.CaptureOption = {
        displayId: 0, // 默认主屏
      };

      // 如果有需要排除的窗口（遮罩闪控球自身），传入 blackWindowIds
      if (excludeWindowIds && excludeWindowIds.length > 0) {
        captureOption.blackWindowIds = excludeWindowIds;
      }

      const pixelMap = await screenshot.capture(captureOption);
      hilog.info(0x0000, TAG, `截图成功，尺寸: ${pixelMap.getImageInfoSync().size.width}x${pixelMap.getImageInfoSync().size.height}`);
      return pixelMap;

    } catch (err) {
      const error = err as BusinessError;
      hilog.error(0x0000, TAG, `截图失败: ${error.code}, ${error.message}`);
      return null;
    }
  }

  /**
   * 将 PixelMap 保存为图片文件
   */
  async savePixelMapToFile(pixelMap: image.PixelMap, filePath: string): Promise<void> {
    const packer = image.createImagePacker();
    const packOpts: image.PackingOption = {
      format: 'image/jpeg',
      quality: 90
    };
    const buffer = await packer.packing(pixelMap, packOpts);
    // 写入文件...
    packer.release();
  }
}
```

---

### 3.5 OCR 文字识别服务

```typescript
// entry/src/main/ets/services/OCRService.ets
import { textRecognition } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'OCRService';

export interface TransactionInfo {
  amount: number;        // 金额
  merchant: string;      // 商户/对方
  time: string;          // 交易时间
  type: 'income' | 'expense'; // 收入/支出
  rawText: string;       // 原始识别文本
}

export class OCRService {
  private initialized: boolean = false;

  /**
   * 初始化OCR服务（建议在应用启动时调用一次）
   */
  async init(): Promise<boolean> {
    try {
      const result = await textRecognition.init();
      this.initialized = result;
      hilog.info(0x0000, TAG, `OCR服务初始化: ${result}`);
      return result;
    } catch (err) {
      hilog.error(0x0000, TAG, `OCR初始化失败: ${(err as BusinessError).message}`);
      return false;
    }
  }

  /**
   * 对 PixelMap 图片进行文字识别
   */
  async recognizeText(pixelMap: image.PixelMap): Promise<string> {
    try {
      const visionInfo: textRecognition.VisionInfo = {
        pixelMap: pixelMap
      };

      const configuration: textRecognition.TextRecognitionConfiguration = {
        isDirectionDetectionSupported: true // 支持朝向检测（斜的图片也能识别）
      };

      const result: textRecognition.TextRecognitionResult =
        await textRecognition.recognizeText(visionInfo, configuration);

      hilog.info(0x0000, TAG, `识别到 ${result.blocks?.length || 0} 个文本块`);
      return result.value;

    } catch (err) {
      const error = err as BusinessError;
      hilog.error(0x0000, TAG, `OCR识别失败: ${error.code}, ${error.message}`);
      return '';
    }
  }

  /**
   * 从识别文本中解析交易信息
   * 使用正则匹配常见的支付/账单格式
   */
  parseTransactionInfo(rawText: string): TransactionInfo | null {
    const info: TransactionInfo = {
      amount: 0,
      merchant: '',
      time: '',
      type: 'expense',
      rawText: rawText
    };

    // 1. 提取金额（匹配常见格式：¥1,234.56 / ￥1234.56 / 1234.56元）
    const amountRegex = /[¥￥]?\s*([\d,]+\.?\d{0,2})\s*元?/g;
    const amountMatch = rawText.match(amountRegex);
    if (amountMatch) {
      const cleanAmount = amountMatch[0].replace(/[¥￥,\s元]/g, '');
      info.amount = parseFloat(cleanAmount);
    }

    // 2. 提取商户名/对方名称（常见关键词后紧跟的名称）
    const merchantRegex = /(商户|收款方|付款方|对方)[：:\s]*([^\s\d]+)/;
    const merchantMatch = rawText.match(merchantRegex);
    if (merchantMatch) {
      info.merchant = merchantMatch[2];
    }

    // 3. 提取时间
    const timeRegex = /(\d{4}[-/]\d{1,2}[-/]\d{1,2}\s*\d{1,2}:\d{2}(:\d{2})?)/;
    const timeMatch = rawText.match(timeRegex);
    if (timeMatch) {
      info.time = timeMatch[1];
    }

    // 4. 判断收入/支出（关键词检测）
    if (/收款|入账|收入|转入|退款/.test(rawText)) {
      info.type = 'income';
    } else if (/付款|支出|消费|扣款|转出/.test(rawText)) {
      info.type = 'expense';
    }

    return info;
  }

  /**
   * 释放OCR服务（页面销毁时调用）
   */
  async release(): Promise<void> {
    try {
      await textRecognition.release();
      this.initialized = false;
      hilog.info(0x0000, TAG, 'OCR服务已释放');
    } catch (err) {
      hilog.error(0x0000, TAG, 'OCR释放失败');
    }
  }
}
```

---

### 3.6 完整主流程编排（EntryAbility）

```typescript
// entry/src/main/ets/entryability/EntryAbility.ets
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { FloatingBallService } from '../services/FloatingBallService';
import { ScreenshotService } from '../services/ScreenshotService';
import { OCRService, TransactionInfo } from '../services/OCRService';
import { FloatViewService } from '../services/FloatViewService';

const TAG = 'EntryAbility';

export default class EntryAbility extends UIAbility {
  private floatingBallService: FloatingBallService = new FloatingBallService();
  private screenshotService: ScreenshotService = new ScreenshotService();
  private ocrService: OCRService = new OCRService();
  private floatViewService: FloatViewService = new FloatViewService();

  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    hilog.info(0x0000, TAG, 'Ability onCreate');
    // 提前初始化 OCR 服务
    await this.ocrService.init();
  }

  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    // 加载主页面
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0x0000, TAG, '加载主页面失败');
      }
    });

    // 启动闪控球
    await this.floatingBallService.startFloatingBall(windowStage);

    // 创建闪控窗并与闪控球绑定（点击球展开为窗）
    // 需要闪控球控制器实例，可在 FloatingBallService 中暴露 getController()
  }

  /**
   * 完整的"截图→OCR→解析→记账"流程
   */
  async executeAccountingFlow(): Promise<TransactionInfo | null> {
    try {
      // Step 1: 截图
      hilog.info(0x0000, TAG, 'Step 1: 开始截图');
      const pixelMap = await this.screenshotService.captureScreen();
      if (!pixelMap) {
        this.floatingBallService.updateContent('截图失败', '请重试');
        return null;
      }

      // Step 2: OCR 识别
      hilog.info(0x0000, TAG, 'Step 2: 开始OCR识别');
      const rawText = await this.ocrService.recognizeText(pixelMap);
      if (!rawText) {
        this.floatingBallService.updateContent('未识别到文字', '请重试');
        pixelMap.release();
        return null;
      }

      // Step 3: 解析交易信息
      hilog.info(0x0000, TAG, 'Step 3: 解析交易信息');
      const transaction = this.ocrService.parseTransactionInfo(rawText);
      if (!transaction || transaction.amount === 0) {
        this.floatingBallService.updateContent('解析失败', '请手动录入');
        pixelMap.release();
        return null;
      }

      // Step 4: 保存到数据库
      hilog.info(0x0000, TAG, 'Step 4: 保存账单');
      await this.saveTransaction(transaction);

      // Step 5: 更新闪控球显示
      const typeLabel = transaction.type === 'income' ? '💰收入' : '💸支出';
      this.floatingBallService.updateContent(
        `${typeLabel} ¥${transaction.amount.toFixed(2)}`,
        transaction.merchant || '记账成功'
      );

      pixelMap.release();
      return transaction;

    } catch (err) {
      hilog.error(0x0000, TAG, `记账流程异常: ${JSON.stringify(err)}`);
      return null;
    }
  }

  /**
   * 保存交易记录到数据库
   */
  private async saveTransaction(info: TransactionInfo): Promise<void> {
    // 使用 relationalStore 保存账单数据
    // INSERT INTO transactions (amount, merchant, time, type) VALUES (?, ?, ?, ?)
    hilog.info(0x0000, TAG, `保存账单: ${JSON.stringify(info)}`);
  }

  async onDestroy(): Promise<void> {
    await this.floatingBallService.stopFloatingBall();
    await this.ocrService.release();
    await this.floatViewService.destroy();
  }
}
```

---

### 3.7 闪控窗内置页面（OCR结果展示 + 手动确认）

```typescript
// entry/src/main/ets/pages/FloatViewOCRPage.ets
import { floatView } from '@kit.ArkUI';

@Entry
@Component
struct FloatViewOCRPage {
  @State recognizedText: string = '等待识别...';
  @State amount: string = '';
  @State merchant: string = '';
  @State category: string = '餐饮';

  build() {
    Column() {
      // 标题栏
      Row() {
        Text('账单识别')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)

        // 缩小按钮 → 收起为闪控球
        Button() {
          Image($r('sys.symbol.chevron_down'))
            .width(20)
            .height(20)
        }
        .width(32)
        .height(32)
        .type(ButtonType.Circle)
        .backgroundColor('#20000000')
        .onClick(() => {
          // 缩小闪控窗为球
          floatView.getLastWindow(getContext())
            ?.then(win => win.minimize());
        })
      }
      .width('100%')
      .padding(12)

      // 识别内容显示
      Scroll() {
        Column({ space: 10 }) {
          // 金额
          Row() {
            Text('金额：')
              .fontSize(14)
              .fontColor('#999')
            TextInput({ text: this.amount, placeholder: '¥0.00' })
              .type(InputType.Number)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .layoutWeight(1)
          }
          .width('100%')

          // 商户
          Row() {
            Text('商户：')
              .fontSize(14)
              .fontColor('#999')
            TextInput({ text: this.merchant, placeholder: '商户名称' })
              .layoutWeight(1)
          }
          .width('100%')

          // 分类选择
          Row() {
            Text('分类：')
              .fontSize(14)
              .fontColor('#999')
            // 分类选择器...
          }
          .width('100%')

          // 原始识别文本
          Text('原始识别文本：')
            .fontSize(12)
            .fontColor('#ccc')
          Text(this.recognizedText)
            .fontSize(12)
            .fontColor('#666')
            .maxLines(5)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          // 确认记账按钮
          Button('确认记账')
            .width('100%')
            .type(ButtonType.Capsule)
            .backgroundColor('#FF6B35')
            .onClick(() => {
              // 保存账单并更新闪控球
              this.confirmAccounting();
            })
        }
        .padding(12)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }

  confirmAccounting(): void {
    // 调用 EntryAbility 的方法保存数据
    // 通过 AppStorage / EventHub 通信
    AppStorage.setOrCreate('lastTransaction', {
      amount: parseFloat(this.amount),
      merchant: this.merchant,
      category: this.category,
      time: new Date().toISOString()
    });
  }
}
```

---

## 四、推荐实现流程总结

```
┌──────────────────────────────────────────────────────────┐
│  1. 用户打开记账App                                        │
│     ↓                                                    │
│  2. App初始化OCR服务 + 启动闪控球                           │
│     ↓                                                    │
│  3. 闪控球以小圆球形式悬浮在桌面（可贴边）                    │
│     ↓                                                    │
│  4. 用户在支付App/短信页面看到交易信息                        │
│     ↓                                                    │
│  5. 用户点击闪控球                                         │
│     ↓                                                    │
│  6a.【自动模式】截图→OCR识别→解析金额/商户→保存              │
│  6b.【手动模式】展开闪控窗→截图预览→用户确认/修改→保存       │
│     ↓                                                    │
│  7. 闪控球更新显示：💰 ¥86.00  餐饮                       │
└──────────────────────────────────────────────────────────┘
```

---

## 五、关键注意事项

| 关注点                        | 说明                                                         |
| ----------------------------- | ------------------------------------------------------------ |
| **闪控球限制** <rsup>3</rsup> | 仅手机/平板支持，需应用在前台时启动，同应用只能有一个闪控球 <rsup>3</rsup> |
| **截图权限敏感**              | `CUSTOM_SCREEN_CAPTURE` 为受限权限，需在 ACL 文件中声明，建议在首次使用时向用户说明用途 |
| **截图时机**                  | 闪控球点击回调中执行 `screenshot.capture()` 可捕获到当前屏幕内容，建议用 `blackWindowIds` 排除闪控球自身窗口 |
| **OCR 模型加载**              | 首次调用 `textRecognition.init()` 会下载模型文件，建议在 Wi-Fi 环境下预加载 |
| **OCR 支持语言**              | 简体中文、繁体中文、英文、日文、韩文                         |
| **释放资源**                  | PixelMap 和 OCR 服务使用完毕需调用 `release()`，避免内存泄漏 |
| **真机测试**                  | OCR 功能模拟器可能无法正常出效果，建议使用真机               |

---

## 六、拓展思路

1. **截图监听模式**：通过 `@ohos.file.photoAccessHelper` 监听系统相册变化，用户系统截图后自动触发 OCR（无需点击闪控球）
2. **AI 语义理解**：结合 `@kit.NaturalLanguageKit` 对识别文本做实体提取，自动识别姓名、手机号、地址等
3. **分类自动匹配**：根据商户名/交易描述，利用 AI 意图框架自动归类（餐饮、交通、购物等）
4. **多账户管理**：支持微信、支付宝、银行卡等多账户分别记账

这套方案充分利用了 HarmonyOS 的闪控球、闪控窗、端侧 OCR 三大特色能力，实现了"无打断式"跨应用记账体验。如果你需要某个模块的更多细节实现（如数据库设计、分类匹配逻辑），可以继续深入探讨！



## 七、推荐阅读：

1. [闪控窗开发指导](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/float-view-guide) 
2. [闪控球和闪控窗](https://developer.huawei.com/consumer/cn/doc/design-guides/floatview-0000002624640357) 
3. [闪控球开发指导](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/floatingball-guide) 
4. [鸿蒙应用开发实战：闪控球与计时器联动实现指南](https://developer.huawei.com/consumer/cn/blog/topic/03219618814770055)