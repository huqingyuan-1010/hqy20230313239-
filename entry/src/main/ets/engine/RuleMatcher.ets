/**
 * 规则匹配器：某个 tick 下，按触发器类型 + 条件组筛出命中的规则。
 * 纯函数，无系统能力依赖。
 */
import { DeviceView } from '../model/Device';
import { ConditionField, Environment, Operator, TriggerType } from '../model/Types';
import { Rule } from '../model/Rule';
import { compareNumeric, evaluateConditions } from './ConditionEvaluator';

export interface RuleMatch {
  rule: Rule;
  triggerReason: string;
}

export interface MatchResult {
  matches: RuleMatch[];
  warnings: string[];
}

function environmentValue(environment: Environment, field: string): number {
  if (field === ConditionField.TEMPERATURE) {
    return environment.temperature;
  }
  if (field === ConditionField.HUMIDITY) {
    return environment.humidity;
  }
  if (field === ConditionField.ILLUMINANCE) {
    return environment.illuminance;
  }
  return 0;
}

export function evaluateThresholdTrigger(rule: Rule, environment: Environment): boolean {
  if (rule.triggerType !== TriggerType.THRESHOLD) {
    return false;
  }
  if (rule.thresholdField !== ConditionField.TEMPERATURE && rule.thresholdField !== ConditionField.HUMIDITY &&
    rule.thresholdField !== ConditionField.ILLUMINANCE) {
    return false;
  }
  let measured: number = environmentValue(environment, rule.thresholdField);
  return compareNumeric(measured, rule.thresholdOperator, rule.thresholdValue);
}

export function matchRules(rules: Rule[], tick: number, environment: Environment,
  devices: DeviceView[], manualRuleIds: string[]): MatchResult {
  let matches: RuleMatch[] = [];
  let warnings: string[] = [];
  for (let i = 0; i < rules.length; i++) {
    let rule: Rule = rules[i];
    if (!rule.enabled) {
      continue;
    }
    let triggered: boolean = false;
    let reason: string = '';
    if (rule.triggerType === TriggerType.TIMER) {
      let interval: number = rule.timerInterval;
      if (interval <= 0) {
        warnings.push('规则 ' + rule.id + ' 的定时间隔非法，已跳过');
        continue;
      }
      if (tick % interval === 0) {
        triggered = true;
        reason = '定时触发：每 ' + interval + ' tick';
      }
    } else if (rule.triggerType === TriggerType.THRESHOLD) {
      if (evaluateThresholdTrigger(rule, environment)) {
        triggered = true;
        reason = '阈值触发：' + rule.thresholdField + ' ' + rule.thresholdOperator + ' ' + rule.thresholdValue;
      }
    } else if (rule.triggerType === TriggerType.MANUAL) {
      for (let m = 0; m < manualRuleIds.length; m++) {
        if (manualRuleIds[m] === rule.id) {
          triggered = true;
          reason = '手动触发';
          break;
        }
      }
    } else {
      warnings.push('规则 ' + rule.id + ' 使用了未知触发器 ' + rule.triggerType + '，已跳过');
      continue;
    }
    if (!triggered) {
      continue;
    }
    let localWarnings: string[] = [];
    let pass: boolean = evaluateConditions(rule.conditions, environment, devices, localWarnings);
    for (let w = 0; w < localWarnings.length; w++) {
      warnings.push('规则 ' + rule.id + '：' + localWarnings[w]);
    }
    if (!pass) {
      continue;
    }
    let match: RuleMatch = {
      rule: rule,
      triggerReason: reason
    };
    matches.push(match);
  }
  let result: MatchResult = {
    matches: matches,
    warnings: warnings
  };
  return result;
}

export function thresholdSymbol(operator: string): string {
  if (operator === Operator.GT) {
    return '>';
  }
  if (operator === Operator.GTE) {
    return '≥';
  }
  if (operator === Operator.LT) {
    return '<';
  }
  if (operator === Operator.LTE) {
    return '≤';
  }
  return '=';
}
