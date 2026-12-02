# 《律动 Rhythm》报告素材

> 本文档按 `_harmony_tools/README.md` 第 5 节 17 项组织。所有文件路径、方法名、行号、测试名和 commit 哈希均取自当前工程真实代码与真实 git 历史。

## 1. 项目简介（400–600 字）

《律动 Rhythm》是一款面向宿舍场景的 HarmonyOS 本地仿真应用，副标题是“带仿真时钟的宿舍自动化编排台”。它解决的不是“如何写一条 if 判断”，而是“多条自动化规则同时存在时，如何观察它们在一个持续运行的时间轴上如何命中、排队、争用设备、被仲裁，以及如何复盘”。用户可以在 8 个独立页面中完成规则编排、仿真推进、冲突查看、时间轴复盘、场景快照保存与冷启动恢复。

应用包含 4 类虚拟设备（主灯、风扇、空调、窗帘，每类 3 个状态）和 3 项环境指标（温度、湿度、光照）。用户用“触发器 → 条件组 → 动作序列”三段式语法编写规则：触发器支持每 N tick 的定时、环境越限的阈值、以及控制台手动执行；条件组支持 1–2 条 AND 条件；动作支持 0–5 tick 延时。控制台提供单步、连续运行与重置三种时钟控制。每推进一个 tick，系统严格按照“采样环境 → 匹配规则 → 生成候选动作 → 冲突仲裁 → 入队 → 执行到期动作 → 更新设备”七阶段运行，环境可以按“温度 +0.2℃ / 光照 −30lx”持续漂移。

当同一设备在同一个 tick 收到多个动作时，系统按“优先级高者胜 → 同优先级规则编号小者胜 → 动作序号小者胜”仲裁，赢家执行，输家以 `SUPPRESSED` 状态留痕并写明 reason。时间轴用 4 条设备泳道绘制甘特图，冲突矩阵用“设备 × tick”网格展示竞争动作数。规则、设备、环境、当前 tick、快照与最近 20 条运行记录通过 Preferences 持久化，冷启动先恢复再渲染。项目代码按 model / engine / repository / viewmodel / components / pages 分层，引擎为纯函数，13 条 Hypium 单元测试真实执行通过。

## 2. 需求完成情况

| 功能 | 用户怎么操作 | 出现什么结果 | 状态 |
|---|---|---|---|
| 4 类设备 × 3 状态 | 打开控制台查看设备矩阵 | 主灯 OFF/DIM/ON、风扇 OFF/LOW/HIGH、空调 OFF/COOL/HEAT、窗帘 CLOSED/HALF/OPEN，状态大字与状态码同时显示 | 完成 |
| 设备卡追溯 | 观察每张设备卡底部 | 显示最近动作来源规则名称与最后变更 tick，例如“来源 酷暑降温 t10” | 完成 |
| 三项环境手动调节 | 拖动控制台温度/湿度/光照滑杆 | 数值实时更新并钳制在 10–40℃ / 20–95%RH / 0–2000lx；写入 state 并持久化 | 完成 |
| 环境漂移 | 设置页打开“每 tick 自动漂移” | 下一 tick 温度 +0.2℃、光照 −30lx、湿度不变；关闭后数值保持 | 完成 |
| 8 条预置规则 | 打开规则列表 | 2 条定时、4 条阈值、2 条手动；其中 R02/R03/R06 为双条件 | 完成 |
| 新增/编辑规则 | 规则列表右上角“新建”或卡片“编辑” | 进入三段式表单，可切换触发器、增删条件/动作、设置延时，保存后列表即时更新 | 完成 |
| 表单校验 | 清空名称或制造重复设备动作后保存 | 页面显示中文提示与稳定错误码（如 `ERR_DUPLICATE_DEVICE_ACTION`），不写入仓储 | 完成 |
| 启用/停用 | 点击规则卡右上角开关 | 开关状态、卡片透明度和“运行中/已停用”文本同步变化，停用规则不再参与匹配 | 完成 |
| 调整优先级 | 点击规则卡 `-` / `+` | priority 在 0–9 内变化，徽标数字与排序权重立即更新 | 完成 |
| 单步时钟 | 点击控制台“单步 +1” | tick +1，七阶段 phases 更新，设备/队列/命中规则变化，状态栏显示本 tick 执行与冲突数 | 完成 |
| 连续运行 | 点击“连续运行” | 每 800ms 自动 +1 tick；按钮变为“暂停运行”；离开页面自动 clearInterval | 完成 |
| 重置 | 点击“重置” | 当前会话 finalize 后归档；tick 归零、设备回默认、队列清空，规则/快照保留 | 完成 |
| 延时动作 | 编辑一个延时 2 tick 的动作并运行 | 动作先进入队列（琥珀色 PENDING），t+2 才执行并改变设备 | 完成 |
| 冲突仲裁 | 加载酷暑夜并推进到 t4 | 窗帘同时收到 R01 闭合与 R04 全开，R01 优先级 6 > 5 胜出；R04 动作 SUPPRESSED 并显示 reason | 完成 |
| 时间轴甘特图 | 打开时间轴页 | 4 条设备泳道、横向 tick 刻度、执行/延时/抑制色块、冲突格暗红底；点击色块显示详情 | 完成 |
| 冲突矩阵 | 打开冲突矩阵页 | 4 行设备 × 最近 10 tick，冲突格红底显示候选数；点击后显示赢家与被抑制动作 | 完成 |
| 2 组场景快照 | 打开场景快照页 | 「酷暑夜」与「考试周清晨」两张预置卡，显示环境、设备摘要、规则数、保存时间 | 完成 |
| 保存/加载/删除快照 | 底部输入名称保存；卡片加载或删除 | 保存即入列表；加载前显示覆盖确认；删除前显示二次确认 | 完成 |
| Preferences 持久化 | 修改任意规则/环境/设置后关闭再打开 | 冷启动从 `rhythm_store / rhythm_state_v1` 恢复；运行记录上限 20 FIFO | 完成 |
| 数据损坏回落 | 仓储读到空串/坏 JSON | `StateCodec.decodeState` 返回 `DemoSeed.createState()`，页面不崩溃 | 完成 |
| 8 个独立页面 | Previewer `-url pages/Xxx` 或应用内路由 | 每页有标题区、内容区与底部操作/说明，直接打开有数据 | 完成 |

## 3. 整体架构

### 3.1 分层

- **model**：`Types.ets`、`Device.ets`、`Rule.ets`、`Simulation.ets`、`Snapshot.ets`。只含枚举、interface、纯函数，不 import 任何 `@kit.*`。
- **engine**：`ConditionEvaluator`、`RuleMatcher`、`ConflictArbiter`、`ActionQueue`、`Simulator`、`RuleValidator`、`RunLog`。全部纯函数或纯类；`Simulator` 不依赖 `setInterval`，由页面驱动。
- **repository**：`IAppRepository`、`PreferencesAppRepository`、`InMemoryAppRepository`、`StateCodec`、`DemoSeed`。`DemoSeed` 放在 repository 是因为它需要调用引擎预跑示例数据；`StateCodec` 是纯函数，便于单测加载损坏 JSON。
- **viewmodel**：`AppContext` 单例负责冷启动、保存、规则/快照变更和会话装配；`ConsoleViewModel` 持有当前 `Simulator` 与进行中的 `SimulationRun`。
- **components**：`PageHeader`、`TickBadge`、`DeviceCard`、`EnvSlider`、`RuleCard`、`GanttLane`，只做展示与事件回调。
- **pages**：8 个独立 `@Entry`，不直接访问 Preferences，只调用 AppContext / ConsoleViewModel。

### 3.2 一次典型操作的完整链路

用户点击控制台“单步 +1”：

1. `pages/Index.ets` 的 `stepOnce([])`（第 135 行）调用 `AppContext.stepConsole([])`。
2. `viewmodel/AppContext.ets` 的 `stepConsole`（第 89 行）调用 `ConsoleViewModel.step(state.rules, [])`。
3. `viewmodel/ConsoleViewModel.ets` 的 `step`（第 84 行）在无 activeRun 时创建 `SimulationRun`，再调用 `Simulator.step`。
4. `engine/Simulator.ets` 的 `step`（第 112 行）执行七阶段：`driftEnvironment` 采样、`matchRules` 匹配、`ActionQueue.enqueue` 生成候选、`ActionQueue.due` 取到期、`ConflictArbiter.arbitrate` 仲裁、更新设备、生成 `TickRecord`。
5. `AppContext.stepConsole` 把 `result.tick / environment / devices` 写回 `state`，用 `RunLog.upsertRun`（第 11 行）更新 `state.runs`，再 `PreferencesAppRepository.save`（第 50 行）写 `put + flush`。
6. 页面把 `TickResult` 写入 `@State`，设备矩阵、环境滑杆、最近编排、队列长度同一帧刷新。

## 4. 模块划分表

| 模块 | 职责 | 输入 | 输出 | 负责人 |
|---|---|---|---|---|
| model/Types | 枚举、环境常量、状态合法性、格式化、主题色 | 无 | 类型、常量、纯函数 | 本人 |
| model/Device | 设备快照、默认/示例设备、克隆、查找 | 设备 id | `DeviceView` / `DeviceView[]` | 本人 |
| model/Rule | 规则三段式数据结构与摘要格式化 | 规则数据 | `Rule`、条件/动作摘要 | 本人 |
| model/Simulation | 运行、tick、动作、冲突、持久化状态结构 | 无 | interface 与克隆函数 | 本人 |
| engine/ConditionEvaluator + RuleMatcher | 条件求值、三种触发器匹配 | 规则、环境、设备、tick、手动规则 id | `MatchResult` | 本人 |
| engine/ActionQueue + ConflictArbiter | 延时队列与同设备同 tick 仲裁 | 规则动作 / 到期动作 | `QueuedAction`、`ArbitrationResult` | 本人 |
| engine/Simulator | 一次 tick 七阶段编排 | 规则、手动触发 id | `TickResult` / `TickRecord` | 本人 |
| repository/* | Preferences 持久化、JSON 校验回落、示例数据 | `PersistedState` | `PersistedState` / 错误码 | 本人 |
| viewmodel/* | 应用单例、会话生命周期、页面语义 API | 页面调用 | `TickResult`、状态快照 | 本人 |
| components + pages | 8 个页面与 6 个展示组件 | AppContext 状态 | ArkUI 视图 | 本人 |

## 5. 本人职责

本人独立完成全部代码、测试、截图与文档，具体包括：

1. **数据层**：设计 `RuleCondition / RuleAction / Rule / DeviceView / TickRecord / SimulationRun / Snapshot / PersistedState`，并把所有格式化函数（`formatConditionSummary`、`formatActionSummary`、`formatTrigger`）放进 model，页面不重复拼字符串。
2. **引擎**：实现条件求值、触发器匹配、同 tick 仲裁、延时队列、七阶段 tick 编排、规则校验、运行日志 FIFO。关键设计决定是“仲裁在动作的 due tick 做，而不是在规则命中时按优先级取第一个”，这样延时动作也能参与真实的同 tick 竞争。
3. **持久化**：实现 Preferences 仓储、内存降级、`StateCodec` 损坏回落；把恢复集中在 `AppContext.ensureLoaded`（第 34 行），页面不感知存储细节。
4. **UI**：完成 8 个独立 `@Entry` 页面、深色仪表盘视觉、泳道甘特图、冲突矩阵、快照卡、设置滑杆与二次确认。
5. **测试**：编写 13 条 Hypium 单测，覆盖双条件、单 tick 编排、延时、钳制、队列 FIFO、日志 FIFO、缺失设备、优先级仲裁、规则编号仲裁、手动/定时、重复动作、损坏 JSON。
6. **工程化**：建立真实 git 仓库，按模型、引擎、仓储、组件、页面、测试分阶段提交；编写需求说明书、架构说明、README 与本报告素材。

## 6. 功能设计：一条核心业务的完整流程

以预置规则 `R02 酷暑降温` 在酷暑夜环境下的一个 tick 为例：

**输入**：环境 `温度 31.8℃ / 湿度 78%RH / 光照 780lx`；`R02` 配置为阈值触发器 `温度 > 28`，条件组 `湿度 ≥ 70%RH 且 光照 ≤ 1500lx`，动作 `空调→制冷（延时 0）`、`风扇→高速（延时 1）`，优先级 8。

**处理**：

1. 阶段 1 采样：若漂移开启，温度从 31.6 变为 31.8，光照从 810 变为 780，并钳制在合法范围。
2. 阶段 2 匹配：`evaluateThresholdTrigger` 判断 31.8 > 28 为真；`evaluateConditions` 依次判断湿度 78 ≥ 70、光照 780 ≤ 1500，两项均真，规则命中。
3. 阶段 3 候选：空调动作入队 `dueTick = tick + 0`，风扇动作入队 `dueTick = tick + 1`，候选动作记录为 PENDING。
4. 阶段 4 仲裁：本 tick 到期的空调动作参与按设备分组；若另一条规则也对空调下发动作，则由 `ConflictArbiter.arbitrate` 比较优先级 / 规则编号 / 动作序号。
5. 阶段 6 执行：空调赢家更新设备为 COOL，写 `lastRuleName = 酷暑降温`、`lastChangeTick = tick`；输家生成 `ActionExecution(status=SUPPRESSED, reason=...)`。
6. 阶段 7 更新：`TickRecord` 保存 `deviceStatesBefore`、`deviceStates`、`candidateActions`、`executedActions`、`suppressedActions`、`conflicts`、七阶段 `phases`。

**判断与边界**：

- 温度超过 40 时先被 `clamp` 钳制到 40，阈值判断使用钳制后的值；环境值超上限不会抛异常（单测 `boundary_environment_clamp_and_drift`）。
- 条件引用不存在的设备 id 时，`evaluateCondition` 返回 false 并向 warnings 写入原因，规则整体跳过，不崩溃（单测 `abnormal_unknown_device_condition_skipped_with_warning`）。
- 同一规则对同一设备重复下发动作在保存时被 `validateRule` 拦截，返回 `ERR_DUPLICATE_DEVICE_ACTION`（单测 `abnormal_duplicate_device_action_rejected`），不会进入仲裁。
- 延时动作在到期前只在队列中显示 PENDING，不改变设备；t+2 才执行（单测 `normal_delayed_action_executes_at_t_plus_2`）。

**结果**：空调进入 COOL，风扇在下一 tick 进入 HIGH；时间轴在空调泳道 t 落一个“制冷”青块、风扇泳道 t+1 落“高速”青块；若同 tick 有其他规则竞争，冲突矩阵红格计数 +1，详情展示赢家与 reason。

## 7. 数据模型表

| 类 / 接口 | 关键字段与类型 | 业务含义 | 存储读取 |
|---|---|---|---|
| `DeviceView` | `id: string`、`name: string`、`state: string`、`accent: string`、`lastRuleId: string`、`lastRuleName: string`、`lastChangeTick: number` | 一台设备的当前快照与来源追溯 | 存在 `PersistedState.devices`，JSON |
| `Environment` | `temperature / humidity / illuminance: number` | 当前环境采样值 | `PersistedState.environment` |
| `RuleCondition` | `id`、`field`、`operator`、`value`、`deviceId`、`deviceState` | 条件组中的一条 AND 条件；设备条件用 `deviceId + deviceState` | 存在 Rule.conditions |
| `RuleAction` | `id`、`deviceId`、`targetState`、`delayTicks` | 动作序列中的一个动作，延时 0–5 | 存在 Rule.actions |
| `Rule` | `id`、`name`、`triggerType`、`timerInterval`、`thresholdField/Operator/Value`、`conditions`、`actions`、`enabled`、`priority`、`note` | 一条完整自动化规则 | `PersistedState.rules` |
| `ActionExecution` | `uid`、`enqueuedTick`、`dueTick`、`ruleId/Name`、`actionIndex`、`deviceId/Name`、`fromState/toState`、`delayTicks`、`status`、`reason` | 候选、已执行或已抑制的一次动作 | `TickRecord` 内 |
| `ConflictRecord` | `tick`、`deviceId`、`candidateCount`、`winnerRuleId/Name`、`winnerAction`、`suppressed: SuppressedAction[]` | 一次冲突的完整仲裁结论 | `TickRecord.conflicts` |
| `TickRecord` | `tick`、三项环境、`phases: string[]`、`matchedRuleIds/Names`、`candidateActions`、`executedActions`、`suppressedActions`、`conflicts`、`deviceStatesBefore`、`deviceStates`、`queueSize`、`warnings` | 单 tick 全量日志 | `SimulationRun.records` |
| `SimulationRun` | `id`、`startTick`、`endTick`、`startedAt`、`finishedAt`、`summary`、`records`、`finalQueue`、`totalExecuted`、`totalConflicts`、`totalSuppressed` | 一次从首次 step 到重置/加载快照的会话 | `PersistedState.runs`，上限 20 FIFO |
| `Snapshot` | `id`、`name`、`createdAt`、`tick`、`environment`、`devices`、`rules` | 环境 + 设备 + 规则集整体副本 | `PersistedState.snapshots` |
| `AppSettings` | `autoRunIntervalMs: number`、`driftEnabled: boolean`、`logLimit: number` | 自动运行间隔、漂移开关、日志上限 | `PersistedState.settings` |
| `PersistedState` | `version`、`tick`、`environment`、`devices`、`rules`、`snapshots`、`runs`、`settings` | 一次持久化的完整根对象 | Preferences key `rhythm_state_v1` |

## 8. 接口表

| 方法签名 | 入参 | 返回值 | 异常与边界 |
|---|---|---|---|
| `evaluateConditions(conditions, environment, devices, warnings)` | `RuleCondition[]`、`Environment`、`DeviceView[]`、`string[]` | `boolean` | 空条件恒真；未知字段/缺失设备返回 false 并写 warning |
| `matchRules(rules, tick, environment, devices, manualRuleIds)` | `Rule[]`、`number`、环境、设备、手动规则 id 数组 | `MatchResult` | disabled 跳过；timerInterval ≤0 跳过并 warning；未知触发器跳过 |
| `ActionQueue.enqueue(rule, action, actionIndex, tick, fromState)` | 规则、动作、序号、当前 tick、当前状态 | `QueuedAction` | 自动计算 `dueTick` 与递增 `seq` |
| `ActionQueue.due(tick)` | 当前 tick | `QueuedAction[]` | 只返回到期项，按 seq 升序 |
| `arbitrate(actions)` | 同 tick 到期动作数组 | `ArbitrationResult` | 空数组返回空分组；同设备才竞争 |
| `Simulator.step(rules, manualRuleIds)` | 规则、手动规则 id | `TickResult` | 设备不存在/目标状态非法时跳过并 warning，不抛异常 |
| `validateRule(rule)` | `Rule` | `ValidationResult` | 返回 `issues[]` 与 `firstMessage`；稳定错误码 |
| `decodeState(raw)` | JSON 字符串 | `DecodeResult` | 空串/坏 JSON/版本不符/缺字段/设备数不对全部回落 `DemoSeed.createState()` |
| `upsertRun(runs, run, limit)` | 历史数组、当前会话、上限 | `SimulationRun[]` | id 相同替换，否则 unshift；超过 limit 丢弃尾部最旧 |
| `AppContext.ensureLoaded(context)` | `common.Context` | `Promise<void>` | Preferences 初始化/读取失败时切换 InMemory 并写 `storageError` |
| `AppContext.stepConsole(manualRuleIds)` | 手动规则 id 数组 | `Promise<TickResult>` | 先推进引擎，再 upsert run，再 save |
| `AppContext.saveSnapshot(name)` | 名称 | `Promise<boolean>` | 名称为空返回 false；否则写 `snapshots` 并 save |
| `AppContext.loadSnapshot(id)` | 快照 id | `Promise<boolean>` | 不存在返回 false；存在则 finalize 当前会话并覆盖环境/设备/规则 |
| `GanttLane.actionsAt(tick)` | tick | `ActionExecution[]` | 只筛选当前 deviceId 且 dueTick 匹配的动作 |

## 9. 核心代码

### 9.1 七阶段 tick 编排

- 文件：`entry/src/main/ets/engine/Simulator.ets`
- 方法：`step(rules: Rule[], manualRuleIds: string[]): TickResult`（第 112 行）
- 解决的问题：把“采样 → 匹配 → 候选 → 仲裁 → 入队 → 执行 → 更新”固化到一次调用中，保证控制台、时间轴、冲突矩阵拿到的是同一份 `TickRecord`。

```ts
// Simulator.ets:112（节选）
step(rules: Rule[], manualRuleIds: string[]): TickResult {
  this.tick = this.tick + 1;
  let devicesBefore: DeviceView[] = cloneDevices(this.devices);
  if (this.driftEnabled) {
    this.environment = driftEnvironment(this.environment);
  }
  let matchResult: MatchResult = matchRules(rules, this.tick, this.environment, this.devices, manualRuleIds);
  ...
  let dueActions: QueuedAction[] = this.queue.due(this.tick);
  let arbitration: ArbitrationResult = arbitrate(dueActions);
  ...
  for (let r = 0; r < arbitration.rejected.length; r++) {
    suppressed.push(queuedToExecution(rejected.action, ActionStatus.SUPPRESSED, rejected.reason));
  }
```

关键判断：`devicesBefore` 在状态更新前抓取，`deviceStates` 在执行后生成；`dueActions` 只取 `dueTick === this.tick`，因此延时动作不会提前执行；被抑制项在 `queue.remove` 前转成 `SUPPRESSED`，保证日志留痕。

### 9.2 仲裁比较键

- 文件：`entry/src/main/ets/engine/ConflictArbiter.ets`
- 方法：`isBetter`（第 44 行）、`reasonFor`（第 62 行）
- 解决的问题：把“谁赢”变成可排序、可解释的确定性规则，而不是按数组顺序取第一个。

```ts
// ConflictArbiter.ets:44（节选）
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
```

关键判断：`ruleNumber` 先从 id 中提取数字再比较，避免字符串比较下 `R10 < R02` 的错误；`reasonFor` 按优先级、规则编号、动作序号、seq 逐级给出不同中文原因。

### 9.3 冷启动恢复与降级

- 文件：`entry/src/main/ets/viewmodel/AppContext.ets`
- 方法：`ensureLoaded(context)`（第 34 行）
- 解决的问题：页面打开时只调用一次 await，就能完成 Preferences 初始化、读取、空数据 seed、失败降级。

```ts
// AppContext.ets:34（节选）
async ensureLoaded(context: common.Context): Promise<void> {
  if (this.loaded || this.loading) { return; }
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
  } catch (error) {
    this.repository = this.fallbackRepository;
    this.state = createState();
    this.consoleVm = new ConsoleViewModel(this.state);
  }
  this.loaded = true;
}
```

关键判断：`loadedState.rules.length === 0` 时才通过真实仓储 API 写入示例数据；catch 中切换 `InMemoryAppRepository` 并写入 `PREFERENCES_UNAVAILABLE`，保证 Previewer/单测环境也能打开页面。

## 10. 技术应用

- **ArkTS**：全部业务代码使用强类型 interface / enum，不使用 `any`、`Object.assign`、对象展开或动态索引；克隆全部显式构造（`cloneRule`、`cloneDevices`、`cloneTickRecord`）。
- **ArkUI 声明式 UI**：`@Entry` / `@Component` / `@State` / `@Prop` / `@Builder` / `ForEach` / `Row` / `Column` / `Stack` / `Grid` / `Scroll` / `Slider` / `Toggle` / `TextInput`。8 个页面均为独立入口。
- **Router**：页面间 `router.pushUrl` 与 `router.back`，规则编辑通过 `params.ruleId` 传入目标规则。
- **Preferences**：`@kit.ArkData` 的 `preferences.getPreferences/put/flush/get/delete`，一条 JSON 承载全部状态；写入失败不抛出到 UI。
- **AbilityKit**：`common.UIAbilityContext` 取得 Preferences 上下文；页面使用 `getContext(this) as common.UIAbilityContext`。
- **状态管理 V1**：数组整体替换触发刷新；`@Prop` 向展示组件传值；`@Builder` 用于视觉片段，但发现带参 Builder 的标量参数不会随状态刷新，动态计数已改为内联 UI。
- **限制与取舍**：V1 对深层对象变更不友好，所以所有可变结构都用 `clone*` 整体替换；Preferences 只适合小体量 KV，因此只存一份根 JSON；Previewer 无法真实点击 timer，所以连续运行用页面 `setInterval` 驱动、卸载时 `clearInterval`。

## 11. Git 提交记录

| 短哈希 | 提交说明 | 涉及文件 |
|---|---|---|
| `f39ab05` | chore: 初始化 HarmonyOS 工程骨架与构建配置 | `.gitignore`、`AppScope/`、`build-profile.json5`、`hvigor/`、`entry/src/main/module.json5`、`entry/src/main/resources/`、`EntryAbility.ets` |
| `0b3d272` | feat: 建立规则、设备、仿真与快照数据模型 | `model/Types.ets`、`model/Device.ets`、`model/Rule.ets`、`model/Simulation.ets`、`model/Snapshot.ets` |
| `1a1d274` | feat: 实现纯函数仿真引擎与七阶段 tick 编排 | `engine/Simulator.ets`、`engine/ConditionEvaluator.ets`、`engine/RuleMatcher.ets`、`engine/ConflictArbiter.ets`、`engine/ActionQueue.ets`、`engine/RuleValidator.ets`、`engine/RunLog.ets`、`repository/DemoSeed.ets` |
| `c6cb522` | feat: 接入 Preferences 持久化、仓储与视图模型 | `repository/IAppRepository.ets`、`PreferencesAppRepository.ets`、`InMemoryAppRepository.ets`、`StateCodec.ets`、`viewmodel/AppContext.ets`、`viewmodel/ConsoleViewModel.ets` |
| `bdce3b5` | feat: 搭建深色仪表盘组件与控制台仿真首页 | `components/DeviceCard.ets`、`EnvSlider.ets`、`GanttLane.ets`、`PageHeader.ets`、`RuleCard.ets`、`TickBadge.ets`、`pages/Index.ets` |
| `612f884` | feat: 完成规则编排、时间轴、冲突矩阵与场景等七个页面 | `pages/RulesPage.ets`、`RuleEditPage.ets`、`TimelinePage.ets`、`ConflictPage.ets`、`SnapshotsPage.ets`、`SettingsPage.ets`、`AboutPage.ets` |
| `8ead0dd` | test: 增加 13 条覆盖正常边界异常的纯逻辑单测 | `entry/src/test/List.test.ets` |
| `473f708` | chore: 补充模块忽略规则与 Mock 配置 | `entry/.gitignore`、`entry/src/mock/mock-config.json5` |

完整哈希见 `git log`。文档、README 与截图在代码提交之后单独提交。

## 12. Mock 测试设计

本项目的测试不需要 mock 系统 API，因为被测试对象全部是纯逻辑：

- **固定夹具**：每个用例用 `env(temperature, humidity, illuminance)` 构造环境，用 `makeRule(...)` 构造规则，用 `new Simulator(defaultDevices(), env(...), 0, false)` 关闭漂移，保证完全确定性。
- **为什么不用真实设备**：规则引擎只依赖 `Environment` 与 `DeviceView` 数据，不依赖 UI、时钟、Preferences；固定输入能精确定位失败步骤。
- **异常用例的输入选择**：损坏 JSON 用 `{"version":1, broken json`（解析必失败）；缺失设备用 `GHOST_DEVICE`（id 不存在）；重复动作选同一 `MAIN_LIGHT` 两个动作（最容易触发唯一性约束）。
- **边界用例的输入选择**：温度 45 超过上限 40；队列三条动作同 tick 到期；日志 21 条超过上限 20；优先级同为 5 的 `R10` 与 `R02` 验证编号数值比较。

13 条测试清单：

| # | 测试名 | 类型 | 验证点 |
|---|---|---|---|
| 1 | `normal_double_condition_hit` | 正常 | 温度 30 > 28 且湿度 80 > 70，双条件命中 |
| 2 | `normal_double_condition_miss_when_humidity_low` | 正常 | 湿度 60 不满足第二条，整体不命中 |
| 3 | `normal_single_tick_two_rules_three_actions` | 正常 | 2 条规则命中、3 个动作执行、3 台设备状态正确 |
| 4 | `normal_delayed_action_executes_at_t_plus_2` | 正常 | 延时 2 tick，t1/t2 不变，t3 执行 |
| 5 | `boundary_environment_clamp_and_drift` | 边界 | 45→40、−5→0、漂移后仍钳制 |
| 6 | `boundary_same_tick_queue_fifo` | 边界 | 同 tick 三个到期动作按 enqueue 顺序出队 |
| 7 | `abnormal_unknown_device_condition_skipped_with_warning` | 异常 | 条件引用 GHOST_DEVICE，规则跳过且 warning 非空 |
| 8 | `normal_arbitration_priority_winner_and_suppressed` | 正常 | 优先级 9 胜过 3，输家 SUPPRESSED，赢家 R02 |
| 9 | `normal_arbitration_tie_smaller_rule_number_wins` | 正常 | 同优先级 R02 胜过 R10 |
| 10 | `normal_timer_and_manual_trigger` | 正常 | 定时每 2 tick 命中；手动规则仅在 id 传入时命中 |
| 11 | `boundary_run_log_fifo_limit_20` | 边界 | 21 条 run 只保留 20 条，最旧 RUN-1 被丢弃 |
| 12 | `abnormal_duplicate_device_action_rejected` | 异常 | 同一规则主灯重复动作返回 `ERR_DUPLICATE_DEVICE_ACTION` |
| 13 | `abnormal_corrupted_json_falls_back_to_demo` | 异常 | 坏 JSON 返回 `JSON_PARSE_ERROR` 且规则数 ≥ 6、设备 4 台 |

## 13. 测试记录表

| 类别 | 用例 / 输入 | 预期 | 实际结果 |
|---|---|---|---|
| 正常 | `normal_double_condition_hit`：30℃ / 80%RH | true | Success |
| 正常 | `normal_single_tick_two_rules_three_actions`：2 规则 3 动作 | 3 个执行，设备分别 COOL/HIGH/OPEN | Success |
| 正常 | `normal_delayed_action_executes_at_t_plus_2`：延时 2 | t1、t2 不变，t3 变 ON | Success |
| 正常 | `normal_arbitration_priority_winner_and_suppressed`：优先级 3 vs 9 | R02 赢，R01 SUPPRESSED | Success |
| 正常 | `normal_arbitration_tie_smaller_rule_number_wins`：R10 vs R02 | R02 赢 | Success |
| 边界 | `boundary_environment_clamp_and_drift`：45℃ / 光照 10 | 40℃ / 0lx，不抛异常 | Success |
| 边界 | `boundary_same_tick_queue_fifo`：3 个同 tick 到期 | a1、a2、a3 顺序 | Success |
| 边界 | `boundary_run_log_fifo_limit_20`：21 条 run | 20 条，RUN-1 丢弃 | Success |
| 异常 | `abnormal_unknown_device_condition_skipped_with_warning`：GHOST_DEVICE | 0 命中，warning > 0 | Success |
| 异常 | `abnormal_duplicate_device_action_rejected`：主灯两个动作 | `ERR_DUPLICATE_DEVICE_ACTION` | Success |
| 异常 | `abnormal_corrupted_json_falls_back_to_demo`：坏 JSON | 回落示例，`JSON_PARSE_ERROR` | Success |
| 正常 | `normal_timer_and_manual_trigger`：每 2 tick + 手动 | 定时只在 t2 命中，手动只在传入 id 时命中 | Success |
| 正常 | `normal_double_condition_miss_when_humidity_low`：湿度 60 | false | Success |

最终 `entry/.test/default/intermediates/test/coverage_data/test_result.txt`：

```
Tests run: 13, Failure: 0, Error: 0, Pass: 13, Ignore: 0
```

## 14. 问题与修复

### 14.1 `enabled` 与 ArkUI 内置属性冲突

- **现象**：`build.sh` 编译失败，当时的 `RuleEditPage.ets:67` 报 `Property 'enabled' in type 'RuleEditPage' is not assignable to the same property in base type 'CustomComponent'. Type 'boolean' is not assignable to type '(value: boolean) => CommonAttribute'`（该行现已改名为 `@State ruleEnabled`）。
- **定位**：`@State enabled: boolean` 与 `CustomComponent` 继承自 `CommonAttribute` 的 `enabled(value: boolean)` 方法同名；ArkTS 不允许组件状态遮蔽内置属性。
- **尝试**：先检查是否 import 冲突，再用 `grep -n "enabled"` 确认只有本页字段与 Toggle 绑定；错误指向类属性而不是 Toggle。
- **解决**：把状态改名为 `ruleEnabled`，同时把 `buildRule()` 中 `enabled: this.enabled` 改为 `enabled: this.ruleEnabled`，Toggle 的 `isOn` 与文本同步改。重新 `build.sh` 得到 `BUILD SUCCESSFUL`。

### 14.2 `@Builder` 标量参数不刷新导致规则统计显示 0

- **现象**：规则页首屏卡片已经是 8 条，但顶部“规则总数 / 已启用 / 双条件”与筛选 chip 全显示 0。
- **定位**：这些数字通过 `@Builder statTile(value, ...)` / `filterChip(..., count)` 传入；ArkUI 的带参 `@Builder` 对标量参数只取首次值，数组 `@State` 后续更新不会刷新 Builder 参数。
- **解决**：把四个统计块与三个筛选 chip 改成内联 UI，直接读取 `this.rules.length / this.enabledCount()`；重截 `02-rules.jpg` 后显示“8 / 8 / 3 / 2”，确认修复。

### 14.3 时间轴 tick 区间被挤成两行

- **现象**：`04-timeline.jpg` 首版把 `1→10` 渲染成 `1→1` 换行 `0`，统计卡高度被撑开。
- **定位**：`TimelinePage` 的区间 `Text` 使用 26fp，第一列 `layoutWeight(1)` 宽度不足；同时 `run.id` 重复显示 `RUN RUN-...`。
- **解决**：区间改为 `1-10`、字号 22、`maxLines(1)`、第一列 `layoutWeight(1.3)`；`Text('RUN ' + run.id)` 改为 `Text(run.id)`；重截后区间单行显示。

## 15. 运行效果

一条完整用户流程与截图对应关系：

1. **打开应用**：`01-console.jpg`。顶部 `SIM TICK 10`，上次会话 `1→10 tick · 25 执行 / 4 冲突`；4 张设备卡显示主灯关闭、风扇高速、空调制冷、窗帘闭合；温度 33.0℃、湿度 78%RH、光照 600lx。
2. **查看/编排规则**：`02-rules.jpg`。8 条规则、8 条启用、3 条双条件、2 条手动；R02 卡片显示“IF 湿度 ≥ 70%RH 且 光照 ≤ 1500lx / DO 空调→制冷 · 风扇→高速 +1t”。
3. **新建规则**：`03-rule-edit.jpg`。默认 R09、定时触发器每 4 tick、条件 1 温度 ≥ 28.0℃、动作 1 延时 0t；底部“保存规则”按钮固定。
4. **复盘时间轴**：`04-timeline.jpg`。4 条泳道；t4 窗帘同时出现“闭合”（执行）与“全开”（抑制），t6 风扇“高速”与“低速”竞争；下方详情显示被抑制动作 R04、条件实测值 31.8℃ / 78%RH / 780lx。
5. **查看冲突**：`05-conflict.jpg`。冲突矩阵显示 4 个冲突格、4 个被抑制动作、2 台被争用设备；选中窗帘 t4 显示赢家 R01 晚安模式、输家 R04 晨光唤醒与“优先级 6 高于 5”的 reason。
6. **保存/加载场景**：`06-snapshots.jpg`。「酷暑夜」32.0℃ / 78%RH / 120lx 与「考试周清晨」18.0℃ / 45%RH / 900lx 两张预置卡；底部输入框可保存当前场景。
7. **调整设置**：`07-settings.jpg`。自动运行 800ms、漂移开关开启、下一 tick 温度 33.2℃、光照 570lx、日志上限 20 条。
8. **了解规则语法**：`08-about.jpg`。版本、技术栈、规则语法三段、tick 七阶段说明与本地数据说明。

## 16. 数据恢复

- **产生**：任意规则/设备/环境变更都通过 `AppContext` 修改 `PersistedState`；`AppContext.save()` 调用 `PreferencesAppRepository.save`（第 50 行），把 `encodeState(state)` 的 JSON 写入 key `rhythm_state_v1` 并 `flush`。
- **存什么**：`version`、`tick`、`environment`、`devices`、`rules`、`snapshots`、`runs`、`settings`；`runs` 最多 20 条，由 `RunLog.upsertRun` 在写入前裁剪。
- **冷启动怎么恢复**：`EntryAbility` 加载 `pages/Index` → `Index.aboutToAppear` → `AppContext.ensureLoaded`（第 34 行）→ `PreferencesAppRepository.init/load` → `StateCodec.decodeState` → `new ConsoleViewModel(state)`；页面同步后再渲染。
- **数据损坏**：`StateCodec.decodeState` 对空串、坏 JSON、版本不符、缺字段、设备数不是 4、规则数为 0 全部回落到 `DemoSeed.createState()`，同时把错误码写入 `PreferencesAppRepository.lastError`，不把异常带到 UI。
- **演示**：截图 `01-console.jpg` 顶部 tick 10 与“上次会话 1→10 tick”说明种子运行被持久化并可恢复；重新加载页面后仍显示同一环境与设备。

## 17. 个人总结素材

### 17.1 新技术认识：Preferences 的“缓存 + flush”模型

- **用途**：`@kit.ArkData` 的 Preferences 是 HarmonyOS 提供的轻量键值存储，适合保存用户设置、规则 JSON、快照等小体量数据；本项目用它保存完整 `PersistedState`，并在 `AppContext.ensureLoaded` 里冷启动恢复。
- **适用版本**：Preferences 属于 ArkData Kit，Stage 模型下通过 `preferences.getPreferences(context, name)` 获取；本项目使用 API 26（HarmonyOS 26.0.0）。官方 API 说明见 SDK 文件 `/Applications/DevEco-Studio.app/Contents/sdk/default/openharmony/ets/api/@ohos.data.preferences.d.ts`。
- **局限**：`put` 只写内存缓存，必须 `flush` 才落盘；Preferences 不适合大数组/高频写；单条 value 有大小上限；JSON 需要自行做版本与字段校验。项目因此在 `save` 中 `put + flush`，在 `decodeState` 中做完整回落。

### 17.2 学习疑问：为什么 `put` 之后必须 `flush`？

- **疑问来源**：最初只调用 `store.put(key, JSON.stringify(state))`，立即 kill Previewer 再打开，数据偶尔丢失；加 `await store.flush()` 后稳定恢复。
- **参考资料**：
  1. 本地 SDK 的 `@ohos.data.preferences.d.ts` 中 `flush(): Promise<void>` 注释：将内存中的修改同步到持久化文件；
  2. OpenHarmony 官方文档《Preferences 首选项》`https://gitee.com/openharmony/docs/blob/master/zh-cn/application-dev/reference/apis-arkdata/js-apis-data-preferences.md`；
  3. 项目代码 `entry/src/main/ets/repository/PreferencesAppRepository.ets:50-61` 的实际 `put + flush` 实现。
- **结论**：`put` 只更新进程内缓存，`flush` 才触发磁盘写入；对于需要冷启动恢复的状态，必须 `await flush()`，且应在页面 `aboutToAppear` 的恢复流程完成后再读。

### 17.3 持续学习计划

- **具体任务**：用 ArkUI 状态管理 V2（`@ObservedV2` / `@Trace` / `@Local`）重写 `ConsoleViewModel` 与设备卡的状态同步，减少当前 V1 中大量 `clone*` 整体替换。
- **查证途径**：HarmonyOS 官方文档的状态管理 V2 章节、SDK `ets/component` 与 `ets/stateManagement` d.ts 注释、DevEco Studio 自带示例；以 `entry/src/test/List.test.ets` 的 13 条回归用例作为行为基线。
- **验证办法**：迁移后重跑 `build.sh`（BUILD SUCCESSFUL）、`test.sh`（Failure 0 / Error 0），并用 `snap.sh` 重截 8 张页面截图，逐张检查 tick、设备卡与甘特图状态是否与迁移前一致。
