/**
 * 场景快照：环境 + 设备 + 规则集的整体副本。
 */
import { DeviceView, cloneDevice } from './Device';
import { Environment, cloneEnvironment, deviceName, stateLabel } from './Types';
import { Rule, cloneRule } from './Rule';

export interface Snapshot {
  id: string;
  name: string;
  createdAt: string;
  tick: number;
  environment: Environment;
  devices: DeviceView[];
  rules: Rule[];
}

export function cloneSnapshot(snapshot: Snapshot): Snapshot {
  let devices: DeviceView[] = [];
  for (let i = 0; i < snapshot.devices.length; i++) {
    devices.push(cloneDevice(snapshot.devices[i]));
  }
  let rules: Rule[] = [];
  for (let i = 0; i < snapshot.rules.length; i++) {
    rules.push(cloneRule(snapshot.rules[i]));
  }
  let copy: Snapshot = {
    id: snapshot.id,
    name: snapshot.name,
    createdAt: snapshot.createdAt,
    tick: snapshot.tick,
    environment: cloneEnvironment(snapshot.environment),
    devices: devices,
    rules: rules
  };
  return copy;
}

export function snapshotDeviceSummary(snapshot: Snapshot): string {
  let text: string = '';
  for (let i = 0; i < snapshot.devices.length; i++) {
    if (i > 0) {
      text = text + ' · ';
    }
    text = text + deviceName(snapshot.devices[i].id) + ' ' + stateLabel(snapshot.devices[i].state);
  }
  return text;
}
