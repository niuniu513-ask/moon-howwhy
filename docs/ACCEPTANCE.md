# 终审验收自查

> 后文 0.5.0 与 0.3.0 段落中的 Native 环境限制为历史记录；2026-12-27 晚修复 MSVC x64 环境后的当前实测见上方 0.5.1 节。

## 0.5.1 验收工具链更新（2026-12-27）

参赛者已确认项目通过初审。按 2026-12-27 转达的当期验收通知，通过初审者验收前无需再提交表格，只需持续开发并把内容上传 GitHub；验收取 **2026-12-31 23:59 的仓库快照**，并在 **2027 年 1 月第一周**进行。本项目已有 164 项测试与自洽 API，本补丁的增量是满足新编译器最低版本 `moonc ≥ 1.0.0-rc3` 的兼容验证，不改变运行时行为；`申报书.md` 不修改、不放进公开仓库或发布包。

### 当前本地与工程证据

- **实际工具链**：官方 Windows x64 归档独立安装，归档 SHA-256 与官方提供值一致；`moon version --all` 显示 `moon 0.1.20261218`、`moonc v1.0.0-rc3+59b6157b9`（2026-12-22）、`moonrun 0.1.20261218`。编译器达到本期门槛，旧工具链保留作回滚。
- **可运行性**：修复本机 MSVC x64 Build Tools 后，以新工具链执行完整 `scripts/verify.ps1` 退出 0；**Native、JS、WasmGC、Wasm 四目标各 164 passed, 0 failed**，四目标演示、基础 CLI 与扩展 CLI 均实际运行通过。Native 在 Windows 上由 MSVC `cl.exe` 19.44.35229 编译为 `.exe` 并执行；脚本自动通过 `vswhere` 加载 `vcvars64.bat`。完整重写日志为 437 行的 `docs/verification.log`。
- **正确性交叉检查**：Python oracle 独立子集穷举/闭式/枚举继续通过：240 组可能世界（960 条断言）、240 组删除穷举、10 组闭式（20 条断言）、生成 80 组原始关系回归并由同轮 164 项 MoonBit 测试执行。加权规划器、条件概率、关系扩展、报告转义与协议边界测试仍全部通过。
- **可交付规模**：全部 MoonBit 源码 7667 原始行；剔除生成式 oracle 测试仍 5550 原始行、4672 行非空非注释手写代码。`scripts/verify.ps1` 完善为四目标与扩展 CLI 验证后共 57 行；含脚本的去生成手写规模为 5771 原始行 / 4885 行非空非注释。业务源码与测试行数未变，规模由真实实现与测试支撑。
- **覆盖与入口**：在 rc3 下重测 JS 插桩分支点为 **1326/1366 = 97.1%**；基础 `examples.json` 与扩展 `extended-examples.json` 通过真实 `cmd/batch` + Node 运行并逐字段回读。具体命令、数值、输出与边界见 `docs/VALIDATION.md`。
- **代码差异**：`moon info` 在 rc3 下只更新三份生成接口文件的首行注释；无运行时源码、公开签名、行为或测试改动。
- **发布与独立安装**：0.5.1 发布成功，注册表回读 `build_status=success`、`yanked=false`、`latest_version=0.5.1`，包 checksum `92cdcad3916832926594094f5e779d6aeeacb0304f66b13fbe6f992f002a31e3`；仓库外新模块从 Mooncakes 下载后 4 项公开 API 测试全过，发布提交的 50 个清单文件逐一哈希匹配、0 差异。`de57871` 的 push CI run [52109865446](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/52109865446) 与附注标签 `v0.5.1` 的 run [52110184727](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/52110184727) 均为 `completed / success`，[GitHub Release v0.5.1](https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.5.1) 已公开。上述发布回执指向 `de57871` 打包内容；本机 Native 验证补记、脚本和文档更新发生在发布后，不改变已发布包与 checksum。完整回执与清单范围见 `docs/VALIDATION.md`。

### 对照 2026-12-27 当期九项指南

| # | 验收要求 | 自检 | 当前证据 |
|---|---|---|---|
| 1 | MoonBit 主实现，`moonc ≥ 1.0.0-rc3` | 通过 | 核心库与两命令均 MoonBit；官方 rc3 工具链安装校验、版本实测与 `moon check --deny-warn --target all` 通过 |
| 2 | GitHub 仓库公开、提交记录清晰 | 通过 | [公开仓库](https://github.com/niuniu513-ask/moon-howwhy) `main` 保留分主题历史；本轮兼容补丁单独提交并推送 |
| 3 | 源码结构清晰、核心功能可完成 | 通过 | 多项式半环、编译式 WMC、正关系代数、约束删除规划、报告与 JSON 适配分层；Native、JS、WasmGC、Wasm 四目标各 164 测试与演示实跑 |
| 4 | README 目标、安装、使用、示例可复现 | 通过 | README 写明 rc3 前提、Windows Native 的 MSVC x64 前提、安装、API、CLI/扩展示例与边界；`scripts/verify.ps1` 在本机自动加载 MSVC 环境后一条命令复现，日志入库 |
| 5 | 持续集成覆盖检查、构建、测试 | 通过 | `.github/workflows/check.yml` 含 `moon check --deny-warn --target all`、Linux 三目标 JS/WasmGC/Wasm 的 `moon build` / `moon test` / `moon run`、Python oracle 与 CLI 适配器；本机 Windows 另由 `scripts/verify.ps1` 实测四目标。远程运行状态见 `docs/VALIDATION.md` 回执 |
| 6 | 至少一个可运行示例或最小样例 | 通过 | Native、JS、WasmGC、Wasm 四目标 `moon run cmd/demo`；基础与扩展 JSON 批处理示例均由真实 Node CLI 执行 |
| 7 | 完整测试覆盖核心功能路径 | 通过 | 四目标各 164 项，包含条件归因、加权规划极小性、关系连接/改名/筛选、报告注入防护、JSON 错误边界；JS 插桩覆盖率 97.1% |
| 8 | 发布到 mooncakes.io | 通过 | `niuniu513-ask/moon-howwhy@0.5.1` 已发布，回读 `build_status=success`、`latest_version=0.5.1`；独立 consumer 安装测试 4/4，50 个清单文件哈希匹配；0.5.0 与 0.5.1 均未撤回，回执见 `docs/VALIDATION.md` |
| 9 | OSI 许可证、来源合规 | 通过 | MIT `LICENSE`；`SOURCES.md`、`THIRD_PARTY_NOTICES.md`、`docs/NOVELTY.md` 记录参考与差异，只依赖 MoonBit 标准库；包与公开仓库不含申报书或报名个人信息 |

### 诚实边界

- Native 运行证据来自本机 Windows + MSVC x64 Build Tools 17.14.37806.7（修复缺失载荷后）；`scripts/verify.ps1` 自动加载环境，Native 测试 164/164、`.exe` 演示和 batch 构建均通过。GitHub Actions 的 Linux workflow 仍只执行 JS、Wasm、WasmGC 三目标、oracle 与 CLI，不把本机 Native 通过表述为云端 Native 回执。
- 官方参照项目 [abc2midi](https://github.com/Milky2018/abc2midi) 约 70 分只表示完成度与代码质量的参照，不是官方评分、通过承诺或与其他选手的比较结论。
- 最终是否为有效提交、是否通过终审、奖励与名次由主办方依据快照认定；以上是项目自查与远程事实回执，不冒充官方审核结果。

## 0.5.0 历史验收证据（2026-12-21）

参赛者已确认项目通过初审。已发布的 0.4.0 提供 `minimal_deletions`、批处理 `max_deletions` 与极小独立事件概率修复；0.5.0 在其上补全可操作工作流：给定证据的精确条件概率、逐记录概率归因、带逐条成本/必删/保护约束的有界删除方案、三个正关系扩展算子、三类防 Markdown 结构注入的报告，以及保持旧响应兼容的按需 JSON 扩展。

- **可运行性**：JS、WasmGC、Wasm 各 164 项测试通过；完整 `scripts/verify.ps1` 退出 0，三目标演示均运行；日志在 `docs/verification.log`。Native 本机仅做类型检查，没有编译器运行证据。
- **正确性交叉检查**：Python oracle 240 组可能世界、240 组删除穷举、10 组闭式概率、80 项原始关系生成继续通过。加权规划器另有独立子集穷举与工作量上限测试；条件概率有全集枚举对账；协议/报告测试固定预期输出。
- **可交付规模**：全部 MoonBit 源码 7667 原始行；即使剔除生成式 oracle 测试，仍有 5550 原始行、4672 非空非注释行，超过 4000；功能并非由填充注释或生成测试支撑。
- **覆盖与入口**：JS 插桩分支点 1326/1366 = 97.1%；基础与扩展 JSON 示例都由真实 `cmd/batch` + Node 运行并逐字段回读。命令、实际输出与测法边界见 `docs/VALIDATION.md`。
- **可发布、可独立安装**：Mooncakes `niuniu513-ask/moon-howwhy@0.5.0` 回读 `build_status=success`、`yanked=false`，包 SHA-256 `a86cc8492f36d37ae9f103c5669ccf803acc301679bc718a780dbf35766cf544`。仓库外新模块从注册表安装后 4 项公开 API 测试全部通过；实际下载的 50 个清单文件逐一哈希匹配、0 差异。
- **远程回归与交付入口**：发布提交 `8c9ca7d` 的 GitHub Actions run [50827053958](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/50827053958) `completed / success`；附注标签与 [GitHub Release v0.5.0](https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.5.0) 已上线。0.5.0 的详细回执见 `docs/VALIDATION.md`。

下表与下方关键验证是 0.3.0 当时发布后的历史快照，保留用于追溯，不重复充当 0.5.0 的远程回执。

## 0.3.0 自查记录（2026-12-15）

对照赛事九项验收标准逐项给出本地与线上证据。以下「通过」是项目按公开材料完成的自检，不代表官方终审结论。

| # | 验收标准 | 自检 | 证据 |
|---|---|---|---|
| 1 | MoonBit 主实现，`moonc` 不低于 0.10.14 | 通过 | 全部核心库与两个命令用 MoonBit 实现；`moon.mod` 单包 + `cmd/demo`/`cmd/batch`。本机及 CI 的 `moonc` 为 0.10.21 系列，`moon check --deny-warn --target all` 通过。Node/Python 只做独立交叉核对，不承载库语义 |
| 2 | 公开 GitHub 仓库，有意义的提交历史 | 通过 | <https://github.com/niuniu513-ask/moon-howwhy>，PUBLIC，默认 main，MIT。0.3.0 的 WMC 引擎、基准、oracle、文档按主题分别提交；此前 0.1.0/0.2.0 的演化历史保留 |
| 3 | 源码结构清晰，核心功能真实可运行 | 通过 | `provenance.mbt` 多项式半环与派生量，`model_count.mbt` 编译式 WMC，`relation.mbt` 正关系代数，`json_io.mbt` 适配层；三个目标各 110 个测试通过；演示三目标输出一致 |
| 4 | README 可复现 | 通过 | README 给出依赖、安装、构建、测试、演示、基准、oracle、CLI 命令与预期输出；2026-12-15 按文档完整执行，日志在 `docs/verification.log` |
| 5 | CI 覆盖 check + build + test，线上成功 | 通过 | `.github/workflows/check.yml` 包含 `moon check --deny-warn --target all`、js/wasm/wasm-gc 构建/测试/演示、Python oracle、JSON 适配器；run [49529991981](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/49529991981) success |
| 6 | 至少一个可运行示例 | 通过 | `moon run cmd/demo --target js` 免参数输出：Ada 两条替代推导、事件概率、影响排名、最短来源集、删除来源后的 what-if、权限与 ETL 场景；`cmd/batch` 提供 JSON 批处理 |
| 7 | 核心测试覆盖边界与错误路径 | 通过 | 110 测试 × 三目标；新增 `model_count_wbtest.mbt` 覆盖独立单位子句、概率 0/1 常量、包含/重复因子、共享链与分量、非法权重、确定性预算耗尽；旧套件继续覆盖系数/规模/JSON/连接/删除边界。JS 插桩点覆盖率 640/661 = 96.8% |
| 8 | Mooncakes 已发布且可安装 | 通过 | `niuniu513-ask/moon-howwhy@0.3.0` 发布；独立模块 `moon add niuniu513-ask/moon-howwhy` 并运行新概率能力，安装验证记录见 `docs/VALIDATION.md` 与仓库说明 |
| 9 | OSI 许可证与来源合规 | 通过 | `LICENSE`/`moon.mod` 为 MIT；`THIRD_PARTY_NOTICES.md` 说明只使用 MoonBit 标准库，无第三方运行依赖；`SOURCES.md`、`docs/NOVELTY.md` 记录 semiring、luna-poly 等既有工作与差异；未复制外部实现 |

## 本次 0.3.0 的关键验证

- 精确概率由显式枚举改为编译式加权模型计数：包含消去、单项闭式、独立分量分解、Shannon 展开与记忆化；公开签名保持不变，属于内部算法升级。
- 旧 256 项 × 16 token 负载由 0.2.0 的 4.23 ms 降到本机 0.3.0 实测 19.00 µs；新增 4096 个独立单位子句约 70.62 ms、40 token 独立两因子项约 19.83 µs。详见 `docs/BENCHMARK.md`，仅作量级与回归参考。
- 独立交叉核对：240 组枚举/世界或闭式小用例、10 组 >16 token 的大负载闭式、960+20 条 Python 断言、80 组生成关系回归；全部通过。
- `scripts/verify.ps1` 完整执行退出码 0；`moon fmt --check`、`moon info`、全目标 check、三目标 build/test/demo 均通过。

## 明确未覆盖与诚实边界

- **native 运行**：本机没有 C 编译器，未执行 `moon test --target native`；`moon check --target all` 及 Linux CI 覆盖 native 类型检查。
- **官方终审**：官方审核结论仍由主办方给出；报名表已提交，申报书未经本次任务改动。
- **概率最坏情况**：编译式 WMC 仍是精确指数最坏算法，不宣称通用 #SAT；2,000,000 工作单位预算超限返回 `Err`。随机/稠密共享公式可能被拒绝，这是明确语义。
- **性能范围**：基准仅 js 本机单次，范围与波动已记录；wasm/wasm-gc 只验证正确性。
- **报名/奖金**：最终名次、奖励与验收日期以官方通知为准，本文件不作保证。

## 包内容

`moon publish` 打包后解压并运行 `moon check` 通过。归档只含源码、测试、文档、脚本、许可证与 README 等发布文件；不含 `申报书.md`、`.git`、`_build` 或工作区个人材料。
