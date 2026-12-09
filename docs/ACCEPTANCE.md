# 终审验收自查 — 0.2.0（2026-12-09）

对照赛事九项验收标准逐项给出证据与结论。三态结论：**通过** = 有可复核的实测证据；**部分** = 有证据但存在明确未覆盖范围；**未覆盖** = 本次没有证据。

| # | 验收标准 | 结论 | 证据 |
|---|---|---|---|
| 1 | MoonBit 为主实现，`moonc` 不低于 0.10.14 | 通过 | 全部核心代码是 MoonBit（`moon.mod` 单包 + 两个可执行子包），无其他语言实现的主逻辑；本机 `moonc v0.10.21+06da1ed44`、`moon 0.1.20261117`。`scripts/cli.mjs` 与 `scripts/oracle.py` 只做交叉核对，不参与库行为 |
| 2 | 公开 GitHub 仓库，有意义的提交历史 | 通过 | <https://github.com/niuniu513-ask/moon-howwhy>，PUBLIC，默认分支 main，MIT；25 个提交，2026-12-04 建库、2026-12-09 增补 0.2.0，按 `feat`/`fix`/`test`/`docs`/`perf`/`chore` 分层，单个提交只做一件事 |
| 3 | 源码结构清晰，核心功能真实可运行 | 通过 | `provenance.mbt`（多项式半环与派生量）、`relation.mbt`（关系代数与 token 分配）、`json_io.mbt`（适配层）职责分离；`moon check --deny-warn --target all -j 1` 通过；`moon run cmd/demo` 在 js/wasm/wasm-gc 三目标输出逐行一致 |
| 4 | README 可复现 | 通过 | README 给出安装、构建、测试、演示、基准、oracle、CLI 的完整命令与预期输出；2026-12-09 按 README 逐条执行，结果与文中描述一致（见 `docs/VALIDATION.md`） |
| 5 | CI 覆盖 check + build + test，线上成功 | 通过 | `.github/workflows/check.yml`：`moon check --deny-warn --target all`、三个目标各自 `moon build`/`moon test`/`moon run cmd/demo`、`python scripts/oracle.py`、`node scripts/cli.mjs`；run [48211527577](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/48211527577) 在 67cfedb 上 success（19s） |
| 6 | 至少一个可运行示例 | 通过 | `moon run cmd/demo --target js` 无需参数即可跑：订单×库存的 Ada 双推导、witnesses、事件概率 0.8076000000000001、影响排名（s2 计数 2）、最短来源集 `["o1","s1"]`、删 s2 重算、权限审计、ETL 对账；`cmd/batch` 另有 JSON 批处理入口 |
| 7 | 核心测试覆盖边界与错误路径 | 通过 | 104 个测试 × 三目标；`edge_wbtest.mbt` 逐条触发 JSON 体积/批量/语法/结构/数值错误、多项式与关系的每个资源上限、连接 work limit 与输出行上限、派生操作的重新校验与溢出；`inspection_wbtest.mbt` 覆盖新 API 的计数、排序、并列与空输入；库代码行覆盖率 98.2%（448/456），未覆盖 23 行均为对已校验值的防御分支 |
| 8 | Mooncakes 已发布且可安装 | 通过 | `niuniu513-ask/moon-howwhy@0.2.0` 已发布（`moon publish` 服务端 200 OK）；独立模块 `moon add niuniu513-ask/moon-howwhy` 拉到 0.2.0，调用 `impacts`/`smallest_witness`/`influence`/`tokens` 运行得到 `[a=2, b=1, c=1]`、`[a, b]`、`2`、`[a, b, c]` |
| 9 | OSI 许可证与来源合规 | 通过 | `LICENSE` 为 MIT，`moon.mod` 声明 `license = "MIT"`；无第三方运行依赖，`THIRD_PARTY_NOTICES.md` 说明仅用 MoonBit 标准库；`SOURCES.md` 列出来源与检索范围，`docs/NOVELTY.md` 记录与既有工作的差异 |

## 明确未覆盖

- **native 目标运行**：本机没有 C 编译器，`moon test --target native` 无法构建运行时。CI 的 `moon check --target all` 覆盖 native 的类型检查，运行未覆盖。
- **格式化跨版本**：`moon fmt --check` 是本机固定工具链的提交门槛，CI 使用官方最新工具链，只校验类型与测试，不比较格式。
- **性能跨平台**：基准只在 js 目标、本机单次运行，见 `docs/BENCHMARK.md` 的局限说明。
- **规模**：token ≤ 16、项数/行数 ≤ 4096 等上限是设计选择，超限返回 `Err`，不是待修的性能缺陷。

## 包内容合规

`moon publish` 生成的 `niuniu513-ask-moon-howwhy-0.2.0.zip` 已逐项核对：不含 `申报书.md`、不含个人信息、不含构建产物与临时文件，只含源码、测试、文档、脚本与许可证。
