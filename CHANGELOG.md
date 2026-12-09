# 变更记录

本项目遵循语义化版本：主版本改动公开 API 的破坏性语义，次版本增加向后兼容能力，修订版本只修缺陷与文档。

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
