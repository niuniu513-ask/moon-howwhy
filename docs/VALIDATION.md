# 验证记录

## 0.4.0（2026-12-20）

- `scripts/verify.ps1` 验证格式、接口生成和全目标类型检查。JS、WasmGC 与 Wasm 各通过 115 项测试、构建及演示。
- `scripts/oracle.py` 用独立子集枚举核对 240 个删除结果，包括不同删除上限、零常量、重复来源和重叠路径。原有 240 组多项式与可能世界、10 组独立闭式概率、80 项生成关系回归继续覆盖。
- 新增回归覆盖 4096 个结果的边界、超出结果和工作上限、无解与空解、JSON 参数校验及旧请求兼容。概率用例验证 `1e-25` 与 `2e-25` 的独立事件并集仍约为 `3e-25`。
- 权限示例列出撤销两条替代路径的四组最小计划，并重算第一组的实际效果。文件示例的 `a*b+a*c` 返回 `[a]` 和 `[b,c]` 两组删除方案。
- 完整本地输出见 `verification.log`，线上检查见 [GitHub Actions](https://github.com/niuniu513-ask/moon-howwhy/actions)，注册表版本见 [Mooncakes](https://mooncakes.io/docs/niuniu513-ask/moon-howwhy)。Native 本机运行未测。

## 0.3.0（2026-12-15）历史记录

项目：`D:/moonbit/moon-howwhy`；仓库 <https://github.com/niuniu513-ask/moon-howwhy>。工具链：moon 0.1.20261117、moonc v0.10.21+06da1ed44、moonrun 0.1.20261117，Windows 11。

## 最终本地完整运行

执行 `scripts/verify.ps1`（exit 0）。0.3.0 的完整日志可从对应 Git 提交读取。该脚本依次执行版本、格式检查、接口生成/检查、全目标类型检查、三目标构建/测试/演示、Python oracle、最终格式化与 JS 测试、JSON 适配器。

| 检查 | 实测证据 |
|---|---|
| `moon fmt --check`、`moon info` | 通过；公开接口与生成的 `.mbti` 一致，公开 API 相对 0.2.0 未变 |
| `moon check --deny-warn --target all -j 1` | 通过（含 native 类型检查） |
| JS / wasm / wasm-gc | `moon build --deny-warn`、`moon test --deny-warn`、`moon run cmd/demo` 逐目标通过；三目标各 **110 passed, 0 failed** |
| 演示输出 | js/wasm/wasm-gc 三目标一致：Ada 两条独立推导 `[o1,s1]` 与 `[o2,s2]`，事件概率 0.8076000000000001，删除 s2 后只剩 `[o1,s1]` |
| `node scripts/cli.mjs examples.json` | `ok: true`，evaluation 0.5、probability 0.375；新增 tokens `[a,b,c]`、impacts `a=2,b=1,c=1`、smallest_witness `[a,b]` |
| `python scripts/oracle.py` | seed 20261204；240 组多项式/世界用例、960 条断言；另 10 组 >16 token 独立闭式大负载、20 条断言；生成 80 组原始推导回归用例，status passed |
| 覆盖后的最终 JS 测试 | `moon test --deny-warn --target js --enable-coverage -j 1`：110 passed, 0 failed |
| 覆盖率 | `moon coverage analyze -p niuniu513-ask/moon-howwhy -- -f summary`：json_io 86/89、relation 157/158、provenance 184/187、model_count 213/227，合计 **640/661 插桩点 = 96.8%**；21 个未覆盖点集中在防御性输入重验、预算传播错误、浮点夹取与不可达防御 |
| 基准 | `moon bench --target js --release`：8 项全绿，数字与局限见 `docs/BENCHMARK.md` |

## 独立核对与测试构成

- 110 个测试 = 80 个生成回归 + 30 个手写/检查用例；新增 6 个 WMC 单测覆盖独立单位子句 17/64/256/4096、确定性/不可能概率、被包含项与重复因子、共享链与独立分量、非法权重拒绝、确定性预算耗尽。
- `scripts/oracle.py` 以 Python 的精确分数/整数计数和独立闭式实现为参照，不调用库的概率算法；10 组大负载分别包含 17–256 个独立单位子句与 18–256 token 的独立两因子项（含重复因子与不同系数）。
- 开发期另有独立 `verify_wmc.mjs` 暴力枚举/DNF 闭式核对 360 组小规模公式，最大绝对偏差 8.44e-15；临时脚本位于工作区 `_scratch`，不随包发布。构建后 oracle 为最终可复现证据。
- 0.3.0 移除了旧枚举实现及 token≤16 的限制；旧 240 组/80 组仍保留为语义回归，新概率实现通过同样的公开结果断言。

## 发布与线上证据

- 线上 CI：run [49529991981](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/49529991981) 在代码提交 `389d8c83f95e6bc5492248b4721b2100325288ac` 上 success，执行 `moon check --deny-warn --target all`、三目标构建/测试/演示、Python oracle 和 JSON 适配器。
- 发布：`moon publish --dry-run` 检查通过，随后 `moon publish` 发布 0.3.0；发布包已解压复验 `moon check`。
- GitHub Release：`v0.3.0`，仓库 <https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.3.0>。
- Mooncakes 回读：模块 `niuniu513-ask/moon-howwhy` 的 latest 为 `0.3.0`、`yanked: false`，详情以 <https://mooncakes.io/docs/niuniu513-ask/moon-howwhy> 为准。
- 独立消费：在与本仓库隔离的新 MoonBit 模块中 `moon add niuniu513-ask/moon-howwhy`，解析 0.3.0 后调用 `probability`、`impacts`、`tokens` 等公开 API，验证新版本可安装；详细命令与输出记录在最终交付说明。

## 边界

- 本机没有 C 编译器，native 运行未执行；`moon check --target all` 覆盖 native 类型检查。
- 线上 CI 使用安装的工具链，本地格式检查只代表固定版本 0.1.20261117。
- `moon fmt --check` 依赖 PATH 中可用的 `git`/`diff`；普通已安装 Git 的开发环境或 CI 自带。
- `scripts/oracle.py` 运行前需有当前 JS 构建；`scripts/verify.ps1` 已按顺序构建。
