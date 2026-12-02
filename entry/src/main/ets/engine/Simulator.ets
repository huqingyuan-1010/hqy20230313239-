/**
 * 仿真器：一次 tick 的完整编排。
 * 固定顺序：采样环境 → 匹配规则 → 生成候选动作 → 冲突仲裁 → 入队 → 执行到期动作 → 更新设备。
 * 纯逻辑，不依赖时钟、持久化或 UI；连续运行由页面定时器驱动。
 */
import { DeviceView, cloneDevices, findDevice } from '../model/Device';
import {
  ActionStatus,
  Environment,
  TEMP_MAX,
  TEMP_MIN,
  clamp,
  cloneEnvironment,
  deviceName,
  isStateValid,
  stateLabel
} from '../model/Types';
import { Rule } from '../model/Rule';
import {
  ActionExecution,
  ConflictRecord,
  TickRecord
} from '../model/Simulation';
import { ActionQueue, QueuedAction } from './ActionQueue';
import { arbitrate, ArbitrationResult, RejectedAction } from './ConflictArbiter';
import { MatchResult, matchRules } from './RuleMatcher';

export interface TickResult {
  tick: number;
  environment: Environment;
  devices: DeviceView[];
  record: TickRecord;
  warnings: string[];
  pendingQueue: ActionExecution[];
}

export function driftEnvironment(environment: Environment): Environment {
  let next: Environment = {
    temperature: clamp(Math.round((environment.temperature + 0.2) * 10) / 10, TEMP_MIN, TEMP_MAX),
    humidity: environment.humidity,
    illuminance: clamp(environment.illuminance - 30, 0, 2000)
  };
  return next;
}

function queuedToExecution(action: QueuedAction, status: string, reason: string): ActionExecution {
  let execution: ActionExecution = {
    uid: action.uid,
    enqueuedTick: action.enqueuedTick,
    dueTick: action.dueTick,
    ruleId: action.ruleId,
    ruleName: action.ruleName,
    actionIndex: action.actionIndex,
    deviceId: action.deviceId,
    deviceName: deviceName(action.deviceId),
    fromState: action.fromState,
    toState: action.targetState,
    delayTicks: action.delayTicks,
    status: status,
    reason: reason
  };
  return execution;
}

export class Simulator {
  private tick: number = 0;
  private environment: Environment;
  private devices: DeviceView[];
  private queue: ActionQueue = new ActionQueue();
  private driftEnabled: boolean = true;

  constructor(devices: DeviceView[], environment: Environment, tick: number, driftEnabled: boolean) {
    this.devices = cloneDevices(devices);
    this.environment = cloneEnvironment(environment);
    this.tick = tick;
    this.driftEnabled = driftEnabled;
  }

  getTick(): number {
    return this.tick;
  }

  getEnvironment(): Environment {
    return cloneEnvironment(this.environment);
  }

  getDevices(): DeviceView[] {
    return cloneDevices(this.devices);
  }

  getQueueSize(): number {
    return this.queue.size();
  }

  setEnvironment(environment: Environment): void {
    this.environment = cloneEnvironment(environment);
  }

  setDriftEnabled(enabled: boolean): void {
    this.driftEnabled = enabled;
  }

  pendingExecutions(): ActionExecution[] {
    let result: ActionExecution[] = [];
    let items: QueuedAction[] = this.queue.pending();
    for (let i = 0; i < items.length; i++) {
      result.push(queuedToExecution(items[i], ActionStatus.PENDING, '等待延时到期'));
    }
    return result;
  }

  step(rules: Rule[], manualRuleIds: string[]): TickResult {
    this.tick = this.tick + 1;
    let warnings: string[] = [];
    let devicesBefore: DeviceView[] = cloneDevices(this.devices);

    // 阶段 1：采样环境（可选漂移）。
    if (this.driftEnabled) {
      this.environment = driftEnvironment(this.environment);
    }
    let envText: string = '01 采样环境  温度 ' + this.environment.temperature.toFixed(1) + '℃ · 湿度 ' +
      this.environment.humidity.toFixed(0) + '%RH · 光照 ' + this.environment.illuminance.toFixed(0) + 'lx';
    if (!this.driftEnabled) {
      envText = envText + '（漂移关闭）';
    }

    // 阶段 2：匹配规则。
    let matchResult: MatchResult = matchRules(rules, this.tick, this.environment, this.devices, manualRuleIds);
    for (let w = 0; w < matchResult.warnings.length; w++) {
      warnings.push(matchResult.warnings[w]);
    }
    let matchedIds: string[] = [];
    let matchedNames: string[] = [];
    for (let i = 0; i < matchResult.matches.length; i++) {
      matchedIds.push(matchResult.matches[i].rule.id);
      matchedNames.push(matchResult.matches[i].rule.name);
    }
    let matchText: string = '02 匹配规则  命中 ' + matchedIds.length + ' 条';
    if (matchedIds.length > 0) {
      matchText = matchText + '（' + matchedIds.join('、') + '）';
    }

    // 阶段 3：生成候选动作并送入延时队列。
    let candidates: ActionExecution[] = [];
    let generatedCount: number = 0;
    for (let i = 0; i < matchResult.matches.length; i++) {
      let rule: Rule = matchResult.matches[i].rule;
      for (let a = 0; a < rule.actions.length; a++) {
        let device: DeviceView | null = findDevice(this.devices, rule.actions[a].deviceId);
        if (device === null) {
          warnings.push('规则 ' + rule.id + ' 的动作 ' + rule.actions[a].id + ' 引用不存在的设备，已跳过');
          continue;
        }
        if (!isStateValid(rule.actions[a].deviceId, rule.actions[a].targetState)) {
          warnings.push('规则 ' + rule.id + ' 的动作 ' + rule.actions[a].id + ' 目标状态非法，已跳过');
          continue;
        }
        let queued: QueuedAction = this.queue.enqueue(rule, rule.actions[a], a, this.tick, device.state);
        candidates.push(queuedToExecution(queued, ActionStatus.PENDING, '已入队，等待执行'));
        generatedCount = generatedCount + 1;
      }
    }
    let candidateText: string = '03 生成候选  ' + generatedCount + ' 个动作，全部进入延时队列';

    // 阶段 4：对本 tick 到期的动作做冲突仲裁。
    let dueActions: QueuedAction[] = this.queue.due(this.tick);
    let arbitration: ArbitrationResult = arbitrate(dueActions);
    let conflictCandidates: number = 0;
    for (let g = 0; g < arbitration.groups.length; g++) {
      if (arbitration.groups[g].isConflict) {
        conflictCandidates = conflictCandidates + arbitration.groups[g].candidateCount;
      }
    }
    let conflictText: string = '04 冲突仲裁  ' + arbitration.conflicts.length + ' 组冲突 / ' + conflictCandidates + ' 个竞争动作';
    if (arbitration.conflicts.length === 0) {
      conflictText = '04 冲突仲裁  无同设备竞争，直接放行';
    }

    // 阶段 5：记录入队结果；本 tick 到期动作留在待执行集合。
    let queueText: string = '05 入队  ' + generatedCount + ' 个候选 · 当前队列 ' + this.queue.size() + ' 个（本 tick 到期 ' +
      dueActions.length + '）';

    // 阶段 6：执行到期动作，输家标记 SUPPRESSED。
    let executed: ActionExecution[] = [];
    let suppressed: ActionExecution[] = [];
    for (let r = 0; r < arbitration.rejected.length; r++) {
      let rejected: RejectedAction = arbitration.rejected[r];
      suppressed.push(queuedToExecution(rejected.action, ActionStatus.SUPPRESSED, rejected.reason));
    }
    for (let i = 0; i < arbitration.winners.length; i++) {
      let winner: QueuedAction = arbitration.winners[i];
      let device: DeviceView | null = findDevice(this.devices, winner.deviceId);
      if (device === null) {
        warnings.push('执行时设备 ' + winner.deviceId + ' 不存在，动作已丢弃');
        continue;
      }
      let before: string = device.state;
      device.state = winner.targetState;
      device.lastRuleId = winner.ruleId;
      device.lastRuleName = winner.ruleName;
      device.lastChangeTick = this.tick;
      let reason: string = before === winner.targetState ? '执行成功（状态未变化，幂等）' : '执行成功：' +
        stateLabel(before) + ' → ' + stateLabel(winner.targetState);
      let execution: ActionExecution = queuedToExecution(winner, ActionStatus.EXECUTED, reason);
      execution.fromState = before;
      executed.push(execution);
    }
    let removeIds: string[] = [];
    for (let i = 0; i < dueActions.length; i++) {
      removeIds.push(dueActions[i].uid);
    }
    this.queue.remove(removeIds);
    let executeText: string = '06 执行到期  执行 ' + executed.length + ' 个 · 抑制 ' + suppressed.length + ' 个 · 剩余队列 ' +
      this.queue.size() + ' 个';

    // 阶段 7：更新设备快照。
    let updateText: string = '07 更新设备  4 台设备快照已同步';
    let phases: string[] = [envText, matchText, candidateText, conflictText, queueText, executeText, updateText];

    let conflicts: ConflictRecord[] = arbitration.conflicts;
    let record: TickRecord = {
      tick: this.tick,
      temperature: this.environment.temperature,
      humidity: this.environment.humidity,
      illuminance: this.environment.illuminance,
      phases: phases,
      matchedRuleIds: matchedIds,
      matchedRuleNames: matchedNames,
      candidateActions: candidates,
      executedActions: executed,
      suppressedActions: suppressed,
      conflicts: conflicts,
      pendingCount: this.queue.size(),
      queueSize: this.queue.size(),
      deviceStatesBefore: devicesBefore,
      deviceStates: cloneDevices(this.devices),
      warnings: warnings
    };
    let pendingQueue: ActionExecution[] = this.pendingExecutions();
    let result: TickResult = {
      tick: this.tick,
      environment: cloneEnvironment(this.environment),
      devices: cloneDevices(this.devices),
      record: record,
      warnings: warnings,
      pendingQueue: pendingQueue
    };
    return result;
  }
}
