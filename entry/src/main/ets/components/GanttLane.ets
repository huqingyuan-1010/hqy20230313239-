/**
 * 甘特泳道：一个设备一行，横轴为 tick，色块表示动作的状态。
 * 执行=荧光青，延时中=琥珀黄，被抑制=红色描边，冲突格=暗红底。
 */
import {
  COLOR_ACCENT,
  COLOR_BORDER,
  COLOR_CARD_DEEP,
  COLOR_DELAY,
  COLOR_MUTED,
  COLOR_TEXT,
  COLOR_WARN,
  ActionStatus,
  deviceName,
  stateLabel
} from '../model/Types';
import { ActionExecution } from '../model/Simulation';

@Component
export struct GanttLane {
  @Prop deviceId: string = '';
  @Prop accent: string = COLOR_ACCENT;
  @Prop actions: ActionExecution[] = [];
  @Prop conflictTicks: number[] = [];
  @Prop startTick: number = 1;
  @Prop tickCount: number = 10;
  onSelect: (action: ActionExecution) => void = () => {};

  private ticks(): number[] {
    let result: number[] = [];
    for (let i = 0; i < this.tickCount; i++) {
      result.push(this.startTick + i);
    }
    return result;
  }

  private actionsAt(tick: number): ActionExecution[] {
    let result: ActionExecution[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      if (this.actions[i].deviceId === this.deviceId && this.actions[i].dueTick === tick) {
        result.push(this.actions[i]);
      }
    }
    return result;
  }

  private conflictAt(tick: number): boolean {
    for (let i = 0; i < this.conflictTicks.length; i++) {
      if (this.conflictTicks[i] === tick) {
        return true;
      }
    }
    return false;
  }

  private blockColor(action: ActionExecution): string {
    if (action.status === ActionStatus.SUPPRESSED) {
      return '#2A1715';
    }
    if (action.status === ActionStatus.PENDING) {
      return COLOR_DELAY;
    }
    return COLOR_ACCENT;
  }

  private blockTextColor(action: ActionExecution): string {
    if (action.status === ActionStatus.SUPPRESSED) {
      return COLOR_WARN;
    }
    return '#08130F';
  }

  build() {
    Row() {
      Column() {
        Row()
          .width(18)
          .height(3)
          .borderRadius(2)
          .backgroundColor(this.accent)
        Text(deviceName(this.deviceId))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT)
          .margin({ top: 5 })
        Text(this.deviceId)
          .fontSize(7)
          .fontColor(COLOR_MUTED)
          .margin({ top: 2 })
      }
      .width(68)
      .height(86)
      .alignItems(HorizontalAlign.Start)
      .justifyContent(FlexAlign.Center)
      .padding({ left: 8 })
      .backgroundColor(COLOR_CARD_DEEP)

      ForEach(this.ticks(), (tick: number, index: number) => {
        Column() {
          ForEach(this.actionsAt(tick), (action: ActionExecution) => {
            Text(stateLabel(action.toState))
              .fontSize(8)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.blockTextColor(action))
              .width(38)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor(this.blockColor(action))
              .borderRadius(5)
              .border({
                width: action.status === ActionStatus.SUPPRESSED ? 1 : 0,
                color: COLOR_WARN
              })
              .margin({ top: 2 })
              .onClick(() => {
                this.onSelect(action);
              })
          }, (action: ActionExecution) => action.uid)
        }
        .width(44)
        .height(86)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.conflictAt(tick) ? '#221513' : (index % 2 === 0 ? '#131E19' : '#111B17'))
        .border({ width: { left: 1 }, color: COLOR_BORDER })
        .alignItems(HorizontalAlign.Center)
      }, (tick: number) => tick.toString())
    }
    .height(86)
    .border({ width: 1, color: COLOR_BORDER })
    .borderRadius(10)
    .clip(true)
  }
}
