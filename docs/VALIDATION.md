# 验证记录 — 2026-12-04

源码：`D:/moonbit/moon-howwhy`，git 仓库已初始化并推送到 <https://github.com/niuniu513-ask/moon-howwhy>。
本地工具链：moon 0.1.20261117、moonc v0.10.21+06da1ed44、moonrun 0.1.20261117，Windows 11。
复现命令：`scripts/verify.ps1`（完整终端记录见 `docs/verification.log`）。

| 检查 | 实测结果 |
|---|---|
| `moon fmt --check`、`moon info` | 通过；生成的 `pkg.generated.mbti` 与 `cmd/*/pkg.generated.mbti` 包名为 `niuniu513-ask/moon-howwhy` |
| `moon check --deny-warn --target all -j 1` | 通过 |
| JS 构建 + 测试 + 演示 | 通过；**90 个测试全部通过** |
| Wasm 构建 + 测试 + 演示 | 通过；**90 个测试全部通过** |
| WasmGC 构建 + 测试 + 演示 | 通过；**90 个测试全部通过** |
| `moon run cmd/demo --target js` | 三类工作流输出正常：Ada 两条独立推导、witnesses `[["o1","s1"],["o2","s2"]]`、事件概率 0.8076000000000001、删 s2 后仅保留 o1/s1 |
| JSON 适配器 `node scripts/cli.mjs examples.json` | `ok: true`，`evaluation` 0.5，`probability` 0.375 |
| 独立 Python oracle `python scripts/oracle.py` | seed 20261204，**240 组多项式/世界用例、960 条断言**，另生成 **80 组原始推导回归用例**，全部通过 |
| 发布包自检 | `moon publish` 打包后解压到临时目录再跑 `moon check`，通过 |
| GitHub Actions | run 47339990693 通过：类型检查、js/wasm/wasm-gc 构建+测试+演示、oracle、JSON 适配器 |
| Mooncakes | `niuniu513-ask/moon-howwhy@0.1.0` 已上架（注册表 API 返回 `"version":"0.1.0","yanked":false`） |
| 消费端安装 | 独立模块 `moon add niuniu513-ask/moon-howwhy` 后编译、运行 `moon test --target js` 通过 |

90 个测试由 10 个手写用例与 80 个生成的原始推导用例组成。手写用例覆盖半环恒等式与系数上限、重复 token 求导、重叠世界的概率、连接/投影/并集/删除、自连接的 bag 语义、零列与空关系、模式错误、防御性拷贝、JSON 错误与重复键、资源预算与 Unicode token 规范化。

## 0.2.0 复验 — 2026-12-09

同一台机器、同一工具链（moon 0.1.20261117、moonc v0.10.21+06da1ed44）。

| 检查 | 实测结果 |
|---|---|
| `moon fmt`、`moon info` | 通过，`pkg.generated.mbti` 与新 API 一致 |
| `moon check --deny-warn --target all -j 1` | 通过 |
| `moon test --deny-warn --target js -j 1` | **104 passed, 0 failed** |
| `moon test --deny-warn --target wasm -j 1` | **104 passed, 0 failed** |
| `moon test --deny-warn --target wasm-gc -j 1` | **104 passed, 0 failed** |
| `moon run cmd/demo`（js/wasm/wasm-gc） | 三目标输出逐行一致；新增影响排名 `s2=2, o1=1, o2=1, o3=1, s1=1` 与最短来源集 `["o1","s1"]` |
| `moon bench --target js --release` | 6 项基准全绿，数字见 `docs/BENCHMARK.md` |
| 覆盖率（`--enable-coverage` + `moon coverage analyze`） | 库代码 448/456 行 = 98.2% |
| `node scripts/cli.mjs examples.json` | `ok: true`，`evaluation` 0.5、`probability` 0.375，新增 `tokens`/`impacts`/`smallest_witness` 字段正确 |
| `python scripts/oracle.py` | seed 20261204，240 组多项式/世界（960 断言）+ 80 组原始推导回归，passed |
| GitHub Actions | run [48211527577](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/48211527577) 在 67cfedb 上 success（19s） |
| `moon publish` | 服务端 200 OK；打包 zip 在临时目录解压后 `moon check` 通过 |
| Mooncakes | `niuniu513-ask/moon-howwhy@0.2.0` 可拉取 |
| 消费端安装 | 新模块 `moon add niuniu513-ask/moon-howwhy` 解析到 0.2.0，调用 `impacts`/`smallest_witness`/`influence`/`tokens` 输出 `[a=2, b=1, c=1]`、`[a, b]`、`2`、`[a, b, c]` |

104 个测试 = 10 个手写用例 + 6 个检查 API 用例 + 8 个边界/错误用例 + 80 个生成的原始推导用例。九项验收标准逐条对照见 `docs/ACCEPTANCE.md`。

## 边界

- 本机没有 C 编译器，native 目标未执行；CI 的 `moon check --target all` 覆盖 native 的类型检查，但不覆盖 native 运行。
- CI 安装官方最新工具链，格式化规则会随版本漂移，因此 `moon fmt --check` 只作为本地固定工具链的提交门槛，CI 不比较格式。
- oracle 通过 Node 调用 JS 构建产物 `cmd/batch`，运行前需 `moon build cmd/demo cmd/batch --target js`（`scripts/verify.ps1` 已按此顺序执行）。