# moon-howwhy

纯 MoonBit 的关系查询来源解释库。给原始记录分配 token，执行选择、投影、并集和自然连接后，结果仍携带“由哪些记录、通过哪些替代路径产生”的多项式，可做删除影响分析、最小充分来源集合和独立事件概率计算。

[![CI](https://github.com/niuniu513-ask/moon-howwhy/actions/workflows/check.yml/badge.svg)](https://github.com/niuniu513-ask/moon-howwhy/actions/workflows/check.yml)
[![mooncakes.io](https://img.shields.io/badge/mooncakes.io-niuniu513--ask%2Fmoon--howwhy-blue)](https://mooncakes.io/docs/niuniu513-ask/moon-howwhy)

包名 `niuniu513-ask/moon-howwhy`，版本 0.4.0，MIT，无第三方运行依赖。用 `moon add niuniu513-ask/moon-howwhy` 安装，已有依赖可加 `--upgrade`。[GitHub 仓库](https://github.com/niuniu513-ask/moon-howwhy)

## 真实工作流

1. **查询解释与供应链数据核对**：分析人员输入订单表和库存表，连接后投影客户，输出每个客户来自哪些“订单 AND 库存”组合。删除某批库存记录，可重算哪些客户结果保留。
2. **权限路径审计**：平台开发者输入成员关系与组授权表，得到每项权限的最小充分记录集。给定撤销条数上限，库会列出能阻断全部授权路径的最小方案，再用 `delete_tokens` 模拟应用其中一组。模型适用于正向授权关系。
3. **ETL 重复数据诊断**：数据工程师合并多个来源的同一发票，保留 bag 重数与每个输入行的贡献；查询形式导数或删除一个输入 token，解释重复结果是否消失。程序不自行决定哪条业务记录应当去重。

三个合成数据场景均在 `cmd/demo/main.mbt` 中运行。

## 使用

需要 MoonBit 工具链，当前验证版本为 `moonc v0.10.21`（2026-11-16）。JS 示例需要 Node.js；独立对照脚本需要 Python 3.10+ 标准库。

在本项目目录运行：

```powershell
moon check --deny-warn --target all -j 1
moon build --deny-warn --target js -j 1
moon test --deny-warn --target js -j 1
moon run cmd/demo --target js
moon bench --target js --release
moon build cmd/demo cmd/batch --target js
node scripts/cli.mjs examples.json
python scripts/oracle.py
```

当前工作区若没有 `moon` 命令，可先设置：

```powershell
$env:MOON_HOME = 'D:/moonbit/_tools/moon-audit-20261118'
$env:PATH = "$env:MOON_HOME/bin;$env:PATH"
```

其他环境使用实际安装路径。JS、Wasm、WasmGC 均已构建和测试；未验证 Native 执行。`scripts/verify.ps1` 可复现开发检查。

## API 示例

调用方包的 `moon.pkg` 导入 `"niuniu513-ask/moon-howwhy" @why`（或用 `moon add niuniu513-ask/moon-howwhy` 后由 `moon.pkg` 自动引入），示例主体：

```moonbit
let orders = @why.source(
  ["customer", "product"],
  [["Ada", "P1"], ["Ada", "P2"]],
  ["o1", "o2"],
).unwrap()
let stock = @why.source(
  ["product"], [["P1"], ["P2"]], ["s1", "s2"],
).unwrap()
let result = @why.project(
  @why.natural_join(orders, stock).unwrap(), ["customer"],
).unwrap()
let explanation = result.rows[0].annotation
let sufficient = @why.witnesses(explanation).unwrap()
// sufficient = [["o1", "s1"], ["o2", "s2"]]
let remaining = @why.delete_tokens(result, ["s2"]).unwrap()
// 哪条输入记录值得先核对：库存 s2 参与两条推导，其余各一条
let ranked = @why.relation_impacts(result).unwrap()
// ranked[0] = { token: "s2", count: 2 }
// 最短的充分来源集合
let shortest = @why.smallest_witness(explanation).unwrap()
// shortest = ["o1", "s1"]
let plans = @why.minimal_deletions(explanation, 2).unwrap()
// plans = [["o1", "o2"], ["o1", "s2"], ["o2", "s1"], ["s1", "s2"]]
let after = @why.delete_tokens(result, plans[0]).unwrap()
// after.rows = []
```

完整公开签名见 `pkg.generated.mbti`。

| API | 输入 → 输出 |
|---|---|
| `source` / `relation` | 源表或注释行 → 校验、合并同值元组后的关系 |
| `select_equal` / `project` / `rename` | 关系 → 筛选、列投影或重命名 |
| `union_all` / `natural_join` | 两个关系 → 注释加法或乘法传播 |
| `delete_tokens` | 关系、删除 token → 精确保留未使用这些 token 的推导 |
| `polynomial` / `token` / `constant` | 非负整数项 → 规范多项式 |
| `add` / `multiply` / `derivative` | 注释 → 合并、组合或形式灵敏度 |
| `evaluate` | 注释、非负实数权重 → 半环代入值 |
| `survives` / `witnesses` | 注释 → 删除后的存在性 / 包含意义下最小充分 token 集 |
| `minimal_deletions` | 注释、最多删除数 → 全部包含最小的删除方案，按大小和字典序排序 |
| `probability` | 注释、独立 token 概率 → 精确事件概率（编译式加权模型计数，有确定性工作预算） |
| `tokens` | 注释 → 出现过的全部 token，去重并按字典序 |
| `influence` / `impacts` | 注释、token → 单个或全部 token 的影响计数，按计数降序、token 升序 |
| `smallest_witness` | 注释 → 最短充分来源集合，并列取字典序最小 |
| `relation_impacts` | 关系 → 整表影响计数汇总与排名 |

## 语义与边界

注释 `a*b + a*c` 表示两条替代推导；同值结果合并时相加，连接时相乘。`a*a` 保留重复使用同一记录的事实，系数记录 bag 重数。`witnesses` 将重复因子视为同一事件并去除非最小超集，给出全部包含最小的充分来源集；要找其中最短的一组用 `smallest_witness`，两者都不解释不存在的结果。`influence` 是 `derivative` 在全 1 代入下的取值，`impacts` 按「计数降序、token 字典序升序」排好，可直接当作核对顺序；`relation_impacts` 把整张关系里出现的 token 跨行累加。

`minimal_deletions(a*b + a*c, 2)` 对应两种方案 `[a]` 与 `[b,c]`。每组都阻断全部推导，恢复组内任意一条记录就会恢复一条推导。删除上限为 0–16。零多项式返回 `[[]]`，表示结果原先就不存在。常量推导或上限内无解时返回 `[]`。搜索超过 2,000,000 工作单位或结果超过 4096 组时返回错误。

`evaluate` 是通常的非负实数代入，**不能直接当成事件概率**。`a*b+a*c` 在三者概率均为 0.5 时，代入值是 0.5，而事件概率是 0.375；`probability` 在替代推导 DNF 上做精确加权模型计数（子句包含消去、单项闭式、独立分量分解、Shannon 展开与记忆化），通过共享 token 的同一可能世界避免重复计数。token 之间须独立；同名 token 在所有关系中表示同一输入事件。不同来源的不同记录必须使用全局唯一 token；有意复用 token 才表示共享来源/自连接。

关系采用字符串单元格、精确相等与 bag 语义；列名唯一，自然连接按同名列相等，无公共列时做笛卡尔积；零列关系受支持。`project` 不执行 SQL DISTINCT。无 SQL 解析、NULL 三值逻辑、差集、否定、outer join、聚合、递归查询或数据库连接器。本期 API 是正关系代数内核，未来适配层可直接构造 `Relation`，但这些未来能力不计作已完成。

采用**展开的规范稀疏多项式**，不是压缩电路，也不承诺大规模查询性能。上限：64 列，4096 输入/输出行，4096 规范项，单项次数 64，系数 0..10^9；规范化输入或乘法工作项最多 65536；连接输入行对最多 65536。`probability` 不预设 token 数上限，也不枚举全部世界；它用单次调用 2,000,000 个确定性工作单位的预算约束最坏情况（含稠密 #P 困难公式），超限返回 `Err("probability work limit 2000000")`，不返回近似或截断结果。多项式与关系公开记录方便集成，公开操作重新校验并复制数组；调用方不应并发修改传入数组。

## JSON 与验证

`examples.json` 是多项式评估批次。`cmd/batch` 接受一个 JSON 数组参数，`scripts/cli.mjs` 从文件或标准输入读取并分块转交 MoonBit。每项有 `terms` 与 `weights`，返回规范项、代入值、概率和最小来源集。传入可选整数 `max_deletions` 后，响应额外返回 `minimal_deletions`。批次权重须在 [0,1]，一般非负权重使用库 `evaluate`。单个解析输入上限为 1,000,000 UTF-16 code units 和 1000 项请求，`cmd/batch` 拒绝重复 JSON 键。任一项失败则整个批次返回错误。CLI 的单项大小还受操作系统参数限制。

`scripts/oracle.py` 独立核对 240 组多项式和可能世界结果、240 组最小删除方案及 10 组大负载闭式概率，并从原始行对生成 80 个关系回归测试。全部 115 个测试在 JS、WasmGC 和 Wasm 上各运行一次。运行记录见 `docs/VALIDATION.md`，设计取舍见 `docs/DESIGN.md`，验收证据见 `docs/ACCEPTANCE.md`。

## 生态关系与赛事

通用多项式、半环、数据血缘图均已有 MoonBit 项目，本项目不声称发明这些基础能力。独立价值是**由关系运算自动推导行级备选/合取来源，并保持可执行的删除与解释语义**。已与 MedSeal、MoonLineage、MoonFlowGraph、Fathom SQL、luna-poly 比较；结果、原始查询范围和未查到的内容见 `SOURCES.md` 和 `docs/NOVELTY.md`。

截至 2026-12-15，有限公开检索未发现相同核心，不是全网零重叠保证。比赛适用信息见 `docs/CONTEST.md`。

可在 [GitHub Actions](https://github.com/niuniu513-ask/moon-howwhy/actions) 查看运行结果，在 [Mooncakes](https://mooncakes.io/docs/niuniu513-ask/moon-howwhy) 查看发布版本。变更历史见 `CHANGELOG.md`，参与开发见 `CONTRIBUTING.md`。
