/**
 * Preferences 仓储：@kit.ArkData 持久化，冷启动恢复设备 / 环境 / 规则 / 快照 / tick / 运行记录。
 */
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { PersistedState } from '../model/Simulation';
import { createState } from './DemoSeed';
import { IAppRepository } from './IAppRepository';
import { decodeState, encodeState } from './StateCodec';

const STORE_NAME: string = 'rhythm_store';
const STATE_KEY: string = 'rhythm_state_v1';

export class PreferencesAppRepository implements IAppRepository {
  private store: preferences.Preferences | null = null;
  private lastError: string = '';

  async init(context: common.Context): Promise<void> {
    try {
      this.store = await preferences.getPreferences(context, STORE_NAME);
      this.lastError = '';
    } catch (error) {
      this.store = null;
      this.lastError = 'PREFERENCES_INIT_FAILED';
    }
  }

  getLastError(): string {
    return this.lastError;
  }

  async load(): Promise<PersistedState> {
    if (this.store === null) {
      return createState();
    }
    try {
      let value: preferences.ValueType = await this.store.get(STATE_KEY, '');
      let raw: string = value as string;
      let decoded = decodeState(raw);
      if (!decoded.ok) {
        this.lastError = decoded.error;
      }
      return decoded.state;
    } catch (error) {
      this.lastError = 'PREFERENCES_LOAD_FAILED';
      return createState();
    }
  }

  async save(state: PersistedState): Promise<void> {
    if (this.store === null) {
      return;
    }
    try {
      let raw: string = encodeState(state);
      await this.store.put(STATE_KEY, raw);
      await this.store.flush();
    } catch (error) {
      this.lastError = 'PREFERENCES_SAVE_FAILED';
    }
  }

  async clear(): Promise<void> {
    if (this.store === null) {
      return;
    }
    try {
      await this.store.delete(STATE_KEY);
      await this.store.flush();
    } catch (error) {
      this.lastError = 'PREFERENCES_CLEAR_FAILED';
    }
  }
}
