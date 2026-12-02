/**
 * 仿真运行记录模型：一次会话、每个 tick 的七阶段日志、动作执行与冲突留痕。
 */
import { DeviceView, cloneDevice } from './Device';
import { Environment, cloneEnvironment } from './Types';
import { Rule, cloneRule } from './Rule';
import { Snapshot, cloneSnapshot } from './Snapshot';

export interface ActionExecution {
  uid: string;
  enqueuedTick: number;
  dueTick: number;
  ruleId: string;
  ruleName: string;
  actionIndex: number;
  deviceId: string;
  deviceName: string;
  fromState: string;
  toState: string;
  delayTicks: number;
  status: string;
  reason: string;
}

export interface SuppressedAction {
  ruleId: string;
  ruleName: string;
  action: string;
  reason: string;
}

export interface ConflictRecord {
  tick: number;
  deviceId: string;
  candidateCount: number;
  winnerRuleId: string;
  winnerRuleName: string;
  winnerAction: string;
  suppressed: SuppressedAction[];
}

export interface TickRecord {
  tick: number;
  temperature: number;
  humidity: number;
  illuminance: number;
  phases: string[];
  matchedRuleIds: string[];
  matchedRuleNames: string[];
  candidateActions: ActionExecution[];
  executedActions: ActionExecution[];
  suppressedActions: ActionExecution[];
  conflicts: ConflictRecord[];
  pendingCount: number;
  queueSize: number;
  deviceStatesBefore: DeviceView[];
  deviceStates: DeviceView[];
  warnings: string[];
}

export interface SimulationRun {
  id: string;
  startTick: number;
  endTick: number;
  startedAt: string;
  finishedAt: string;
  summary: string;
  records: TickRecord[];
  finalQueue: ActionExecution[];
  totalExecuted: number;
  totalConflicts: number;
  totalSuppressed: number;
}

export interface TimelineBlock {
  uid: string;
  tick: number;
  deviceId: string;
  label: string;
  status: string;
  hasConflict: boolean;
}

export interface AppSettings {
  autoRunIntervalMs: number;
  driftEnabled: boolean;
  logLimit: number;
}

export interface PersistedState {
  version: number;
  tick: number;
  environment: Environment;
  devices: DeviceView[];
  rules: Rule[];
  snapshots: Snapshot[];
  runs: SimulationRun[];
  settings: AppSettings;
}

export function cloneActionExecution(action: ActionExecution): ActionExecution {
  let copy: ActionExecution = {
    uid: action.uid,
    enqueuedTick: action.enqueuedTick,
    dueTick: action.dueTick,
    ruleId: action.ruleId,
    ruleName: action.ruleName,
    actionIndex: action.actionIndex,
    deviceId: action.deviceId,
    deviceName: action.deviceName,
    fromState: action.fromState,
    toState: action.toState,
    delayTicks: action.delayTicks,
    status: action.status,
    reason: action.reason
  };
  return copy;
}

export function cloneActionList(actions: ActionExecution[]): ActionExecution[] {
  let result: ActionExecution[] = [];
  for (let i = 0; i < actions.length; i++) {
    result.push(cloneActionExecution(actions[i]));
  }
  return result;
}

export function cloneSuppressed(action: SuppressedAction): SuppressedAction {
  let copy: SuppressedAction = {
    ruleId: action.ruleId,
    ruleName: action.ruleName,
    action: action.action,
    reason: action.reason
  };
  return copy;
}

export function cloneConflict(conflict: ConflictRecord): ConflictRecord {
  let suppressed: SuppressedAction[] = [];
  for (let i = 0; i < conflict.suppressed.length; i++) {
    suppressed.push(cloneSuppressed(conflict.suppressed[i]));
  }
  let copy: ConflictRecord = {
    tick: conflict.tick,
    deviceId: conflict.deviceId,
    candidateCount: conflict.candidateCount,
    winnerRuleId: conflict.winnerRuleId,
    winnerRuleName: conflict.winnerRuleName,
    winnerAction: conflict.winnerAction,
    suppressed: suppressed
  };
  return copy;
}

export function cloneTickRecord(record: TickRecord): TickRecord {
  let devices: DeviceView[] = [];
  for (let i = 0; i < record.deviceStates.length; i++) {
    devices.push(cloneDevice(record.deviceStates[i]));
  }
  let devicesBefore: DeviceView[] = [];
  for (let i = 0; i < record.deviceStatesBefore.length; i++) {
    devicesBefore.push(cloneDevice(record.deviceStatesBefore[i]));
  }
  let conflicts: ConflictRecord[] = [];
  for (let i = 0; i < record.conflicts.length; i++) {
    conflicts.push(cloneConflict(record.conflicts[i]));
  }
  let phases: string[] = [];
  for (let i = 0; i < record.phases.length; i++) {
    phases.push(record.phases[i]);
  }
  let matchedRuleIds: string[] = [];
  let matchedRuleNames: string[] = [];
  for (let i = 0; i < record.matchedRuleIds.length; i++) {
    matchedRuleIds.push(record.matchedRuleIds[i]);
    matchedRuleNames.push(record.matchedRuleNames[i]);
  }
  let warnings: string[] = [];
  for (let i = 0; i < record.warnings.length; i++) {
    warnings.push(record.warnings[i]);
  }
  let copy: TickRecord = {
    tick: record.tick,
    temperature: record.temperature,
    humidity: record.humidity,
    illuminance: record.illuminance,
    phases: phases,
    matchedRuleIds: matchedRuleIds,
    matchedRuleNames: matchedRuleNames,
    candidateActions: cloneActionList(record.candidateActions),
    executedActions: cloneActionList(record.executedActions),
    suppressedActions: cloneActionList(record.suppressedActions),
    conflicts: conflicts,
    pendingCount: record.pendingCount,
    queueSize: record.queueSize,
    deviceStatesBefore: devicesBefore,
    deviceStates: devices,
    warnings: warnings
  };
  return copy;
}

export function cloneRun(run: SimulationRun): SimulationRun {
  let records: TickRecord[] = [];
  for (let i = 0; i < run.records.length; i++) {
    records.push(cloneTickRecord(run.records[i]));
  }
  let copy: SimulationRun = {
    id: run.id,
    startTick: run.startTick,
    endTick: run.endTick,
    startedAt: run.startedAt,
    finishedAt: run.finishedAt,
    summary: run.summary,
    records: records,
    finalQueue: cloneActionList(run.finalQueue),
    totalExecuted: run.totalExecuted,
    totalConflicts: run.totalConflicts,
    totalSuppressed: run.totalSuppressed
  };
  return copy;
}

export function createEmptyRun(startTick: number, startedAt: string): SimulationRun {
  let run: SimulationRun = {
    id: 'RUN-' + startedAt,
    startTick: startTick,
    endTick: startTick - 1,
    startedAt: startedAt,
    finishedAt: '',
    summary: '',
    records: [],
    finalQueue: [],
    totalExecuted: 0,
    totalConflicts: 0,
    totalSuppressed: 0
  };
  return run;
}

export function cloneState(state: PersistedState): PersistedState {
  let devices: DeviceView[] = [];
  for (let i = 0; i < state.devices.length; i++) {
    devices.push(cloneDevice(state.devices[i]));
  }
  let rules: Rule[] = [];
  for (let i = 0; i < state.rules.length; i++) {
    rules.push(cloneRule(state.rules[i]));
  }
  let snapshots: Snapshot[] = [];
  for (let i = 0; i < state.snapshots.length; i++) {
    snapshots.push(cloneSnapshot(state.snapshots[i]));
  }
  let runs: SimulationRun[] = [];
  for (let i = 0; i < state.runs.length; i++) {
    runs.push(cloneRun(state.runs[i]));
  }
  let copy: PersistedState = {
    version: state.version,
    tick: state.tick,
    environment: cloneEnvironment(state.environment),
    devices: devices,
    rules: rules,
    snapshots: snapshots,
    runs: runs,
    settings: cloneSettings(state.settings)
  };
  return copy;
}

export function cloneSettings(settings: AppSettings): AppSettings {
  let copy: AppSettings = {
    autoRunIntervalMs: settings.autoRunIntervalMs,
    driftEnabled: settings.driftEnabled,
    logLimit: settings.logLimit
  };
  return copy;
}
