/**
 * 冲突仲裁器：同一设备同一执行 tick 的多个动作按
 * 优先级降序 → 规则编号升序 → 动作序号升序 → 入队 seq 升序 决出唯一赢家。
 * 输家必须携带可解释的 reason，供冲突矩阵与时间轴留痕。
 */
import { ConflictRecord, SuppressedAction } from '../model/Simulation';
import { deviceName, stateLabel } from '../model/Types';
import { QueuedAction } from './ActionQueue';

export interface RejectedAction {
  action: QueuedAction;
  reason: string;
}

export interface ArbitrationGroup {
  deviceId: string;
  candidateCount: number;
  winner: QueuedAction;
  rejected: RejectedAction[];
  isConflict: boolean;
}

export interface ArbitrationResult {
  groups: ArbitrationGroup[];
  winners: QueuedAction[];
  rejected: RejectedAction[];
  conflicts: ConflictRecord[];
}

export function ruleNumber(ruleId: string): number {
  let digits: string = '';
  for (let i = 0; i < ruleId.length; i++) {
    let ch: string = ruleId.charAt(i);
    if (ch >= '0' && ch <= '9') {
      digits = digits + ch;
    }
  }
  if (digits.length === 0) {
    return 999999;
  }
  return parseInt(digits);
}

export function isBetter(a: QueuedAction, b: QueuedAction): boolean {
  if (a.rulePriority !== b.rulePriority) {
    return a.rulePriority > b.rulePriority;
  }
  let na: number = ruleNumber(a.ruleId);
  let nb: number = ruleNumber(b.ruleId);
  if (na !== nb) {
    return na < nb;
  }
  if (a.ruleId !== b.ruleId) {
    return a.ruleId < b.ruleId;
  }
  if (a.actionIndex !== b.actionIndex) {
    return a.actionIndex < b.actionIndex;
  }
  return a.seq < b.seq;
}

export function reasonFor(winner: QueuedAction, loser: QueuedAction): string {
  if (winner.rulePriority !== loser.rulePriority) {
    return '优先级 ' + winner.rulePriority + ' 高于 ' + loser.rulePriority + '，由 ' + winner.ruleId + ' 接管';
  }
  if (ruleNumber(winner.ruleId) !== ruleNumber(loser.ruleId)) {
    return '同优先级，规则编号 ' + winner.ruleId + ' < ' + loser.ruleId + '，编号小者胜';
  }
  if (winner.actionIndex !== loser.actionIndex) {
    return '同规则同优先级，动作 #' + (winner.actionIndex + 1) + ' 先于 #' + (loser.actionIndex + 1);
  }
  return '全部键相同，按入队顺序 seq ' + winner.seq + ' < ' + loser.seq + ' 取胜';
}

function actionText(action: QueuedAction): string {
  return deviceName(action.deviceId) + '→' + stateLabel(action.targetState) + '（+ ' + action.delayTicks + 't）';
}

export function arbitrate(actions: QueuedAction[]): ArbitrationResult {
  let groups: ArbitrationGroup[] = [];
  let winners: QueuedAction[] = [];
  let rejected: RejectedAction[] = [];
  let conflicts: ConflictRecord[] = [];
  let usedDevices: string[] = [];
  for (let i = 0; i < actions.length; i++) {
    let deviceId: string = actions[i].deviceId;
    let found: boolean = false;
    for (let u = 0; u < usedDevices.length; u++) {
      if (usedDevices[u] === deviceId) {
        found = true;
        break;
      }
    }
    if (found) {
      continue;
    }
    usedDevices.push(deviceId);
    let candidates: QueuedAction[] = [];
    for (let j = 0; j < actions.length; j++) {
      if (actions[j].deviceId === deviceId) {
        candidates.push(actions[j]);
      }
    }
    let best: QueuedAction = candidates[0];
    for (let c = 1; c < candidates.length; c++) {
      if (isBetter(candidates[c], best)) {
        best = candidates[c];
      }
    }
    let group: ArbitrationGroup = {
      deviceId: deviceId,
      candidateCount: candidates.length,
      winner: best,
      rejected: [],
      isConflict: candidates.length >= 2
    };
    for (let c = 0; c < candidates.length; c++) {
      if (candidates[c].uid !== best.uid) {
        let item: RejectedAction = {
          action: candidates[c],
          reason: reasonFor(best, candidates[c])
        };
        group.rejected.push(item);
        rejected.push(item);
      }
    }
    groups.push(group);
    winners.push(best);
    if (group.isConflict) {
      let suppressed: SuppressedAction[] = [];
      for (let r = 0; r < group.rejected.length; r++) {
        let s: SuppressedAction = {
          ruleId: group.rejected[r].action.ruleId,
          ruleName: group.rejected[r].action.ruleName,
          action: actionText(group.rejected[r].action),
          reason: group.rejected[r].reason
        };
        suppressed.push(s);
      }
      let conflict: ConflictRecord = {
        tick: best.dueTick,
        deviceId: deviceId,
        candidateCount: candidates.length,
        winnerRuleId: best.ruleId,
        winnerRuleName: best.ruleName,
        winnerAction: actionText(best),
        suppressed: suppressed
      };
      conflicts.push(conflict);
    }
  }
  // winners 按入队 seq 排序，模拟器按此顺序执行，保证多设备场景下日志稳定。
  for (let i = 1; i < winners.length; i++) {
    let current: QueuedAction = winners[i];
    let j: number = i - 1;
    while (j >= 0 && winners[j].seq > current.seq) {
      winners[j + 1] = winners[j];
      j = j - 1;
    }
    winners[j + 1] = current;
  }
  let result: ArbitrationResult = {
    groups: groups,
    winners: winners,
    rejected: rejected,
    conflicts: conflicts
  };
  return result;
}
