/**
 * 设备快照模型。设备状态是“当前值 + 最近一次动作来源”，用于控制台卡片与时间轴泳道。
 */
import { DeviceId, DeviceState, deviceAccent, deviceName, firstStateForDevice } from './Types';

export interface DeviceView {
  id: string;
  name: string;
  state: string;
  accent: string;
  lastRuleId: string;
  lastRuleName: string;
  lastChangeTick: number;
}

export function createDevice(id: string): DeviceView {
  let device: DeviceView = {
    id: id,
    name: deviceName(id),
    state: firstStateForDevice(id),
    accent: deviceAccent(id),
    lastRuleId: '',
    lastRuleName: '初始状态',
    lastChangeTick: 0
  };
  return device;
}

export function cloneDevice(device: DeviceView): DeviceView {
  let copy: DeviceView = {
    id: device.id,
    name: device.name,
    state: device.state,
    accent: device.accent,
    lastRuleId: device.lastRuleId,
    lastRuleName: device.lastRuleName,
    lastChangeTick: device.lastChangeTick
  };
  return copy;
}

export function cloneDevices(devices: DeviceView[]): DeviceView[] {
  let result: DeviceView[] = [];
  for (let i = 0; i < devices.length; i++) {
    result.push(cloneDevice(devices[i]));
  }
  return result;
}

export function defaultDevices(): DeviceView[] {
  let light: DeviceView = createDevice(DeviceId.MAIN_LIGHT);
  light.state = DeviceState.DIM;
  let fan: DeviceView = createDevice(DeviceId.FAN);
  fan.state = DeviceState.OFF;
  let ac: DeviceView = createDevice(DeviceId.AC);
  ac.state = DeviceState.OFF;
  let curtain: DeviceView = createDevice(DeviceId.CURTAIN);
  curtain.state = DeviceState.HALF;
  let result: DeviceView[] = [light, fan, ac, curtain];
  return result;
}

export function seedDevices(): DeviceView[] {
  let light: DeviceView = createDevice(DeviceId.MAIN_LIGHT);
  light.state = DeviceState.ON;
  light.lastRuleName = '初始场景';
  let fan: DeviceView = createDevice(DeviceId.FAN);
  fan.state = DeviceState.LOW;
  fan.lastRuleName = '初始场景';
  let ac: DeviceView = createDevice(DeviceId.AC);
  ac.state = DeviceState.COOL;
  ac.lastRuleName = '酷暑夜';
  let curtain: DeviceView = createDevice(DeviceId.CURTAIN);
  curtain.state = DeviceState.HALF;
  curtain.lastRuleName = '初始场景';
  let result: DeviceView[] = [light, fan, ac, curtain];
  return result;
}

export function findDevice(devices: DeviceView[], id: string): DeviceView | null {
  for (let i = 0; i < devices.length; i++) {
    if (devices[i].id === id) {
      return devices[i];
    }
  }
  return null;
}
