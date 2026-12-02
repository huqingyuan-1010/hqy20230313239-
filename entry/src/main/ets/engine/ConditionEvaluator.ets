/**
 * 条件求值器：纯函数实现，无任何系统能力依赖。
 * 支持数值字段（温度/湿度/光照）与设备状态字段，多条件之间为 AND。
 */
import { DeviceView, findDevice } from '../model/Device';
import { ConditionField, Environment, Operator, deviceName, stateLabel } from '../model/Types';
import { RuleCondition } from '../model/Rule';

export function compareNumeric(left: number, operator: string, right: number): boolean {
  switch (operator) {
    case Operator.GT:
      return left > right;
    case Operator.GTE:
      return left >= right;
    case Operator.LT:
      return left < right;
    case Operator.LTE:
      return left <= right;
    case Operator.EQ:
      return Math.abs(left - right) < 0.000001;
    default:
      return false;
  }
}

export function evaluateCondition(condition: RuleCondition, environment: Environment,
  devices: DeviceView[], warnings: string[]): boolean {
  if (condition.field === ConditionField.DEVICE) {
    let device: DeviceView | null = findDevice(devices, condition.deviceId);
    if (device === null) {
      warnings.push('条件 ' + condition.id + ' 引用了不存在的设备 ' + condition.deviceId + '，规则已跳过');
      return false;
    }
    if (condition.operator === Operator.EQ) {
      return device.state === condition.deviceState;
    }
    return false;
  }
  let measured: number = 0;
  if (condition.field === ConditionField.TEMPERATURE) {
    measured = environment.temperature;
  } else if (condition.field === ConditionField.HUMIDITY) {
    measured = environment.humidity;
  } else if (condition.field === ConditionField.ILLUMINANCE) {
    measured = environment.illuminance;
  } else {
    warnings.push('条件 ' + condition.id + ' 使用了未知字段 ' + condition.field + '，规则已跳过');
    return false;
  }
  return compareNumeric(measured, condition.operator, condition.value);
}

export function evaluateConditions(conditions: RuleCondition[], environment: Environment,
  devices: DeviceView[], warnings: string[]): boolean {
  if (conditions.length === 0) {
    return true;
  }
  for (let i = 0; i < conditions.length; i++) {
    if (!evaluateCondition(conditions[i], environment, devices, warnings)) {
      return false;
    }
  }
  return true;
}

export function describeDeviceCondition(condition: RuleCondition): string {
  return deviceName(condition.deviceId) + ' = ' + stateLabel(condition.deviceState);
}
