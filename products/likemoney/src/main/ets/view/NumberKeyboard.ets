import { Neo, NeoButton } from './NeoStyle';

/**
 * 自定义记账数字键盘（新拟物键帽）。
 * 按键值：'0'-'9'、'.'、'+'、'-'、'del'、'date'、'done'
 */
@Component
export struct NumberKeyboard {
  /** 日期键显示的文案，如「今天」「7月22日」 */
  @Prop dateLabel: string = '今天';
  onKey: (key: string) => void = () => {};

  private rows: string[][] = [
    ['7', '8', '9', 'date'],
    ['4', '5', '6', '+'],
    ['1', '2', '3', '-'],
    ['.', '0', 'del', 'done']
  ];

  @Builder
  private keyButton(key: string) {
    Column() {
      NeoButton({
        radius: 14,
        bgColor: key === 'done' ? Neo.ACCENT : Neo.BG,
        onClickAction: () => this.onKey(key)
      }) {
        if (key === 'del') {
          Text('⌫')
            .fontSize(18)
            .fontColor(Neo.TEXT_MAIN)
        } else if (key === 'date') {
          Row({ space: 4 }) {
            Text('📅')
              .fontSize(13)
            Text(this.dateLabel)
              .fontSize(13)
              .fontColor(Neo.TEXT_MAIN)
          }
        } else if (key === 'done') {
          Text('完成')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
        } else {
          Text(key)
            .fontSize(19)
            .fontColor(Neo.TEXT_MAIN)
        }
      }
    }
    .layoutWeight(1)
    .height(52)
  }

  build() {
    Column({ space: 8 }) {
      ForEach(this.rows, (row: string[], index: number) => {
        Row({ space: 10 }) {
          ForEach(row, (key: string) => {
            this.keyButton(key)
          }, (key: string) => key)
        }
        .width('100%')
      }, (row: string[], index: number) => `row_${index}`)
    }
    .width('100%')
    .padding({ left: 14, right: 14, bottom: 14 })
  }
}
