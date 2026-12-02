/**
 * 应用级单例：负责仓储装配、冷启动恢复、跨页面共享状态与会话生命周期。
 * 页面统一通过 AppContext.shared() 读写数据，避免每个页面各持一份副本。
 */
import { common } from '@kit.AbilityKit';
import { PersistedState, AppSettings, SimulationRun, cloneState } from '../model/Simulation';
import { Rule, cloneRule, cloneRules, findRule } from '../model/Rule';
import { Snapshot, cloneSnapshot } from '../model/Snapshot';
import { DeviceView, cloneDevices } from '../model/Device';
import { Environment, cloneEnvironment } from '../model/Types';
import { createState } from '../repository/DemoSeed';
import { IAppRepository } from '../repository/IAppRepository';
import { PreferencesAppRepository } from '../repository/PreferencesAppRepository';
import { InMemoryAppRepository } from '../repository/InMemoryAppRepository';
import { upsertRun } from '../engine/RunLog';
import { TickResult } from '../engine/Simulator';
import { ConsoleViewModel, nowStamp } from './ConsoleViewModel';

export class AppContext {
  private static instance: AppContext = new AppContext();
  private repository: IAppRepository = new PreferencesAppRepository();
  private fallbackRepository: IAppRepository = new InMemoryAppRepository();
  private loaded: boolean = false;
  private loading: boolean = false;
  private usingFallback: boolean = false;
  private storageError: string = '';
  state: PersistedState = createState();
  consoleVm: ConsoleViewModel = new ConsoleViewModel(this.state);

  static shared(): AppContext {
    return AppContext.instance;
  }

  async ensureLoaded(context: common.Context): Promise<void> {
    if (this.loaded || this.loading) {
      return;
    }
    this.loading = true;
    try {
      await this.repository.init(context);
      let loadedState: PersistedState = await this.repository.load();
      if (loadedState.rules.length === 0) {
        loadedState = createState();
        await this.repository.save(loadedState);
      }
      this.state = loadedState;
      this.consoleVm = new ConsoleViewModel(this.state);
      if (this.repository instanceof PreferencesAppRepository) {
        let prefs: PreferencesAppRepository = this.repository as PreferencesAppRepository;
        if (prefs.getLastError().length > 0) {
          this.storageError = prefs.getLastError();
        }
      }
    } catch (error) {
      this.usingFallback = true;
      this.storageError = 'PREFERENCES_UNAVAILABLE';
      try {
        await this.fallbackRepository.init(context);
      } catch (inner) {
        this.storageError = 'STORAGE_UNAVAILABLE';
      }
      this.repository = this.fallbackRepository;
      this.state = createState();
      this.consoleVm = new ConsoleViewModel(this.state);
    }
    this.loaded = true;
    this.loading = false;
  }

  storageLabel(): string {
    if (this.usingFallback) {
      return '内存兜底';
    }
    return 'Preferences';
  }

  getStorageError(): string {
    return this.storageError;
  }

  async save(): Promise<void> {
    try {
      await this.repository.save(this.state);
    } catch (error) {
      this.storageError = 'SAVE_FAILED';
    }
  }

  async stepConsole(manualRuleIds: string[]): Promise<TickResult> {
    let result: TickResult = this.consoleVm.step(this.state.rules, manualRuleIds);
    this.state.tick = result.tick;
    this.state.environment = cloneEnvironment(result.environment);
    this.state.devices = cloneDevices(result.devices);
    let run = this.consoleVm.getActiveRun();
    if (run !== null) {
      this.state.runs = upsertRun(this.state.runs, run, this.state.settings.logLimit);
    }
    await this.save();
    return result;
  }

  async resetConsole(): Promise<void> {
    let finished = this.consoleVm.finalize();
    if (finished !== null) {
      this.state.runs = upsertRun(this.state.runs, finished, this.state.settings.logLimit);
    }
    this.consoleVm.reset();
    this.state.tick = 0;
    this.state.environment = cloneEnvironment(this.consoleVm.getEnvironment());
    this.state.devices = cloneDevices(this.consoleVm.getDevices());
    await this.save();
  }

  updateEnvironment(environment: Environment): void {
    this.state.environment = cloneEnvironment(environment);
    this.consoleVm.setEnvironment(environment);
  }

  async updateSettings(settings: AppSettings): Promise<void> {
    this.state.settings = {
      autoRunIntervalMs: settings.autoRunIntervalMs,
      driftEnabled: settings.driftEnabled,
      logLimit: settings.logLimit
    };
    let trimmedRuns: SimulationRun[] = [];
    for (let i = 0; i < this.state.runs.length && i < settings.logLimit; i++) {
      trimmedRuns.push(this.state.runs[i]);
    }
    this.state.runs = trimmedRuns;
    this.consoleVm.setDriftEnabled(settings.driftEnabled);
    await this.save();
  }

  async saveRule(rule: Rule): Promise<void> {
    let copy: Rule = cloneRule(rule);
    let rules: Rule[] = cloneRules(this.state.rules);
    let replaced: boolean = false;
    for (let i = 0; i < rules.length; i++) {
      if (rules[i].id === copy.id) {
        rules[i] = copy;
        replaced = true;
        break;
      }
    }
    if (!replaced) {
      rules.unshift(copy);
    }
    this.state.rules = rules;
    await this.save();
  }

  async deleteRule(ruleId: string): Promise<void> {
    let rules: Rule[] = [];
    for (let i = 0; i < this.state.rules.length; i++) {
      if (this.state.rules[i].id !== ruleId) {
        rules.push(cloneRule(this.state.rules[i]));
      }
    }
    this.state.rules = rules;
    await this.save();
  }

  async toggleRule(ruleId: string): Promise<void> {
    let rules: Rule[] = cloneRules(this.state.rules);
    let rule: Rule | null = findRule(rules, ruleId);
    if (rule !== null) {
      rule.enabled = !rule.enabled;
    }
    this.state.rules = rules;
    await this.save();
  }

  async changePriority(ruleId: string, delta: number): Promise<void> {
    let rules: Rule[] = cloneRules(this.state.rules);
    let rule: Rule | null = findRule(rules, ruleId);
    if (rule !== null) {
      let next: number = rule.priority + delta;
      if (next < 0) {
        next = 0;
      }
      if (next > 9) {
        next = 9;
      }
      rule.priority = next;
    }
    this.state.rules = rules;
    await this.save();
  }

  async saveSnapshot(name: string): Promise<boolean> {
    let trimmed: string = name.trim();
    if (trimmed.length === 0) {
      return false;
    }
    let snapshot: Snapshot = {
      id: 'S' + Date.now().toString(),
      name: trimmed,
      createdAt: nowStamp(),
      tick: this.state.tick,
      environment: cloneEnvironment(this.state.environment),
      devices: cloneDevices(this.state.devices),
      rules: cloneRules(this.state.rules)
    };
    let snapshots: Snapshot[] = [snapshot];
    for (let i = 0; i < this.state.snapshots.length; i++) {
      snapshots.push(cloneSnapshot(this.state.snapshots[i]));
    }
    this.state.snapshots = snapshots;
    await this.save();
    return true;
  }

  async loadSnapshot(snapshotId: string): Promise<boolean> {
    let target: Snapshot | null = null;
    for (let i = 0; i < this.state.snapshots.length; i++) {
      if (this.state.snapshots[i].id === snapshotId) {
        target = this.state.snapshots[i];
        break;
      }
    }
    if (target === null) {
      return false;
    }
    let finished = this.consoleVm.finalize();
    if (finished !== null) {
      this.state.runs = upsertRun(this.state.runs, finished, this.state.settings.logLimit);
    }
    this.state.environment = cloneEnvironment(target.environment);
    this.state.devices = cloneDevices(target.devices);
    this.state.rules = cloneRules(target.rules);
    this.consoleVm = new ConsoleViewModel(this.state);
    await this.save();
    return true;
  }

  async deleteSnapshot(snapshotId: string): Promise<void> {
    let snapshots: Snapshot[] = [];
    for (let i = 0; i < this.state.snapshots.length; i++) {
      if (this.state.snapshots[i].id !== snapshotId) {
        snapshots.push(cloneSnapshot(this.state.snapshots[i]));
      }
    }
    this.state.snapshots = snapshots;
    await this.save();
  }

  async clearAllData(): Promise<void> {
    try {
      await this.repository.clear();
    } catch (error) {
      this.storageError = 'CLEAR_FAILED';
    }
    this.state = createState();
    this.consoleVm = new ConsoleViewModel(this.state);
    await this.save();
  }

  snapshotState(): PersistedState {
    return cloneState(this.state);
  }
}
