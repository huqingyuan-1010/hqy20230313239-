/**
 * 规则卡片：触发方式、条件摘要、动作摘要、启用开关、优先级徽标与快捷调序。
 */
import {
  COLOR_ACCENT,
  COLOR_BORDER,
  COLOR_CARD,
  COLOR_CARD_DEEP,
  COLOR_DELAY,
  COLOR_MUTED,
  COLOR_TEXT,
  COLOR_WARN,
  TriggerType
} from '../model/Types';
import {
  Rule,
  formatActionSummary,
  formatConditionSummary,
  formatTrigger,
  formatTriggerType
} from '../model/Rule';

@Component
export struct RuleCard {
  @Prop rule: Rule;
  onToggle: (enabled: boolean) => void = () => {};
  onEdit: (ruleId: string) => void = () => {};
  onDelete: (ruleId: string) => void = () => {};
  onPriority: (ruleId: string, delta: number) => void = () => {};

  private triggerColor(): string {
    if (this.rule.triggerType === TriggerType.THRESHOLD) {
      return COLOR_DELAY;
    }
    if (this.rule.triggerType === TriggerType.MANUAL) {
      return '#B58CFF';
    }
    return COLOR_ACCENT;
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text(this.rule.priority.toString())
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#08130F')
        }
        .width(34)
        .height(34)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.triggerColor())
        .borderRadius(9)

        Column() {
          Text(this.rule.name)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.rule.id + ' · ' + formatTriggerType(this.rule) + ' · ' + formatTrigger(this.rule))
            .fontSize(10)
            .fontColor(COLOR_MUTED)
            .margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 10 })

        Toggle({ type: ToggleType.Switch, isOn: this.rule.enabled })
          .selectedColor(COLOR_ACCENT)
          .switchPointColor('#08130F')
          .onChange((isOn: boolean) => {
            this.onToggle(isOn);
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Column() {
        Row() {
          Text('IF')
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .letterSpacing(1)
          Text(formatConditionSummary(this.rule.conditions))
            .fontSize(11)
            .fontColor(COLOR_TEXT)
            .layoutWeight(1)
            .margin({ left: 8 })
        }
        .width('100%')
        Row() {
          Text('DO')
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .letterSpacing(1)
          Text(formatActionSummary(this.rule.actions))
            .fontSize(11)
            .fontColor(COLOR_TEXT)
            .layoutWeight(1)
            .margin({ left: 8 })
        }
        .width('100%')
        .margin({ top: 5 })
      }
      .width('100%')
      .padding(10)
      .backgroundColor(COLOR_CARD_DEEP)
      .borderRadius(9)
      .margin({ top: 12 })

      Row() {
        Text(this.rule.enabled ? '运行中' : '已停用')
          .fontSize(9)
          .fontColor(this.rule.enabled ? COLOR_ACCENT : COLOR_MUTED)
        Blank()
        Button('编辑')
          .fontSize(11)
          .fontColor(COLOR_TEXT)
          .height(40)
          .borderRadius(9)
          .backgroundColor('#22312B')
          .padding({ left: 14, right: 14 })
          .onClick(() => {
            this.onEdit(this.rule.id);
          })
        Button('-')
          .fontSize(20)
          .fontColor(COLOR_TEXT)
          .width(40)
          .height(40)
          .padding(0)
          .borderRadius(9)
          .backgroundColor(COLOR_CARD_DEEP)
          .margin({ left: 6 })
          .onClick(() => {
            this.onPriority(this.rule.id, -1);
          })
        Button('+')
          .fontSize(20)
          .fontColor(COLOR_TEXT)
          .width(40)
          .height(40)
          .padding(0)
          .borderRadius(9)
          .backgroundColor(COLOR_CARD_DEEP)
          .margin({ left: 4 })
          .onClick(() => {
            this.onPriority(this.rule.id, 1);
          })
        Button('删除')
          .fontSize(11)
          .fontColor(COLOR_WARN)
          .height(40)
          .borderRadius(9)
          .backgroundColor('#2A1A17')
          .padding({ left: 12, right: 12 })
          .margin({ left: 6 })
          .onClick(() => {
            this.onDelete(this.rule.id);
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .margin({ top: 10 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(COLOR_CARD)
    .borderRadius(14)
    .border({ width: 1, color: COLOR_BORDER })
    .opacity(this.rule.enabled ? 1 : 0.62)
  }
}
