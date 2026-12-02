/**
 * 统一页头：返回、标题、副标题、右侧动作。所有页面共用，保证标题区一致。
 */
import router from '@ohos.router';
import { COLOR_ACCENT, COLOR_BORDER, COLOR_CARD, COLOR_MUTED, COLOR_TEXT } from '../model/Types';

@Component
export struct PageHeader {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop showBack: boolean = true;
  @Prop actionText: string = '';
  onAction: () => void = () => {};

  build() {
    Row() {
      if (this.showBack) {
        Text('←')
          .fontSize(24)
          .fontColor(COLOR_TEXT)
          .width(44)
          .height(44)
          .textAlign(TextAlign.Center)
          .borderRadius(12)
          .backgroundColor(COLOR_CARD)
          .border({ width: 1, color: COLOR_BORDER })
          .onClick(() => {
            router.back();
          })
      }
      Column() {
        Text(this.title)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT)
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(11)
            .fontColor(COLOR_MUTED)
            .letterSpacing(1)
            .margin({ top: 3 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: this.showBack ? 12 : 0 })

      Blank()

      if (this.actionText.length > 0) {
        Button(this.actionText)
          .fontSize(13)
          .fontColor('#08130F')
          .backgroundColor(COLOR_ACCENT)
          .height(40)
          .borderRadius(12)
          .padding({ left: 16, right: 16 })
          .onClick(() => {
            this.onAction();
          })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: 20, right: 20, top: 18, bottom: 12 })
  }
}
