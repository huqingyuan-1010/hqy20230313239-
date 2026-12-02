/**
 * 冲突矩阵：行=设备，列=tick，格内数字=该 tick 竞争动作数。
 * 点击红格查看赢家、被抑制动作与逐条仲裁依据。
 */
import { common } from '@kit.AbilityKit';
import { AppContext } from '../viewmodel/AppContext';
import { PageHeader } from '../components/PageHeader';
import {
  COLOR_ACCENT,
  COLOR_BG,
  COLOR_BLUE,
  COLOR_BORDER,
  COLOR_CARD,
  COLOR_CARD_DEEP,
  COLOR_DELAY,
  COLOR_MUTED,
  COLOR_TEXT,
  COLOR_VIOLET,
  COLOR_WARN,
  DeviceId,
  deviceName,
  stateLabel
} from '../model/Types';
import { ConflictRecord, SimulationRun, SuppressedAction, TickRecord } from '../model/Simulation';

@Entry
@Component
struct ConflictPage {
  @State run: SimulationRun | null = null;
  @State selectedDevice: string = '';
  @State selectedTick: number = -1;
  @State loaded: boolean = false;
  private app: AppContext = AppContext.shared();

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    await this.app.ensureLoaded(getContext(this) as common.UIAbilityContext);
    if (this.app.state.runs.length > 0) {
      this.run = this.app.state.runs[0];
    }
    let first: ConflictRecord | null = this.firstConflict();
    if (first !== null) {
      this.selectedDevice = first.deviceId;
      this.selectedTick = first.tick;
    }
    this.loaded = true;
  }

  private firstConflict(): ConflictRecord | null {
    if (this.run === null) {
      return null;
    }
    for (let i = 0; i < this.run.records.length; i++) {
      let record: TickRecord = this.run.records[i];
      if (record.conflicts.length > 0) {
        return record.conflicts[0];
      }
    }
    return null;
  }

  private startTick(): number {
    if (this.run === null) {
      return 1;
    }
    let start: number = this.run.endTick - 9;
    if (start < this.run.startTick) {
      start = this.run.startTick;
    }
    return start;
  }

  private tickCount(): number {
    if (this.run === null) {
      return 10;
    }
    return this.run.endTick - this.startTick() + 1;
  }

  private ticks(): number[] {
    let result: number[] = [];
    for (let i = 0; i < this.tickCount(); i++) {
      result.push(this.startTick() + i);
    }
    return result;
  }

  private conflictsAt(deviceId: string, tick: number): ConflictRecord[] {
    let result: ConflictRecord[] = [];
    if (this.run === null) {
      return result;
    }
    for (let i = 0; i < this.run.records.length; i++) {
      let record: TickRecord = this.run.records[i];
      if (record.tick !== tick) {
        continue;
      }
      for (let c = 0; c < record.conflicts.length; c++) {
        if (record.conflicts[c].deviceId === deviceId) {
          result.push(record.conflicts[c]);
        }
      }
    }
    return result;
  }

  private countAt(deviceId: string, tick: number): number {
    let list: ConflictRecord[] = this.conflictsAt(deviceId, tick);
    if (list.length === 0) {
      return 0;
    }
    return list[0].candidateCount;
  }

  private selectedConflict(): ConflictRecord | null {
    let list: ConflictRecord[] = this.conflictsAt(this.selectedDevice, this.selectedTick);
    if (list.length === 0) {
      return null;
    }
    return list[0];
  }

  private totalConflicts(): number {
    if (this.run === null) {
      return 0;
    }
    let total: number = 0;
    for (let i = 0; i < this.run.records.length; i++) {
      total = total + this.run.records[i].conflicts.length;
    }
    return total;
  }

  private totalSuppressed(): number {
    if (this.run === null) {
      return 0;
    }
    let total: number = 0;
    for (let i = 0; i < this.run.records.length; i++) {
      total = total + this.run.records[i].suppressedActions.length;
    }
    return total;
  }

  private contestedDeviceCount(): number {
    if (this.run === null) {
      return 0;
    }
    let ids: string[] = [];
    for (let i = 0; i < this.run.records.length; i++) {
      for (let c = 0; c < this.run.records[i].conflicts.length; c++) {
        let deviceId: string = this.run.records[i].conflicts[c].deviceId;
        let found: boolean = false;
        for (let u = 0; u < ids.length; u++) {
          if (ids[u] === deviceId) {
            found = true;
          }
        }
        if (!found) {
          ids.push(deviceId);
        }
      }
    }
    return ids.length;
  }

  private accentOf(deviceId: string): string {
    if (deviceId === DeviceId.MAIN_LIGHT) {
      return COLOR_DELAY;
    }
    if (deviceId === DeviceId.FAN) {
      return COLOR_ACCENT;
    }
    if (deviceId === DeviceId.AC) {
      return COLOR_BLUE;
    }
    return COLOR_VIOLET;
  }

  @Builder
  matrixRow(deviceId: string) {
    Row() {
      Column() {
        Row()
          .width(14)
          .height(3)
          .borderRadius(2)
          .backgroundColor(this.accentOf(deviceId))
        Text(deviceName(deviceId))
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT)
          .margin({ top: 4 })
      }
      .width(62)
      .height(38)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 6 })
      .backgroundColor(COLOR_CARD_DEEP)

      ForEach(this.ticks(), (tick: number) => {
        Column() {
          if (this.countAt(deviceId, tick) > 0) {
            Text(this.countAt(deviceId, tick).toString())
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
          } else {
            Text('·')
              .fontSize(10)
              .fontColor('#3F514A')
          }
        }
        .width(25)
        .height(38)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.countAt(deviceId, tick) > 0 ? '#5A201B' : (tick % 2 === 0 ? '#131E19' : '#111B17'))
        .border({
          width: this.selectedDevice === deviceId && this.selectedTick === tick ? 2 : 0,
          color: COLOR_ACCENT
        })
        .onClick(() => {
          if (this.countAt(deviceId, tick) > 0) {
            this.selectedDevice = deviceId;
            this.selectedTick = tick;
          }
        })
      }, (tick: number) => deviceId + tick.toString())
    }
    .height(38)
    .width('100%')
  }

  build() {
    Column() {
      PageHeader({
        title: '冲突矩阵',
        subtitle: 'DEVICE × TICK · PRIORITY ARBITRATION',
        showBack: true
      })

      Scroll() {
        Column() {
          if (this.run === null) {
            Text('暂无运行记录。先在控制台推进 tick，再查看冲突仲裁。')
              .fontSize(12)
              .fontColor(COLOR_MUTED)
              .width('100%')
              .padding({ top: 80, bottom: 80 })
          } else {
            // 顶部统计
            Row({ space: 8 }) {
              Column() {
                Text(this.totalConflicts().toString())
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_WARN)
                Text('冲突组数')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
              }
              .layoutWeight(1)
              .height(72)
              .justifyContent(FlexAlign.Center)
              .backgroundColor(COLOR_CARD)
              .borderRadius(12)
              .border({ width: 1, color: COLOR_BORDER })
              Column() {
                Text(this.totalSuppressed().toString())
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_DELAY)
                Text('被抑制动作')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
              }
              .layoutWeight(1)
              .height(72)
              .justifyContent(FlexAlign.Center)
              .backgroundColor(COLOR_CARD)
              .borderRadius(12)
              .border({ width: 1, color: COLOR_BORDER })
              Column() {
                Text(this.contestedDeviceCount().toString())
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_ACCENT)
                Text('被争用设备')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
              }
              .layoutWeight(1)
              .height(72)
              .justifyContent(FlexAlign.Center)
              .backgroundColor(COLOR_CARD)
              .borderRadius(12)
              .border({ width: 1, color: COLOR_BORDER })
            }
            .width('100%')

            // 矩阵
            Row() {
              Text('设备 × tick')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
              Text('红色数字 = 参与竞争的动作数')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
                .margin({ left: 8 })
              Blank()
              Text('t' + this.startTick() + '–t' + this.run.endTick)
                .fontSize(9)
                .fontColor(COLOR_MUTED)
            }
            .width('100%')
            .margin({ top: 20, bottom: 8 })

            Column() {
              Row() {
                Text('DEVICE')
                  .fontSize(7)
                  .fontColor(COLOR_MUTED)
                  .letterSpacing(0.5)
                  .width(62)
                  .padding({ left: 6 })
                ForEach(this.ticks(), (tick: number) => {
                  Text(tick.toString())
                    .fontSize(7)
                    .fontColor(COLOR_MUTED)
                    .width(25)
                    .textAlign(TextAlign.Center)
                }, (tick: number) => 'h' + tick.toString())
              }
              .height(20)
              .width('100%')

              this.matrixRow(DeviceId.MAIN_LIGHT)
              this.matrixRow(DeviceId.FAN)
              this.matrixRow(DeviceId.AC)
              this.matrixRow(DeviceId.CURTAIN)
            }
            .width('100%')
            .border({ width: 1, color: COLOR_BORDER })
            .borderRadius(10)
            .clip(true)

            Row({ space: 12 }) {
              Row() {
                Row().width(10).height(10).borderRadius(2).backgroundColor('#5A201B')
                Text('冲突格').fontSize(9).fontColor(COLOR_MUTED).margin({ left: 4 })
              }
              Row() {
                Row().width(10).height(10).borderRadius(2).border({ width: 1, color: COLOR_ACCENT })
                Text('当前选中').fontSize(9).fontColor(COLOR_MUTED).margin({ left: 4 })
              }
              Blank()
              Text('点击红格查看仲裁')
                .fontSize(9)
                .fontColor(COLOR_ACCENT)
            }
            .width('100%')
            .margin({ top: 8 })

            // 仲裁详情
            Row() {
              Text('仲裁详情')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
              Blank()
              if (this.selectedConflict() !== null) {
                Text(deviceName(this.selectedDevice) + ' · t' + this.selectedTick.toString())
                  .fontSize(10)
                  .fontColor(COLOR_WARN)
              }
            }
            .width('100%')
            .margin({ top: 20, bottom: 8 })

            if (this.selectedConflict() === null) {
              Text('点击矩阵中的红色数字格，这里会展示该 tick 的完整仲裁记录。')
                .fontSize(11)
                .fontColor(COLOR_MUTED)
                .width('100%')
                .padding(16)
                .backgroundColor(COLOR_CARD)
                .borderRadius(12)
            } else {
              Column() {
                Row() {
                  Text(this.selectedConflict()!.candidateCount.toString() + ' 个候选')
                    .fontSize(10)
                    .fontColor('#08130F')
                    .fontWeight(FontWeight.Bold)
                    .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                    .backgroundColor(COLOR_WARN)
                    .borderRadius(6)
                  Text('唯一赢家')
                    .fontSize(9)
                    .fontColor(COLOR_MUTED)
                    .margin({ left: 10 })
                  Blank()
                  Text('按优先级 → 规则编号 → 动作序号')
                    .fontSize(8)
                    .fontColor(COLOR_MUTED)
                }
                .width('100%')
                Row() {
                  Column() {
                    Text(this.selectedConflict()!.winnerRuleName)
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(COLOR_ACCENT)
                    Text(this.selectedConflict()!.winnerRuleId + ' · ' + this.selectedConflict()!.winnerAction)
                      .fontSize(10)
                      .fontColor(COLOR_TEXT)
                      .margin({ top: 3 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  Text('WIN')
                    .fontSize(9)
                    .fontColor('#08130F')
                    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                    .backgroundColor(COLOR_ACCENT)
                    .borderRadius(5)
                }
                .width('100%')
                .margin({ top: 10 })

                Divider()
                  .color(COLOR_BORDER)
                  .margin({ top: 10, bottom: 8 })

                Text('被抑制动作')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
                  .width('100%')
                ForEach(this.selectedConflict()!.suppressed, (item: SuppressedAction) => {
                  Column() {
                    Row() {
                      Text(item.ruleId + ' · ' + item.ruleName)
                        .fontSize(11)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(COLOR_TEXT)
                      Blank()
                      Text('SUPPRESSED')
                        .fontSize(7)
                        .fontColor(COLOR_WARN)
                        .letterSpacing(0.5)
                    }
                    .width('100%')
                    Text(item.action)
                      .fontSize(10)
                      .fontColor(COLOR_DELAY)
                      .margin({ top: 3 })
                    Text(item.reason)
                      .fontSize(9)
                      .fontColor(COLOR_MUTED)
                      .lineHeight(14)
                      .margin({ top: 3 })
                  }
                  .width('100%')
                  .alignItems(HorizontalAlign.Start)
                  .padding(10)
                  .backgroundColor('#241714')
                  .borderRadius(9)
                  .border({ width: 1, color: '#43231D' })
                  .margin({ top: 6 })
                }, (item: SuppressedAction) => item.ruleId + item.action)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding(14)
              .backgroundColor(COLOR_CARD)
              .borderRadius(14)
              .border({ width: 1, color: COLOR_BORDER })
            }

            // 仲裁规则说明
            Column() {
              Text('仲裁规则（固定且可解释）')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
              Text('1  优先级高者胜：priority 数字更大')
                .fontSize(10)
                .fontColor(COLOR_TEXT)
                .margin({ top: 6 })
              Text('2  同优先级看规则编号：R02 < R10，编号小者胜')
                .fontSize(10)
                .fontColor(COLOR_TEXT)
                .margin({ top: 3 })
              Text('3  仍相同看动作序号：同一规则内 #1 先于 #2')
                .fontSize(10)
                .fontColor(COLOR_TEXT)
                .margin({ top: 3 })
              Text('注：同一规则内对同一设备重复下发动作会在保存时被校验拦截，不会进入仲裁。')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
                .margin({ top: 6 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(13)
            .backgroundColor(COLOR_CARD_DEEP)
            .borderRadius(12)
            .border({ width: 1, color: COLOR_BORDER })
            .margin({ top: 14, bottom: 24 })
          }
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
  }
}
