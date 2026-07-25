import { emitter } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import {
  Bill,
  BillImporter,
  BillRepository,
  BillType,
  Logger,
  Settings,
  formatFen
} from '@ohos/common';
import { AppEvents } from '../utils/AppEvents';
import { FloatBallService } from '../utils/FloatBallService';
import { AI_PROVIDERS, AiProviderDef } from '../utils/AiService';
import { navBack, navPush } from '../utils/NavStack';
import { Neo, NeoCard } from '../view/NeoStyle';

const logger = new Logger();

/**
 * 设置页：闪控球开关 / 已识别账单 / 回收站 / 账单导入导出。
 */
@Component
export struct SettingsPage {
  @State floatOn: boolean = false;
  @State aiOn: boolean = false;
  @State aiProvider: string = '';
  @State aiKey: string = '';
  @State aiModel: string = '';
  @State aiBaseUrl: string = '';

  aboutToAppear(): void {
    this.floatOn = Settings.floatBallEnabled;
    this.aiOn = Settings.aiEnabled;
    this.aiProvider = Settings.aiProvider;
    this.aiKey = Settings.aiApiKey;
    this.aiModel = Settings.aiModel;
    this.aiBaseUrl = Settings.aiBaseUrl;
  }

  private pickProvider(): void {
    ActionSheet.show({
      title: '选择大模型服务商',
      message: '',
      sheets: AI_PROVIDERS.map((p: AiProviderDef) => {
        const sheet: SheetInfo = {
          title: p.name,
          action: () => {
            this.aiProvider = p.name;
            Settings.aiProvider = p.name;
            this.aiModel = p.defaultModel;
            Settings.aiModel = p.defaultModel;
          }
        };
        return sheet;
      })
    });
  }

  private defaultModelHint(): string {
    const found = AI_PROVIDERS.find((p: AiProviderDef) => p.name === this.aiProvider);
    if (found === undefined || found.defaultModel.length === 0) {
      return '输入模型名';
    }
    return `默认 ${found.defaultModel}`;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async onToggleFloatBall(value: boolean): Promise<void> {
    this.floatOn = value;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    if (value) {
      const ok = await FloatBallService.start(context);
      if (ok) {
        Settings.floatBallEnabled = true;
        this.toast('闪控球已开启，付款后点击小球即可自动记账');
      } else {
        this.floatOn = false;
        Settings.floatBallEnabled = false;
        this.toast('闪控球启动失败，请检查权限后重试');
      }
    } else {
      await FloatBallService.stop();
      Settings.floatBallEnabled = false;
    }
  }

  // ---------- 账单导出 ----------

  private async exportCsv(): Promise<void> {
    try {
      const bills = await BillRepository.listAllBills();
      const lines: string[] = ['日期,类型,分类,金额(元),备注,商户'];
      bills.forEach((bill: Bill) => {
        const d = new Date(bill.timestamp);
        const date = `${d.getFullYear()}-${(d.getMonth() + 1).toString().padStart(2, '0')}-${d.getDate().toString().padStart(2, '0')}`;
        const type = bill.type === BillType.EXPENSE ? '支出' : '收入';
        lines.push(`${date},${type},${bill.category},${formatFen(bill.amount)},${bill.note},${bill.merchant}`);
      });
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const path = `${context.filesDir}/likemoney_bills.csv`;
      const file = fileIo.openSync(path, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(file.fd, lines.join('\n'));
      fileIo.closeSync(file);
      this.toast(`已导出 ${bills.length} 条账单`);
      logger.info(`csv exported to ${path}`);
    } catch (err) {
      logger.error(`export csv failed: ${JSON.stringify(err)}`);
      this.toast('导出失败');
    }
  }

  // ---------- 账单导入 ----------

  private async importCsv(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const docPicker = new picker.DocumentViewPicker(context);
      const options = new picker.DocumentSelectOptions();
      options.selectMode = picker.DocumentSelectMode.FILE;
      options.fileSuffixFilters = ['.csv'];
      const uris = await docPicker.select(options);
      if (uris.length === 0) {
        return;
      }
      const file = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
      const stat = fileIo.statSync(file.fd);
      const buffer = new ArrayBuffer(stat.size);
      fileIo.readSync(file.fd, buffer);
      fileIo.closeSync(file);
      const text = util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(buffer));
      const count = await this.parseAndImport(text);
      if (count > 0) {
        emitter.emit({ eventId: AppEvents.BILL_CHANGED });
        this.toast(`成功导入 ${count} 条账单`);
      } else {
        this.toast('未解析到有效账单，请确认 CSV 格式');
      }
    } catch (err) {
      logger.error(`import csv failed: ${JSON.stringify(err)}`);
      this.toast('导入失败');
    }
  }

  /** 用 BillImporter 解析（支持本应用导出格式与喵喵记账导出格式）并逐条入库 */
  private async parseAndImport(text: string): Promise<number> {
    const bills = BillImporter.parseCsv(text);
    let count = 0;
    for (let i = 0; i < bills.length; i++) {
      const id = await BillRepository.insertBill(bills[i]);
      if (id >= 0) {
        count++;
      }
    }
    return count;
  }

  // ---------- UI ----------

  @Builder
  private navBar() {
    Row() {
      Text('‹')
        .fontSize(20)
        .fontColor(Neo.TEXT_MAIN)
        .padding({ left: 10, right: 10 })
        .onClick(() => navBack())
      Blank()
      Text('设置')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(Neo.TEXT_MAIN)
      Blank()
      Text('  ')
        .fontSize(20)
    }
    .width('100%')
    .padding({ left: 8, right: 12, top: 4, bottom: 4 })
  }

  @Builder
  private linkRow(icon: string, name: string, action: () => void) {
    Row({ space: 10 }) {
      Text(icon)
        .fontSize(18)
      Text(name)
        .fontSize(15)
        .fontColor(Neo.TEXT_MAIN)
      Blank()
      Text('›')
        .fontSize(16)
        .fontColor(Neo.TEXT_SUB)
    }
    .width('100%')
    .padding({ top: 14, bottom: 14 })
    .onClick(action)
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

        Column({ space: 14 }) {
        this.navBar()

        Scroll() {
          Column({ space: 14 }) {
            // 自动记账
            Text('自动记账')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(Neo.TEXT_SUB)
              .width('100%')

            NeoCard({ cardPadding: 16 }) {
              Column({ space: 6 }) {
                Row({ space: 10 }) {
                  Column({ space: 4 }) {
                    Text('桌面闪控球')
                      .fontSize(15)
                      .fontColor(Neo.TEXT_MAIN)
                      .fontWeight(FontWeight.Medium)
                    Text('开启后悬浮在桌面，付款后点击小球扫描屏幕自动记账')
                      .fontSize(12)
                      .fontColor(Neo.TEXT_SUB)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Toggle({ type: ToggleType.Switch, isOn: this.floatOn })
                    .selectedColor(Neo.ACCENT)
                    .switchPointColor('#FFFFFF')
                    .onChange((value: boolean) => {
                      this.onToggleFloatBall(value);
                    })
                }
                .width('100%')
              }
              .width('100%')
            }

            // AI 识别
            Text('AI 识别')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(Neo.TEXT_SUB)
              .width('100%')

            NeoCard({ cardPadding: 16 }) {
              Column({ space: 10 }) {
                Row({ space: 10 }) {
                  Column({ space: 4 }) {
                    Text('大模型识别截图')
                      .fontSize(15)
                      .fontColor(Neo.TEXT_MAIN)
                      .fontWeight(FontWeight.Medium)
                    Text('开启后截图由大模型提取账单信息，关闭则用本地 OCR')
                      .fontSize(12)
                      .fontColor(Neo.TEXT_SUB)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Toggle({ type: ToggleType.Switch, isOn: this.aiOn })
                    .selectedColor(Neo.ACCENT)
                    .switchPointColor('#FFFFFF')
                    .onChange((value: boolean) => {
                      this.aiOn = value;
                      Settings.aiEnabled = value;
                    })
                }
                .width('100%')

                if (this.aiOn) {
                  Row() {
                    Text('服务商')
                      .fontSize(14)
                      .fontColor(Neo.TEXT_SUB)
                      .width(56)
                    Text(this.aiProvider)
                      .fontSize(14)
                      .fontColor(Neo.TEXT_MAIN)
                      .layoutWeight(1)
                    Text('›')
                      .fontSize(16)
                      .fontColor(Neo.TEXT_SUB)
                  }
                  .width('100%')
                  .padding({ top: 8, bottom: 8 })
                  .onClick(() => this.pickProvider())

                  TextInput({ placeholder: 'API Key（必填）', text: this.aiKey })
                    .fontSize(13)
                    .fontColor(Neo.TEXT_MAIN)
                    .placeholderColor(Neo.TEXT_SUB)
                    .backgroundColor(Neo.BG_SUNKEN)
                    .borderRadius(10)
                    .padding(10)
                    .type(InputType.Password)
                    .onChange((value: string) => {
                      this.aiKey = value;
                      Settings.aiApiKey = value;
                    })

                  TextInput({ placeholder: this.defaultModelHint(), text: this.aiModel })
                    .fontSize(13)
                    .fontColor(Neo.TEXT_MAIN)
                    .placeholderColor(Neo.TEXT_SUB)
                    .backgroundColor(Neo.BG_SUNKEN)
                    .borderRadius(10)
                    .padding(10)
                    .onChange((value: string) => {
                      this.aiModel = value;
                      Settings.aiModel = value;
                    })

                  if (this.aiProvider === '自定义') {
                    TextInput({ placeholder: '接口地址（OpenAI 兼容）', text: this.aiBaseUrl })
                      .fontSize(13)
                      .fontColor(Neo.TEXT_MAIN)
                      .placeholderColor(Neo.TEXT_SUB)
                      .backgroundColor(Neo.BG_SUNKEN)
                      .borderRadius(10)
                      .padding(10)
                      .onChange((value: string) => {
                        this.aiBaseUrl = value;
                        Settings.aiBaseUrl = value;
                      })
                  }
                }
              }
              .width('100%')
            }

            NeoCard({ cardPadding: 4 }) {
              Column() {
                this.linkRow('🧾', '已识别账单', () => {
                  navPush('RecognizedBillsPage');
                })
                Divider().color('#D4DCE6').margin({ left: 12, right: 12 })
                this.linkRow('🗑️', '回收站', () => {
                  navPush('RecycleBinPage');
                })
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 2, bottom: 2 })
            }

            // 数据管理
            Text('数据管理')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(Neo.TEXT_SUB)
              .width('100%')

            NeoCard({ cardPadding: 4 }) {
              Column() {
                this.linkRow('📤', '账单导出（CSV）', () => {
                  this.exportCsv();
                })
                Divider().color('#D4DCE6').margin({ left: 12, right: 12 })
                this.linkRow('📥', '账单导入（CSV）', () => {
                  this.importCsv();
                })
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 2, bottom: 2 })
            }

            Text('导入说明：支持本应用导出格式「日期,类型,分类,金额(元),备注,商户」与喵喵记账导出格式「分类,时间,金额,账户,账本,货币,备注」')
              .fontSize(11)
              .fontColor(Neo.TEXT_SUB)
              .width('100%')
              .padding({ left: 6, right: 6 })
          }
          .width('100%')
          .padding({ left: 14, right: 14, bottom: 14 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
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
