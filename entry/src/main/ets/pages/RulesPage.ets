/**
 * 规则列表：筛选、启停、调序、编辑、删除与新建入口。
 * 所有变更都通过 AppContext 落到仓储，返回本页后重新同步。
 */
import router from '@ohos.router';
import { common } from '@kit.AbilityKit';
import { AppContext } from '../viewmodel/AppContext';
import { PageHeader } from '../components/PageHeader';
import { RuleCard } from '../components/RuleCard';
import {
  COLOR_ACCENT,
  COLOR_BG,
  COLOR_BORDER,
  COLOR_CARD,
  COLOR_CARD_DEEP,
  COLOR_DELAY,
  COLOR_MUTED,
  COLOR_TEXT,
  COLOR_VIOLET,
  COLOR_WARN,
  TriggerType
} from '../model/Types';
import { Rule } from '../model/Rule';

@Entry
@Component
struct RulesPage {
  @State rules: Rule[] = [];
  @State filter: string = 'ALL';
  @State pendingDeleteId: string = '';
  @State feedback: string = '';
  @State loaded: boolean = false;
  private app: AppContext = AppContext.shared();

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    await this.app.ensureLoaded(getContext(this) as common.UIAbilityContext);
    this.sync();
    this.loaded = true;
  }

  private sync(): void {
    this.rules = this.app.state.rules;
  }

  private filtered(): Rule[] {
    let result: Rule[] = [];
    for (let i = 0; i < this.rules.length; i++) {
      let rule: Rule = this.rules[i];
      if (this.filter === 'ENABLED' && !rule.enabled) {
        continue;
      }
      if (this.filter === 'DISABLED' && rule.enabled) {
        continue;
      }
      result.push(rule);
    }
    return result;
  }

  private enabledCount(): number {
    let count: number = 0;
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].enabled) {
        count = count + 1;
      }
    }
    return count;
  }

  private manualCount(): number {
    let count: number = 0;
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].triggerType === TriggerType.MANUAL) {
        count = count + 1;
      }
    }
    return count;
  }

  private doubleConditionCount(): number {
    let count: number = 0;
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].conditions.length >= 2) {
        count = count + 1;
      }
    }
    return count;
  }

  private async toggleRule(ruleId: string, enabled: boolean): Promise<void> {
    await this.app.toggleRule(ruleId);
    this.sync();
    this.feedback = '规则 ' + ruleId + ' 已' + (enabled ? '启用' : '停用');
  }

  private async changePriority(ruleId: string, delta: number): Promise<void> {
    await this.app.changePriority(ruleId, delta);
    this.sync();
  }

  private async confirmDelete(): Promise<void> {
    if (this.pendingDeleteId.length === 0) {
      return;
    }
    let deleted: string = this.pendingDeleteId;
    this.pendingDeleteId = '';
    await this.app.deleteRule(deleted);
    this.sync();
    this.feedback = '规则 ' + deleted + ' 已删除';
  }

  @Builder
  filterChip(label: string, key: string, count: number) {
    Text(label + ' ' + count.toString())
      .fontSize(11)
      .fontColor(this.filter === key ? '#08130F' : COLOR_MUTED)
      .fontWeight(this.filter === key ? FontWeight.Bold : FontWeight.Normal)
      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
      .backgroundColor(this.filter === key ? COLOR_ACCENT : COLOR_CARD)
      .borderRadius(9)
      .border({ width: 1, color: this.filter === key ? COLOR_ACCENT : COLOR_BORDER })
      .onClick(() => {
        this.filter = key;
      })
  }

  @Builder
  statTile(value: string, label: string, accent: string) {
    Column() {
      Text(value)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(accent)
      Text(label)
        .fontSize(9)
        .fontColor(COLOR_MUTED)
        .margin({ top: 2 })
    }
    .layoutWeight(1)
    .height(66)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(COLOR_CARD)
    .borderRadius(12)
    .border({ width: 1, color: COLOR_BORDER })
  }

  build() {
    Column() {
      PageHeader({
        title: '规则编排',
        subtitle: 'TRIGGER → CONDITION → ACTION',
        showBack: true,
        actionText: '新建',
        onAction: () => {
          router.pushUrl({ url: 'pages/RuleEditPage' });
        }
      })

      Scroll() {
        Column() {
          Row({ space: 8 }) {
            Column() {
              Text(this.rules.length.toString())
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
              Text('规则总数')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .height(66)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(COLOR_CARD)
            .borderRadius(12)
            .border({ width: 1, color: COLOR_BORDER })
            Column() {
              Text(this.enabledCount().toString())
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_ACCENT)
              Text('已启用')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .height(66)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(COLOR_CARD)
            .borderRadius(12)
            .border({ width: 1, color: COLOR_BORDER })
            Column() {
              Text(this.doubleConditionCount().toString())
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_DELAY)
              Text('双条件')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .height(66)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(COLOR_CARD)
            .borderRadius(12)
            .border({ width: 1, color: COLOR_BORDER })
            Column() {
              Text(this.manualCount().toString())
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_VIOLET)
              Text('手动触发')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .height(66)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(COLOR_CARD)
            .borderRadius(12)
            .border({ width: 1, color: COLOR_BORDER })
          }
          .width('100%')

          Row({ space: 8 }) {
            Text('全部 ' + this.rules.length.toString())
              .fontSize(11)
              .fontColor(this.filter === 'ALL' ? '#08130F' : COLOR_MUTED)
              .fontWeight(this.filter === 'ALL' ? FontWeight.Bold : FontWeight.Normal)
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
              .backgroundColor(this.filter === 'ALL' ? COLOR_ACCENT : COLOR_CARD)
              .borderRadius(9)
              .border({ width: 1, color: this.filter === 'ALL' ? COLOR_ACCENT : COLOR_BORDER })
              .onClick(() => {
                this.filter = 'ALL';
              })
            Text('启用 ' + this.enabledCount().toString())
              .fontSize(11)
              .fontColor(this.filter === 'ENABLED' ? '#08130F' : COLOR_MUTED)
              .fontWeight(this.filter === 'ENABLED' ? FontWeight.Bold : FontWeight.Normal)
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
              .backgroundColor(this.filter === 'ENABLED' ? COLOR_ACCENT : COLOR_CARD)
              .borderRadius(9)
              .border({ width: 1, color: this.filter === 'ENABLED' ? COLOR_ACCENT : COLOR_BORDER })
              .onClick(() => {
                this.filter = 'ENABLED';
              })
            Text('停用 ' + (this.rules.length - this.enabledCount()).toString())
              .fontSize(11)
              .fontColor(this.filter === 'DISABLED' ? '#08130F' : COLOR_MUTED)
              .fontWeight(this.filter === 'DISABLED' ? FontWeight.Bold : FontWeight.Normal)
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
              .backgroundColor(this.filter === 'DISABLED' ? COLOR_ACCENT : COLOR_CARD)
              .borderRadius(9)
              .border({ width: 1, color: this.filter === 'DISABLED' ? COLOR_ACCENT : COLOR_BORDER })
              .onClick(() => {
                this.filter = 'DISABLED';
              })
          }
          .width('100%')
          .margin({ top: 14, bottom: 12 })

          if (this.feedback.length > 0) {
            Row() {
              Text(this.feedback)
                .fontSize(10)
                .fontColor(COLOR_ACCENT)
                .layoutWeight(1)
              Text('×')
                .fontSize(16)
                .fontColor(COLOR_MUTED)
                .onClick(() => {
                  this.feedback = '';
                })
            }
            .width('100%')
            .padding(10)
            .backgroundColor('#13231D')
            .borderRadius(9)
            .margin({ bottom: 10 })
          }

          if (this.pendingDeleteId.length > 0) {
            Column() {
              Text('删除规则 ' + this.pendingDeleteId + '？该操作不可撤销，历史运行记录不会被改写。')
                .fontSize(11)
                .fontColor(COLOR_TEXT)
                .lineHeight(18)
              Row({ space: 8 }) {
                Button('确认删除')
                  .fontSize(11)
                  .fontColor('#FFFFFF')
                  .backgroundColor(COLOR_WARN)
                  .height(38)
                  .borderRadius(9)
                  .layoutWeight(1)
                  .onClick(() => {
                    this.confirmDelete();
                  })
                Button('取消')
                  .fontSize(11)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor('#22312B')
                  .height(38)
                  .borderRadius(9)
                  .layoutWeight(1)
                  .onClick(() => {
                    this.pendingDeleteId = '';
                  })
              }
              .width('100%')
              .margin({ top: 10 })
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#2A1A17')
            .borderRadius(12)
            .margin({ bottom: 10 })
          }

          Column({ space: 10 }) {
            ForEach(this.filtered(), (rule: Rule) => {
              RuleCard({
                rule: rule,
                onToggle: (enabled: boolean) => {
                  this.toggleRule(rule.id, enabled);
                },
                onEdit: (ruleId: string) => {
                  router.pushUrl({ url: 'pages/RuleEditPage', params: { ruleId: ruleId } });
                },
                onDelete: (ruleId: string) => {
                  this.pendingDeleteId = ruleId;
                },
                onPriority: (ruleId: string, delta: number) => {
                  this.changePriority(ruleId, delta);
                }
              })
            }, (rule: Rule) => rule.id + rule.priority.toString() + rule.enabled.toString())
          }
          .width('100%')

          if (this.filtered().length === 0) {
            Column() {
              Text('当前筛选下没有规则')
                .fontSize(14)
                .fontColor(COLOR_TEXT)
              Text('切换筛选条件，或新建一条规则')
                .fontSize(10)
                .fontColor(COLOR_MUTED)
                .margin({ top: 6 })
            }
            .width('100%')
            .padding({ top: 50, bottom: 50 })
          }

          Row() {
            Text('条件之间为 AND')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
            Blank()
            Text('优先级 0–9 · 数字越大越先')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
          }
          .width('100%')
          .margin({ top: 14, bottom: 20 })
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      // 底部固定操作区
      Row() {
        Column() {
          Text('共 ' + this.rules.length + ' 条规则')
            .fontSize(11)
            .fontColor(COLOR_TEXT)
          Text('所有修改即时持久化')
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Button('+ 新建规则')
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor('#08130F')
          .backgroundColor(COLOR_ACCENT)
          .height(46)
          .borderRadius(12)
          .padding({ left: 18, right: 18 })
          .onClick(() => {
            router.pushUrl({ url: 'pages/RuleEditPage' });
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
