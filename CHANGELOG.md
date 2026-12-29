# 变更记录

本项目遵循语义化版本：主版本改动公开 API 的破坏性语义，次版本增加向后兼容能力，修订版本只修缺陷与文档。处于 0.x 时次版本允许明确记录的兼容性收紧；0.6.0 对批处理未知字段改为严格拒绝，已有合法输入与省略新选项的响应保持兼容。

## 0.6.0 — 2026-12-29

### 新增

- `inspection_priorities(p, probabilities, evidence)` 与公开记录 `InspectionPriority { token, prior, present, absent, delta, expected_variance_reduction }`：在当前证据下，为未固定且先验非退化的记录分别求固定真/假的根事件条件概率，按单次检查的预期结果方差下降 `prior*(1-prior)*delta²` 降序、token 升序排列。它是全方差公式中的 `Var(E[R|evidence,token])`，不是熵、互信息、因果效应或检查成本；先验为 0 或 1 的记录跳过。最多 128 个不同 token，每个候选两次条件计数，每次独立受 2,000,000 工作单位预算约束，失败时整体返回 `Err`。
- `polynomial_from_json` 与 `relation_from_json` 公共解码：完整校验嵌套结构、必填字段、重复键、未知字段、类型、值域和规模，成功结果规范化；错误时不给出部分对象。批处理共用解码器，未知请求/项/多项式/关系/行字段改为拒绝。
- JSON 协议新增可选布尔 `include_inspection_priorities`（默认关闭，`false` 等同省略）；可与 `evidence` 同用，在该证据下返回 `inspection_priorities`。扩展示例新增对应的五项请求并固定排序、数值和旧响应兼容断言。
- `scripts/cli.mjs` 保留每个请求元素的原文转发给 MoonBit，按平台参数转义估算与命令长度动态分组，合并结果。接受 1000 个请求；重复键仍由 MoonBit 判定，单元素超过传输预算返回明确 JSON 错误。`scripts/check-cli.mjs` 用 15 项 Node 契约回归覆盖动态分组、恶意转义、重复键、未知字段、错误响应和预算边界。Windows 长度估算按 UTF-16 code units 计算（代理对一个 emoji 计 2），与系统命令口径一致；独立审计复现的 emoji 载荷 `ENAMETOOLONG` 缺陷已修复，单元素超预算会在启动子进程前返回约定的结构化错误。
- `scripts/oracle.py` 新增独立世界枚举对账：48 组带证据的随机小公式、69 个候选排名/数值比较，验证全方差恒等式与条件概率。Seed 仍为 20261204。

### 修正与验证

- 更正文档中 `equi_join` 曾在数值上无法成立的双重遍历代价及自然连接前置检查的描述；明确实现校验后逐键比较左右每对行，`O(|L||R|k)`，不建哈希表。没有声称性能有未实测的提升。
- `.github/workflows/check.yml` 增加扩展示例与实际 CLI 契约检查；本地 `scripts/verify.ps1` 同步运行 `check-cli.mjs`。
- 完整本地结果见 `docs/VALIDATION.md` 的 0.6.0 节；历史 0.5.1 发布回执保留，不把本次改动计入旧版本。
- 发布后回执（2026-12-29）：提交 `a0c0045`、附注标签 `v0.6.0` 与 GitHub Release 已推送；远程 [CI run 52450081818](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/52450081818) 成功，Mooncakes 回读 `0.6.0` 为 `latest_version`、`build_status=success`、未撤回，checksum `e485798335e9e8c488077efe9ba4d8669ce789c72338615f3873a0800c48fbfb`。独立 consumer 6/6 通过；详见 `docs/VALIDATION.md`。

## 0.5.1 — 2026-12-27

### 验收工具链兼容

- 按 2026-12-27 当期验收通知，最低编译器要求为 `moonc ≥ 1.0.0-rc3`。从官方下载页列出的 Windows x64 归档 `moonbit-windows-x86_64.zip` 安装独立工具链；归档 95,578,401 字节，SHA-256 `185e2d51d0e8f64fbd08b78927f5f3ef10c88b7207adcb3771ecd3222edae1b2`，与官方 `.sha256` 文件一致。
- `moon version --all` 实际输出 `moon 0.1.20261218 (6ec65ea 2026-12-18)`、`moonc v1.0.0-rc3+59b6157b9 (2026-12-22)`、`moonrun 0.1.20261218 (6ec65ea 2026-12-18)`。
- 用新编译器执行 `moon info` 只更新根包与两个命令包 `.mbti` 的首行生成标记（由 `Generated using moon info` 改为 `Generated file`）；全部公开类型、函数签名与行为不变。
- 首次发布前（当时的脚本只含三目标），在独立工具链下重新执行 `scripts/verify.ps1`，退出码 0。JS、Wasm、WasmGC 各 164 项测试通过；三目标演示、Python oracle、基础 JSON 示例均通过；扩展 JSON 示例仍输出四类预期结果。覆盖率保持 1326/1366 = 97.1%。发布后补齐 Native 与扩展 CLI 的最终证据见下方补记、`docs/VALIDATION.md` 和 `docs/verification.log`。
- 本补丁无算法、API 或测试改动；版本号更新与生成接口标记同步，便于验收方明确对应 `moonc ≥ 1.0.0-rc3` 的发布物。

### 发布后验证补记（2026-12-27）

- 更正此前“没有 C 编译器”的环境误判：修复本机 Visual Studio Build Tools 缺失的 MSVC x64 C++ 载荷后，`cl.exe` 19.44.35229 可正常编译 rc3 的 Native 产物。
- `scripts/verify.ps1` 现自动由 `vswhere` 定位并加载 `vcvars64.bat`（可用 `-VcVars` / `MOON_VCVARS` 覆盖），依次验证 Native、JS、WasmGC、Wasm 的构建、164 项测试和演示，并同时运行基础与扩展 JSON CLI。Native 已实际运行通过，不再只是类型检查。
- 上述是发布后对验证脚本与证据文档的补强，不改变 0.5.1 已发布包或其 checksum；本机实测记录见 `docs/VALIDATION.md` 与 `docs/verification.log`。

## 0.5.0 — 2026-12-21

### 新增

- `conditional_probability(p, weights, evidence)`：在独立输入事件的条件下精确计算 DNF 根事件概率。真证据从推导中消去、假证据删除推导，剩余式复用精确加权模型计数；不除以证据概率，空 evidence 等同无条件概率。
- `probability_impacts(p, weights)` 与公开记录 `ProbabilityImpact { token, present, absent, delta }`：逐条记录固定为真/假时的概率及差值，按差值降序、token 升序；与期望重数导数不同，对同一记录的所有出现只计一次事件归因。
- `best_deletion_plans(p, costs, protected_tokens, required_tokens, max_cost, limit)` 与 `DeletionPlan { removed, cost }`：在每条记录的删除成本、不可删除记录和已确定必删记录约束下，按总成本优先返回预算内至多 `limit` 个阻断方案；只输出可选部分包含极小的方案，无解返回空列表，求解工作量上限 5,000,000。
- `select_in`：按多个候选字符串精确筛选一列；`rename_column`：单列改名并拒绝空名与重名；`equi_join`：支持左右异名键、复合键、多对多的等值内连接，带输入匹配量 65,536 与输出 4,096 行上限；`relation_annotation`：汇总整张关系全部行的符号注解。
- `explain_markdown`、`audit_markdown`、`deletion_plan_markdown`：将推导、影响、概率归因、约束与方案渲染为确定性 Markdown。token 先经 JSON 转义，再按内容选择足够长的动态反引号围栏，恶意文本不能突破行内代码或伪造列表；报告输入校验失败时原样返回错误。
- JSON 协议按需新增 `evidence` → `conditional_probability`、`include_probability_impacts:true` → `probability_impacts`，以及 `max_plan_cost` 触发的 `deletion_plans`；可选 `removal_costs`、`protected_tokens`、`required_tokens`、`plan_limit` 精确映射到加权规划器。校验失败整批返回 `ok:false`，旧请求的输出不变。
- 在已发布 0.4.0 的基础上，可执行测试总数由 115 增至 164，新增 49 项手写测试：条件概率枚举对照、概率归因排序及非法权重、关系连接/改名/筛选/注解边界、加权方案穷举对照与约束、三类报告的逐字断言和完整 JSON 协议往返。原有 80 项生成式语义回归保留。

### 修复

- 独立分量概率极小时不再被浮点减法舍为零。例如 `a+b` 的两个来源概率分别为 `1e-25` 和 `2e-25` 时，返回约 `3e-25`。
- 加权删除搜索在提交每个叶方案前重新验证每个可选删除项都有私有命中推导，避免返回含冗余记录的伪最小方案；必删项的固定成本单列，不参与可选部分最小性判断。

### 验证

- `moon check --deny-warn --target all -j 1` 通过；JS、Wasm、WasmGC 三个目标各 164 个测试通过。
- `scripts/oracle.py` 的 240 组多项式、240 组最小删除方案、10 组闭式概率及 80 组原始关系回归继续通过；重新运行 CLI 和演示程序，见 `docs/VALIDATION.md`。
- 发布与消费：`moon publish` 返回 200，注册表回读 0.5.0 的 `build_status=success`、`yanked=false`，包校验和 `a86cc8492f36d37ae9f103c5669ccf803acc301679bc718a780dbf35766cf544`。发布提交 `8c9ca7d` 的 GitHub Actions run [50827053958](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/50827053958) 成功；[v0.5.0 Release](https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.5.0) 已发布。仓库外独立模块从 Mooncakes 安装 0.5.0 后 4 项公开 API 测试全通过，下载物 50 个清单文件逐一哈希匹配。清单、校验方式与远程回执见 `docs/VALIDATION.md`。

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
