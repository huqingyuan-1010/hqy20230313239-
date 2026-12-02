/**
 * 关于：版本、技术栈、规则语法、tick 七阶段、仲裁策略与本地数据说明。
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
  COLOR_WARN
} from '../model/Types';

@Entry
@Component
struct AboutPage {
  @State storageLabel: string = 'Preferences';
  @State ruleCount: number = 0;
  @State snapshotCount: number = 0;

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    let app: AppContext = AppContext.shared();
    await app.ensureLoaded(getContext(this) as common.UIAbilityContext);
    this.storageLabel = app.storageLabel();
    this.ruleCount = app.state.rules.length;
    this.snapshotCount = app.state.snapshots.length;
  }

  @Builder
  techChip(label: string, accent: string) {
    Text(label)
      .fontSize(10)
      .fontColor(accent)
      .padding({ left: 9, right: 9, top: 6, bottom: 6 })
      .backgroundColor(COLOR_CARD_DEEP)
      .borderRadius(7)
      .border({ width: 1, color: COLOR_BORDER })
  }

  @Builder
  pipelineRow(index: string, title: string, detail: string, accent: string) {
    Row() {
      Text(index)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(accent)
        .width(30)
      Column() {
        Text(title)
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT)
        Text(detail)
          .fontSize(9)
          .fontColor(COLOR_MUTED)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
  }

  build() {
    Column() {
      PageHeader({
        title: '关于律动',
        subtitle: 'RHYTHM · SIMULATION ORCHESTRATOR',
        showBack: true
      })

      Scroll() {
        Column() {
          // Hero
          Column() {
            Row() {
              Column() {
                Text('律动')
                  .fontSize(38)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_TEXT)
                  .letterSpacing(4)
                Text('带仿真时钟的宿舍自动化编排台')
                  .fontSize(11)
                  .fontColor(COLOR_ACCENT)
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              Blank()
              Column() {
                Text('v1.0.0')
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_DELAY)
                Text('API 26')
                  .fontSize(9)
                  .fontColor(COLOR_MUTED)
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.End)
            }
            .width('100%')
            Text('把「想设定自动化」变成可运行、可观察、可回溯的仿真实验：编排规则 → 启动时钟 → 观察命中与冲突 → 时间轴复盘 → 保存场景。')
              .fontSize(10)
              .fontColor(COLOR_MUTED)
              .lineHeight(17)
              .width('100%')
              .margin({ top: 14 })
          }
          .width('100%')
          .padding(18)
          .backgroundColor(COLOR_CARD)
          .borderRadius(15)
          .border({ width: 1, color: COLOR_BORDER })

          // 技术栈
          Text('技术栈')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
            .width('100%')
            .margin({ top: 20, bottom: 8 })
          Flex({ wrap: FlexWrap.Wrap }) {
            this.techChip('ArkTS', COLOR_ACCENT)
            this.techChip('ArkUI 声明式', COLOR_TEXT)
            this.techChip('状态管理 V1', COLOR_TEXT)
            this.techChip('@kit.ArkData Preferences', COLOR_BLUE)
            this.techChip('Router', COLOR_TEXT)
            this.techChip('Hypium 单测', COLOR_DELAY)
            this.techChip('纯函数引擎', COLOR_VIOLET)
          }
          .width('100%')

          // 规则语法
          Text('规则语法')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
            .width('100%')
            .margin({ top: 20, bottom: 8 })
          Column() {
            Column() {
              Text('01 · 触发器')
                .fontSize(10)
                .fontColor(COLOR_ACCENT)
              Text('TIMER 每 N tick ｜ THRESHOLD 环境越限 ｜ MANUAL 控制台手动执行')
                .fontSize(10)
                .fontColor(COLOR_TEXT)
                .lineHeight(16)
                .margin({ top: 4 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(11)
            .backgroundColor(COLOR_CARD_DEEP)
            .borderRadius(9)
            Column() {
              Text('02 · 条件组（AND）')
                .fontSize(10)
                .fontColor(COLOR_DELAY)
              Text('字段：温度 / 湿度 / 光照 / 设备状态；运算符 > ≥ < ≤ =；1–2 条全部满足才继续')
                .fontSize(10)
                .fontColor(COLOR_TEXT)
                .lineHeight(16)
                .margin({ top: 4 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(11)
            .backgroundColor(COLOR_CARD_DEEP)
            .borderRadius(9)
            .margin({ top: 7 })
            Column() {
              Text('03 · 动作序列')
                .fontSize(10)
                .fontColor(COLOR_VIOLET)
              Text('设备 + 目标状态 + 延时 0–5 tick；同一规则内同一设备只能出现一次')
                .fontSize(10)
                .fontColor(COLOR_TEXT)
                .lineHeight(16)
                .margin({ top: 4 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(11)
            .backgroundColor(COLOR_CARD_DEEP)
            .borderRadius(9)
            .margin({ top: 7 })
          }
          .width('100%')

          // 七阶段
          Text('一个 tick 的七个阶段')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
            .width('100%')
            .margin({ top: 20, bottom: 6 })
          Column() {
            this.pipelineRow('01', '采样环境', '按开关执行温度 +0.2℃ / 光照 −30lx 漂移并钳制', COLOR_ACCENT)
            this.pipelineRow('02', '匹配规则', '触发器命中后校验条件组 AND，引用缺失设备则跳过并 warning', COLOR_ACCENT)
            this.pipelineRow('03', '生成候选', '每条命中规则拆成动作，记录 enqueuedTick 与 dueTick', COLOR_ACCENT)
            this.pipelineRow('04', '冲突仲裁', '同设备同 dueTick 的候选按优先级 / 规则编号 / 动作序号决出赢家', COLOR_WARN)
            this.pipelineRow('05', '入队', '全部候选进入延时队列，延时 0 的动作本 tick 到期', COLOR_ACCENT)
            this.pipelineRow('06', '执行到期', '赢家更新设备；输家标记 SUPPRESSED 并留痕 reason', COLOR_DELAY)
            this.pipelineRow('07', '更新设备', '写回 lastRuleName / lastChangeTick，生成 TickRecord', COLOR_ACCENT)
          }
          .width('100%')
          .padding(12)
          .backgroundColor(COLOR_CARD)
          .borderRadius(12)
          .border({ width: 1, color: COLOR_BORDER })

          // 数据
          Text('本地与版本')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
            .width('100%')
            .margin({ top: 20, bottom: 8 })
          Column() {
            Row() {
              Text('当前存储')
                .fontSize(10)
                .fontColor(COLOR_MUTED)
              Blank()
              Text(this.storageLabel)
                .fontSize(11)
                .fontColor(COLOR_ACCENT)
            }
            .width('100%')
            .height(30)
            Row() {
              Text('规则 / 快照')
                .fontSize(10)
                .fontColor(COLOR_MUTED)
              Blank()
              Text(this.ruleCount.toString() + ' 条 / ' + this.snapshotCount.toString() + ' 组')
                .fontSize(11)
                .fontColor(COLOR_TEXT)
            }
            .width('100%')
            .height(30)
            Row() {
              Text('数据去向')
                .fontSize(10)
                .fontColor(COLOR_MUTED)
              Blank()
              Text('仅本机 Preferences，不联网')
                .fontSize(11)
                .fontColor(COLOR_TEXT)
            }
            .width('100%')
            .height(30)
            Row() {
              Text('构建产物')
                .fontSize(10)
                .fontColor(COLOR_MUTED)
              Blank()
              Text('entry-default-unsigned.hap')
                .fontSize(10)
                .fontColor(COLOR_TEXT)
            }
            .width('100%')
            .height(30)
          }
          .width('100%')
          .padding(14)
          .backgroundColor(COLOR_CARD)
          .borderRadius(12)
          .border({ width: 1, color: COLOR_BORDER })

          Text('律动 · 鸿蒙期末大作业 · 主题三「联动实验室」')
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ top: 22, bottom: 26 })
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
