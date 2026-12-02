/**
 * 规则表单校验：所有错误都有稳定错误码，UI 直接展示 firstMessage，单元测试断言 code。
 */
import {
  ConditionField,
  HUMIDITY_MAX,
  HUMIDITY_MIN,
  LIGHT_MAX,
  LIGHT_MIN,
  Operator,
  TEMP_MAX,
  TEMP_MIN,
  TriggerType,
  deviceName,
  isStateValid
} from '../model/Types';
import { Rule } from '../model/Rule';

export const ERR_EMPTY_NAME: string = 'ERR_EMPTY_NAME';
export const ERR_CONDITION_COUNT: string = 'ERR_CONDITION_COUNT';
export const ERR_ACTION_COUNT: string = 'ERR_ACTION_COUNT';
export const ERR_DUPLICATE_DEVICE_ACTION: string = 'ERR_DUPLICATE_DEVICE_ACTION';
export const ERR_PRIORITY_RANGE: string = 'ERR_PRIORITY_RANGE';
export const ERR_TIMER_INTERVAL: string = 'ERR_TIMER_INTERVAL';
export const ERR_THRESHOLD_RANGE: string = 'ERR_THRESHOLD_RANGE';
export const ERR_CONDITION_THRESHOLD: string = 'ERR_CONDITION_THRESHOLD';
export const ERR_DEVICE_STATE: string = 'ERR_DEVICE_STATE';
export const ERR_DELAY_RANGE: string = 'ERR_DELAY_RANGE';
export const ERR_TRIGGER_FIELD: string = 'ERR_TRIGGER_FIELD';

export interface ValidationIssue {
  code: string;
  message: string;
}

export interface ValidationResult {
  valid: boolean;
  issues: ValidationIssue[];
  firstMessage: string;
}

function makeIssue(code: string, message: string): ValidationIssue {
  let issue: ValidationIssue = {
    code: code,
    message: message
  };
  return issue;
}

export function validateRule(rule: Rule): ValidationResult {
  let issues: ValidationIssue[] = [];
  if (rule.name.trim().length === 0) {
    issues.push(makeIssue(ERR_EMPTY_NAME, '规则名称不能为空'));
  }
  if (rule.conditions.length < 1 || rule.conditions.length > 2) {
    issues.push(makeIssue(ERR_CONDITION_COUNT, '条件组必须包含 1–2 条条件'));
  }
  if (rule.actions.length < 1 || rule.actions.length > 3) {
    issues.push(makeIssue(ERR_ACTION_COUNT, '动作序列必须包含 1–3 个动作'));
  }
  if (rule.priority < 0 || rule.priority > 9) {
    issues.push(makeIssue(ERR_PRIORITY_RANGE, '优先级必须在 0–9 之间'));
  }
  if (rule.triggerType === TriggerType.TIMER && (rule.timerInterval < 1 || rule.timerInterval > 24)) {
    issues.push(makeIssue(ERR_TIMER_INTERVAL, '定时间隔必须在 1–24 tick 之间'));
  }
  if (rule.triggerType === TriggerType.THRESHOLD) {
    if (rule.thresholdField !== ConditionField.TEMPERATURE && rule.thresholdField !== ConditionField.HUMIDITY &&
      rule.thresholdField !== ConditionField.ILLUMINANCE) {
      issues.push(makeIssue(ERR_TRIGGER_FIELD, '阈值触发器只支持温度 / 湿度 / 光照'));
    } else if (!isThresholdInRange(rule.thresholdField, rule.thresholdValue)) {
      issues.push(makeIssue(ERR_THRESHOLD_RANGE, '触发阈值超出 ' + rule.thresholdField + ' 的合法范围'));
    }
    if (rule.thresholdOperator === Operator.EQ) {
      // 阈值触发允许 EQ，但提示其为精确相等，仍视为合法。
    }
  }
  let actionDevices: string[] = [];
  for (let i = 0; i < rule.conditions.length; i++) {
    let condition = rule.conditions[i];
    if (condition.field === ConditionField.DEVICE) {
      if (!isKnownDevice(condition.deviceId) || !isStateValid(condition.deviceId, condition.deviceState)) {
        issues.push(makeIssue(ERR_DEVICE_STATE, '条件 ' + (i + 1) + ' 的设备或目标状态非法'));
      }
    } else if (condition.field === ConditionField.TEMPERATURE || condition.field === ConditionField.HUMIDITY ||
      condition.field === ConditionField.ILLUMINANCE) {
      if (!isThresholdInRange(condition.field, condition.value)) {
        issues.push(makeIssue(ERR_CONDITION_THRESHOLD, '条件 ' + (i + 1) + ' 阈值越界'));
      }
    } else {
      issues.push(makeIssue(ERR_TRIGGER_FIELD, '条件 ' + (i + 1) + ' 字段非法'));
    }
  }
  for (let i = 0; i < rule.actions.length; i++) {
    let action = rule.actions[i];
    if (!isKnownDevice(action.deviceId) || !isStateValid(action.deviceId, action.targetState)) {
      issues.push(makeIssue(ERR_DEVICE_STATE, '动作 ' + (i + 1) + ' 的设备或目标状态非法'));
    }
    if (action.delayTicks < 0 || action.delayTicks > 5) {
      issues.push(makeIssue(ERR_DELAY_RANGE, '动作 ' + (i + 1) + ' 的延时必须在 0–5 tick 之间'));
    }
    let duplicate: boolean = false;
    for (let d = 0; d < actionDevices.length; d++) {
      if (actionDevices[d] === action.deviceId) {
        duplicate = true;
        break;
      }
    }
    if (duplicate) {
      issues.push(makeIssue(ERR_DUPLICATE_DEVICE_ACTION,
        '同一规则内不能对「' + deviceName(action.deviceId) + '」重复下发动作'));
    } else {
      actionDevices.push(action.deviceId);
    }
  }
  let firstMessage: string = '';
  if (issues.length > 0) {
    firstMessage = issues[0].message;
  }
  let result: ValidationResult = {
    valid: issues.length === 0,
    issues: issues,
    firstMessage: firstMessage
  };
  return result;
}

export function isThresholdInRange(field: string, value: number): boolean {
  if (field === ConditionField.TEMPERATURE) {
    return value >= TEMP_MIN && value <= TEMP_MAX;
  }
  if (field === ConditionField.HUMIDITY) {
    return value >= HUMIDITY_MIN && value <= HUMIDITY_MAX;
  }
  if (field === ConditionField.ILLUMINANCE) {
    return value >= LIGHT_MIN && value <= LIGHT_MAX;
  }
  return false;
}

export function isKnownDevice(deviceId: string): boolean {
  return deviceId === 'MAIN_LIGHT' || deviceId === 'FAN' || deviceId === 'AC' || deviceId === 'CURTAIN';
}

export function nextRuleId(rules: Rule[]): string {
  let max: number = 0;
  for (let i = 0; i < rules.length; i++) {
    let digits: string = '';
    for (let c = 0; c < rules[i].id.length; c++) {
      let ch: string = rules[i].id.charAt(c);
      if (ch >= '0' && ch <= '9') {
        digits = digits + ch;
      }
    }
    if (digits.length > 0) {
      let num: number = parseInt(digits);
      if (num > max) {
        max = num;
      }
    }
  }
  let next: number = max + 1;
  if (next < 10) {
    return 'R0' + next.toString();
  }
  return 'R' + next.toString();
}
