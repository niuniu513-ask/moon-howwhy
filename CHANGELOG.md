# 变更记录

本项目遵循语义化版本：主版本改动公开 API 的破坏性语义，次版本增加向后兼容能力，修订版本只修缺陷与文档。

## 0.4.0 — 2026-12-20

- 增加 `minimal_deletions`。给定一条结果的来源多项式和最多可撤销的记录数，枚举尺寸上限内所有包含最小的删除方案。返回结果先按大小、再按 token 字典序排序。超出搜索或结果预算时返回错误。
- 批处理请求可传 `max_deletions`，获取 `minimal_deletions` 字段。旧请求沿用原有输出字段。权限审计示例会列出删除方案，并验证采用其中一组后结果消失。
- 修复独立分量概率极小时被浮点减法舍为零的问题。例如 `a+b` 的两个来源概率分别为 `1e-25` 和 `2e-25` 时，返回约 `3e-25`。
- 增加 5 项回归测试和 240 组由独立子集枚举校验的删除方案对照。

## 0.3.0 — 2026-12-15

### 新增

- 内置编译式加权模型计数引擎（`model_count.mbt`）：在替代推导 DNF 上做子句包含消去、单项合取闭式求值、独立连通分量分解、Shannon 展开与记忆化；全程保持精确 Double 语义，不引入外部依赖，也不对外暴露内部公式类型。
- 单次 `probability` 调用的确定性工作预算 2,000,000 单位；计费与机器速度无关，超限固定返回 `Err("probability work limit 2000000")`。独立分量相乘，避免数千个互不相交单位子句形成指数枚举或深链递归。
- `model_count_wbtest.mbt`：6 个新测试覆盖 17/64/256/4096 个独立单位子句的精确闭式、概率 0/1 常量与文字、包含项与重复因子、共享链与独立分量、非法权重优先拒绝、确定性预算耗尽。测试总数 104 → 110。
- `provenance_bench_test.mbt`：新增 4096 个独立单位子句、40 token 独立两因子子句两项 >16 token 基准；共 8 项。
- `scripts/oracle.py`：在原有 240 组枚举核对之外新增 10 组独立闭式大负载（17–256 token、20 条断言），重生成 80 个关系回归用例。

### 变更

- `probability` 不再枚举 2^token 个可能世界，删除 token ≤ 16 与「世界 × 项数 ≤ 10,000,000」旧门槛；仍受 DNF 规模上限和单次确定性工作预算约束，最坏情况仍可指数增长。
- 旧 `probability` 负载（256 项 × 16 token）同一台机器同次基准由 0.2.0 的 4.23 ms 降到 0.3.0 的 19.00 µs；该对照仅为本机单次采样，范围与噪声见 `docs/BENCHMARK.md`。
- `probability` 与 `tokens` 收集 token 名由数组线性查重改为 `Map`，消除大规模 token 集合的 O(n²) 去重。
- README、`docs/DESIGN.md`、`docs/BENCHMARK.md`、`docs/VALIDATION.md`、`docs/ACCEPTANCE.md` 与 `docs/CONTEST.md` 同步到 0.3.0；申报书按参赛者要求保持不改。

### 验证

- js / wasm / wasm-gc 三目标各 110 个测试通过；`moon check --deny-warn --target all -j 1` 通过。
- 新增 JS 库覆盖率 640/661 = 96.8%；公开 API 未变，`pkg.generated.mbti` 无需变更。
- 独立 JavaScript 枚举/闭式核对 360 组小规模公式最大绝对偏差 8.44e-15；构建后 `scripts/oracle.py` 的 240 组枚举、10 组大负载闭式与 80 组关系回归通过。
- 0.3.0 已于 Mooncakes 发布并完成独立消费模块安装验证，线上 CI 与 Release 见 `docs/VALIDATION.md`。

## 0.2.0 — 2026-12-09

### 新增

- `impacts(polynomial) -> Result[Array[Impact], String]`：把来源多项式摊平成「输入记录 → 影响计数」的排名，计数降序、同计数按 token 字典序升序。分析人员据此决定先核对哪条原始记录。
- `influence(polynomial, token) -> Result[Int32, String]`：单个 token 的影响计数，等价于 `derivative` 在全 1 代入下的取值；累计超过 10^9 时返回错误。
- `tokens(polynomial) -> Result[Array[String], String]`：多项式里出现过的全部 token，去重后按字典序返回。
- `smallest_witness(polynomial) -> Result[Array[String], String]`：最短的充分来源集合；长度并列时取字典序最小；没有任何推导时返回错误。
- `relation_impacts(relation) -> Result[Array[Impact], String]`：整张关系注解的 token 影响汇总，跨行累加后统一排序，溢出返回错误。
- `Impact { token : String, count : Int32 }` 公开记录类型，带 `Eq` 与 `ToJson` 派生，可直接比较和序列化。
- JSON 适配层每个结果新增 `tokens`、`impacts`、`smallest_witness` 三个字段；空多项式输出空数组，不整体失败。
- `provenance_bench_test.mbt`：6 项真实负载基准，可用 `moon bench --target js --release` 复现。
- `docs/BENCHMARK.md`、`docs/DESIGN.md`、`docs/ACCEPTANCE.md`、`CONTRIBUTING.md`。

### 变更

- 全部公开 API 补齐中文文档注释：参数、返回值、错误条件、语义边界与限制。
- `evaluate` 文档显式说明「期望重数不等于事件概率」：`a*b + a*c` 在三个权重都是 0.5 时代入 0.5，事件概率 0.375。
- 演示程序增加影响排名（库存记录 s2 计数 2，提示优先核对）与 Ada 的最短来源集合输出。
- 测试数从 90 增至 104，新增检查 API 语义、排序确定性、溢出与错误路径覆盖。

### 修复

- `inspection_wbtest.mbt` 中「影响之和等于 `evaluate`」的断言本身错误：含多因子项时每条推导按因子数贡献多次，正确不变量是「影响之和等于各推导系数乘因子数之和」。测试改为校验该不变量。

## 0.1.0 — 2026-12-04

首个公开版本：选择、投影、重命名、并集、自然连接返回带多项式注解的关系；`delete_tokens`、`survives`、`witnesses`、`derivative`、`evaluate`、`probability` 提供删除重算、最小充分来源、形式灵敏度与可能世界精确概率；`cmd/demo` 与 `cmd/batch` 提供可运行入口，`scripts/cli.mjs` 与 `scripts/oracle.py` 提供独立核对；js/wasm/wasm-gc 三目标各 90 个测试。
