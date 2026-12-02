/**
 * Tick 徽标：仪表盘顶部的大号等宽数字。
 */
import { COLOR_ACCENT, COLOR_BORDER, COLOR_CARD, COLOR_MUTED } from '../model/Types';

@Component
export struct TickBadge {
  @Prop tick: number = 0;
  @Prop label: string = 'TICK';

  build() {
    Row() {
      Column() {
        Text(this.label)
          .fontSize(10)
          .fontColor(COLOR_MUTED)
          .letterSpacing(1.5)
        Text(this.tick.toString())
          .fontSize(34)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_ACCENT)
          .letterSpacing(1)
      }
      .alignItems(HorizontalAlign.Start)
    }
    .padding({ left: 16, right: 20, top: 10, bottom: 10 })
    .backgroundColor(COLOR_CARD)
    .borderRadius(14)
    .border({ width: 1, color: COLOR_BORDER })
  }
}
