/**
 * 设备卡：名称 / 状态大字 / 来源规则 / 最后变更 tick。
 */
import { COLOR_BORDER, COLOR_CARD, COLOR_CARD_DEEP, COLOR_MUTED, COLOR_TEXT, stateColor } from '../model/Types';

@Component
export struct DeviceCard {
  @Prop deviceId: string = '';
  @Prop name: string = '';
  @Prop accent: string = '#35E0B0';
  @Prop stateText: string = '';
  @Prop stateCode: string = '';
  @Prop lastRuleName: string = '';
  @Prop lastChangeTick: number = 0;

  build() {
    Column() {
      Row() {
        Text(this.name)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT)
        Blank()
        Text(this.deviceId)
          .fontSize(8)
          .fontColor(COLOR_MUTED)
          .letterSpacing(0.5)
      }
      .width('100%')

      Row()
        .width(38)
        .height(3)
        .backgroundColor(this.accent)
        .borderRadius(2)
        .margin({ top: 10 })

      Row() {
        Text(this.stateText)
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(stateColor(this.stateCode))
        Blank()
        Text(this.stateCode)
          .fontSize(9)
          .fontColor(COLOR_MUTED)
          .padding({ left: 7, right: 7, top: 4, bottom: 4 })
          .backgroundColor(COLOR_CARD_DEEP)
          .borderRadius(6)
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)
      .margin({ top: 4 })

      Blank()

      Row() {
        Text('来源')
          .fontSize(9)
          .fontColor(COLOR_MUTED)
        Text(this.lastRuleName)
          .fontSize(10)
          .fontColor(COLOR_TEXT)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .margin({ left: 6 })
        Text('t' + this.lastChangeTick.toString())
          .fontSize(9)
          .fontColor(COLOR_MUTED)
      }
      .width('100%')
    }
    .width('100%')
    .height(138)
    .padding(14)
    .backgroundColor(COLOR_CARD)
    .borderRadius(14)
    .border({ width: 1, color: COLOR_BORDER })
  }
}
