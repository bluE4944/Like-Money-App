import { CategoryDef } from '@ohos/common';
import { Neo } from './NeoStyle';

const PAGE_SIZE = 8;

/**
 * 记账分类网格（新拟物风格）：每页 4x2，横向滑动。
 */
@Component
export struct CategoryGrid {
  @Prop categories: CategoryDef[] = [];
  @Prop selected: string = '';
  onSelect: (name: string) => void = () => {};

  private buildPages(): CategoryDef[][] {
    const pages: CategoryDef[][] = [];
    for (let i = 0; i < this.categories.length; i += PAGE_SIZE) {
      pages.push(this.categories.slice(i, i + PAGE_SIZE));
    }
    return pages;
  }

  @Builder
  private categoryItem(item: CategoryDef) {
    Column({ space: 4 }) {
      Column() {
        Text(item.icon)
          .fontSize(20)
      }
      .width(46)
      .height(46)
      .borderRadius(23)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.selected === item.name ? Neo.BG_SUNKEN : Neo.BG)
      .shadow(this.selected === item.name ?
        { radius: 2, color: '#26A3B1C1', offsetX: 1, offsetY: 1 } :
        { radius: 7, color: Neo.SHADOW_DARK, offsetX: 3, offsetY: 3 })

      Text(item.name)
        .fontSize(11)
        .fontColor(this.selected === item.name ? Neo.ACCENT : Neo.TEXT_MAIN)
        .fontWeight(this.selected === item.name ? FontWeight.Bold : FontWeight.Normal)
    }
    .onClick(() => this.onSelect(item.name))
  }

  build() {
    Column() {
      Swiper() {
        ForEach(this.buildPages(), (page: CategoryDef[], index: number) => {
          Grid() {
            ForEach(page, (item: CategoryDef) => {
              GridItem() {
                this.categoryItem(item)
              }
            }, (item: CategoryDef) => item.name)
          }
          .columnsTemplate('1fr 1fr 1fr 1fr')
          .rowsTemplate('1fr 1fr')
          .width('100%')
          .height(160)
        }, (page: CategoryDef[], index: number) => `page_${index}_${page.length}_${page[0].name}`)
      }
      .indicator(
        new DotIndicator()
          .itemWidth(5)
          .itemHeight(5)
          .selectedItemWidth(5)
          .selectedItemHeight(5)
          .color('#C9D2DE')
          .selectedColor(Neo.ACCENT)
      )
      .width('100%')
      .height(178)
    }
    .width('100%')
  }
}
