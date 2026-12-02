/**
 * 延时动作队列：纯逻辑类。入队时记录 enqueuedTick/dueTick/seq，
 * 到期动作按 seq 升序出队（先入先出），确保同一 tick 的多个到期动作顺序稳定。
 */
import { Rule, RuleAction } from '../model/Rule';

export interface QueuedAction {
  uid: string;
  seq: number;
  ruleId: string;
  ruleName: string;
  rulePriority: number;
  actionId: string;
  actionIndex: number;
  deviceId: string;
  fromState: string;
  targetState: string;
  delayTicks: number;
  enqueuedTick: number;
  dueTick: number;
}

export class ActionQueue {
  private items: QueuedAction[] = [];
  private nextSeq: number = 1;

  enqueue(rule: Rule, action: RuleAction, actionIndex: number, tick: number, fromState: string): QueuedAction {
    let item: QueuedAction = {
      uid: 'Q' + this.nextSeq,
      seq: this.nextSeq,
      ruleId: rule.id,
      ruleName: rule.name,
      rulePriority: rule.priority,
      actionId: action.id,
      actionIndex: actionIndex,
      deviceId: action.deviceId,
      fromState: fromState,
      targetState: action.targetState,
      delayTicks: action.delayTicks,
      enqueuedTick: tick,
      dueTick: tick + action.delayTicks
    };
    this.nextSeq = this.nextSeq + 1;
    this.items.push(item);
    return item;
  }

  due(tick: number): QueuedAction[] {
    let result: QueuedAction[] = [];
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].dueTick === tick) {
        result.push(this.items[i]);
      }
    }
    // 插入排序，按 seq 升序；队列本身通常已有序，这里保证边界场景也稳定。
    for (let i = 1; i < result.length; i++) {
      let current: QueuedAction = result[i];
      let j: number = i - 1;
      while (j >= 0 && result[j].seq > current.seq) {
        result[j + 1] = result[j];
        j = j - 1;
      }
      result[j + 1] = current;
    }
    return result;
  }

  remove(uids: string[]): void {
    let remain: QueuedAction[] = [];
    for (let i = 0; i < this.items.length; i++) {
      let matched: boolean = false;
      for (let u = 0; u < uids.length; u++) {
        if (this.items[i].uid === uids[u]) {
          matched = true;
          break;
        }
      }
      if (!matched) {
        remain.push(this.items[i]);
      }
    }
    this.items = remain;
  }

  pending(): QueuedAction[] {
    let result: QueuedAction[] = [];
    for (let i = 0; i < this.items.length; i++) {
      result.push(this.items[i]);
    }
    return result;
  }

  size(): number {
    return this.items.length;
  }

  clear(): void {
    this.items = [];
  }
}
