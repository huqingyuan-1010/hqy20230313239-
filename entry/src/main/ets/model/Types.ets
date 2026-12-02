/**
 * 律动 Rhythm — 全局枚举、环境与界面主题常量。
 * 本文件不允许 import 任何 @kit.* 系统能力，保证可被单元测试直接加载。
 */

export enum DeviceId {
  MAIN_LIGHT = 'MAIN_LIGHT',
  FAN = 'FAN',
  AC = 'AC',
  CURTAIN = 'CURTAIN'
}

export enum DeviceState {
  OFF = 'OFF',
  DIM = 'DIM',
  ON = 'ON',
  LOW = 'LOW',
  HIGH = 'HIGH',
  COOL = 'COOL',
  HEAT = 'HEAT',
  CLOSED = 'CLOSED',
  HALF = 'HALF',
  OPEN = 'OPEN'
}

export enum TriggerType {
  TIMER = 'TIMER',
  THRESHOLD = 'THRESHOLD',
  MANUAL = 'MANUAL'
}

export enum Operator {
  GT = 'GT',
  GTE = 'GTE',
  LT = 'LT',
  LTE = 'LTE',
  EQ = 'EQ'
}

export enum ActionStatus {
  PENDING = 'PENDING',
  EXECUTED = 'EXECUTED',
  SUPPRESSED = 'SUPPRESSED'
}

export enum ConditionField {
  TEMPERATURE = 'temperature',
  HUMIDITY = 'humidity',
  ILLUMINANCE = 'illuminance',
  DEVICE = 'device'
}

export interface Environment {
  temperature: number;
  humidity: number;
  illuminance: number;
}

export const ALL_DEVICE_IDS: string[] = [DeviceId.MAIN_LIGHT, DeviceId.FAN, DeviceId.AC, DeviceId.CURTAIN];

export const TEMP_MIN: number = 10;
export const TEMP_MAX: number = 40;
export const HUMIDITY_MIN: number = 20;
export const HUMIDITY_MAX: number = 95;
export const LIGHT_MIN: number = 0;
export const LIGHT_MAX: number = 2000;

export const COLOR_BG: string = '#0E1512';
export const COLOR_CARD: string = '#16211D';
export const COLOR_CARD_DEEP: string = '#111B17';
export const COLOR_ACCENT: string = '#35E0B0';
export const COLOR_WARN: string = '#FF6B5A';
export const COLOR_DELAY: string = '#F5C451';
export const COLOR_BLUE: string = '#5AB8FF';
export const COLOR_VIOLET: string = '#B58CFF';
export const COLOR_TEXT: string = '#EAF4F0';
export const COLOR_MUTED: string = '#8FA39C';
export const COLOR_BORDER: string = '#23332C';
export const COLOR_TRACK: string = '#22312B';

export function clamp(value: number, min: number, max: number): number {
  if (value < min) {
    return min;
  }
  if (value > max) {
    return max;
  }
  return value;
}

export function cloneEnvironment(env: Environment): Environment {
  let copy: Environment = {
    temperature: env.temperature,
    humidity: env.humidity,
    illuminance: env.illuminance
  };
  return copy;
}

export function defaultEnvironment(): Environment {
  let env: Environment = {
    temperature: 24,
    humidity: 55,
    illuminance: 800
  };
  return env;
}

export function seedEnvironment(): Environment {
  let env: Environment = {
    temperature: 31,
    humidity: 78,
    illuminance: 900
  };
  return env;
}

export function deviceName(id: string): string {
  switch (id) {
    case DeviceId.MAIN_LIGHT:
      return '主灯';
    case DeviceId.FAN:
      return '风扇';
    case DeviceId.AC:
      return '空调';
    case DeviceId.CURTAIN:
      return '窗帘';
    default:
      return '未知设备';
  }
}

export function deviceAccent(id: string): string {
  switch (id) {
    case DeviceId.MAIN_LIGHT:
      return COLOR_DELAY;
    case DeviceId.FAN:
      return COLOR_ACCENT;
    case DeviceId.AC:
      return COLOR_BLUE;
    case DeviceId.CURTAIN:
      return COLOR_VIOLET;
    default:
      return COLOR_MUTED;
  }
}

export function statesForDevice(id: string): string[] {
  switch (id) {
    case DeviceId.MAIN_LIGHT:
      return [DeviceState.OFF, DeviceState.DIM, DeviceState.ON];
    case DeviceId.FAN:
      return [DeviceState.OFF, DeviceState.LOW, DeviceState.HIGH];
    case DeviceId.AC:
      return [DeviceState.OFF, DeviceState.COOL, DeviceState.HEAT];
    case DeviceId.CURTAIN:
      return [DeviceState.CLOSED, DeviceState.HALF, DeviceState.OPEN];
    default:
      return [DeviceState.OFF];
  }
}

export function firstStateForDevice(id: string): string {
  let states: string[] = statesForDevice(id);
  return states[0];
}

export function isStateValid(id: string, state: string): boolean {
  let states: string[] = statesForDevice(id);
  for (let i = 0; i < states.length; i++) {
    if (states[i] === state) {
      return true;
    }
  }
  return false;
}

export function stateLabel(state: string): string {
  switch (state) {
    case DeviceState.OFF:
      return '关闭';
    case DeviceState.DIM:
      return '调暗';
    case DeviceState.ON:
      return '全亮';
    case DeviceState.LOW:
      return '低速';
    case DeviceState.HIGH:
      return '高速';
    case DeviceState.COOL:
      return '制冷';
    case DeviceState.HEAT:
      return '制热';
    case DeviceState.CLOSED:
      return '闭合';
    case DeviceState.HALF:
      return '半开';
    case DeviceState.OPEN:
      return '全开';
    default:
      return state;
  }
}

export function stateColor(state: string): string {
  switch (state) {
    case DeviceState.ON:
    case DeviceState.HIGH:
    case DeviceState.COOL:
    case DeviceState.OPEN:
      return COLOR_ACCENT;
    case DeviceState.DIM:
    case DeviceState.HALF:
      return COLOR_DELAY;
    case DeviceState.LOW:
      return '#7BD7C0';
    case DeviceState.HEAT:
      return '#FF9A76';
    case DeviceState.CLOSED:
      return COLOR_MUTED;
    default:
      return '#4B5B55';
  }
}

export function conditionFieldLabel(field: string): string {
  switch (field) {
    case ConditionField.TEMPERATURE:
      return '温度';
    case ConditionField.HUMIDITY:
      return '湿度';
    case ConditionField.ILLUMINANCE:
      return '光照';
    case ConditionField.DEVICE:
      return '设备状态';
    default:
      return field;
  }
}

export function operatorSymbol(op: string): string {
  switch (op) {
    case Operator.GT:
      return '>';
    case Operator.GTE:
      return '≥';
    case Operator.LT:
      return '<';
    case Operator.LTE:
      return '≤';
    case Operator.EQ:
      return '=';
    default:
      return op;
  }
}

export function operatorLabel(op: string): string {
  switch (op) {
    case Operator.GT:
      return '大于';
    case Operator.GTE:
      return '大于等于';
    case Operator.LT:
      return '小于';
    case Operator.LTE:
      return '小于等于';
    case Operator.EQ:
      return '等于';
    default:
      return op;
  }
}

export function triggerLabel(trigger: string): string {
  switch (trigger) {
    case TriggerType.TIMER:
      return '定时';
    case TriggerType.THRESHOLD:
      return '阈值';
    case TriggerType.MANUAL:
      return '手动';
    default:
      return trigger;
  }
}

export function statusLabel(status: string): string {
  switch (status) {
    case ActionStatus.EXECUTED:
      return '已执行';
    case ActionStatus.SUPPRESSED:
      return '被抑制';
    case ActionStatus.PENDING:
      return '延时中';
    default:
      return status;
  }
}

export function formatEnv(field: string, value: number): string {
  if (field === ConditionField.TEMPERATURE) {
    return value.toFixed(1) + '℃';
  }
  if (field === ConditionField.HUMIDITY) {
    return value.toFixed(0) + '%RH';
  }
  if (field === ConditionField.ILLUMINANCE) {
    return value.toFixed(0) + 'lx';
  }
  return value.toFixed(0);
}

export function unitOf(field: string): string {
  if (field === ConditionField.TEMPERATURE) {
    return '℃';
  }
  if (field === ConditionField.HUMIDITY) {
    return '%RH';
  }
  return 'lx';
}
