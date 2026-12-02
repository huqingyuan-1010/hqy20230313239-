/**
 * 规则模型：触发器 → 条件组（AND）→ 动作序列（带延时）。
 * 纯数据文件，不依赖任何系统能力。
 */
import {
  ConditionField,
  DeviceState,
  Operator,
  TriggerType,
  conditionFieldLabel,
  deviceName,
  formatEnv,
  operatorSymbol,
  stateLabel,
  triggerLabel
} from './Types';

export interface RuleCondition {
  id: string;
  field: string;
  operator: string;
  value: number;
  deviceId: string;
  deviceState: string;
}

export interface RuleAction {
  id: string;
  deviceId: string;
  targetState: string;
  delayTicks: number;
}

export interface Rule {
  id: string;
  name: string;
  triggerType: string;
  timerInterval: number;
  thresholdField: string;
  thresholdOperator: string;
  thresholdValue: number;
  conditions: RuleCondition[];
  actions: RuleAction[];
  enabled: boolean;
  priority: number;
  note: string;
}

export function createCondition(id: string, field: string): RuleCondition {
  let condition: RuleCondition = {
    id: id,
    field: field,
    operator: Operator.GTE,
    value: 28,
    deviceId: '',
    deviceState: ''
  };
  if (field === ConditionField.DEVICE) {
    condition.operator = Operator.EQ;
    condition.value = 0;
    condition.deviceId = 'MAIN_LIGHT';
    condition.deviceState = DeviceState.ON;
  }
  if (field === ConditionField.HUMIDITY) {
    condition.value = 70;
  }
  if (field === ConditionField.ILLUMINANCE) {
    condition.value = 600;
  }
  return condition;
}

export function createAction(id: string, deviceId: string, targetState: string, delayTicks: number): RuleAction {
  let action: RuleAction = {
    id: id,
    deviceId: deviceId,
    targetState: targetState,
    delayTicks: delayTicks
  };
  return action;
}

export function createEmptyRule(id: string): Rule {
  let conditions: RuleCondition[] = [createCondition('c1', ConditionField.TEMPERATURE)];
  let actions: RuleAction[] = [createAction('a1', 'MAIN_LIGHT', DeviceState.DIM, 0)];
  let rule: Rule = {
    id: id,
    name: '新的规则',
    triggerType: TriggerType.TIMER,
    timerInterval: 4,
    thresholdField: ConditionField.TEMPERATURE,
    thresholdOperator: Operator.GT,
    thresholdValue: 28,
    conditions: conditions,
    actions: actions,
    enabled: true,
    priority: 5,
    note: ''
  };
  return rule;
}

export function cloneCondition(condition: RuleCondition): RuleCondition {
  let copy: RuleCondition = {
    id: condition.id,
    field: condition.field,
    operator: condition.operator,
    value: condition.value,
    deviceId: condition.deviceId,
    deviceState: condition.deviceState
  };
  return copy;
}

export function cloneAction(action: RuleAction): RuleAction {
  let copy: RuleAction = {
    id: action.id,
    deviceId: action.deviceId,
    targetState: action.targetState,
    delayTicks: action.delayTicks
  };
  return copy;
}

export function cloneRule(rule: Rule): Rule {
  let conditions: RuleCondition[] = [];
  for (let i = 0; i < rule.conditions.length; i++) {
    conditions.push(cloneCondition(rule.conditions[i]));
  }
  let actions: RuleAction[] = [];
  for (let i = 0; i < rule.actions.length; i++) {
    actions.push(cloneAction(rule.actions[i]));
  }
  let copy: Rule = {
    id: rule.id,
    name: rule.name,
    triggerType: rule.triggerType,
    timerInterval: rule.timerInterval,
    thresholdField: rule.thresholdField,
    thresholdOperator: rule.thresholdOperator,
    thresholdValue: rule.thresholdValue,
    conditions: conditions,
    actions: actions,
    enabled: rule.enabled,
    priority: rule.priority,
    note: rule.note
  };
  return copy;
}

export function cloneRules(rules: Rule[]): Rule[] {
  let result: Rule[] = [];
  for (let i = 0; i < rules.length; i++) {
    result.push(cloneRule(rules[i]));
  }
  return result;
}

export function findRule(rules: Rule[], id: string): Rule | null {
  for (let i = 0; i < rules.length; i++) {
    if (rules[i].id === id) {
      return rules[i];
    }
  }
  return null;
}

export function formatCondition(condition: RuleCondition): string {
  if (condition.field === ConditionField.DEVICE) {
    return deviceName(condition.deviceId) + ' ' + operatorSymbol(condition.operator) + ' ' +
      stateLabel(condition.deviceState);
  }
  return conditionFieldLabel(condition.field) + ' ' + operatorSymbol(condition.operator) + ' ' +
    formatEnv(condition.field, condition.value);
}

export function formatConditionSummary(conditions: RuleCondition[]): string {
  if (conditions.length === 0) {
    return '无条件（恒真）';
  }
  let text: string = '';
  for (let i = 0; i < conditions.length; i++) {
    if (i > 0) {
      text = text + ' 且 ';
    }
    text = text + formatCondition(conditions[i]);
  }
  return text;
}

export function formatAction(action: RuleAction): string {
  let text: string = deviceName(action.deviceId) + '→' + stateLabel(action.targetState);
  if (action.delayTicks > 0) {
    text = text + ' +' + action.delayTicks + 't';
  }
  return text;
}

export function formatActionSummary(actions: RuleAction[]): string {
  let text: string = '';
  for (let i = 0; i < actions.length; i++) {
    if (i > 0) {
      text = text + ' · ';
    }
    text = text + formatAction(actions[i]);
  }
  if (text.length === 0) {
    return '无动作';
  }
  return text;
}

export function formatTrigger(rule: Rule): string {
  if (rule.triggerType === TriggerType.TIMER) {
    return '每 ' + rule.timerInterval + ' tick';
  }
  if (rule.triggerType === TriggerType.THRESHOLD) {
    return conditionFieldLabel(rule.thresholdField) + ' ' + operatorSymbol(rule.thresholdOperator) + ' ' +
      formatEnv(rule.thresholdField, rule.thresholdValue);
  }
  return '手动执行';
}

export function formatTriggerType(rule: Rule): string {
  return triggerLabel(rule.triggerType);
}
