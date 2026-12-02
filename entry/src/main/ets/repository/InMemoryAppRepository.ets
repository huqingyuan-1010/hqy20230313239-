/**
 * 内存仓储：Previewer 无法使用 Preferences 时的兜底，也便于跨页面共享同一份状态。
 */
import { common } from '@kit.AbilityKit';
import { PersistedState, cloneState } from '../model/Simulation';
import { createState } from './DemoSeed';
import { IAppRepository } from './IAppRepository';

export class InMemoryAppRepository implements IAppRepository {
  private state: PersistedState = createState();

  async init(context: common.Context): Promise<void> {
    // 内存实现无需初始化。
  }

  async load(): Promise<PersistedState> {
    return cloneState(this.state);
  }

  async save(state: PersistedState): Promise<void> {
    this.state = cloneState(state);
  }

  async clear(): Promise<void> {
    this.state = createState();
  }
}
