# 律动 Rhythm

> 带仿真时钟的宿舍自动化编排台  
> 鸿蒙期末大作业 · 主题三「联动实验室」 · HarmonyOS API 17

《律动》不是“点一次按钮评估一次”的规则演示，而是一个持续运行的宿舍自动化仿真实验台：时钟每推进一个 tick，环境按设置漂移、规则持续匹配、动作带延时进入队列、同一设备同一 tick 的多个动作进入冲突仲裁；运行结果可以在泳道甘特图和冲突矩阵中复盘，规则 / 设备 / 环境 / 快照 / 历史记录全部本地持久化。

## 功能一览

| 模块 | 能力 |
|---|---|
| 设备 | 主灯 OFF/DIM/ON、风扇 OFF/LOW/HIGH、空调 OFF/COOL/HEAT、窗帘 CLOSED/HALF/OPEN；每张卡显示来源规则与最后变更 tick |
| 环境 | 温度 10–40℃、湿度 20–95%RH、光照 0–2000lx；滑杆手动调节；每 tick 可漂移 +0.2℃ / −30lx |
| 规则 | 8 条预置规则；TIMER / THRESHOLD / MANUAL 三种触发器；1–2 条 AND 条件；1–3 个带 0–5 tick 延时的动作 |
| 仿真时钟 | 单步 +1 tick；连续运行（默认 800ms/tick，可在设置调整）；重置归零 |
| 七阶段编排 | 采样环境 → 匹配规则 → 生成候选动作 → 冲突仲裁 → 入队 → 执行到期动作 → 更新设备 |
| 冲突仲裁 | 优先级高者胜 → 同优先级规则编号小者胜 → 动作序号小者胜；输家 `SUPPRESSED` 并记录 reason |
| 时间轴 | 4 条设备泳道、横向 tick 刻度、执行/延时/抑制色块、冲突暗红底色、点击动作详情 |
| 冲突矩阵 | 设备 × tick 网格，红格显示候选动作数，点击查看赢家与被抑制动作 |
| 场景快照 | 保存环境 + 设备 + 规则集；加载二次确认；预置「酷暑夜」「考试周清晨」 |
| 持久化 | Preferences 保存完整状态；冷启动先恢复再渲染；损坏 JSON 回落示例；运行记录 20 条 FIFO |

## 页面

| # | 页面 | 文件 |
|---|---|---|
| 1 | 控制台 | `entry/src/main/ets/pages/Index.ets` |
| 2 | 规则列表 | `entry/src/main/ets/pages/RulesPage.ets` |
| 3 | 规则编辑 | `entry/src/main/ets/pages/RuleEditPage.ets` |
| 4 | 时间轴 | `entry/src/main/ets/pages/TimelinePage.ets` |
| 5 | 冲突矩阵 | `entry/src/main/ets/pages/ConflictPage.ets` |
| 6 | 场景快照 | `entry/src/main/ets/pages/SnapshotsPage.ets` |
| 7 | 设置 | `entry/src/main/ets/pages/SettingsPage.ets` |
| 8 | 关于 | `entry/src/main/ets/pages/AboutPage.ets` |

8 个页面均为独立 `@Entry`，可单独 `/pages/Xxx` 打开；页面在 `aboutToAppear` 中通过 `AppContext.ensureLoaded` 读取数据，为空时由仓储写入 `DemoSeed` 示例配置。

## 目录结构

```
entry/src/main/ets/
├── model/          # 纯数据：Types / Device / Rule / Simulation / Snapshot
├── engine/         # 纯逻辑：条件、匹配、仲裁、延时队列、Simulator、校验、RunLog
├── repository/     # IAppRepository / Preferences / InMemory / StateCodec / DemoSeed
├── viewmodel/      # AppContext（单例） / ConsoleViewModel（会话）
├── components/     # PageHeader / TickBadge / DeviceCard / EnvSlider / RuleCard / GanttLane
└── pages/          # 8 个 @Entry 页面
entry/src/test/     # List.test.ets（13 条 Hypium 单测）
docs/               # 需求说明书 / 架构说明 / report-material
screenshots/        # 8 张 1080×2340 离屏截图
```

## 规则语法

```
[触发器]  TIMER 每 N tick
          THRESHOLD 温度/湿度/光照 运算符 阈值
          MANUAL 控制台手动执行
     ↓
[条件组]  温度 / 湿度 / 光照 / 设备状态，运算符 > ≥ < ≤ =，1–2 条 AND
     ↓
[动作]    设备 + 目标状态 + 延时 0–5 tick，1–3 个动作
```

同一规则内对同一设备重复下发动作会在保存时被拦截（`ERR_DUPLICATE_DEVICE_ACTION`）；条件阈值超出字段范围返回 `ERR_CONDITION_THRESHOLD` / `ERR_THRESHOLD_RANGE`。

## 构建

```bash
/Users/yushu/大作业/_harmony_tools/build.sh /Users/yushu/DevEcoStudioProjects/RhythmLab
# 成功标志：BUILD SUCCESSFUL
# 产物：entry/build/default/outputs/default/entry-default-unsigned.hap
```

首次拉取后如需依赖：

```bash
cd /Users/yushu/DevEcoStudioProjects/RhythmLab
NODE_HOME=/Applications/DevEco-Studio.app/Contents/tools/node PATH=/Applications/DevEco-Studio.app/Contents/tools/node/bin:$PATH \
  /Applications/DevEco-Studio.app/Contents/tools/ohpm/bin/ohpm install --all
```

## 单元测试

```bash
/Users/yushu/大作业/_harmony_tools/test.sh /Users/yushu/DevEcoStudioProjects/RhythmLab
```

结果文件：`entry/.test/default/intermediates/test/coverage_data/test_result.txt`

```
Tests run: 13, Failure: 0, Error: 0, Pass: 13, Ignore: 0
```

覆盖正常（双条件、单 tick 多规则多动作、延时、仲裁）、边界（环境钳制、队列 FIFO、日志 20 条 FIFO）与异常（缺失设备、重复动作、损坏 JSON）。

## 截图

`screenshots/` 下 8 张 1080×2340 真实离屏截图：

| 文件 | 内容 |
|---|---|
| `01-console.jpg` | 控制台 tick 10、设备矩阵、环境滑杆 |
| `02-rules.jpg` | 8 条规则、筛选、优先级、双条件摘要 |
| `03-rule-edit.jpg` | 新建规则三段式表单 |
| `04-timeline.jpg` | 泳道甘特图与动作详情 |
| `05-conflict.jpg` | 冲突矩阵与仲裁详情 |
| `06-snapshots.jpg` | 两组预置快照与保存入口 |
| `07-settings.jpg` | 仿真节奏、漂移、日志上限 |
| `08-about.jpg` | 版本、技术栈、规则语法、七阶段 |

## 文档

- [`docs/需求说明书.md`](docs/需求说明书.md)：功能需求、页面验收、非功能约束
- [`docs/架构说明.md`](docs/架构说明.md)：六层架构、数据流、七阶段、持久化
- [`docs/report-material.md`](docs/report-material.md)：按 17 项报告素材组织，含真实行号、测试名与 commit 哈希

## 设计要点

1. **持续仿真，而非一次性评估**：`engine/Simulator.step` 每个 tick 重新采样、匹配、生成候选；连续运行由页面定时器驱动。
2. **延时队列**：`ActionQueue` 入队时确定 `dueTick`，到期才执行，同一 tick 按 `seq` FIFO。
3. **可解释仲裁**：`ConflictArbiter.isBetter` 使用优先级 → 数值化规则编号 → 动作序号 → seq；`reasonFor` 生成中文原因。
4. **可复盘时间轴**：`TickRecord` 保存候选、执行、抑制、冲突、前后设备状态与七阶段文本。
5. **可靠持久化**：`StateCodec.decodeState` 校验版本 / 字段 / 设备数 / 规则数，任何异常回落 `DemoSeed`，不崩溃。

## 说明

- 不连接真实设备、不联网、不引入第三方依赖。
- 不使用 emoji 图标；状态色块与文字符号表达状态。
- 工程只包含 `RhythmLab` 自身代码，未复用其他工程业务代码。
