/**
 * 持久化编解码：Preferences 只存一条 JSON 字符串。
 * 解码时做版本 / 关键字段校验，任何异常都回落到 DemoSeed 默认配置，绝不把坏数据带进 UI。
 */
import { createState } from './DemoSeed';
import { PersistedState } from '../model/Simulation';

export interface DecodeResult {
  ok: boolean;
  state: PersistedState;
  error: string;
}

export function encodeState(state: PersistedState): string {
  return JSON.stringify(state);
}

function fallback(error: string): DecodeResult {
  let result: DecodeResult = {
    ok: false,
    state: createState(),
    error: error
  };
  return result;
}

export function decodeState(raw: string): DecodeResult {
  if (raw.trim().length === 0) {
    return fallback('EMPTY_PAYLOAD');
  }
  try {
    let parsed: PersistedState = JSON.parse(raw) as PersistedState;
    if (parsed.version !== 1) {
      return fallback('UNSUPPORTED_VERSION');
    }
    if (parsed.environment === undefined || parsed.devices === undefined || parsed.rules === undefined ||
      parsed.settings === undefined) {
      return fallback('MISSING_FIELD');
    }
    if (parsed.environment.temperature === undefined || parsed.environment.humidity === undefined ||
      parsed.environment.illuminance === undefined) {
      return fallback('BAD_ENVIRONMENT');
    }
    if (parsed.devices.length !== 4 || parsed.rules.length === 0) {
      return fallback('BAD_SHAPE');
    }
    if (parsed.tick === undefined) {
      parsed.tick = 0;
    }
    if (parsed.snapshots === undefined) {
      parsed.snapshots = [];
    }
    if (parsed.runs === undefined) {
      parsed.runs = [];
    }
    if (parsed.settings.autoRunIntervalMs === undefined) {
      parsed.settings.autoRunIntervalMs = 800;
    }
    if (parsed.settings.driftEnabled === undefined) {
      parsed.settings.driftEnabled = true;
    }
    if (parsed.settings.logLimit === undefined) {
      parsed.settings.logLimit = 20;
    }
    let result: DecodeResult = {
      ok: true,
      state: parsed,
      error: ''
    };
    return result;
  } catch (error) {
    return fallback('JSON_PARSE_ERROR');
  }
}
