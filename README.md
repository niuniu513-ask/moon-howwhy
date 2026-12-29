# moon-howwhy

纯 MoonBit 的关系查询来源解释库。给原始记录分配 token，执行选择、投影、并集、重命名和自然连接后，结果仍携带“由哪些记录、通过哪些替代路径产生”的多项式。可在精确概率下做条件化与逐记录归因，按单次核对预期能消去的结果方差排定检查顺序，求解有预算、成本和保护约束的删除方案，并把结论导出为转义安全的 Markdown 审计报告。

[![CI](https://github.com/niuniu513-ask/moon-howwhy/actions/workflows/check.yml/badge.svg)](https://github.com/niuniu513-ask/moon-howwhy/actions/workflows/check.yml)
[![mooncakes.io](https://img.shields.io/badge/mooncakes.io-niuniu513--ask%2Fmoon--howwhy-blue)](https://mooncakes.io/docs/niuniu513-ask/moon-howwhy)

包名 `niuniu513-ask/moon-howwhy`，版本 0.6.0，MIT，无第三方运行依赖。用 `moon add niuniu513-ask/moon-howwhy` 安装，已有依赖可加 `--upgrade`。[GitHub 仓库](https://github.com/niuniu513-ask/moon-howwhy)

## 真实工作流

1. **查询解释与供应链数据核对**：分析人员输入订单表和库存表，连接后投影客户，输出每个客户来自哪些“订单 AND 库存”组合。删除某批库存记录，可重算哪些客户结果保留。
2. **权限路径审计**：平台开发者输入成员关系与组授权表，可用等值连接、多值筛选与关系注解得到每项权限的最小充分记录集或整张授权表的符号解释。给定撤销条数上限，库会列出全部包含最小的阻断方案；给定每条撤销操作的工单成本、不可撤销的受保护记录及已确定必删项，`best_deletion_plans` 返回预算内最便宜的前若干方案，再用 `delete_tokens` 模拟应用。模型适用于正向授权关系。
3. **ETL 重复数据诊断**：数据工程师合并多个来源的同一发票，保留 bag 重数与每个输入行的贡献；查询形式导数或删除一个输入 token，解释重复结果是否消失。程序不自行决定哪条业务记录应当去重。

三个合成数据场景均在 `cmd/demo/main.mbt` 中运行。

## 使用

需要 MoonBit 工具链，当前验证版本为 `moon 0.1.20261218`、`moonc v1.0.0-rc3+59b6157b9`、`moonrun 0.1.20261218`（2026-12-27 验收指南要求 `moonc ≥ 1.0.0-rc3`）。JS 示例需要 Node.js；独立对照脚本需要 Python 3.10+ 标准库。Windows 的 Native 目标另需 MSVC x64 Build Tools（Visual C++ 生成工具与 Windows SDK）；`scripts/verify.ps1` 会用 `vswhere` 自动加载 `vcvars64.bat`，也可用 `-VcVars` 或 `MOON_VCVARS` 指定。

在本项目目录运行：

```powershell
moon check --deny-warn --target all -j 1
moon build --deny-warn --target js -j 1
moon test --deny-warn --target js -j 1
moon run cmd/demo --target js
moon bench --target js --release
moon build cmd/demo cmd/batch --target js
node scripts/cli.mjs examples.json
node scripts/cli.mjs extended-examples.json
node scripts/check-cli.mjs
python scripts/oracle.py
```

当前工作区若没有 `moon` 命令，可先设置：

```powershell
$env:MOON_HOME = 'D:/moonbit/_tools/moon-acceptance-20261227'
$env:PATH = "$env:MOON_HOME/bin;$env:PATH"
```

其他环境使用实际安装路径。Native、JS、WasmGC、Wasm 四个目标均已构建、测试并运行演示；Windows Native 使用 MSVC x64，也可在已加载 `vcvars64.bat` 的 Developer Command Prompt 中直接运行 `moon build/test/run --target native`。`scripts/verify.ps1` 可复现版本检查、格式化、类型检查、四目标构建/测试/演示、独立 oracle、基础/扩展 JSON 示例及 JSON 适配器契约回归（`check-cli.mjs`）。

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

// 加权、带约束的阻断方案。策略 a*b + a*c + b*c：a 必删且成本 2；
// b 受保护；删 a 后还须删 c，所以预算 3 的唯一方案成本为 3。
let policy = @why.polynomial([
  { "coefficient": 1, "factors": ["a", "b"] },
  { "coefficient": 1, "factors": ["a", "c"] },
  { "coefficient": 1, "factors": ["b", "c"] },
]).unwrap()
let best = @why.best_deletion_plans(
  policy, { "a": 2 }, ["b"], ["a"], 3, 8).unwrap()
// best = [{ removed: ["a", "c"], cost: 3 }]

// 在其他记录已知成立/失效时，事件概率是多少；每条记录最多改变多少概率
let conditioned = @why.conditional_probability(
  explanation, { "o1": 0.5, "o2": 0.4, "s1": 0.3, "s2": 0.1 }, { "o1": true })
let drivers = @why.probability_impacts(
  explanation, { "o1": 0.5, "o2": 0.4, "s1": 0.3, "s2": 0.1 })

// 尚无新证据时，先核对哪条记录最有机会缩小结果的不确定性
let next_checks = @why.inspection_priorities(
  explanation, { "o1": 0.5, "o2": 0.4, "s1": 0.3, "s2": 0.1 }, {})
// next_checks[0].token == "s1"，预期方差下降约 0.048384
// next_checks[1].token == "o1"，预期方差下降约 0.020736

// 给任意工具或代码托管平台阅读的安全 Markdown
let report = @why.audit_markdown(
  explanation, { "o1": 0.5, "o2": 0.4, "s1": 0.3, "s2": 0.1 }).unwrap()
let plan_report = @why.deletion_plan_markdown(
  policy, { "a": 2 }, ["b"], ["a"], 3, 8).unwrap()
```

上例的 `explanation` 是 `o1*s1 + o2*s2`。新算子与报告函数均返回 `Result`，可直接用 `unwrap()` 或向上传递错误。

完整公开签名见 `pkg.generated.mbti`。

| API | 输入 → 输出 |
|---|---|
| `source` / `relation` | 源表或注释行 → 校验、合并同值元组后的关系 |
| `select_equal` / `select_in` | 关系、列与单值/多值候选集 → 字符串精确匹配筛选 |
| `project` / `rename` / `rename_column` | 关系 → 列投影、整表列映射或单列安全改名 |
| `union_all` / `natural_join` | 两个关系 → 注释加法或乘法传播 |
| `equi_join` | 两个关系与左右键列名列表 → 支持异名键、复合键和多对多匹配的内连接 |
| `relation_annotation` | 关系 → 跨全部结果行汇总的符号注解多项式 |
| `delete_tokens` | 关系、删除 token → 精确保留未使用这些 token 的推导 |
| `polynomial` / `token` / `constant` | 非负整数项 → 规范多项式 |
| `add` / `multiply` / `derivative` | 注释 → 合并、组合或形式灵敏度 |
| `evaluate` | 注释、非负实数权重 → 半环代入值 |
| `survives` / `witnesses` | 注释 → 删除后的存在性 / 包含意义下最小充分 token 集 |
| `minimal_deletions` | 注释、最多删除数 → 全部包含最小的删除方案，按大小和字典序排序 |
| `probability` | 注释、独立 token 概率 → 精确事件概率（编译式加权模型计数，有确定性工作预算） |
| `conditional_probability` | 注释、权重、已知真假记录 → 条件事件概率，不除以证据概率 |
| `probability_impacts` | 注释、权重 → 每条记录 fixed-true/fixed-false 的条件概率与差值，按差值降序 |
| `inspection_priorities` | 注释、权重、已有证据 → 未固定且非退化的候选记录按单步预期方差下降排序 |
| `best_deletion_plans` | 注释、成本表、保护/必删约束、预算、数量上限 → 按成本/长度/字典序排列的可行方案 |
| `tokens` | 注释 → 出现过的全部 token，去重并按字典序 |
| `influence` / `impacts` | 注释、token → 单个或全部 token 的影响计数，按计数降序、token 升序 |
| `smallest_witness` | 注释 → 最短充分来源集合，并列取字典序最小 |
| `relation_impacts` | 关系 → 整表影响计数汇总与排名 |
| `explain_markdown` / `audit_markdown` | 注释（及权重） → 转义安全的来源解释报告 / 概率审计报告 |
| `deletion_plan_markdown` | 注释与删除约束 → 同参数的 Markdown 方案报告 |
| `polynomial_from_json` / `relation_from_json` | 严格 JSON 文本 → 经结构和值校验、规范化的多项式 / 关系 |

## 语义与边界

注释 `a*b + a*c` 表示两条替代推导；同值结果合并时相加，连接时相乘。`a*a` 保留重复使用同一记录的事实，系数记录 bag 重数。`witnesses` 将重复因子视为同一事件并去除非最小超集，给出全部包含最小的充分来源集；要找其中最短的一组用 `smallest_witness`，两者都不解释不存在的结果。`influence` 是 `derivative` 在全 1 代入下的取值，`impacts` 按「计数降序、token 字典序升序」排好，可直接当作核对顺序；`relation_impacts` 把整张关系里出现的 token 跨行累加。

`minimal_deletions(a*b + a*c, 2)` 对应两种方案 `[a]` 与 `[b,c]`。每组都阻断全部推导，恢复组内任意一条记录就会恢复一条推导。删除上限为 0–16。零多项式返回 `[[]]`，表示结果原先就不存在。常量推导或上限内无解时返回 `[]`。搜索超过 2,000,000 工作单位或结果超过 4096 组时返回错误。

`evaluate` 是通常的非负实数代入，**不能直接当成事件概率**。`a*b+a*c` 在三者概率均为 0.5 时，代入值是 0.5，而事件概率是 0.375；`probability` 在替代推导 DNF 上做精确加权模型计数（子句包含消去、单项闭式、独立分量分解、Shannon 展开与记忆化），通过共享 token 的同一可能世界避免重复计数。token 之间须独立；同名 token 在所有关系中表示同一输入事件。不同来源的不同记录必须使用全局唯一 token；有意复用 token 才表示共享来源/自连接。

### 条件概率与逐记录归因

`conditional_probability(p, probabilities, evidence)` 是 DNF 上的代数条件化：把证据为 `true` 的因子从推导中消去，含证据为 `false` 的推导删除，然后对剩余公式用 `probability` 精确计数。返回的就是 `P(p 成立 | evidence)`，无需也不除以证据的先验概率；空 evidence 等同无条件概率，固定记录不再需要权重。evidence 中未知 token 会报错，即使它没有概率。

`probability_impacts(p, probabilities)` 对每个 token 分别计算 `present = P(p | token=true)`、`absent = P(p | token=false)` 和 `delta = present - absent`。三者均为非负单调事件下的精确概率差；`delta` 是可归因的概率影响，不是 `evaluate` 的期望重数灵敏度。排序先按 `delta` 降序，再按 token 字典序；返回项是公开的 `ProbabilityImpact`。

### 下一次核对哪条记录

`probability_impacts` 告诉你固定一条记录为真相对固定为假能拉高多少概率，却没有考虑“还不知道它是真还是假”。`inspection_priorities(p, probabilities, evidence)` 补上这一步：对每个未在 `evidence` 中固定、且先验 `prior` 严格位于 `(0, 1)` 的 token，分别求 `present = P(p | evidence, token=true)` 与 `absent = P(p | evidence, token=false)`。令 `q = |present - absent|`，返回

```text
expected_variance_reduction = prior * (1 - prior) * q * q
```

这是结果指示变量的全方差公式：在已有证据下，观察到该记录后，结果的条件期望本身仍有方差 `Var(E[R | evidence, token])`；它正是预期能消去的 `E[Var(R | evidence, token)]` 的补量。按这个值降序、token 升序排列。`prior` 是原始权重，`present`、`absent` 都是条件于已有证据的概率，`delta = present - absent`（对单调事件理论非负，返回时截去浮点负噪声）。每项是公开的 `InspectionPriority`。

它排序的是**一次检查**的预期方差收益，不是熵或互信息，也不是因果效应、记录可信度或影响计数。收益大只表示答案对这条记录更敏感、核对它更可能缩小不确定性，不表示这条记录更可能是错的。接口没有检查成本字段；单步收益第一名不等于任何预算下的最优检查策略，连续选择时应把已观察结果写回 `evidence` 后重算，或由调用方按成本折算。先验为 0 或 1 的记录没有可消去的先验方差，固定记录无需再检查，两者都不进入候选。

概率只对未固定 token 要求提供，已提供的权重仍须有限并在 `[0,1]`；未知证据、缺少候选权重、非法公式、超过 128 个不同 token 或候选条件计数超出预算时整个调用返回 `Err`，不返回部分排名。每个候选各做一次真、一次假的条件计数，每次都重新受 `probability` 的确定性工作预算约束。

### 加权删除方案与约束

`best_deletion_plans(p, costs, protected_tokens, required_tokens, max_cost, limit)` 将恢复成本纳入阻断决策：未列出的 token 成本为 1，显式成本须为 `1..1000000000`；受保护 token 被禁止删除；必删 token 必须真实出现、不可同时受保护，成本固定计入，包含它的推导视为已阻断，且不参与可选部分的最小性判定。目标是阻断所有剩余推导，同时让可选删除项保持包含极小；正成本保证加入冗余项不会更优。

返回值按总成本升序、删除数量升序、删除 token 字典序升序排列，仅保留最前面的 `limit` 项（`1..64`）。预算 `max_cost` 为 `0..1000000000`。输入恒假（零多项式）时只有必删项这一组可行的空阻断方案，成本为必删项成本；无可行方案返回空数组；恒真项（空因子）返回错误。搜索最多计 5,000,000 个工作单位，耗尽返回固定错误而不截断结果。

### 规范化与转义安全的报告

`explain_markdown` 输出规范化的推导、符号影响排名、全部最小充分来源集与最短解释；`audit_markdown` 在其上追加根事件的精确概率、归因条数与每条记录的 `present/absent/delta`；`deletion_plan_markdown` 输出预算、限制、约束、显式成本和实际返回的方案。三者都先执行与对应计算 API 相同的校验，错误原样返回，不输出半份报告。

任意 token 显示为行内代码时先做 JSON 编码，因此换行、控制字符、引号与反斜线都可读且不会注入 Markdown；围栏长度根据内容内最长连续反引号动态增加。普通 token 因而显示为带双引号的 `"a"`。报告是文本视图，不是 SQL 或可由程序逆解析的格式；精确数据仍用公开记录类型与其 JSON 派生。

### 关系算子与边界

`select_in` 保留目标列等于给定候选中任意一项的行，重复候选值不影响结果；`rename_column` 只改一列，拒绝空名与已占用名，同名为幂等操作。`equi_join` 接受左右各自的键列列表，按对应位置等值配对，不要求同名；实现校验后双重遍历行对并比较相应键值，不做哈希分组，代价为 `O(|L| × |R| × 键数)`。左右行数乘积超过 65,536 在配对前返回错误，输出超过 4,096 行也返回错误。输出保留全部左列与非键右列，若右表非键列与左列重名则返回歧义错误。

关系采用字符串单元格、精确相等与 bag 语义；列名唯一，自然连接按同名列相等，无公共列时做笛卡尔积；零列关系受支持。`project` 不执行 SQL DISTINCT。无 SQL 解析、NULL 三值逻辑、差集、否定、outer join、聚合、递归查询或数据库连接器。本期 API 是正关系代数内核，未来适配层可直接构造 `Relation`，但这些未来能力不计作已完成。

采用**展开的规范稀疏多项式**，不是压缩电路，也不承诺大规模查询性能。上限：64 列，4096 输入/输出行，4096 规范项，单项次数 64，系数 0..10^9；规范化输入或乘法工作项最多 65536；连接输入行对最多 65536。`probability` 不预设 token 数上限，也不枚举全部世界；它用单次调用 2,000,000 个确定性工作单位的预算约束最坏情况（含稠密 #P 困难公式），超限返回 `Err("probability work limit 2000000")`，不返回近似或截断结果。多项式与关系公开记录方便集成，公开操作重新校验并复制数组；调用方不应并发修改传入数组。

## JSON 与验证

`examples.json` 是基础多项式评估批次，`extended-examples.json` 展示按需启用的条件概率、概率归因、检查优先级与加权删除方案。`cmd/batch` 接受一个 JSON 数组参数，`scripts/cli.mjs` 从文件或标准输入读取并转交 MoonBit。每项有 `terms` 与 `weights`，返回规范项、代入值、概率和最小来源集。传入可选整数 `max_deletions` 后，响应额外返回 `minimal_deletions`。

`polynomial_from_json` 与 `relation_from_json` 也可作为库 API 直接调用，分别接受一个多项式或关系的完整 JSON 文本。结构严格：未知字段、重复键（包括嵌套对象和转义后同名的键）、缺失必填字段、类型或域不合法都会返回 `Err`，不会静默忽略或只解析一部分。成功结果规范化，零系数项、重复推导、同值行等按库规则合并。

批量接口的新字段全部按需启用，未提供时响应与 0.3.0 的七项结果完全一致：

| 请求字段 | 约束 | 额外输出 |
|---|---|---|
| `evidence` | JSON 对象；值为布尔，键须是公式中的 token | `conditional_probability` |
| `include_probability_impacts` | 布尔；`false` 等同省略 | `probability_impacts` 数组 |
| `include_inspection_priorities` | 布尔；`false` 等同省略；与 `evidence` 同用表示在该证据下排序 | `inspection_priorities` 数组 |
| `max_plan_cost` | 整数 `0..1000000000`；出现该键即启用规划 | `deletion_plans`，成本与删除列表 |
| `removal_costs` | 仅与规划同用；对象，值为整数 `1..1000000000`，缺省按 1 | 影响方案成本及排序 |
| `protected_tokens` / `required_tokens` | 仅与规划同用；字符串数组 | 影响可行方案 |
| `plan_limit` | 仅与规划同用；整数 `1..64`，缺省 8 | 限制返回方案数 |

未提供 `max_plan_cost` 却出现任一规划辅助字段会报 `max_plan_cost required for deletion plan analysis`。数值字段拒绝小数、字符串、布尔、null 与越界值；布尔开关拒绝 0/1；token 数组逐元素校验类型。规划和归因的错误（未知受保护/必删项、互相矛盾、恒真无法阻断、证明预算耗尽）使整批返回 `ok:false`。`max_deletions` 可与规划字段共存，两项结果各自计算。

批次权重须在 [0,1]，一般非负权重使用库 `evaluate`。单个解析输入上限为 1,000,000 UTF-16 code units 和 1000 项请求；请求及嵌套对象均拒绝未知字段，JSON 解析拒绝重复键，任一项失败则整个批次返回 `ok:false`，不带部分结果。

`scripts/cli.mjs` 先检查 JSON 语法、顶层数组和请求条数，再扫描原始文本并保留各请求元素的未改写片段，通过系统参数交给 `cmd/batch`。转义、Unicode 与嵌套结构因此由 MoonBit 的严格解码器判定，而不是被 Node 重新序列化抹平。脚本按实际命令长度动态打包（非 Windows 预算 100,000，Windows 按 libuv 参数转义估算取更保守的 30,000，长度按 UTF-16 code units 计，代理对字符计两个单位），合并各子批的 `result`；任一子批失败立即返回其错误且不返回部分结果。单项超过传输预算时返回 `single request exceeds the command-line transport budget; use process_json directly for larger inputs`；这种超大请求请直接用库的 `process_json` 或 JSON 解码 API。动态分块不改变 1000 项上限。

`scripts/oracle.py` 独立核对 240 组多项式和可能世界结果（960 条断言）、240 组最小删除方案、10 组大负载闭式概率（20 条断言），在随机独立世界枚举上核对新增检查优先级的 48 组公式、69 个候选排名及数值，并从原始行对生成 80 个关系回归测试。项目现有 173 个测试，覆盖条件概率、概率归因、检查优先级、关系扩展、加权删除规划、Markdown 报告及严格 JSON 协议；2026-12-29 在 `moonc v1.0.0-rc3+59b6157b9` 下重跑，Native、JS、WasmGC、Wasm 四目标各 173 个测试通过，JS 插桩覆盖点为 1462/1510 = 96.8%。`scripts/check-cli.mjs` 另有 15 项 Node 契约检查，经真实 JS 批处理入口执行。Native 在 Windows 上由 MSVC Build Tools 17.14.37806.7 的 `cl.exe` 19.44.35229 构建并实际运行。运行记录见 `docs/VALIDATION.md`，设计取舍见 `docs/DESIGN.md`，验收证据见 `docs/ACCEPTANCE.md`。

## 生态关系与赛事

通用多项式、半环、数据血缘图均已有 MoonBit 项目，本项目不声称发明这些基础能力。独立价值是**由关系运算自动推导行级备选/合取来源，并保持可执行的删除与解释语义**。已与 MedSeal、MoonLineage、MoonFlowGraph、Fathom SQL、luna-poly 比较；结果、原始查询范围和未查到的内容见 `SOURCES.md` 和 `docs/NOVELTY.md`。

截至 2026-12-15，有限公开检索未发现相同核心，不是全网零重叠保证。比赛适用信息见 `docs/CONTEST.md`。

可在 [GitHub Actions](https://github.com/niuniu513-ask/moon-howwhy/actions) 查看运行结果，在 [Mooncakes](https://mooncakes.io/docs/niuniu513-ask/moon-howwhy) 查看发布版本。变更历史见 `CHANGELOG.md`，参与开发见 `CONTRIBUTING.md`。
