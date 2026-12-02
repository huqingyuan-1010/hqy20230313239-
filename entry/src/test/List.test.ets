import { describe, expect, it } from '@ohos/hypium';
import {
  ActionStatus,
  ConditionField,
  DeviceId,
  DeviceState,
  Environment,
  Operator,
  TriggerType
} from '../main/ets/model/Types';
import { DeviceView, defaultDevices, findDevice } from '../main/ets/model/Device';
import {
  Rule,
  RuleAction,
  RuleCondition,
  createAction,
  createCondition
} from '../main/ets/model/Rule';
import { createEmptyRun, SimulationRun } from '../main/ets/model/Simulation';
import { evaluateConditions } from '../main/ets/engine/ConditionEvaluator';
import { matchRules, MatchResult } from '../main/ets/engine/RuleMatcher';
import { Simulator, TickResult, driftEnvironment } from '../main/ets/engine/Simulator';
import { ActionQueue, QueuedAction } from '../main/ets/engine/ActionQueue';
import { arbitrate } from '../main/ets/engine/ConflictArbiter';
import { upsertRun } from '../main/ets/engine/RunLog';
import {
  ERR_DUPLICATE_DEVICE_ACTION,
  validateRule,
  ValidationResult
} from '../main/ets/engine/RuleValidator';
import { decodeState } from '../main/ets/repository/StateCodec';
import { clamp } from '../main/ets/model/Types';

function env(temperature: number, humidity: number, illuminance: number): Environment {
  let value: Environment = {
    temperature: temperature,
    humidity: humidity,
    illuminance: illuminance
  };
  return value;
}

function cond(id: string, field: string, operator: string, value: number): RuleCondition {
  let condition: RuleCondition = createCondition(id, field);
  condition.operator = operator;
  condition.value = value;
  condition.deviceId = '';
  condition.deviceState = '';
  return condition;
}

function deviceCond(id: string, deviceId: string, state: string): RuleCondition {
  let condition: RuleCondition = createCondition(id, ConditionField.DEVICE);
  condition.operator = Operator.EQ;
  condition.deviceId = deviceId;
  condition.deviceState = state;
  condition.value = 0;
  return condition;
}

function makeRule(id: string, name: string, trigger: string, priority: number, conditions: RuleCondition[],
  actions: RuleAction[]): Rule {
  let rule: Rule = {
    id: id,
    name: name,
    triggerType: trigger,
    timerInterval: 1,
    thresholdField: ConditionField.TEMPERATURE,
    thresholdOperator: Operator.GTE,
    thresholdValue: 0,
    conditions: conditions,
    actions: actions,
    enabled: true,
    priority: priority,
    note: 'test'
  };
  return rule;
}

function hasCode(result: ValidationResult, code: string): boolean {
  for (let i = 0; i < result.issues.length; i++) {
    if (result.issues[i].code === code) {
      return true;
    }
  }
  return false;
}

export default function testsuite() {
  describe('ConditionEvaluator', () => {
    it('normal_double_condition_hit', 0, () => {
      let conditions: RuleCondition[] = [
        cond('c1', ConditionField.TEMPERATURE, Operator.GT, 28),
        cond('c2', ConditionField.HUMIDITY, Operator.GT, 70)
      ];
      let warnings: string[] = [];
      let pass: boolean = evaluateConditions(conditions, env(30, 80, 800), defaultDevices(), warnings);
      expect(pass).assertTrue();
      expect(warnings.length).assertEqual(0);
    });

    it('normal_double_condition_miss_when_humidity_low', 0, () => {
      let conditions: RuleCondition[] = [
        cond('c1', ConditionField.TEMPERATURE, Operator.GT, 28),
        cond('c2', ConditionField.HUMIDITY, Operator.GT, 70)
      ];
      let warnings: string[] = [];
      let pass: boolean = evaluateConditions(conditions, env(30, 60, 800), defaultDevices(), warnings);
      expect(pass).assertFalse();
    });
  });

  describe('Simulator', () => {
    it('normal_single_tick_two_rules_three_actions', 0, () => {
      let rules: Rule[] = [
        makeRule('R01', '制冷', TriggerType.THRESHOLD, 8,
          [cond('c1', ConditionField.TEMPERATURE, Operator.GT, 28)],
          [
            createAction('a1', DeviceId.AC, DeviceState.COOL, 0),
            createAction('a2', DeviceId.FAN, DeviceState.HIGH, 0)
          ]),
        makeRule('R02', '开帘', TriggerType.TIMER, 5,
          [cond('c1', ConditionField.HUMIDITY, Operator.GTE, 10)],
          [createAction('a1', DeviceId.CURTAIN, DeviceState.OPEN, 0)])
      ];
      let sim: Simulator = new Simulator(defaultDevices(), env(30, 80, 800), 0, false);
      let result: TickResult = sim.step(rules, []);
      expect(result.record.matchedRuleIds.length).assertEqual(2);
      expect(result.record.executedActions.length).assertEqual(3);
      let ac: DeviceView | null = findDevice(result.devices, DeviceId.AC);
      let fan: DeviceView | null = findDevice(result.devices, DeviceId.FAN);
      let curtain: DeviceView | null = findDevice(result.devices, DeviceId.CURTAIN);
      expect(ac !== null).assertTrue();
      expect(fan !== null).assertTrue();
      expect(curtain !== null).assertTrue();
      if (ac !== null && fan !== null && curtain !== null) {
        expect(ac.state).assertEqual(DeviceState.COOL);
        expect(fan.state).assertEqual(DeviceState.HIGH);
        expect(curtain.state).assertEqual(DeviceState.OPEN);
      }
    });

    it('normal_delayed_action_executes_at_t_plus_2', 0, () => {
      let rules: Rule[] = [
        makeRule('R01', '延时开灯', TriggerType.TIMER, 5,
          [cond('c1', ConditionField.TEMPERATURE, Operator.GTE, 0)],
          [createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.ON, 2)])
      ];
      let sim: Simulator = new Simulator(defaultDevices(), env(26, 50, 800), 0, false);
      let first: TickResult = sim.step(rules, []);
      expect(first.devices[0].state).assertEqual(DeviceState.DIM);
      expect(first.record.pendingCount).assertEqual(1);
      let second: TickResult = sim.step(rules, []);
      expect(second.devices[0].state).assertEqual(DeviceState.DIM);
      expect(second.record.pendingCount).assertEqual(2);
      let third: TickResult = sim.step(rules, []);
      expect(third.devices[0].state).assertEqual(DeviceState.ON);
      expect(third.record.executedActions.length).assertEqual(1);
    });

    it('boundary_environment_clamp_and_drift', 0, () => {
      expect(clamp(45, 10, 40)).assertEqual(40);
      expect(clamp(-5, 0, 2000)).assertEqual(0);
      expect(clamp(95, 20, 95)).assertEqual(95);
      let next: Environment = driftEnvironment(env(40, 50, 10));
      expect(next.temperature).assertEqual(40);
      expect(next.illuminance).assertEqual(0);
      expect(next.humidity).assertEqual(50);
    });

    it('boundary_same_tick_queue_fifo', 0, () => {
      let rule: Rule = makeRule('R01', '队列', TriggerType.TIMER, 5, [],
        [
          createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.ON, 0),
          createAction('a2', DeviceId.FAN, DeviceState.LOW, 0),
          createAction('a3', DeviceId.CURTAIN, DeviceState.HALF, 0)
        ]);
      let queue: ActionQueue = new ActionQueue();
      queue.enqueue(rule, rule.actions[0], 0, 1, DeviceState.OFF);
      queue.enqueue(rule, rule.actions[1], 1, 1, DeviceState.OFF);
      queue.enqueue(rule, rule.actions[2], 2, 1, DeviceState.OFF);
      let due: QueuedAction[] = queue.due(1);
      expect(due.length).assertEqual(3);
      expect(due[0].actionId).assertEqual('a1');
      expect(due[1].actionId).assertEqual('a2');
      expect(due[2].actionId).assertEqual('a3');
      expect(queue.size()).assertEqual(3);
    });

    it('abnormal_unknown_device_condition_skipped_with_warning', 0, () => {
      let rule: Rule = makeRule('R01', '幽灵设备', TriggerType.THRESHOLD, 5,
        [deviceCond('c1', 'GHOST_DEVICE', DeviceState.ON)],
        [createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.ON, 0)]);
      let result: MatchResult = matchRules([rule], 1, env(30, 80, 800), defaultDevices(), []);
      expect(result.matches.length).assertEqual(0);
      expect(result.warnings.length > 0).assertTrue();
    });

    it('normal_arbitration_priority_winner_and_suppressed', 0, () => {
      let rules: Rule[] = [
        makeRule('R01', '低优先级', TriggerType.TIMER, 3, [],
          [createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.DIM, 0)]),
        makeRule('R02', '高优先级', TriggerType.TIMER, 9, [],
          [createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.ON, 0)])
      ];
      let sim: Simulator = new Simulator(defaultDevices(), env(26, 50, 800), 0, false);
      let result: TickResult = sim.step(rules, []);
      expect(result.record.conflicts.length).assertEqual(1);
      expect(result.record.suppressedActions.length).assertEqual(1);
      expect(result.record.suppressedActions[0].ruleId).assertEqual('R01');
      expect(result.record.suppressedActions[0].status).assertEqual(ActionStatus.SUPPRESSED);
      expect(result.record.conflicts[0].winnerRuleId).assertEqual('R02');
      expect(result.devices[0].state).assertEqual(DeviceState.ON);
    });

    it('normal_arbitration_tie_smaller_rule_number_wins', 0, () => {
      let rules: Rule[] = [
        makeRule('R10', '编号大', TriggerType.TIMER, 5, [],
          [createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.ON, 0)]),
        makeRule('R02', '编号小', TriggerType.TIMER, 5, [],
          [createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.DIM, 0)])
      ];
      let sim: Simulator = new Simulator(defaultDevices(), env(26, 50, 800), 0, false);
      let result: TickResult = sim.step(rules, []);
      expect(result.record.conflicts.length).assertEqual(1);
      expect(result.record.conflicts[0].winnerRuleId).assertEqual('R02');
      expect(result.devices[0].state).assertEqual(DeviceState.DIM);
    });

    it('normal_timer_and_manual_trigger', 0, () => {
      let timerRule: Rule = makeRule('R01', '每2t', TriggerType.TIMER, 5, [],
        [createAction('a1', DeviceId.FAN, DeviceState.LOW, 0)]);
      timerRule.timerInterval = 2;
      let manualRule: Rule = makeRule('R02', '手动', TriggerType.MANUAL, 5, [],
        [createAction('a1', DeviceId.CURTAIN, DeviceState.OPEN, 0)]);
      let tickOne: MatchResult = matchRules([timerRule, manualRule], 1, env(26, 50, 800), defaultDevices(), ['R02']);
      expect(tickOne.matches.length).assertEqual(1);
      expect(tickOne.matches[0].rule.id).assertEqual('R02');
      let tickTwo: MatchResult = matchRules([timerRule, manualRule], 2, env(26, 50, 800), defaultDevices(), []);
      expect(tickTwo.matches.length).assertEqual(1);
      expect(tickTwo.matches[0].rule.id).assertEqual('R01');
    });
  });

  describe('RunLog', () => {
    it('boundary_run_log_fifo_limit_20', 0, () => {
      let runs: SimulationRun[] = [];
      for (let i = 1; i <= 21; i++) {
        let run: SimulationRun = createEmptyRun(i, '2026-11-28T21:00:' + i.toString());
        run.id = 'RUN-' + i.toString();
        runs = upsertRun(runs, run, 20);
      }
      expect(runs.length).assertEqual(20);
      expect(runs[0].id).assertEqual('RUN-21');
      expect(runs[19].id).assertEqual('RUN-2');
    });
  });

  describe('RuleValidator', () => {
    it('abnormal_duplicate_device_action_rejected', 0, () => {
      let rule: Rule = makeRule('R01', '重复动作', TriggerType.TIMER, 5,
        [cond('c1', ConditionField.TEMPERATURE, Operator.GTE, 20)],
        [
          createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.DIM, 0),
          createAction('a2', DeviceId.MAIN_LIGHT, DeviceState.ON, 0)
        ]);
      let result: ValidationResult = validateRule(rule);
      expect(result.valid).assertFalse();
      expect(hasCode(result, ERR_DUPLICATE_DEVICE_ACTION)).assertTrue();
    });
  });

  describe('StateCodec', () => {
    it('abnormal_corrupted_json_falls_back_to_demo', 0, () => {
      let decoded = decodeState('{"version":1, broken json');
      expect(decoded.ok).assertFalse();
      expect(decoded.error).assertEqual('JSON_PARSE_ERROR');
      expect(decoded.state.rules.length >= 6).assertTrue();
      expect(decoded.state.devices.length).assertEqual(4);
    });
  });
}
