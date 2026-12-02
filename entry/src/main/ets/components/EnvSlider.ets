/**
 * 环境滑杆：温度 / 湿度 / 光照，数值实时显示并回调业务层。
 */
import {
  COLOR_ACCENT,
  COLOR_BORDER,
  COLOR_CARD,
  COLOR_DELAY,
  COLOR_MUTED,
  COLOR_TEXT,
  COLOR_TRACK,
  ConditionField,
  unitOf
} from '../model/Types';

@Component
export struct EnvSlider {
  @Prop field: string = ConditionField.TEMPERATURE;
  @Prop label: string = '';
  @Prop value: number = 0;
  @Prop min: number = 0;
  @Prop max: number = 100;
  @Prop step: number = 1;
  @Prop accent: string = COLOR_ACCENT;
  onChange: (value: number) => void = () => {};

  private display(): string {
    if (this.field === ConditionField.TEMPERATURE) {
      return this.value.toFixed(1);
    }
    return this.value.toFixed(0);
  }

  build() {
    Column() {
      Row() {
        Row() {
          Row()
            .width(6)
            .height(6)
            .borderRadius(3)
            .backgroundColor(this.accent)
          Text(this.label)
            .fontSize(13)
            .fontColor(COLOR_TEXT)
            .margin({ left: 7 })
        }
        Blank()
        Text(this.display())
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.accent)
        Text(unitOf(this.field))
          .fontSize(10)
          .fontColor(COLOR_MUTED)
          .margin({ left: 4 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)

      Slider({
        value: this.value,
        min: this.min,
        max: this.max,
        step: this.step
      })
        .selectedColor(this.accent)
        .trackColor(COLOR_TRACK)
        .blockColor(this.accent)
        .trackThickness(4)
        .width('100%')
        .margin({ top: 2 })
        .onChange((value: number) => {
          this.onChange(value);
        })

      Row() {
        Text(this.min.toString())
          .fontSize(9)
          .fontColor(COLOR_MUTED)
        Blank()
        Text(this.max.toString())
          .fontSize(9)
          .fontColor(COLOR_MUTED)
      }
      .width('100%')
      .margin({ top: -4 })
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 10, bottom: 8 })
    .backgroundColor(COLOR_CARD)
    .borderRadius(12)
    .border({ width: 1, color: COLOR_BORDER })
  }
}
