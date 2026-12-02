/**
 * 仓储接口：页面只依赖这个接口，Preferences 实现可在 Previewer / 单测中被内存实现替换。
 */
import { common } from '@kit.AbilityKit';
import { PersistedState } from '../model/Simulation';

export interface IAppRepository {
  init(context: common.Context): Promise<void>;
  load(): Promise<PersistedState>;
  save(state: PersistedState): Promise<void>;
  clear(): Promise<void>;
}
