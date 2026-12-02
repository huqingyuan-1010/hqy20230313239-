/**
 * 控制台：仿真时钟、设备矩阵、环境采样、最近一次七阶段编排与快捷入口。
 */
import router from '@ohos.router';
import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppContext } from '../viewmodel/AppContext';
import { DeviceCard } from '../components/DeviceCard';
import { EnvSlider } from '../components/EnvSlider';
import { TickBadge } from '../components/TickBadge';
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
  ConditionField,
  Environment,
  HUMIDITY_MAX,
  HUMIDITY_MIN,
  LIGHT_MAX,
  LIGHT_MIN,
  TEMP_MAX,
  TEMP_MIN,
  TriggerType,
  clamp,
  cloneEnvironment,
  defaultEnvironment,
  deviceName,
  formatEnv,
  stateLabel
} from '../model/Types';
import { DeviceView } from '../model/Device';
import { Rule } from '../model/Rule';
import { TickResult } from '../engine/Simulator';

interface QuickNav {
  title: string;
  code: string;
  route: string;
  accent: string;
}

@Entry
@Component
struct Index {
  @State tick: number = 0;
  @State devices: DeviceView[] = [];
  @State environment: Environment = defaultEnvironment();
  @State rules: Rule[] = [];
  @State queueSize: number = 0;
  @State isRunning: boolean = false;
  @State statusText: string = '仿真就绪';
  @State lastMatched: string[] = [];
  @State lastPhases: string[] = [];
  @State lastExecuted: number = 0;
  @State lastConflicts: number = 0;
  @State lastSuppressed: number = 0;
  @State warningText: string = '';
  @State storageLabel: string = 'Preferences';
  @State loaded: boolean = false;
  private app: AppContext = AppContext.shared();
  private timerId: number = -1;

  aboutToAppear(): void {
    this.loadData();
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  private async loadData(): Promise<void> {
    try {
      await this.app.ensureLoaded(getContext(this) as common.UIAbilityContext);
      this.syncFromApp();
      this.loaded = true;
    } catch (error) {
      this.statusText = '加载失败：' + (error as Error).message;
    }
  }

  private syncFromApp(): void {
    let state = this.app.state;
    this.tick = state.tick;
    this.devices = state.devices;
    this.environment = cloneEnvironment(state.environment);
    this.rules = state.rules;
    this.queueSize = this.app.consoleVm.getQueueSize();
    this.storageLabel = this.app.storageLabel();
    if (state.runs.length > 0) {
      let run = state.runs[0];
      this.statusText = '上次会话 ' + run.startTick + '→' + run.endTick + ' tick · ' + run.totalExecuted + ' 执行 / ' +
        run.totalConflicts + ' 冲突';
      if (run.records.length > 0) {
        let record = run.records[run.records.length - 1];
        this.lastMatched = record.matchedRuleNames;
        this.lastPhases = record.phases;
        this.lastExecuted = record.executedActions.length;
        this.lastConflicts = record.conflicts.length;
        this.lastSuppressed = record.suppressedActions.length;
      }
    } else {
      this.statusText = '仿真就绪 · 单步或连续运行开始';
    }
  }

  private stopTimer(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    this.isRunning = false;
  }

  private toggleRunning(): void {
    if (this.isRunning) {
      this.stopTimer();
      this.statusText = '已暂停 · 时钟停在 tick ' + this.tick;
      return;
    }
    this.isRunning = true;
    this.statusText = '连续运行中 · 每 ' + this.app.state.settings.autoRunIntervalMs + 'ms 推进 1 tick';
    this.timerId = setInterval(() => {
      this.stepOnce([]);
    }, this.app.state.settings.autoRunIntervalMs);
  }

  private async stepOnce(manualRuleIds: string[]): Promise<void> {
    try {
      let result: TickResult = await this.app.stepConsole(manualRuleIds);
      this.applyResult(result);
      if (manualRuleIds.length > 0 && result.record.executedActions.length === 0 &&
        result.record.suppressedActions.length === 0) {
        this.warningText = '手动规则已触发但条件未通过或动作被抑制';
      }
    } catch (error) {
      this.statusText = '推进失败：' + (error as Error).message;
    }
  }

  private applyResult(result: TickResult): void {
    this.tick = result.tick;
    this.environment = cloneEnvironment(result.environment);
    this.devices = result.devices;
    this.queueSize = this.app.consoleVm.getQueueSize();
    this.lastMatched = result.record.matchedRuleNames;
    this.lastPhases = result.record.phases;
    this.lastExecuted = result.record.executedActions.length;
    this.lastConflicts = result.record.conflicts.length;
    this.lastSuppressed = result.record.suppressedActions.length;
    this.warningText = result.warnings.length > 0 ? result.warnings[0] : '';
    this.statusText = 'Tick ' + result.tick + ' 完成 · 执行 ' + this.lastExecuted + ' · 冲突 ' +
      this.lastConflicts + ' · 队列 ' + this.queueSize;
  }

  private async resetClock(): Promise<void> {
    this.stopTimer();
    await this.app.resetConsole();
    let state = this.app.state;
    this.tick = state.tick;
    this.devices = state.devices;
    this.environment = cloneEnvironment(state.environment);
    this.queueSize = this.app.consoleVm.getQueueSize();
    this.lastMatched = [];
    this.lastPhases = [];
    this.lastExecuted = 0;
    this.lastConflicts = 0;
    this.lastSuppressed = 0;
    this.warningText = '';
    this.statusText = '已重置 · 时钟归零，规则与快照保留';
  }

  private updateEnv(field: string, value: number): void {
    let next: Environment = cloneEnvironment(this.environment);
    if (field === ConditionField.TEMPERATURE) {
      next.temperature = clamp(Math.round(value * 10) / 10, TEMP_MIN, TEMP_MAX);
    } else if (field === ConditionField.HUMIDITY) {
      next.humidity = clamp(Math.round(value), HUMIDITY_MIN, HUMIDITY_MAX);
    } else {
      next.illuminance = clamp(Math.round(value), LIGHT_MIN, LIGHT_MAX);
    }
    this.environment = next;
    this.app.updateEnvironment(next);
    this.app.save();
  }

  private manualRules(): Rule[] {
    let result: Rule[] = [];
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].enabled && this.rules[i].triggerType === TriggerType.MANUAL) {
        result.push(this.rules[i]);
      }
    }
    return result;
  }

  private quickNavs(): QuickNav[] {
    let items: QuickNav[] = [
      { title: '规则编排', code: 'RULES', route: 'pages/RulesPage', accent: COLOR_ACCENT },
      { title: '时间轴', code: 'GANTT', route: 'pages/TimelinePage', accent: COLOR_BLUE },
      { title: '冲突矩阵', code: 'MATRIX', route: 'pages/ConflictPage', accent: COLOR_WARN },
      { title: '场景快照', code: 'SNAPSHOT', route: 'pages/SnapshotsPage', accent: COLOR_DELAY },
      { title: '设置', code: 'CONFIG', route: 'pages/SettingsPage', accent: COLOR_VIOLET },
      { title: '关于', code: 'ABOUT', route: 'pages/AboutPage', accent: COLOR_MUTED }
    ];
    return items;
  }

  @Builder
  quickCard(item: QuickNav) {
    Column() {
      Text(item.code)
        .fontSize(8)
        .fontColor(item.accent)
        .letterSpacing(1)
      Text(item.title)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT)
        .margin({ top: 6 })
      Blank()
      Row()
        .width(22)
        .height(3)
        .backgroundColor(item.accent)
        .borderRadius(2)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .height(78)
    .padding(11)
    .backgroundColor(COLOR_CARD)
    .borderRadius(12)
    .border({ width: 1, color: COLOR_BORDER })
    .onClick(() => {
      router.pushUrl({ url: item.route });
    })
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          // 品牌与存储状态
          Row() {
            Column() {
              Text('律动')
                .fontSize(32)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
                .letterSpacing(2)
              Text('RHYTHM · 联动实验室')
                .fontSize(9)
                .fontColor(COLOR_ACCENT)
                .letterSpacing(2)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            Blank()
            Column() {
              Text('v1.0.0')
                .fontSize(10)
                .fontColor(COLOR_MUTED)
              Text(this.storageLabel)
                .fontSize(9)
                .fontColor(COLOR_ACCENT)
                .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          // 仿真时钟
          Row() {
            TickBadge({ tick: this.tick, label: 'SIM TICK' })
            Column() {
              Row() {
                Row()
                  .width(6)
                  .height(6)
                  .borderRadius(3)
                  .backgroundColor(this.isRunning ? COLOR_ACCENT : COLOR_MUTED)
                Text(this.isRunning ? 'RUNNING' : 'CLOCK')
                  .fontSize(9)
                  .fontColor(this.isRunning ? COLOR_ACCENT : COLOR_MUTED)
                  .letterSpacing(1)
                  .margin({ left: 6 })
                Blank()
                Text('队列 ' + this.queueSize.toString())
                  .fontSize(10)
                  .fontColor(COLOR_DELAY)
              }
              .width('100%')
              Text(this.statusText)
                .fontSize(11)
                .fontColor(COLOR_TEXT)
                .maxLines(2)
                .lineHeight(16)
                .margin({ top: 6 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ left: 14 })
          }
          .width('100%')
          .padding({ right: 14 })
          .backgroundColor(COLOR_CARD_DEEP)
          .borderRadius(15)
          .border({ width: 1, color: COLOR_BORDER })
          .margin({ top: 16 })

          // 控制按钮
          Row({ space: 8 }) {
            Button('单步 +1')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#08130F')
              .backgroundColor(COLOR_ACCENT)
              .height(46)
              .borderRadius(13)
              .layoutWeight(1)
              .enabled(!this.isRunning)
              .opacity(this.isRunning ? 0.45 : 1)
              .onClick(() => {
                this.stepOnce([]);
              })
            Button(this.isRunning ? '暂停运行' : '连续运行')
              .fontSize(13)
              .fontColor(this.isRunning ? COLOR_WARN : COLOR_TEXT)
              .backgroundColor(this.isRunning ? '#2A1A17' : '#22312B')
              .height(46)
              .borderRadius(13)
              .layoutWeight(1)
              .onClick(() => {
                this.toggleRunning();
              })
            Button('重置')
              .fontSize(13)
              .fontColor(COLOR_MUTED)
              .backgroundColor(COLOR_CARD)
              .border({ width: 1, color: COLOR_BORDER })
              .height(46)
              .borderRadius(13)
              .width(70)
              .onClick(() => {
                this.resetClock();
              })
          }
          .width('100%')
          .margin({ top: 10 })

          if (this.warningText.length > 0) {
            Row() {
              Text('!')
                .fontSize(12)
                .fontColor(COLOR_WARN)
                .fontWeight(FontWeight.Bold)
              Text(this.warningText)
                .fontSize(10)
                .fontColor(COLOR_WARN)
                .layoutWeight(1)
                .margin({ left: 8 })
            }
            .width('100%')
            .padding(10)
            .backgroundColor('#2A1A17')
            .borderRadius(9)
            .margin({ top: 8 })
          }

          // 设备矩阵
          Row() {
            Text('设备状态')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT)
            Text('4 DEVICES')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
              .letterSpacing(1)
              .margin({ left: 8 })
            Blank()
            Text('来源规则 · 变更 tick')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
          }
          .width('100%')
          .margin({ top: 20, bottom: 10 })

          Grid() {
            ForEach(this.devices, (device: DeviceView) => {
              GridItem() {
                DeviceCard({
                  deviceId: device.id,
                  name: device.name,
                  accent: device.accent,
                  stateText: stateLabel(device.state),
                  stateCode: device.state,
                  lastRuleName: device.lastRuleName,
                  lastChangeTick: device.lastChangeTick
                })
              }
            }, (device: DeviceView) => device.id)
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(10)
          .rowsGap(10)
          .width('100%')
          .height(286)

          // 环境
          Row() {
            Text('环境采样')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT)
            Text('ENVIRONMENT')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
              .letterSpacing(1)
              .margin({ left: 8 })
            Blank()
            Text('可手动调 / 随 tick 漂移')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
          }
          .width('100%')
          .margin({ top: 20, bottom: 10 })

          Column({ space: 8 }) {
            EnvSlider({
              field: ConditionField.TEMPERATURE,
              label: '温度',
              value: this.environment.temperature,
              min: TEMP_MIN,
              max: TEMP_MAX,
              step: 1,
              accent: COLOR_DELAY,
              onChange: (value: number) => {
                this.updateEnv(ConditionField.TEMPERATURE, value);
              }
            })
            EnvSlider({
              field: ConditionField.HUMIDITY,
              label: '湿度',
              value: this.environment.humidity,
              min: HUMIDITY_MIN,
              max: HUMIDITY_MAX,
              step: 1,
              accent: COLOR_BLUE,
              onChange: (value: number) => {
                this.updateEnv(ConditionField.HUMIDITY, value);
              }
            })
            EnvSlider({
              field: ConditionField.ILLUMINANCE,
              label: '光照',
              value: this.environment.illuminance,
              min: LIGHT_MIN,
              max: LIGHT_MAX,
              step: 50,
              accent: COLOR_ACCENT,
              onChange: (value: number) => {
                this.updateEnv(ConditionField.ILLUMINANCE, value);
              }
            })
          }

          // 手动规则
          if (this.manualRules().length > 0) {
            Row() {
              Text('手动触发')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
              Blank()
              Text('MANUAL')
                .fontSize(9)
                .fontColor(COLOR_VIOLET)
                .letterSpacing(1)
            }
            .width('100%')
            .margin({ top: 20, bottom: 10 })
            Row({ space: 8 }) {
              ForEach(this.manualRules(), (rule: Rule) => {
                Button('执行 · ' + rule.name)
                  .fontSize(11)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor(COLOR_CARD)
                  .border({ width: 1, color: COLOR_VIOLET })
                  .height(40)
                  .borderRadius(11)
                  .padding({ left: 12, right: 12 })
                  .onClick(() => {
                    this.stepOnce([rule.id]);
                  })
              }, (rule: Rule) => rule.id)
            }
            .width('100%')
          }

          // 最近编排
          Row() {
            Text('最近一次编排')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT)
            Text('TICK PIPELINE')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
              .letterSpacing(1)
              .margin({ left: 8 })
            Blank()
            Text('执行 ' + this.lastExecuted + ' / 冲突 ' + this.lastConflicts)
              .fontSize(10)
              .fontColor(this.lastConflicts > 0 ? COLOR_WARN : COLOR_MUTED)
          }
          .width('100%')
          .margin({ top: 20, bottom: 10 })

          Column() {
            if (this.lastPhases.length === 0) {
              Text('尚无 tick 记录。点击「单步 +1」推进时钟，系统会按固定七阶段生成编排日志。')
                .fontSize(11)
                .fontColor(COLOR_MUTED)
                .lineHeight(18)
            } else {
              ForEach(this.lastPhases, (phase: string) => {
                Row() {
                  Row()
                    .width(4)
                    .height(4)
                    .borderRadius(2)
                    .backgroundColor(COLOR_ACCENT)
                  Text(phase)
                    .fontSize(10)
                    .fontColor(COLOR_TEXT)
                    .layoutWeight(1)
                    .margin({ left: 8 })
                }
                .width('100%')
                .margin({ top: 4 })
              }, (phase: string) => phase)
            }
            Divider()
              .color(COLOR_BORDER)
              .margin({ top: 10, bottom: 8 })
            Row() {
              Text('命中')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
              if (this.lastMatched.length === 0) {
                Text('—')
                  .fontSize(10)
                  .fontColor(COLOR_MUTED)
                  .margin({ left: 8 })
              } else {
                ForEach(this.lastMatched, (name: string) => {
                  Text(name)
                    .fontSize(9)
                    .fontColor(COLOR_ACCENT)
                    .padding({ left: 7, right: 7, top: 3, bottom: 3 })
                    .backgroundColor('#1B2A24')
                    .borderRadius(6)
                    .margin({ left: 5 })
                }, (name: string) => name)
              }
            }
            .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor(COLOR_CARD)
          .borderRadius(14)
          .border({ width: 1, color: COLOR_BORDER })

          // 快捷入口
          Row() {
            Text('快捷入口')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT)
            Blank()
            Text('全部 8 个页面')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
          }
          .width('100%')
          .margin({ top: 20, bottom: 10 })

          Row({ space: 8 }) {
            ForEach(this.quickNavs().slice(0, 3), (item: QuickNav) => {
              this.quickCard(item)
            }, (item: QuickNav) => item.route)
          }
          .width('100%')
          Row({ space: 8 }) {
            ForEach(this.quickNavs().slice(3, 6), (item: QuickNav) => {
              this.quickCard(item)
            }, (item: QuickNav) => item.route)
          }
          .width('100%')
          .margin({ top: 8 })

          Text('仿真时钟按「采样 → 匹配 → 候选 → 仲裁 → 入队 → 执行 → 更新」固定推进 · 数据本地持久化')
            .fontSize(9)
            .fontColor('#5E746C')
            .textAlign(TextAlign.Center)
            .width('100%')
            .margin({ top: 18, bottom: 24 })
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 36 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
  }
}
