/**
 * 时间轴：泳道甘特图 + tick 刻度 + 冲突底色 + 动作详情面板。
 * 数据来自最新一条 SimulationRun 的 executed / suppressed / finalQueue。
 */
import { common } from '@kit.AbilityKit';
import { AppContext } from '../viewmodel/AppContext';
import { PageHeader } from '../components/PageHeader';
import { GanttLane } from '../components/GanttLane';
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
  ActionStatus,
  DeviceId,
  deviceName,
  stateLabel,
  statusLabel
} from '../model/Types';
import { ActionExecution, ConflictRecord, SimulationRun, TickRecord } from '../model/Simulation';
import { Rule, findRule, formatConditionSummary } from '../model/Rule';

@Entry
@Component
struct TimelinePage {
  @State run: SimulationRun | null = null;
  @State rules: Rule[] = [];
  @State selected: ActionExecution | null = null;
  @State selectedEnv: string = '';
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
    this.rules = this.app.state.rules;
    let actions: ActionExecution[] = this.allActions();
    let first: ActionExecution | null = null;
    for (let i = 0; i < actions.length; i++) {
      if (actions[i].status === ActionStatus.SUPPRESSED) {
        first = actions[i];
        break;
      }
    }
    if (first === null && actions.length > 0) {
      first = actions[0];
    }
    if (first !== null) {
      this.selectAction(first);
    }
    this.loaded = true;
  }

  private tickStart(): number {
    if (this.run === null) {
      return 1;
    }
    return this.run.startTick;
  }

  private tickCount(): number {
    if (this.run === null) {
      return 10;
    }
    let count: number = this.run.endTick - this.run.startTick + 1;
    if (count < 8) {
      count = 8;
    }
    if (count > 14) {
      count = 14;
    }
    return count;
  }

  private allActions(): ActionExecution[] {
    let result: ActionExecution[] = [];
    if (this.run === null) {
      return result;
    }
    for (let i = 0; i < this.run.records.length; i++) {
      let record: TickRecord = this.run.records[i];
      for (let e = 0; e < record.executedActions.length; e++) {
        result.push(record.executedActions[e]);
      }
      for (let s = 0; s < record.suppressedActions.length; s++) {
        result.push(record.suppressedActions[s]);
      }
    }
    for (let p = 0; p < this.run.finalQueue.length; p++) {
      result.push(this.run.finalQueue[p]);
    }
    return result;
  }

  private conflictTicks(deviceId: string): number[] {
    let result: number[] = [];
    if (this.run === null) {
      return result;
    }
    for (let i = 0; i < this.run.records.length; i++) {
      let conflicts: ConflictRecord[] = this.run.records[i].conflicts;
      for (let c = 0; c < conflicts.length; c++) {
        if (conflicts[c].deviceId === deviceId) {
          result.push(conflicts[c].tick);
        }
      }
    }
    return result;
  }

  private selectAction(action: ActionExecution): void {
    this.selected = action;
    this.selectedEnv = '';
    if (this.run === null) {
      return;
    }
    let record: TickRecord | null = null;
    for (let i = 0; i < this.run.records.length; i++) {
      if (this.run.records[i].tick === action.dueTick) {
        record = this.run.records[i];
        break;
      }
    }
    if (record !== null) {
      this.selectedEnv = '温度 ' + record.temperature.toFixed(1) + '℃ · 湿度 ' + record.humidity.toFixed(0) +
        '%RH · 光照 ' + record.illuminance.toFixed(0) + 'lx';
    }
  }

  private ruleConditionText(ruleId: string): string {
    let rule: Rule | null = findRule(this.rules, ruleId);
    if (rule === null) {
      return '规则已删除（历史动作保留原始 id）';
    }
    return formatConditionSummary(rule.conditions);
  }

  private statusColor(status: string): string {
    if (status === ActionStatus.SUPPRESSED) {
      return COLOR_WARN;
    }
    if (status === ActionStatus.PENDING) {
      return COLOR_DELAY;
    }
    return COLOR_ACCENT;
  }

  private tickHeader(): number[] {
    let result: number[] = [];
    for (let i = 0; i < this.tickCount(); i++) {
      result.push(this.tickStart() + i);
    }
    return result;
  }

  build() {
    Column() {
      PageHeader({
        title: '时间轴复盘',
        subtitle: 'SWIMLANE GANTT · 最新一次仿真会话',
        showBack: true
      })

      Scroll() {
        Column() {
          if (this.run === null) {
            Column() {
              Text('暂无运行记录')
                .fontSize(18)
                .fontColor(COLOR_TEXT)
              Text('回到控制台推进一次 tick，再回来查看泳道。')
                .fontSize(11)
                .fontColor(COLOR_MUTED)
                .margin({ top: 8 })
            }
            .width('100%')
            .padding({ top: 100, bottom: 100 })
          } else {
            // 会话概览
            Column() {
              Row() {
                Text(this.run.id)
                  .fontSize(9)
                  .fontColor(COLOR_ACCENT)
                  .letterSpacing(0.5)
                  .layoutWeight(1)
                  .maxLines(1)
                Text(this.run.startedAt)
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
              }
              .width('100%')
              Row() {
                Column() {
                  Text(this.run.startTick.toString() + '-' + this.run.endTick.toString())
                    .fontSize(22)
                    .maxLines(1)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_TEXT)
                  Text('TICK 区间')
                    .fontSize(8)
                    .fontColor(COLOR_MUTED)
                    .margin({ top: 2 })
                }
                .layoutWeight(1.3)
                .alignItems(HorizontalAlign.Start)
                Column() {
                  Text(this.run.totalExecuted.toString())
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_ACCENT)
                  Text('执行')
                    .fontSize(8)
                    .fontColor(COLOR_MUTED)
                }
                .layoutWeight(1)
                Column() {
                  Text(this.run.totalConflicts.toString())
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_WARN)
                  Text('冲突')
                    .fontSize(8)
                    .fontColor(COLOR_MUTED)
                }
                .layoutWeight(1)
                Column() {
                  Text(this.run.totalSuppressed.toString())
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_DELAY)
                  Text('抑制')
                    .fontSize(8)
                    .fontColor(COLOR_MUTED)
                }
                .layoutWeight(1)
              }
              .width('100%')
              .margin({ top: 10 })
            }
            .width('100%')
            .padding(14)
            .backgroundColor(COLOR_CARD)
            .borderRadius(14)
            .border({ width: 1, color: COLOR_BORDER })

            Row() {
              Text('设备泳道')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
              Text('横向滚动查看全部 tick')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
                .margin({ left: 8 })
              Blank()
              Text('历史 ' + this.app.state.runs.length + ' 条')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
            }
            .width('100%')
            .margin({ top: 18, bottom: 8 })

            Scroll() {
              Column() {
                Row() {
                  Text('DEVICE')
                    .fontSize(7)
                    .fontColor(COLOR_MUTED)
                    .letterSpacing(0.5)
                    .width(68)
                    .padding({ left: 8 })
                  ForEach(this.tickHeader(), (tick: number) => {
                    Text('t' + tick.toString())
                      .fontSize(8)
                      .fontColor(COLOR_MUTED)
                      .width(44)
                      .textAlign(TextAlign.Center)
                  }, (tick: number) => tick.toString())
                }
                .width('100%')
                .height(20)

                GanttLane({
                  deviceId: DeviceId.MAIN_LIGHT,
                  accent: COLOR_DELAY,
                  actions: this.allActions(),
                  conflictTicks: this.conflictTicks(DeviceId.MAIN_LIGHT),
                  startTick: this.tickStart(),
                  tickCount: this.tickCount(),
                  onSelect: (action: ActionExecution) => {
                    this.selectAction(action);
                  }
                })
                .margin({ top: 4 })
                GanttLane({
                  deviceId: DeviceId.FAN,
                  accent: COLOR_ACCENT,
                  actions: this.allActions(),
                  conflictTicks: this.conflictTicks(DeviceId.FAN),
                  startTick: this.tickStart(),
                  tickCount: this.tickCount(),
                  onSelect: (action: ActionExecution) => {
                    this.selectAction(action);
                  }
                })
                .margin({ top: 4 })
                GanttLane({
                  deviceId: DeviceId.AC,
                  accent: COLOR_BLUE,
                  actions: this.allActions(),
                  conflictTicks: this.conflictTicks(DeviceId.AC),
                  startTick: this.tickStart(),
                  tickCount: this.tickCount(),
                  onSelect: (action: ActionExecution) => {
                    this.selectAction(action);
                  }
                })
                .margin({ top: 4 })
                GanttLane({
                  deviceId: DeviceId.CURTAIN,
                  accent: COLOR_VIOLET,
                  actions: this.allActions(),
                  conflictTicks: this.conflictTicks(DeviceId.CURTAIN),
                  startTick: this.tickStart(),
                  tickCount: this.tickCount(),
                  onSelect: (action: ActionExecution) => {
                    this.selectAction(action);
                  }
                })
                .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .width('100%')

            // 图例
            Row() {
              Row() {
                Row().width(10).height(10).borderRadius(3).backgroundColor(COLOR_ACCENT)
                Text('已执行').fontSize(9).fontColor(COLOR_MUTED).margin({ left: 4 })
              }
              Row() {
                Row().width(10).height(10).borderRadius(3).backgroundColor(COLOR_DELAY)
                Text('延时中').fontSize(9).fontColor(COLOR_MUTED).margin({ left: 4 })
              }
              .margin({ left: 14 })
              Row() {
                Row().width(10).height(10).borderRadius(3).border({ width: 1, color: COLOR_WARN })
                Text('被抑制').fontSize(9).fontColor(COLOR_MUTED).margin({ left: 4 })
              }
              .margin({ left: 14 })
              Row() {
                Row().width(10).height(10).borderRadius(3).backgroundColor('#221513')
                Text('冲突格').fontSize(9).fontColor(COLOR_MUTED).margin({ left: 4 })
              }
              .margin({ left: 14 })
              Blank()
              Text('点击色块查看详情')
                .fontSize(9)
                .fontColor(COLOR_ACCENT)
            }
            .width('100%')
            .margin({ top: 10 })

            // 动作详情
            Row() {
              Text('动作详情')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
              Blank()
              Text('ACTION INSPECTOR')
                .fontSize(8)
                .fontColor(COLOR_MUTED)
                .letterSpacing(1)
            }
            .width('100%')
            .margin({ top: 20, bottom: 8 })

            if (this.selected === null) {
              Text('点击甘特图上的色块，这里会显示来源规则、条件实测值与仲裁结论。')
                .fontSize(11)
                .fontColor(COLOR_MUTED)
                .width('100%')
                .padding(16)
                .backgroundColor(COLOR_CARD)
                .borderRadius(12)
            } else {
              Column() {
                Row() {
                  Text(statusLabel(this.selected.status))
                    .fontSize(9)
                    .fontColor('#08130F')
                    .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                    .backgroundColor(this.statusColor(this.selected.status))
                    .borderRadius(6)
                  Text('t' + this.selected.dueTick.toString())
                    .fontSize(10)
                    .fontColor(COLOR_TEXT)
                    .margin({ left: 8 })
                  Text('延时 ' + this.selected.delayTicks + 't')
                    .fontSize(9)
                    .fontColor(COLOR_DELAY)
                    .margin({ left: 8 })
                  Blank()
                  Text(this.selected.uid)
                    .fontSize(8)
                    .fontColor(COLOR_MUTED)
                }
                .width('100%')
                Row() {
                  Text(deviceName(this.selected.deviceId))
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_TEXT)
                  Text(stateLabel(this.selected.fromState) + ' → ' + stateLabel(this.selected.toState))
                    .fontSize(12)
                    .fontColor(this.statusColor(this.selected.status))
                    .margin({ left: 10 })
                }
                .width('100%')
                .margin({ top: 10 })
                Row() {
                  Text('来源')
                    .fontSize(9)
                    .fontColor(COLOR_MUTED)
                  Text(this.selected.ruleId + ' · ' + this.selected.ruleName)
                    .fontSize(11)
                    .fontColor(COLOR_TEXT)
                    .margin({ left: 8 })
                }
                .width('100%')
                .margin({ top: 6 })
                Row() {
                  Text('条件')
                    .fontSize(9)
                    .fontColor(COLOR_MUTED)
                  Text(this.ruleConditionText(this.selected.ruleId))
                    .fontSize(10)
                    .fontColor(COLOR_DELAY)
                    .layoutWeight(1)
                    .margin({ left: 8 })
                }
                .width('100%')
                .margin({ top: 6 })
                Row() {
                  Text('实测')
                    .fontSize(9)
                    .fontColor(COLOR_MUTED)
                  Text(this.selectedEnv.length > 0 ? this.selectedEnv : '该动作的 due tick 不在本次会话内')
                    .fontSize(10)
                    .fontColor(COLOR_TEXT)
                    .layoutWeight(1)
                    .margin({ left: 8 })
                }
                .width('100%')
                .margin({ top: 6 })
                Row() {
                  Text('结论')
                    .fontSize(9)
                    .fontColor(COLOR_MUTED)
                  Text(this.selected.reason)
                    .fontSize(10)
                    .fontColor(this.selected.status === ActionStatus.SUPPRESSED ? COLOR_WARN : COLOR_TEXT)
                    .layoutWeight(1)
                    .margin({ left: 8 })
                }
                .width('100%')
                .margin({ top: 6 })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding(14)
              .backgroundColor(COLOR_CARD)
              .borderRadius(14)
              .border({ width: 1, color: COLOR_BORDER })
            }

            Text('甘特图按「动作预计执行 tick」落点；被抑制的动作保留红色描边，延时中的动作以琥珀色显示在队列目标 tick。')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
              .lineHeight(15)
              .width('100%')
              .margin({ top: 12, bottom: 24 })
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
