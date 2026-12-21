# 终审验收自查

## 0.5.0 当前验收证据（2026-12-21）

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
