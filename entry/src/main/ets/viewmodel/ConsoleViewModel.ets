/**
 * 控制台视图模型：持有当前仿真会话（Simulator + 正在进行的 SimulationRun），
 * 负责一次 step 的会话累积、暂停/重置与状态同步。页面只负责渲染。
 */
import { Rule } from '../model/Rule';
import { DeviceView, cloneDevices, defaultDevices } from '../model/Device';
import {
  Environment,
  cloneEnvironment,
  defaultEnvironment
} from '../model/Types';
import {
  SimulationRun,
  createEmptyRun
} from '../model/Simulation';
import { PersistedState } from '../model/Simulation';
import { Simulator, TickResult } from '../engine/Simulator';
import { buildSummary } from '../engine/RunLog';

export function nowStamp(): string {
  let now: Date = new Date();
  let month: string = (now.getMonth() + 1).toString();
  if (month.length < 2) {
    month = '0' + month;
  }
  let day: string = now.getDate().toString();
  if (day.length < 2) {
    day = '0' + day;
  }
  let hour: string = now.getHours().toString();
  if (hour.length < 2) {
    hour = '0' + hour;
  }
  let minute: string = now.getMinutes().toString();
  if (minute.length < 2) {
    minute = '0' + minute;
  }
  let second: string = now.getSeconds().toString();
  if (second.length < 2) {
    second = '0' + second;
  }
  return now.getFullYear().toString() + '-' + month + '-' + day + ' ' + hour + ':' + minute + ':' + second;
}

export class ConsoleViewModel {
  private simulator: Simulator;
  private activeRun: SimulationRun | null = null;
  private driftEnabled: boolean;

  constructor(state: PersistedState) {
    this.driftEnabled = state.settings.driftEnabled;
    this.simulator = new Simulator(state.devices, state.environment, state.tick, this.driftEnabled);
  }

  getTick(): number {
    return this.simulator.getTick();
  }

  getEnvironment(): Environment {
    return this.simulator.getEnvironment();
  }

  getDevices(): DeviceView[] {
    return this.simulator.getDevices();
  }

  getQueueSize(): number {
    return this.simulator.getQueueSize();
  }

  getActiveRun(): SimulationRun | null {
    return this.activeRun;
  }

  setEnvironment(environment: Environment): void {
    this.simulator.setEnvironment(environment);
  }

  setDriftEnabled(enabled: boolean): void {
    this.driftEnabled = enabled;
    this.simulator.setDriftEnabled(enabled);
  }

  step(rules: Rule[], manualRuleIds: string[]): TickResult {
    if (this.activeRun === null) {
      let start: number = this.simulator.getTick() + 1;
      this.activeRun = createEmptyRun(start, nowStamp());
      this.activeRun.id = 'RUN-' + Date.now().toString();
    }
    let result: TickResult = this.simulator.step(rules, manualRuleIds);
    let run: SimulationRun = this.activeRun;
    run.records.push(result.record);
    run.endTick = result.tick;
    run.totalExecuted = run.totalExecuted + result.record.executedActions.length;
    run.totalConflicts = run.totalConflicts + result.record.conflicts.length;
    run.totalSuppressed = run.totalSuppressed + result.record.suppressedActions.length;
    run.finalQueue = result.pendingQueue;
    run.summary = buildSummary(run);
    return result;
  }

  finalize(): SimulationRun | null {
    if (this.activeRun === null) {
      return null;
    }
    let run: SimulationRun = this.activeRun;
    run.finishedAt = nowStamp();
    run.finalQueue = this.simulator.pendingExecutions();
    run.summary = buildSummary(run);
    this.activeRun = null;
    return run;
  }

  reset(): void {
    this.simulator = new Simulator(defaultDevices(), defaultEnvironment(), 0, this.driftEnabled);
    this.activeRun = null;
  }
}
