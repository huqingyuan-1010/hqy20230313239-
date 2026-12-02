/**
 * 规则编辑：触发器 / 条件组 / 动作序列三段式表单。
 * 条件最多 2 条、动作最多 3 条；保存前统一走 RuleValidator，错误码与中文提示一并展示。
 */
import router from '@ohos.router';
import { common } from '@kit.AbilityKit';
import { AppContext } from '../viewmodel/AppContext';
import { PageHeader } from '../components/PageHeader';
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
  ALL_DEVICE_IDS,
  ConditionField,
  DeviceId,
  Operator,
  TriggerType,
  conditionFieldLabel,
  deviceName,
  firstStateForDevice,
  formatEnv,
  isStateValid,
  operatorSymbol,
  stateLabel,
  statesForDevice,
  triggerLabel
} from '../model/Types';
import {
  Rule,
  RuleAction,
  RuleCondition,
  cloneAction,
  cloneCondition,
  createAction,
  createCondition,
  createEmptyRule,
  findRule,
  formatActionSummary,
  formatConditionSummary
} from '../model/Rule';
import { nextRuleId, validateRule, ValidationResult } from '../engine/RuleValidator';

interface RuleEditParams {
  ruleId: string;
}

@Entry
@Component
struct RuleEditPage {
  @State ruleId: string = '';
  @State name: string = '新的规则';
  @State triggerType: string = TriggerType.TIMER;
  @State timerInterval: number = 4;
  @State thresholdField: string = ConditionField.TEMPERATURE;
  @State thresholdOperator: string = Operator.GT;
  @State thresholdValue: number = 28;
  @State conditions: RuleCondition[] = [];
  @State actions: RuleAction[] = [];
  @State priority: number = 5;
  @State ruleEnabled: boolean = true;
  @State note: string = '';
  @State errorText: string = '';
  @State isEditing: boolean = false;
  @State loaded: boolean = false;
  private app: AppContext = AppContext.shared();

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    await this.app.ensureLoaded(getContext(this) as common.UIAbilityContext);
    let params = router.getParams();
    let targetId: string = '';
    if (params !== null && params !== undefined) {
      let typed: RuleEditParams = params as RuleEditParams;
      if (typed.ruleId !== undefined && typed.ruleId !== null) {
        targetId = typed.ruleId;
      }
    }
    let rule: Rule | null = null;
    if (targetId.length > 0) {
      rule = findRule(this.app.state.rules, targetId);
    }
    if (rule === null) {
      rule = createEmptyRule(nextRuleId(this.app.state.rules));
      this.isEditing = false;
    } else {
      this.isEditing = true;
    }
    this.applyRule(rule);
    this.loaded = true;
  }

  private applyRule(rule: Rule): void {
    this.ruleId = rule.id;
    this.name = rule.name;
    this.triggerType = rule.triggerType;
    this.timerInterval = rule.timerInterval;
    this.thresholdField = rule.thresholdField;
    this.thresholdOperator = rule.thresholdOperator;
    this.thresholdValue = rule.thresholdValue;
    this.priority = rule.priority;
    this.ruleEnabled = rule.enabled;
    this.note = rule.note;
    let conditionList: RuleCondition[] = [];
    for (let i = 0; i < rule.conditions.length; i++) {
      conditionList.push(cloneCondition(rule.conditions[i]));
    }
    this.conditions = conditionList;
    let actionList: RuleAction[] = [];
    for (let i = 0; i < rule.actions.length; i++) {
      actionList.push(cloneAction(rule.actions[i]));
    }
    this.actions = actionList;
  }

  private setCondition(index: number, condition: RuleCondition): void {
    let list: RuleCondition[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      list.push(i === index ? condition : cloneCondition(this.conditions[i]));
    }
    this.conditions = list;
  }

  private setAction(index: number, action: RuleAction): void {
    let list: RuleAction[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      list.push(i === index ? action : cloneAction(this.actions[i]));
    }
    this.actions = list;
  }

  private changeConditionField(index: number, field: string): void {
    let current: RuleCondition = cloneCondition(this.conditions[index]);
    current.field = field;
    if (field === ConditionField.DEVICE) {
      current.operator = Operator.EQ;
      current.value = 0;
      current.deviceId = DeviceId.MAIN_LIGHT;
      current.deviceState = 'ON';
    } else {
      let fresh: RuleCondition = createCondition(current.id, field);
      current.operator = Operator.GTE;
      current.value = fresh.value;
      current.deviceId = '';
      current.deviceState = '';
    }
    this.setCondition(index, current);
  }

  private changeConditionOperator(index: number, operator: string): void {
    let current: RuleCondition = cloneCondition(this.conditions[index]);
    current.operator = operator;
    this.setCondition(index, current);
  }

  private changeConditionValue(index: number, raw: string): void {
    let numberValue: number = parseFloat(raw);
    if (!Number.isNaN(numberValue)) {
      let current: RuleCondition = cloneCondition(this.conditions[index]);
      current.value = numberValue;
      this.setCondition(index, current);
    }
  }

  private changeConditionDevice(index: number, deviceId: string): void {
    let current: RuleCondition = cloneCondition(this.conditions[index]);
    current.deviceId = deviceId;
    current.deviceState = firstStateForDevice(deviceId);
    this.setCondition(index, current);
  }

  private changeConditionState(index: number, state: string): void {
    let current: RuleCondition = cloneCondition(this.conditions[index]);
    current.deviceState = state;
    this.setCondition(index, current);
  }

  private changeActionDevice(index: number, deviceId: string): void {
    let current: RuleAction = cloneAction(this.actions[index]);
    current.deviceId = deviceId;
    current.targetState = firstStateForDevice(deviceId);
    this.setAction(index, current);
  }

  private changeActionState(index: number, state: string): void {
    let current: RuleAction = cloneAction(this.actions[index]);
    current.targetState = state;
    this.setAction(index, current);
  }

  private changeActionDelay(index: number, delta: number): void {
    let current: RuleAction = cloneAction(this.actions[index]);
    let next: number = current.delayTicks + delta;
    if (next < 0) {
      next = 0;
    }
    if (next > 5) {
      next = 5;
    }
    current.delayTicks = next;
    this.setAction(index, current);
  }

  private addCondition(): void {
    if (this.conditions.length >= 2) {
      return;
    }
    let list: RuleCondition[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      list.push(cloneCondition(this.conditions[i]));
    }
    list.push(createCondition('c' + (list.length + 1).toString(), ConditionField.HUMIDITY));
    this.conditions = list;
  }

  private removeCondition(index: number): void {
    if (this.conditions.length <= 1) {
      return;
    }
    let list: RuleCondition[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      if (i !== index) {
        list.push(cloneCondition(this.conditions[i]));
      }
    }
    this.conditions = list;
  }

  private addAction(): void {
    if (this.actions.length >= 3) {
      return;
    }
    let list: RuleAction[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      list.push(cloneAction(this.actions[i]));
    }
    list.push(createAction('a' + (list.length + 1).toString(), DeviceId.FAN, 'LOW', 0));
    this.actions = list;
  }

  private removeAction(index: number): void {
    if (this.actions.length <= 1) {
      return;
    }
    let list: RuleAction[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      if (i !== index) {
        list.push(cloneAction(this.actions[i]));
      }
    }
    this.actions = list;
  }

  private buildRule(): Rule {
    let rule: Rule = {
      id: this.ruleId,
      name: this.name,
      triggerType: this.triggerType,
      timerInterval: this.timerInterval,
      thresholdField: this.thresholdField,
      thresholdOperator: this.thresholdOperator,
      thresholdValue: this.thresholdValue,
      conditions: this.conditions,
      actions: this.actions,
      enabled: this.ruleEnabled,
      priority: this.priority,
      note: this.note
    };
    return rule;
  }

  private async save(): Promise<void> {
    let rule: Rule = this.buildRule();
    let validation: ValidationResult = validateRule(rule);
    if (!validation.valid) {
      this.errorText = validation.firstMessage + '（' + validation.issues[0].code + '）';
      return;
    }
    this.errorText = '';
    await this.app.saveRule(rule);
    router.back();
  }

  @Builder
  triggerChip(label: string, key: string) {
    Text(label)
      .fontSize(12)
      .fontWeight(this.triggerType === key ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(this.triggerType === key ? '#08130F' : COLOR_TEXT)
      .padding({ left: 14, right: 14, top: 9, bottom: 9 })
      .backgroundColor(this.triggerType === key ? COLOR_ACCENT : COLOR_CARD_DEEP)
      .borderRadius(9)
      .border({ width: 1, color: this.triggerType === key ? COLOR_ACCENT : COLOR_BORDER })
      .onClick(() => {
        this.triggerType = key;
      })
  }

  @Builder
  conditionFieldChip(index: number, label: string, key: string) {
    Text(label)
      .fontSize(10)
      .fontColor(this.conditions[index].field === key ? '#08130F' : COLOR_MUTED)
      .padding({ left: 9, right: 9, top: 6, bottom: 6 })
      .backgroundColor(this.conditions[index].field === key ? COLOR_DELAY : COLOR_CARD_DEEP)
      .borderRadius(7)
      .onClick(() => {
        this.changeConditionField(index, key);
      })
  }

  @Builder
  operatorChip(index: number, op: string) {
    Text(operatorSymbol(op))
      .fontSize(13)
      .fontWeight(this.conditions[index].operator === op ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(this.conditions[index].operator === op ? '#08130F' : COLOR_TEXT)
      .width(38)
      .height(32)
      .textAlign(TextAlign.Center)
      .backgroundColor(this.conditions[index].operator === op ? COLOR_DELAY : COLOR_CARD_DEEP)
      .borderRadius(7)
      .onClick(() => {
        this.changeConditionOperator(index, op);
      })
  }

  @Builder
  deviceChip(index: number, deviceId: string) {
    Text(deviceName(deviceId))
      .fontSize(10)
      .fontColor(this.actions[index].deviceId === deviceId ? '#08130F' : COLOR_MUTED)
      .padding({ left: 9, right: 9, top: 6, bottom: 6 })
      .backgroundColor(this.actions[index].deviceId === deviceId ? COLOR_ACCENT : COLOR_CARD_DEEP)
      .borderRadius(7)
      .onClick(() => {
        this.changeActionDevice(index, deviceId);
      })
  }

  @Builder
  actionStateChip(index: number, state: string) {
    Text(stateLabel(state))
      .fontSize(10)
      .fontColor(this.actions[index].targetState === state ? '#08130F' : COLOR_MUTED)
      .padding({ left: 9, right: 9, top: 6, bottom: 6 })
      .backgroundColor(this.actions[index].targetState === state ? COLOR_DELAY : COLOR_CARD_DEEP)
      .borderRadius(7)
      .onClick(() => {
        this.changeActionState(index, state);
      })
  }

  @Builder
  sectionTitle(index: string, title: string, subtitle: string) {
    Row() {
      Text(index)
        .fontSize(10)
        .fontColor(COLOR_ACCENT)
        .fontWeight(FontWeight.Bold)
        .letterSpacing(1)
      Text(title)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT)
        .margin({ left: 8 })
      Blank()
      Text(subtitle)
        .fontSize(9)
        .fontColor(COLOR_MUTED)
    }
    .width('100%')
    .margin({ top: 20, bottom: 9 })
  }

  build() {
    Column() {
      PageHeader({
        title: this.isEditing ? '编辑规则' : '新建规则',
        subtitle: this.ruleId + ' · ' + triggerLabel(this.triggerType) + '触发器',
        showBack: true,
        actionText: '保存',
        onAction: () => {
          this.save();
        }
      })

      Scroll() {
        Column() {
          // 基本信息
          Text('基本信息')
            .fontSize(11)
            .fontColor(COLOR_MUTED)
            .width('100%')
            .margin({ bottom: 7 })
          TextInput({ text: this.name, placeholder: '规则名称，例如：深夜静音' })
            .fontSize(15)
            .fontColor(COLOR_TEXT)
            .placeholderColor(COLOR_MUTED)
            .backgroundColor(COLOR_CARD)
            .height(46)
            .borderRadius(11)
            .border({ width: 1, color: COLOR_BORDER })
            .padding({ left: 14, right: 14 })
            .onChange((value: string) => {
              this.name = value;
            })

          Row() {
            Column() {
              Text('优先级')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
              Row() {
                Button('-')
                  .fontSize(20)
                  .width(40)
                  .height(40)
                  .padding(0)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor(COLOR_CARD_DEEP)
                  .borderRadius(8)
                  .onClick(() => {
                    if (this.priority > 0) {
                      this.priority = this.priority - 1;
                    }
                  })
                Text(this.priority.toString())
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_DELAY)
                  .width(42)
                  .textAlign(TextAlign.Center)
                Button('+')
                  .fontSize(20)
                  .width(40)
                  .height(40)
                  .padding(0)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor(COLOR_CARD_DEEP)
                  .borderRadius(8)
                  .onClick(() => {
                    if (this.priority < 9) {
                      this.priority = this.priority + 1;
                    }
                  })
              }
              .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.Start)
            Blank()
            Column() {
              Text('启用状态')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
              Row() {
                Toggle({ type: ToggleType.Switch, isOn: this.ruleEnabled })
                  .selectedColor(COLOR_ACCENT)
                  .switchPointColor('#08130F')
                  .onChange((isOn: boolean) => {
                    this.ruleEnabled = isOn;
                  })
                Text(this.ruleEnabled ? '启用' : '停用')
                  .fontSize(11)
                  .fontColor(this.ruleEnabled ? COLOR_ACCENT : COLOR_MUTED)
                  .margin({ left: 8 })
              }
              .height(34)
              .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')
          .padding(12)
          .backgroundColor(COLOR_CARD)
          .borderRadius(11)
          .border({ width: 1, color: COLOR_BORDER })
          .margin({ top: 8 })

          // 触发器
          this.sectionTitle('01', '触发器', 'TRIGGER')
          Column() {
            Row({ space: 4 }) {
              this.triggerChip('定时', TriggerType.TIMER)
              this.triggerChip('阈值', TriggerType.THRESHOLD)
              this.triggerChip('手动', TriggerType.MANUAL)
            }
            .width('100%')

            if (this.triggerType === TriggerType.TIMER) {
              Row() {
                Text('每 N tick 触发一次')
                  .fontSize(11)
                  .fontColor(COLOR_TEXT)
                Blank()
                Button('-')
                  .fontSize(18)
                  .width(38)
                  .height(36)
                  .padding(0)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor(COLOR_CARD_DEEP)
                  .borderRadius(8)
                  .onClick(() => {
                    if (this.timerInterval > 1) {
                      this.timerInterval = this.timerInterval - 1;
                    }
                  })
                Text(this.timerInterval.toString())
                  .fontSize(19)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_ACCENT)
                  .width(44)
                  .textAlign(TextAlign.Center)
                Button('+')
                  .fontSize(18)
                  .width(38)
                  .height(36)
                  .padding(0)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor(COLOR_CARD_DEEP)
                  .borderRadius(8)
                  .onClick(() => {
                    if (this.timerInterval < 24) {
                      this.timerInterval = this.timerInterval + 1;
                    }
                  })
              }
              .width('100%')
              .margin({ top: 12 })
            }

            if (this.triggerType === TriggerType.THRESHOLD) {
              Text('环境越限时触发')
                .fontSize(10)
                .fontColor(COLOR_MUTED)
                .margin({ top: 10 })
              Row({ space: 6 }) {
                Text('温度')
                  .fontSize(10)
                  .fontColor(this.thresholdField === ConditionField.TEMPERATURE ? '#08130F' : COLOR_MUTED)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .backgroundColor(this.thresholdField === ConditionField.TEMPERATURE ? COLOR_DELAY : COLOR_CARD_DEEP)
                  .borderRadius(7)
                  .onClick(() => {
                    this.thresholdField = ConditionField.TEMPERATURE;
                    this.thresholdValue = 28;
                  })
                Text('湿度')
                  .fontSize(10)
                  .fontColor(this.thresholdField === ConditionField.HUMIDITY ? '#08130F' : COLOR_MUTED)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .backgroundColor(this.thresholdField === ConditionField.HUMIDITY ? COLOR_DELAY : COLOR_CARD_DEEP)
                  .borderRadius(7)
                  .onClick(() => {
                    this.thresholdField = ConditionField.HUMIDITY;
                    this.thresholdValue = 70;
                  })
                Text('光照')
                  .fontSize(10)
                  .fontColor(this.thresholdField === ConditionField.ILLUMINANCE ? '#08130F' : COLOR_MUTED)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .backgroundColor(this.thresholdField === ConditionField.ILLUMINANCE ? COLOR_DELAY : COLOR_CARD_DEEP)
                  .borderRadius(7)
                  .onClick(() => {
                    this.thresholdField = ConditionField.ILLUMINANCE;
                    this.thresholdValue = 1500;
                  })
              }
              .width('100%')
              .margin({ top: 6 })

              Row({ space: 4 }) {
                this.thresholdOperatorChip(Operator.GT, '>')
                this.thresholdOperatorChip(Operator.GTE, '≥')
                this.thresholdOperatorChip(Operator.LT, '<')
                this.thresholdOperatorChip(Operator.LTE, '≤')
                TextInput({ text: formatEnv(this.thresholdField, this.thresholdValue) })
                  .fontSize(12)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor(COLOR_CARD_DEEP)
                  .height(34)
                  .borderRadius(7)
                  .layoutWeight(1)
                  .padding({ left: 8, right: 8 })
                  .onChange((value: string) => {
                    let parsed: number = parseFloat(value);
                    if (!Number.isNaN(parsed)) {
                      this.thresholdValue = parsed;
                    }
                  })
              }
              .width('100%')
              .margin({ top: 8 })
            }

            if (this.triggerType === TriggerType.MANUAL) {
              Text('手动规则不会随 tick 自动触发；在控制台「手动触发」区点击执行，仍会校验条件组。')
                .fontSize(10)
                .fontColor(COLOR_MUTED)
                .lineHeight(16)
                .margin({ top: 10 })
            }
          }
          .width('100%')
          .padding(12)
          .backgroundColor(COLOR_CARD)
          .borderRadius(12)
          .border({ width: 1, color: COLOR_BORDER })

          // 条件组
          this.sectionTitle('02', '条件组', 'AND · 1–2 条')
          Column({ space: 8 }) {
            ForEach(this.conditions, (condition: RuleCondition, index: number) => {
              Column() {
                Row() {
                  Text('条件 ' + (index + 1).toString())
                    .fontSize(11)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(COLOR_TEXT)
                  Blank()
                  if (this.conditions.length > 1) {
                    Text('移除')
                      .fontSize(10)
                      .fontColor(COLOR_WARN)
                      .onClick(() => {
                        this.removeCondition(index);
                      })
                  }
                }
                .width('100%')
                Row({ space: 5 }) {
                  this.conditionFieldChip(index, '温度', ConditionField.TEMPERATURE)
                  this.conditionFieldChip(index, '湿度', ConditionField.HUMIDITY)
                  this.conditionFieldChip(index, '光照', ConditionField.ILLUMINANCE)
                  this.conditionFieldChip(index, '设备', ConditionField.DEVICE)
                }
                .width('100%')
                .margin({ top: 8 })

                if (condition.field === ConditionField.DEVICE) {
                  Row({ space: 5 }) {
                    ForEach(statesForDevice(condition.deviceId), (state: string) => {
                      Text(stateLabel(state))
                        .fontSize(10)
                        .fontColor(condition.deviceState === state ? '#08130F' : COLOR_MUTED)
                        .padding({ left: 9, right: 9, top: 6, bottom: 6 })
                        .backgroundColor(condition.deviceState === state ? COLOR_DELAY : COLOR_CARD_DEEP)
                        .borderRadius(7)
                        .onClick(() => {
                          this.changeConditionState(index, state);
                        })
                    }, (state: string) => state)
                  }
                  .width('100%')
                  .margin({ top: 6 })
                  Row({ space: 5 }) {
                    ForEach(ALL_DEVICE_IDS, (deviceId: string) => {
                      Text(deviceName(deviceId))
                        .fontSize(10)
                        .fontColor(condition.deviceId === deviceId ? '#08130F' : COLOR_MUTED)
                        .padding({ left: 9, right: 9, top: 6, bottom: 6 })
                        .backgroundColor(condition.deviceId === deviceId ? COLOR_ACCENT : COLOR_CARD_DEEP)
                        .borderRadius(7)
                        .onClick(() => {
                          this.changeConditionDevice(index, deviceId);
                        })
                    }, (deviceId: string) => deviceId)
                    Blank()
                    Text('=')
                      .fontSize(13)
                      .fontColor(COLOR_MUTED)
                  }
                  .width('100%')
                  .margin({ top: 6 })
                } else {
                  Row({ space: 4 }) {
                    this.operatorChip(index, Operator.GT)
                    this.operatorChip(index, Operator.GTE)
                    this.operatorChip(index, Operator.LT)
                    this.operatorChip(index, Operator.LTE)
                    this.operatorChip(index, Operator.EQ)
                    TextInput({ text: formatEnv(condition.field, condition.value) })
                      .fontSize(11)
                      .fontColor(COLOR_TEXT)
                      .backgroundColor(COLOR_CARD_DEEP)
                      .height(32)
                      .borderRadius(7)
                      .layoutWeight(1)
                      .padding({ left: 6, right: 6 })
                      .onChange((value: string) => {
                        this.changeConditionValue(index, value);
                      })
                  }
                  .width('100%')
                  .margin({ top: 8 })
                }
              }
              .width('100%')
              .padding(11)
              .backgroundColor(COLOR_CARD_DEEP)
              .borderRadius(10)
            }, (condition: RuleCondition) => condition.id + condition.field + condition.operator +
              condition.deviceId + condition.deviceState)
            if (this.conditions.length < 2) {
              Button('+ 添加条件')
                .fontSize(11)
                .fontColor(COLOR_ACCENT)
                .backgroundColor('#13231D')
                .border({ width: 1, color: '#1F4A3C' })
                .height(38)
                .borderRadius(9)
                .width('100%')
                .onClick(() => {
                  this.addCondition();
                })
            }
          }
          .width('100%')
          .padding(12)
          .backgroundColor(COLOR_CARD)
          .borderRadius(12)
          .border({ width: 1, color: COLOR_BORDER })

          // 动作序列
          this.sectionTitle('03', '动作序列', '1–3 条 · 延时 0–5t')
          Column({ space: 8 }) {
            ForEach(this.actions, (action: RuleAction, index: number) => {
              Column() {
                Row() {
                  Text('动作 ' + (index + 1).toString())
                    .fontSize(11)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(COLOR_TEXT)
                  Blank()
                  Text('延时 ' + action.delayTicks + 't')
                    .fontSize(9)
                    .fontColor(COLOR_DELAY)
                  if (this.actions.length > 1) {
                    Text('移除')
                      .fontSize(10)
                      .fontColor(COLOR_WARN)
                      .margin({ left: 10 })
                      .onClick(() => {
                        this.removeAction(index);
                      })
                  }
                }
                .width('100%')

                Row({ space: 5 }) {
                  this.deviceChip(index, DeviceId.MAIN_LIGHT)
                  this.deviceChip(index, DeviceId.FAN)
                  this.deviceChip(index, DeviceId.AC)
                  this.deviceChip(index, DeviceId.CURTAIN)
                }
                .width('100%')
                .margin({ top: 8 })

                Row({ space: 5 }) {
                  ForEach(statesForDevice(action.deviceId), (state: string) => {
                    this.actionStateChip(index, state)
                  }, (state: string) => action.deviceId + state)
                  Blank()
                  Button('-')
                    .fontSize(17)
                    .width(36)
                    .height(36)
                    .padding(0)
                    .fontColor(COLOR_TEXT)
                    .backgroundColor(COLOR_CARD_DEEP)
                    .borderRadius(7)
                    .onClick(() => {
                      this.changeActionDelay(index, -1);
                    })
                  Text(action.delayTicks.toString() + 't')
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_DELAY)
                    .width(30)
                    .textAlign(TextAlign.Center)
                  Button('+')
                    .fontSize(17)
                    .width(36)
                    .height(36)
                    .padding(0)
                    .fontColor(COLOR_TEXT)
                    .backgroundColor(COLOR_CARD_DEEP)
                    .borderRadius(7)
                    .onClick(() => {
                      this.changeActionDelay(index, 1);
                    })
                }
                .width('100%')
                .margin({ top: 7 })
              }
              .width('100%')
              .padding(11)
              .backgroundColor(COLOR_CARD_DEEP)
              .borderRadius(10)
            }, (action: RuleAction) => action.id + action.deviceId + action.targetState + action.delayTicks.toString())
            if (this.actions.length < 3) {
              Button('+ 添加动作')
                .fontSize(11)
                .fontColor(COLOR_ACCENT)
                .backgroundColor('#13231D')
                .border({ width: 1, color: '#1F4A3C' })
                .height(38)
                .borderRadius(9)
                .width('100%')
                .onClick(() => {
                  this.addAction();
                })
            }
          }
          .width('100%')
          .padding(12)
          .backgroundColor(COLOR_CARD)
          .borderRadius(12)
          .border({ width: 1, color: COLOR_BORDER })

          // 备注与预览
          this.sectionTitle('04', '备注与预览', 'PREVIEW')
          TextInput({ text: this.note, placeholder: '这条规则想解决什么？（可选）' })
            .fontSize(11)
            .fontColor(COLOR_TEXT)
            .placeholderColor(COLOR_MUTED)
            .backgroundColor(COLOR_CARD)
            .height(42)
            .borderRadius(10)
            .border({ width: 1, color: COLOR_BORDER })
            .padding({ left: 12, right: 12 })
            .onChange((value: string) => {
              this.note = value;
            })

          Column() {
            Text('IF ' + formatConditionSummary(this.conditions))
              .fontSize(11)
              .fontColor(COLOR_DELAY)
            Text('DO ' + formatActionSummary(this.actions))
              .fontSize(11)
              .fontColor(COLOR_TEXT)
              .margin({ top: 6 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(12)
          .backgroundColor(COLOR_CARD_DEEP)
          .borderRadius(10)
          .margin({ top: 8 })

          if (this.errorText.length > 0) {
            Row() {
              Text('!')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_WARN)
              Text(this.errorText)
                .fontSize(11)
                .fontColor(COLOR_WARN)
                .layoutWeight(1)
                .margin({ left: 8 })
            }
            .width('100%')
            .padding(11)
            .backgroundColor('#2A1A17')
            .borderRadius(10)
            .margin({ top: 10 })
          }
          Text('规则保存后，下一个 tick 即参与匹配；历史运行记录不会被回溯修改。')
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .width('100%')
            .lineHeight(15)
            .margin({ top: 10, bottom: 20 })
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      Row({ space: 10 }) {
        Button('取消')
          .fontSize(13)
          .fontColor(COLOR_TEXT)
          .backgroundColor(COLOR_CARD)
          .border({ width: 1, color: COLOR_BORDER })
          .height(46)
          .borderRadius(12)
          .width(90)
          .onClick(() => {
            router.back();
          })
        Button('保存规则')
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#08130F')
          .backgroundColor(COLOR_ACCENT)
          .height(46)
          .borderRadius(12)
          .layoutWeight(1)
          .onClick(() => {
            this.save();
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

  @Builder
  thresholdOperatorChip(op: string, symbol: string) {
    Text(symbol)
      .fontSize(13)
      .fontWeight(this.thresholdOperator === op ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(this.thresholdOperator === op ? '#08130F' : COLOR_TEXT)
      .width(34)
      .height(34)
      .textAlign(TextAlign.Center)
      .backgroundColor(this.thresholdOperator === op ? COLOR_DELAY : COLOR_CARD_DEEP)
      .borderRadius(7)
      .onClick(() => {
        this.thresholdOperator = op;
      })
  }
}
