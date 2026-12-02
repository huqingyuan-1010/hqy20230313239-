/**
 * 运行日志管理：SimulationRun 的新增 / 更新 / 上限 FIFO / 汇总。
 */
import {
  ActionExecution,
  ConflictRecord,
  SimulationRun,
  cloneRun
} from '../model/Simulation';

export function upsertRun(runs: SimulationRun[], run: SimulationRun, limit: number): SimulationRun[] {
  let result: SimulationRun[] = [];
  let replaced: boolean = false;
  for (let i = 0; i < runs.length; i++) {
    if (runs[i].id === run.id) {
      result.push(cloneRun(run));
      replaced = true;
    } else {
      result.push(runs[i]);
    }
  }
  if (!replaced) {
    result.unshift(cloneRun(run));
  }
  let max: number = limit;
  if (max < 1) {
    max = 1;
  }
  let trimmed: SimulationRun[] = [];
  for (let i = 0; i < result.length && i < max; i++) {
    trimmed.push(result[i]);
  }
  return trimmed;
}

export function finalizeRun(run: SimulationRun, endTick: number, finishedAt: string,
  finalQueue: ActionExecution[]): SimulationRun {
  let copy: SimulationRun = cloneRun(run);
  copy.endTick = endTick;
  copy.finishedAt = finishedAt;
  copy.finalQueue = finalQueue;
  copy.summary = buildSummary(copy);
  return copy;
}

export function buildSummary(run: SimulationRun): string {
  return run.startTick + '→' + run.endTick + ' tick · 执行 ' + run.totalExecuted + ' · 冲突 ' + run.totalConflicts +
    ' · 抑制 ' + run.totalSuppressed;
}

export function recalcRun(run: SimulationRun): SimulationRun {
  let copy: SimulationRun = cloneRun(run);
  let executed: number = 0;
  let conflicts: number = 0;
  let suppressed: number = 0;
  for (let i = 0; i < copy.records.length; i++) {
    executed = executed + copy.records[i].executedActions.length;
    conflicts = conflicts + copy.records[i].conflicts.length;
    suppressed = suppressed + copy.records[i].suppressedActions.length;
  }
  copy.totalExecuted = executed;
  copy.totalConflicts = conflicts;
  copy.totalSuppressed = suppressed;
  if (copy.records.length > 0) {
    copy.endTick = copy.records[copy.records.length - 1].tick;
  }
  return copy;
}

export function collectConflicts(run: SimulationRun | null): ConflictRecord[] {
  let result: ConflictRecord[] = [];
  if (run === null) {
    return result;
  }
  for (let i = 0; i < run.records.length; i++) {
    for (let c = 0; c < run.records[i].conflicts.length; c++) {
      result.push(run.records[i].conflicts[c]);
    }
  }
  return result;
}

export function latestRun(runs: SimulationRun[]): SimulationRun | null {
  if (runs.length === 0) {
    return null;
  }
  return runs[0];
}
