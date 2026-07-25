/**
 * 新拟物（Neumorphism）设计令牌。
 * 规范见 .kimi-code/skills/neumorphism：固定左上光源、双阴影、凸变凹、无纯黑白、无渐变。
 */
export class Neo {
  /** 页面/卡片底色 */
  static readonly BG: string = '#E9EDF3';
  /** 凹陷元素底色 */
  static readonly BG_SUNKEN: string = '#DDE3EB';
  /** 主文字 */
  static readonly TEXT_MAIN: string = '#4A5568';
  /** 次要文字 */
  static readonly TEXT_SUB: string = '#A0AEC0';
  /** 支出 */
  static readonly EXPENSE: string = '#F68787';
  /** 收入 */
  static readonly INCOME: string = '#6BCB77';
  /** 主强调色 */
  static readonly ACCENT: string = '#8FA8F0';
  /** 强调色（按压态，深一档） */
  static readonly ACCENT_PRESSED: string = '#7C95E8';
  /** 暗部阴影 */
  static readonly SHADOW_DARK: string = '#33A3B1C1';
  /** 高光阴影 */
  static readonly SHADOW_LIGHT: string = '#FFFFFF';
  /** 卡片圆角 */
  static readonly RADIUS: number = 20;
  /** 大卡片圆角 */
  static readonly RADIUS_LG: number = 24;
}

/**
 * 新拟物凸起卡片：双层阴影（右下暗部 + 左上高光）模拟左上光源。
 * 注意：不使用 Stack 叠层和百分比高度，否则在 Scroll 中会被按视口高度拉伸。
 * 用法：NeoCard() { ...内容... }
 */
@Component
export struct NeoCard {
  @BuilderParam content: () => void = this.defaultContent;
  cardPadding: number = 16;
  radius: number = 20;

  @Builder
  defaultContent() {
  }

  build() {
    // 外层：左上高光阴影；内层：右下暗部阴影
    Column() {
      Column() {
        this.content()
      }
      .width('100%')
      .padding(this.cardPadding)
      .backgroundColor(Neo.BG)
      .borderRadius(this.radius)
      .shadow({ radius: 12, color: Neo.SHADOW_DARK, offsetX: 6, offsetY: 6 })
    }
    .width('100%')
    .backgroundColor(Neo.BG)
    .borderRadius(this.radius)
    .shadow({ radius: 12, color: Neo.SHADOW_LIGHT, offsetX: -6, offsetY: -6 })
  }
}

/**
 * 卡片堆叠（Card Stack）主卡：主卡下方露出两层"垫卡"边缘，
 * 宽度与透明度递减，营造 Z 轴景深感；整体高度完全由内容决定。
 * 用法：NeoStackedCard() { ...内容... }
 */
@Component
export struct NeoStackedCard {
  @BuilderParam content: () => void = this.defaultContent;
  cardPadding: number = 18;
  radius: number = 24;

  @Builder
  defaultContent() {
  }

  @Builder
  private ghostStrip(stripWidth: string, stripOpacity: number) {
    Column()
      .width(stripWidth)
      .height(9)
      .backgroundColor(Neo.BG)
      .borderRadius({ bottomLeft: this.radius, bottomRight: this.radius })
      .opacity(stripOpacity)
      .shadow({ radius: 10, color: Neo.SHADOW_DARK, offsetX: 4, offsetY: 5 })
  }

  build() {
    Column() {
      // 顶层主卡
      NeoCard({ cardPadding: this.cardPadding, radius: this.radius }) {
        this.content()
      }
      // 垫卡边缘（近处一层略宽略深，远处一层略窄略淡）
      this.ghostStrip('96%', 0.65)
      this.ghostStrip('92%', 0.4)
    }
    .width('100%')
    .padding({ left: 6, right: 6, bottom: 12 })
  }
}

/**
 * 新拟物凸起按钮。
 * 注意：所有图层始终渲染，按压态只改属性（透明度/颜色/阴影），
 * 动作用 onClick 触发——触摸序列中途增删子节点会导致 Up 事件丢失。
 */
@Component
export struct NeoButton {
  @BuilderParam content: () => void = this.defaultContent;
  radius: number = 16;
  bgColor: string = Neo.BG;
  onClickAction: () => void = () => {};
  @State pressing: boolean = false;

  @Builder
  defaultContent() {
  }

  private pressedBg(): string {
    return this.bgColor === Neo.ACCENT ? Neo.ACCENT_PRESSED : Neo.BG_SUNKEN;
  }

  build() {
    Stack() {
      // 高光层（常渲染，按压时淡出为凹陷观感）
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.bgColor)
        .borderRadius(this.radius)
        .opacity(this.pressing ? 0 : 1)
        .shadow({ radius: 8, color: Neo.SHADOW_LIGHT, offsetX: -4, offsetY: -4 })
      // 内容层
      Column() {
        this.content()
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.pressing ? this.pressedBg() : this.bgColor)
      .borderRadius(this.radius)
      .shadow(this.pressing ?
        { radius: 0, color: '#00000000' } :
        { radius: 8, color: Neo.SHADOW_DARK, offsetX: 4, offsetY: 4 })
    }
    .width('100%')
    .height('100%')
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressing = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressing = false;
      }
    })
    .onClick(() => this.onClickAction())
  }
}
