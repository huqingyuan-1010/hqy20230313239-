/**
 * 设置：自动运行间隔、环境漂移、日志 FIFO 上限、存储信息与清空数据。
 */
import router from '@ohos.router';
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
  COLOR_TRACK,
  COLOR_WARN
} from '../model/Types';
import { AppSettings } from '../model/Simulation';

@Entry
@Component
struct SettingsPage {
  @State intervalMs: number = 800;
  @State driftEnabled: boolean = true;
  @State logLimit: number = 20;
  @State feedback: string = '';
  @State pendingClear: boolean = false;
  @State loaded: boolean = false;
  private app: AppContext = AppContext.shared();

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    await this.app.ensureLoaded(getContext(this) as common.UIAbilityContext);
    let settings: AppSettings = this.app.state.settings;
    this.intervalMs = settings.autoRunIntervalMs;
    this.driftEnabled = settings.driftEnabled;
    this.logLimit = settings.logLimit;
    this.loaded = true;
  }

  private async persist(): Promise<void> {
    let settings: AppSettings = {
      autoRunIntervalMs: this.intervalMs,
      driftEnabled: this.driftEnabled,
      logLimit: this.logLimit
    };
    await this.app.updateSettings(settings);
    this.feedback = '设置已保存';
  }

  private async resetDefaults(): Promise<void> {
    this.intervalMs = 800;
    this.driftEnabled = true;
    this.logLimit = 20;
    await this.persist();
    this.feedback = '已恢复默认设置';
  }

  private async clearData(): Promise<void> {
    await this.app.clearAllData();
    this.pendingClear = false;
    let settings: AppSettings = this.app.state.settings;
    this.intervalMs = settings.autoRunIntervalMs;
    this.driftEnabled = settings.driftEnabled;
    this.logLimit = settings.logLimit;
    this.feedback = '数据已清空并重新写入示例配置';
  }

  @Builder
  sectionLabel(code: string, title: string) {
    Row() {
      Text(code)
        .fontSize(9)
        .fontColor(COLOR_ACCENT)
        .letterSpacing(1)
      Text(title)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT)
        .margin({ left: 8 })
    }
    .width('100%')
    .margin({ top: 20, bottom: 8 })
  }

  @Builder
  infoRow(label: string, value: string, accent: string) {
    Row() {
      Text(label)
        .fontSize(10)
        .fontColor(COLOR_MUTED)
      Blank()
      Text(value)
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor(accent)
    }
    .width('100%')
    .height(32)
  }

  build() {
    Column() {
      PageHeader({
        title: '设置',
        subtitle: 'SIMULATION PREFERENCES',
        showBack: true
      })

      Scroll() {
        Column() {
          // 节奏
          this.sectionLabel('01', '仿真节奏')
          Column() {
            Row() {
              Text('连续运行间隔')
                .fontSize(12)
                .fontColor(COLOR_TEXT)
              Blank()
              Text(this.intervalMs.toString() + ' ms')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_ACCENT)
            }
            .width('100%')
            Slider({
              value: this.intervalMs,
              min: 200,
              max: 2000,
              step: 100
            })
              .selectedColor(COLOR_ACCENT)
              .trackColor(COLOR_TRACK)
              .blockColor(COLOR_ACCENT)
              .trackThickness(4)
              .width('100%')
              .onChange((value: number) => {
                this.intervalMs = Math.round(value);
                this.persist();
              })
            Text('每个 tick 的自动推进间隔。800ms 适合观察动作延时与仲裁，400ms 以下更像实时系统。')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
              .lineHeight(15)
              .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor(COLOR_CARD)
          .borderRadius(13)
          .border({ width: 1, color: COLOR_BORDER })

          // 漂移
          this.sectionLabel('02', '环境漂移')
          Column() {
            Row() {
              Column() {
                Text('每 tick 自动漂移')
                  .fontSize(12)
                  .fontColor(COLOR_TEXT)
                Text('温度 +0.2℃ · 光照 −30lx · 湿度不变')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.driftEnabled })
                .selectedColor(COLOR_ACCENT)
                .switchPointColor('#08130F')
                .onChange((isOn: boolean) => {
                  this.driftEnabled = isOn;
                  this.persist();
                })
            }
            .width('100%')
            Row() {
              Column() {
                Text('当前温度')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
                Text(this.app.state.environment.temperature.toFixed(1) + '℃')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_DELAY)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Column() {
                Text('下一 tick 温度')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
                Text((this.app.state.environment.temperature + 0.2).toFixed(1) + '℃')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_TEXT)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Column() {
                Text('下一 tick 光照')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
                Text((this.app.state.environment.illuminance - 30).toFixed(0) + 'lx')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_BLUE)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding({ top: 12 })
            .margin({ top: 10 })
            .border({ width: { top: 1 }, color: COLOR_BORDER })
          }
          .width('100%')
          .padding(14)
          .backgroundColor(COLOR_CARD)
          .borderRadius(13)
          .border({ width: 1, color: COLOR_BORDER })

          // 日志上限
          this.sectionLabel('03', '运行日志')
          Column() {
            Row() {
              Text('历史运行记录上限')
                .fontSize(12)
                .fontColor(COLOR_TEXT)
              Blank()
              Text(this.logLimit.toString() + ' 条')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_DELAY)
            }
            .width('100%')
            Slider({
              value: this.logLimit,
              min: 5,
              max: 20,
              step: 1
            })
              .selectedColor(COLOR_DELAY)
              .trackColor(COLOR_TRACK)
              .blockColor(COLOR_DELAY)
              .trackThickness(4)
              .width('100%')
              .onChange((value: number) => {
                this.logLimit = Math.round(value);
                this.persist();
              })
            Text('超出上限时按 FIFO 丢弃最旧的一次 SimulationRun；单次会话内的 tick 记录不受影响。')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
              .lineHeight(15)
              .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor(COLOR_CARD)
          .borderRadius(13)
          .border({ width: 1, color: COLOR_BORDER })

          // 数据
          this.sectionLabel('04', '本地数据')
          Column() {
            this.infoRow('存储实现', this.app.storageLabel(), COLOR_ACCENT)
            this.infoRow('规则数量', this.app.state.rules.length.toString() + ' 条', COLOR_TEXT)
            this.infoRow('快照数量', this.app.state.snapshots.length.toString() + ' 组', COLOR_TEXT)
            this.infoRow('运行记录', this.app.state.runs.length.toString() + ' / ' + this.logLimit.toString(), COLOR_TEXT)
            this.infoRow('当前 tick', this.app.state.tick.toString(), COLOR_DELAY)
            Divider()
              .color(COLOR_BORDER)
              .margin({ top: 4, bottom: 8 })
            Row() {
              Column() {
                Text('清空全部数据')
                  .fontSize(12)
                  .fontColor(COLOR_WARN)
                Text('删除规则 / 快照 / 历史并重新写入示例配置')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
                  .margin({ top: 3 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Button('清空')
                .fontSize(11)
                .fontColor(COLOR_WARN)
                .backgroundColor('#2A1A17')
                .height(36)
                .borderRadius(9)
                .padding({ left: 16, right: 16 })
                .onClick(() => {
                  this.pendingClear = true;
                })
            }
            .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor(COLOR_CARD)
          .borderRadius(13)
          .border({ width: 1, color: COLOR_BORDER })

          if (this.pendingClear) {
            Column() {
              Text('确认清空？规则、快照、历史运行与当前时钟都会重置，并写入内置示例数据。')
                .fontSize(11)
                .fontColor(COLOR_TEXT)
                .lineHeight(18)
              Row({ space: 8 }) {
                Button('确认清空')
                  .fontSize(11)
                  .fontColor('#FFFFFF')
                  .backgroundColor(COLOR_WARN)
                  .height(38)
                  .borderRadius(9)
                  .layoutWeight(1)
                  .onClick(() => {
                    this.clearData();
                  })
                Button('取消')
                  .fontSize(11)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor('#22312B')
                  .height(38)
                  .borderRadius(9)
                  .layoutWeight(1)
                  .onClick(() => {
                    this.pendingClear = false;
                  })
              }
              .width('100%')
              .margin({ top: 10 })
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#2A1A17')
            .borderRadius(12)
            .margin({ top: 10 })
          }

          if (this.feedback.length > 0) {
            Text(this.feedback)
              .fontSize(10)
              .fontColor(COLOR_ACCENT)
              .width('100%')
              .padding(10)
              .backgroundColor('#13231D')
              .borderRadius(9)
              .margin({ top: 10 })
          }

          Button('恢复默认设置')
            .fontSize(11)
            .fontColor(COLOR_TEXT)
            .backgroundColor(COLOR_CARD)
            .border({ width: 1, color: COLOR_BORDER })
            .height(40)
            .borderRadius(10)
            .width('100%')
            .margin({ top: 12 })
            .onClick(() => {
              this.resetDefaults();
            })

          Text('设置项立即写入 Preferences；冷启动时先恢复设置，再渲染控制台。')
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .width('100%')
            .margin({ top: 10, bottom: 20 })
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      Row() {
        Column() {
          Text('自动保存')
            .fontSize(11)
            .fontColor(COLOR_TEXT)
          Text('改动即时持久化')
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Button('完成')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor('#08130F')
          .backgroundColor(COLOR_ACCENT)
          .height(46)
          .borderRadius(12)
          .padding({ left: 28, right: 28 })
          .onClick(() => {
            router.back();
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 12, bottom: 22 })
      .backgroundColor(COLOR_CARD_DEEP)
      .border({ width: { top: 1 }, color: COLOR_BORDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
  }
}
