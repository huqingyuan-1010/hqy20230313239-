/**
 * 内置示例数据：8 条规则、2 组场景快照，并用真实 Simulator 预跑 10 个 tick，
 * 让控制台 / 时间轴 / 冲突矩阵首次打开就有可复盘的数据。
 * 纯数据与纯逻辑，不依赖系统能力。
 */
import { DeviceView, seedDevices, defaultDevices } from '../model/Device';
import {
  ConditionField,
  DeviceId,
  DeviceState,
  Environment,
  Operator,
  TriggerType,
  cloneEnvironment,
  defaultEnvironment,
  seedEnvironment
} from '../model/Types';
import {
  Rule,
  RuleAction,
  RuleCondition,
  cloneRules,
  createAction,
  createCondition
} from '../model/Rule';
import {
  PersistedState,
  SimulationRun,
  cloneActionList,
  createEmptyRun
} from '../model/Simulation';
import { Snapshot } from '../model/Snapshot';
import { Simulator, TickResult } from '../engine/Simulator';
import { buildSummary, recalcRun } from '../engine/RunLog';

function numericCondition(id: string, field: string, operator: string, value: number): RuleCondition {
  let condition: RuleCondition = createCondition(id, field);
  condition.operator = operator;
  condition.value = value;
  condition.deviceId = '';
  condition.deviceState = '';
  return condition;
}

function deviceCondition(id: string, deviceId: string, state: string): RuleCondition {
  let condition: RuleCondition = createCondition(id, ConditionField.DEVICE);
  condition.operator = Operator.EQ;
  condition.deviceId = deviceId;
  condition.deviceState = state;
  condition.value = 0;
  return condition;
}

function buildRule(id: string, name: string, trigger: string, timerInterval: number, thresholdField: string,
  thresholdOperator: string, thresholdValue: number, conditions: RuleCondition[], actions: RuleAction[],
  priority: number, note: string): Rule {
  let rule: Rule = {
    id: id,
    name: name,
    triggerType: trigger,
    timerInterval: timerInterval,
    thresholdField: thresholdField,
    thresholdOperator: thresholdOperator,
    thresholdValue: thresholdValue,
    conditions: conditions,
    actions: actions,
    enabled: true,
    priority: priority,
    note: note
  };
  return rule;
}

export function createRules(): Rule[] {
  let rules: Rule[] = [];
  rules.push(buildRule('R01', '晚安模式', TriggerType.TIMER, 4, ConditionField.TEMPERATURE, Operator.GT, 28,
    [numericCondition('c1', ConditionField.ILLUMINANCE, Operator.LTE, 800)],
    [
      createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.DIM, 0),
      createAction('a2', DeviceId.CURTAIN, DeviceState.CLOSED, 0),
      createAction('a3', DeviceId.FAN, DeviceState.LOW, 2)
    ], 6, '入夜后把主灯调暗、窗帘闭合，并让风扇低速换气'));
  rules.push(buildRule('R02', '酷暑降温', TriggerType.THRESHOLD, 4, ConditionField.TEMPERATURE, Operator.GT, 28,
    [
      numericCondition('c1', ConditionField.HUMIDITY, Operator.GTE, 70),
      numericCondition('c2', ConditionField.ILLUMINANCE, Operator.LTE, 1500)
    ],
    [
      createAction('a1', DeviceId.AC, DeviceState.COOL, 0),
      createAction('a2', DeviceId.FAN, DeviceState.HIGH, 1)
    ], 8, '高温高湿时空调制冷，1 tick 后风扇跟进高速'));
  rules.push(buildRule('R03', '干燥通风', TriggerType.THRESHOLD, 4, ConditionField.HUMIDITY, Operator.LT, 35,
    [
      numericCondition('c1', ConditionField.TEMPERATURE, Operator.GTE, 20),
      numericCondition('c2', ConditionField.ILLUMINANCE, Operator.LTE, 1600)
    ],
    [createAction('a1', DeviceId.FAN, DeviceState.LOW, 0)], 3, '湿度低于 35% 且温度不低于 20℃ 时低速通风'));
  rules.push(buildRule('R04', '晨光唤醒', TriggerType.TIMER, 4, ConditionField.ILLUMINANCE, Operator.GT, 600,
    [numericCondition('c1', ConditionField.ILLUMINANCE, Operator.GTE, 600)],
    [
      createAction('a1', DeviceId.CURTAIN, DeviceState.OPEN, 0),
      createAction('a2', DeviceId.MAIN_LIGHT, DeviceState.OFF, 1)
    ], 5, '光照充足时拉开窗帘，并在 1 tick 后关灯'));
  rules.push(buildRule('R05', '一键离寝', TriggerType.MANUAL, 4, ConditionField.TEMPERATURE, Operator.GT, 28,
    [numericCondition('c1', ConditionField.TEMPERATURE, Operator.GTE, 10)],
    [
      createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.OFF, 0),
      createAction('a2', DeviceId.CURTAIN, DeviceState.CLOSED, 1),
      createAction('a3', DeviceId.AC, DeviceState.OFF, 2)
    ], 7, '手动确认离寝：关灯、关窗帘、延时关空调'));
  rules.push(buildRule('R06', '强光遮阳', TriggerType.THRESHOLD, 4, ConditionField.ILLUMINANCE, Operator.GT, 1500,
    [
      numericCondition('c1', ConditionField.TEMPERATURE, Operator.GT, 26),
      numericCondition('c2', ConditionField.HUMIDITY, Operator.GT, 30)
    ],
    [createAction('a1', DeviceId.CURTAIN, DeviceState.HALF, 0)], 4, '强光且高温时把窗帘放至半开，兼顾采光与隔热'));
  rules.push(buildRule('R07', '夜间通风', TriggerType.THRESHOLD, 4, ConditionField.TEMPERATURE, Operator.GT, 30,
    [numericCondition('c1', ConditionField.HUMIDITY, Operator.LT, 60)],
    [createAction('a1', DeviceId.FAN, DeviceState.HIGH, 0)], 2, '闷热干燥的夜间开启高速通风'));
  rules.push(buildRule('R08', '影院时光', TriggerType.MANUAL, 4, ConditionField.TEMPERATURE, Operator.GT, 28,
    [numericCondition('c1', ConditionField.ILLUMINANCE, Operator.LTE, 800)],
    [
      createAction('a1', DeviceId.MAIN_LIGHT, DeviceState.DIM, 0),
      createAction('a2', DeviceId.CURTAIN, DeviceState.CLOSED, 0),
      createAction('a3', DeviceId.AC, DeviceState.COOL, 1)
    ], 9, '手动进入观影模式：灯光调暗、窗帘闭合、空调延时制冷'));
  return rules;
}

function snapshotDevices(light: string, fan: string, ac: string, curtain: string): DeviceView[] {
  let devices: DeviceView[] = seedDevices();
  devices[0].state = light;
  devices[1].state = fan;
  devices[2].state = ac;
  devices[3].state = curtain;
  return devices;
}

export function createSnapshots(rules: Rule[]): Snapshot[] {
  let result: Snapshot[] = [];
  let hotEnv: Environment = {
    temperature: 32,
    humidity: 78,
    illuminance: 120
  };
  let hot: Snapshot = {
    id: 'S01',
    name: '酷暑夜',
    createdAt: '2026-11-28 21:30',
    tick: 10,
    environment: hotEnv,
    devices: snapshotDevices(DeviceState.ON, DeviceState.HIGH, DeviceState.COOL, DeviceState.HALF),
    rules: cloneRules(rules)
  };
  let morningEnv: Environment = {
    temperature: 18,
    humidity: 45,
    illuminance: 900
  };
  let morning: Snapshot = {
    id: 'S02',
    name: '考试周清晨',
    createdAt: '2026-11-29 07:10',
    tick: 10,
    environment: morningEnv,
    devices: snapshotDevices(DeviceState.OFF, DeviceState.OFF, DeviceState.OFF, DeviceState.OPEN),
    rules: cloneRules(rules)
  };
  result.push(hot);
  result.push(morning);
  return result;
}

export function createDemoRun(rules: Rule[], devices: DeviceView[], environment: Environment): SimulationRun {
  let simulator: Simulator = new Simulator(devices, environment, 0, true);
  let run: SimulationRun = createEmptyRun(1, '2026-11-28T21:32:00');
  for (let i = 0; i < 10; i++) {
    let result: TickResult = simulator.step(rules, []);
    run.records.push(result.record);
  }
  run = recalcRun(run);
  run.finishedAt = '2026-11-28T21:40:00';
  run.summary = buildSummary(run);
  run.finalQueue = cloneActionList(simulator.pendingExecutions());
  return run;
}

export function createState(): PersistedState {
  let rules: Rule[] = createRules();
  let environment: Environment = seedEnvironment();
  let devices: DeviceView[] = seedDevices();
  let run: SimulationRun = createDemoRun(rules, devices, environment);
  // 用预跑结束后的环境 / 设备作为控制台的当前快照，保证与时间轴最后一条记录一致。
  let runSimulator: Simulator = new Simulator(devices, environment, 0, true);
  for (let i = 0; i < 10; i++) {
    runSimulator.step(rules, []);
  }
  let state: PersistedState = {
    version: 1,
    tick: runSimulator.getTick(),
    environment: runSimulator.getEnvironment(),
    devices: runSimulator.getDevices(),
    rules: rules,
    snapshots: createSnapshots(rules),
    runs: [run],
    settings: {
      autoRunIntervalMs: 800,
      driftEnabled: true,
      logLimit: 20
    }
  };
  return state;
}

export function fallbackState(): PersistedState {
  return createState();
}

export function baseEnvironment(): Environment {
  return defaultEnvironment();
}
