# 验证记录

> 当前版本为 0.6.0；本页按版本倒序。0.5.0 及更早段落中“本机没有 C 编译器 / Native 未运行”是当时历史记录，0.5.1 晚已修复并实测，见对应章节。

## 0.6.0（2026-12-29）检查优先级、严格 JSON 与 CLI 传输

本版新增下一次核对记录的单步方差收益排序、两个严格 JSON 解码入口、批处理检查优先级选项和可复现 CLI 契约套件。0.5.1 及更早章节保留为历史。

### 完整本地检查与四目标

- 使用独立安装的验收工具链 `D:/moonbit/_tools/moon-acceptance-20261227`：`moon 0.1.20261218 (6ec65ea)`、`moonc v1.0.0-rc3+59b6157b9`、`moonrun 0.1.20261218`。执行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1 -MoonHome D:/moonbit/_tools/moon-acceptance-20261227` 退出码 **0**；实际逐步输出保存在 `docs/verification-0.6.0.log`。脚本自动加载 MSVC x64，执行版本回读、`moon fmt --check`、`moon info`、`moon check --deny-warn --target all -j 1`、四目标构建/测试/演示、独立 oracle、再次格式化、JS 回归、两个 JSON 示例及适配器契约。
- **Native、JS、WasmGC、Wasm 四目标各 `Total tests: 173, passed: 173, failed: 0`**。新增 9 项包括 3 项检查优先级白盒测试与 6 项严格 JSON 编解码回归。Native 在 Windows 上以 MSVC Build Tools 17.14.37806.7 的 `cl.exe` 19.44.35229 构建为 `.exe` 并实际运行；四目标演示均正常结束。
- `scripts/cli.mjs examples.json` 与 `scripts/cli.mjs extended-examples.json` 通过真实 JS 批处理产物，均 `ok:true`。基础样例保持 `evaluation:0.5`、`probability:0.375`；扩展样例前四项保持旧字段/值，第五项 `o1*s1+o2*s2` 权重 `o1=.5,o2=.4,s1=.3,s2=.1` 返回 `evaluation=.19`、`probability=.184`，检查优先级严格按 `s1, o1, s2, o2`：

| token | prior | present | absent | delta | expected_variance_reduction |
|---|---:|---:|---:|---:|---:|
| `s1` | .3 | .52 | .04 | .48 | .048384 |
| `o1` | .5 | .328 | .04 | .288 | .020736 |
| `s2` | .1 | .49 | .15 | .34 | .010404 |
| `o2` | .4 | .235 | .15 | .085 | .001734 |

  表中是精确小数的方便阅读形式；真实响应的 IEEE-754 近似值写在 `docs/verification-0.6.0.log`，契约测试按浮点容差比较。无 `include_inspection_priorities` 或值为 `false` 的旧请求不带该字段。

### 独立 oracle、协议与独立审计

- `python scripts/oracle.py` 实证 `seed=20261204`、`polynomial_world_cases=240`、`assertions=960`、`deletion_exhaustive_comparisons=240`、`closed_form_cases=10`、`closed_form_assertions=20`、`inspection_oracle_cases=48`、`inspection_priority_comparisons=69`、`generated_raw_relation_cases=80`。新增检查对 48 个小公式枚举独立 Bernoulli 世界，直接计算观察每条记录真/假前后的根事件方差，比较 69 个候选的排名及 `prior/present/absent/delta/expected_variance_reduction`，使用与 MoonBit 实现分离的 Python 算术。
- `node scripts/check-cli.mjs` 实测 `{"status":"passed","node":"v25.2.1","checks":15}`。15 项 Node 端到端契约覆盖旧/新 fixture、经 stdin 的 1000 项动态分包与含引号/反斜线/换行的原始 token、1001 项拒绝、顶层/嵌套/转义重复键、未知字段整批失败、类型/值域/畸形/空输入、缺文件，以及 ASCII 和代理对单请求超命令预算的结构化拒绝。
- **审计发现并已修复的缺陷**：独立只读审计确认，初版 Windows `commandCost` 使用 `for…of` 按 Unicode 码点计数，含 emoji 的 14,000 次重复 token 请求被低估（估算 28,079 < 预算 30,000；请求 56,065 code units < 1,000,000 上限），随后子进程实际报 `ENAMETOOLONG`，未按契约在启动前拒绝。最终实现改按 UTF-16 code units 索引逐单位估算，`check-cli.mjs` 新增该边界回归；全量最终验证重跑通过，且实际结果由 14 项变为 15 项。审计同时复核了检查优先级公式、证据固定、排序与错误语义，以及 JSON 封闭字段/整数范围/规范化路径，未报告其他阻断项。

### 覆盖率、源码规模与发布

- 对最终 MoonBit 源码在 rc3 下执行 JS 插桩：`moon test --enable-coverage --deny-warn --target js -j 1` 为 173 passed；`moon coverage analyze -p niuniu513-ask/moon-howwhy -- -f summary` 回传 report 196/199、json_io 302/310、deletion 68/70、relation 157/158、inspection 36/42、provenance 185/187、model_count 213/227、sensitivity 51/55、relation_ext 93/95、deletion_plan 161/167，合计 **1462/1510 = 96.8%**。新增检查优先级模块覆盖主体、错误与排序，未把防御性数值截断等所有分支都算作已覆盖；agent 内部审计与数值 oracle 是对实现的独立补充证据。
- 源码规模重计：全部 `.mbt` 8,632 原始行；剔除生成式 `oracle_generated_wbtest.mbt` 为 6,515 原始行、5,516 行非空非注释手写代码。本轮脚本共 513 行（`check-cli.mjs` 110/92、`cli.mjs` 137/119、`oracle.py` 208/201、`verify.ps1` 58/58，原始/非空非注释）；剔除生成的 MoonBit 与脚本合计 **7,028 原始行、5,986 行手写代码**。生成式文件行数不计入手写规模。
- **发布与远程实测回执（2026-12-29）**：四个分主题提交 `1585df7`（库与 JSON）、`b192c46`（CLI）、`2f90fc8`（oracle）、`a0c0045`（发布文档与验证证据）已推送 `origin/main`；最终发布提交为 `a0c0045151702db85b0cd0db4a92ca84691f1783`。[GitHub Actions run 52450081818](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/52450081818) 对该提交为 `completed / success`。附注标签 `v0.6.0`（标签对象 `018de2f2b8f7f84ccf05e7327cd119d7ebb14ed0`） peeled 到同一发布提交，[GitHub Release v0.6.0](https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.6.0) 为公开、非草稿、非预发布。
- **注册表回读**：发布前 `moon publish --dry-run` 通过打包、解包与 `moon check`；正式 `moon publish` 返回 `Server status: 200 OK`，打包解出后检查通过。随后 [Mooncakes 模块 API](https://mooncakes.io/api/v0/modules/niuniu513-ask/moon-howwhy) 回读 `version=0.6.0`、`latest_version=0.6.0`、`build_status=success`、`yanked=false`、`created_at=2026-12-29T04:38:02.670214+00:00`，`metadata.checksum=e485798335e9e8c488077efe9ba4d8669ce789c72338615f3873a0800c48fbfb`。dry-run 的发布 ZIP 共 56 项（清单 55 项加清单自身），55 项与 `docs/delivery-manifest.json` 逐一匹配。
- **仓库外独立消费**：在 `D:/moonbit/_scratch/consumer-060` 新建独立模块，使用 rc3 工具链仅 `moon add niuniu513-ask/moon-howwhy@0.6.0` 从注册表解析下载依赖，`moon test --deny-warn --target js -j 1` 实测 **6 passed / 0 failed**。6 项黑盒测试覆盖旧版推导/删除/概率 API、无条件检查排名与数值、证据条件下排除已固定 token、非法权重与未知 evidence、严格 JSON 的规范化与拒绝，以及 `process_json` 显式启用检查字段和未知字段整批原子拒绝。对下载副本逐一核对清单 55 个文件的 SHA-256，0 缺失、0 差异；下载的清单自身也与发布清单哈希相同（共 56 个文件）。
- **回执范围**：`docs/delivery-manifest.json` 固定发布提交 `a0c0045` 的源码树，且与注册表实际下载内容一致；其后只追加本节及验收/赛事状态回执，不重发包、不改 checksum。

## 0.5.1（2026-12-27）历史记录

本节记录按 2026-12-27 当期验收通知（`moonc ≥ 1.0.0-rc3`）重新验证的实测结果；0.5.0 的完整验证与发布回执作为历史保留在后文。

### 官方工具链安装与完整性

- 官方下载页 <https://www.moonbitlang.cn/download/> 列出的 Windows x64 归档为 `https://cli.moonbitlang.cn/binaries/latest/moonbit-windows-x86_64.zip`。下载到本地为 95,578,401 字节，实测 SHA-256 为 `185e2d51d0e8f64fbd08b78927f5f3ef10c88b7207adcb3771ecd3222edae1b2`，与官方 `https://cli.moonbitlang.cn/binaries/latest/moonbit-windows-x86_64.zip.sha256` 的内容完全一致。
- 审阅官方 `https://cli.moonbitlang.cn/install/powershell.ps1` 后，用官方脚本把工具链装入独立目录 `D:/moonbit/_tools/moon-acceptance-20261227`；安装成功并完成 `moon bundle`（781 tasks）。旧工具链 `D:/moonbit/_tools/moon-audit-20261118` 保留，可用回滚。
- 新工具链 `moon version --all` 实测：`moon 0.1.20261218 (6ec65ea 2026-12-18)`、`moonc v1.0.0-rc3+59b6157b9 (2026-12-22)`、`moonrun 0.1.20261218 (6ec65ea 2026-12-18)`，编译器版本满足 `moonc ≥ 1.0.0-rc3`。

### 完整本地检查、四个运行目标与示例

- 修复本机 MSVC 环境后，以 `-MoonHome D:/moonbit/_tools/moon-acceptance-20261227` 执行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1`，退出码 **0**（2026-12-27 22:29 Asia/Shanghai）。脚本通过 `vswhere` 定位已安装的 Visual Studio Build Tools 并调用 `vcvars64.bat`，随后执行版本输出、`moon fmt --check`、`moon info`、`moon check --deny-warn --target all -j 1`、四目标构建/测试/演示、Python oracle、最终格式化与 JS 回归，以及基础与扩展 JSON CLI；完整环境头与逐步输出重写入 437 行的 `docs/verification.log`。
- **Native、JS、WasmGC、Wasm 四目标各 `Total tests: 164, passed: 164, failed: 0.`**。Native 实际生成并运行 `cmd/demo`、`cmd/batch` 的 `.exe`；四目标 `cmd/demo` 均运行至结束，输出同一组 Ada 推导、what-if、影响排名、概率与受约束删除计划。四目标也各有 `cmd/batch` 构建产物；基础与扩展 JSON 随后由 Node CLI 经真实 JS 产物执行，均 `ok:true`。
- **更正此前判断并完成环境修复**：本机原本就有 GCC，但 rc3 的 Windows Native runtime 要求 MSVC；先前尝试只指向 MSYS2 GCC 且只跑了类型检查，文档却误写成“没有 C 编译器”，也未取得 Native 运行证据。经检查，Visual Studio Build Tools 实例已注册但 C++ 工具载荷不完整；以管理员权限执行 `setup.exe repair --installPath D:\VS\BuildTools --quiet --norestart` 返回 0。`vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -format json` 现回读实例 `66888cde`、版本 `17.14.37806.7`、`isComplete=true`、`isLaunchable=true`、`isRebootRequired=false`；`cl.exe` 自报 `19.44.35229`（x64）。这属于验收环境修复；项目的运行时代码、公开 API、测试和 0.5.1 已发布包均未改动。
- `python scripts/oracle.py` 退出 0：`seed=20261204`、240 组多项式/可能世界与 960 条断言、240 组删除穷举、10 组闭式与 20 条断言、生成 80 项关系回归，`status: passed; run moon test for generated cases`；上述 80 项由同次 164 项 MoonBit 测试实际执行。
- 同一 `scripts/verify.ps1` 现同时执行 `node scripts/cli.mjs examples.json` 与 `node scripts/cli.mjs extended-examples.json`，退出码均为 0、`ok:true`。基础示例返回 `evaluation:0.5`、`probability:0.375` 等原有字段；扩展示例返回 4 条结果：首项 `probability:0.26` 且没有扩展字段；第二项 `conditional_probability=0.52`，归因 a `.52/0/.52`、b `.5/.1/.4`、c `.5/.2/.3`，成本方案 `{removed:[a],cost:3}` 与 `{removed:[b,c],cost:4}`；第三项受约束规划唯一返回 `{removed:[a,c],cost:3}`；末项为空式，零概率且显式假开关不启用归因。原始完整 JSON 见 `docs/verification.log` 的两个顶层文档（`ok:true` 各含 1 条与 4 条 `result`）。

### 覆盖率、源码规模与本版差异

- 在 rc3 下重跑 `moon test --enable-coverage --deny-warn --target js -j 1`：164 passed；`moon coverage analyze -p niuniu513-ask/moon-howwhy -- -f summary` 回传 report 196/199、json_io 202/208、deletion 68/70、relation 157/158、provenance 185/187、model_count 213/227、sensitivity 51/55、relation_ext 93/95、deletion_plan 161/167，合计 **1326/1366 = 97.1%**。
- 源码规模仍为全部 `.mbt` 7667 原始行；剔除生成式 `oracle_generated_wbtest.mbt` 后 5550 原始行、4672 行非空非注释手写代码。`scripts/verify.ps1` 增加 Native 环境加载、四目标和扩展 CLI 后共 57 行；重计全部手写与脚本（剔除生成文件）为 5771 原始行、4885 行非空非注释，其中演示与测试等业务源码没有新增行。
- `moon info` 在 rc3 下只把根包与 `cmd/demo`、`cmd/batch` 三个 `pkg.generated.mbti` 的首行生成器注释更新为 `// Generated file, DON'T EDIT IT`；公开 API 文本没有改动。0.5.1 是工具链兼容与文档修订，不改变运行时行为。

### 发布、远程 CI 与独立安装回执（2026-12-27）

- **发布**：在隔离的新工具链目录执行 `moon publish`，返回 `Server status: 200 OK`、退出码 0；发布前完成 `moon check`、打包 zip 校验、解包后再次 `moon check`。实际包为 `_build/publish/niuniu513-ask-moon-howwhy-0.5.1.zip`。
- **注册表回读**：<https://mooncakes.io/api/v0/modules/niuniu513-ask/moon-howwhy> 返回 `version=0.5.1`、`latest_version=0.5.1`、`build_status=success`、`yanked=false`；元数据 `created_at=2026-12-27T12:39:49.193135+00:00`，`checksum=92cdcad3916832926594094f5e779d6aeeacb0304f66b13fbe6f992f002a31e3`，许可证 MIT，仓库链接正确。版本列表保留 0.5.0 至 0.1.0，未覆盖既有版本。
- **GitHub 提交、标签与发布**：准备提交为 `de57871df7a848910dab8dc138af9b4052677df6`（`chore(release): prepare 0.5.1 for moonc 1.0.0-rc3 acceptance`），推送 `main -> main` 成功；附注标签 `v0.5.1`（标签对象 `566d30994322d07d2e6dc7462efe7a5833c861bb`）剥离后指向同一提交。`gh release create v0.5.1` 退出 0；回读为公开、非预发布，链接 <https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.5.1>。
- **远程 CI**：准备提交 `de57871` 对应 GitHub Actions run [52109865446](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/52109865446) 为 `completed / success`。标签触发的 run [52110184727](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/52110184727) 也已完成并 `success`；后续只更新回执文档的提交不会重发包。
- **独立消费**：在仓库外新模块 `D:/moonbit/_scratch/consumer-051/verify` 声明 `niuniu513-ask/moon-howwhy@0.5.1`，用新工具链 `moon add niuniu513-ask/moon-howwhy@0.5.1` 从注册表下载（日志明确 `Downloading ...@0.5.1`），再执行 `moon test --deny-warn --target js -j 1`，实际结果 `Total tests: 4, passed: 4, failed: 0`。四项测试调用公开的条件概率/归因、加权删除规划/报告、关系连接/筛选/改名/标注，以及按需 JSON 协议适配，不是仅在仓库内跑自测。
- **下载物完整性**：独立模块下载的 `0.5.1` 包有 51 个文件（发布提交的 50 个清单文件加清单自身）。对 50 个文件逐一按 LF 规范化比较 SHA-256，结果 `manifest_version 0.5.1 manifest_files 50 downloaded 51 mismatches []`；下载的 `moon.mod` 实际版本为 `0.5.1`。该下载物与上述 checksum 对应发布提交 `de57871`；后续 `main` 上的文档、验证脚本与 manifest 更新不重发包、不移动已发布标签。

## 0.5.0（2026-12-21）历史记录

以下为 0.5.0 本地验证的实测结果。运行环境：Windows，moon 0.1.20261117、moonc v0.10.21+06da1ed44、moonrun 0.1.20261117；工作目录 `D:/moonbit/moon-howwhy`。完整机器可读环境头与逐步输出保存在 `docs/verification.log`。

### 完整检查与三个运行目标

- 执行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/verify.ps1 -MoonHome D:/moonbit/_tools/moon-audit-20261118`，退出码 0。脚本实际执行版本输出、`moon fmt --check`、`moon info`、`moon check --deny-warn --target all -j 1`、三个目标的构建/测试/演示、Python oracle、最终格式化和 JS 测试、Node CLI 基础示例。
- JS、WasmGC、Wasm 各 `Total tests: 164, passed: 164, failed: 0`。三目标上来自 `cmd/demo` 的演示都正常完成，演示涵盖 Ada 的两条独立推导与最少来源集、删除后的 what-if、影响排名、概率与带约束撤销计划。
- 本机没有 C 编译器，native 只做 `moon check --target all` 的类型/接口检查，没有声称 native 运行通过。JS/Wasm/WasmGC 的运行结果均实际取得。

### 独立 oracle 与公开入口

- `python scripts/oracle.py` 退出 0，回传 `{"seed": 20261204, "polynomial_world_cases": 240, "assertions": 960, "deletion_exhaustive_comparisons": 240, "closed_form_cases": 10, "closed_form_assertions": 20, "generated_raw_relation_cases": 80, "status": "passed; run moon test for generated cases"}`。其中 80 项生成式关系结果由随后的 164 项 MoonBit 测试实际执行，不能把 oracle 的摘要单独当作测试通过。
- `moon build cmd/batch --target js -j 1` 后执行 `node scripts/cli.mjs examples.json`，得到 `ok:true`、`evaluation:0.5`、`probability:0.375`，保留 `minimal_deletions:[["a"],["b","c"]]` 等原有字段。
- `node scripts/cli.mjs extended-examples.json` 得到 `ok:true`、4 条结果。首个基础请求概率 `0.26`，没有扩展字段；第二项在 `evidence:{a:true}` 下 `conditional_probability:0.52`，归因为 a `.52/.0/.52`、b `.5/.1/.4`、c `.5/.2/.3`（依次 present/absent/delta），权重成本给出 `{removed:[a],cost:3}` 与 `{removed:[b,c],cost:4}`；第三项的必删/保护约束下只有 `{removed:[a,c],cost:3}`；末项为空式，返回零概率与空归因，显式假开关不启用归因。完整 JSON 响应由 `cmd/batch` 实际输出。

### 覆盖与源码规模

- `moon test --enable-coverage --target js -j 1`：164 passed。随后 `moon coverage analyze -p niuniu513-ask/moon-howwhy -- -f summary`：report 196/199、json_io 202/208、deletion 68/70、relation 157/158、provenance 185/187、model_count 213/227、sensitivity 51/55、relation_ext 93/95、deletion_plan 161/167，合计 **1326/1366 = 97.1%**。未覆盖点包含防御性重验、极端预算分支等；该比例是 JS 插桩分支点统计，不代表所有输入穷尽证明。
- 2026-12-21 对工作区实际文件按换行计：MoonBit `.mbt` 23 个文件共 **7667 行**；加上 CLI、oracle 与验证脚本共 **7857 行**。为排除靠生成测试凑数，剔除 `oracle_generated_wbtest.mbt` 后，其余 MoonBit 文件仍有 **5550 行**；其中再去掉空行与 `//` 起首的注释行，仍有 **4672 行**。全部手写与脚本（剔除生成文件）为 5740 原始行、4854 非空非注释行。行数只说明交付规模，功能正确性以真实测试、独立 oracle 和公开示例为依据。

### 0.5.0 测试重点

- 条件概率：以独立枚举的 `evaluate(restricted)` 世界概率对照真实归一化条件；覆盖证据为真/假、固定 token 无需权重、未知证据、非法未使用权重、空公式和 128 token 上限。概率归因验证结果排序、单变量只翻转一次、先验 0/1 的边界与非法权重。
- 有界搜索：240 组小公式的独立 Python 穷举核对保留方案及排序；20 对独立选择触发 `deletion plan work limit 5000000`。手写测试另以独立子集枚举核对极小性、加权成本、必删/保护和预算，含 10^9 成本无溢出、零式、无解、预算 0 与错误约束。
- 关系扩展：多值选择、列重命名冲突、异名/复合键多对多连接、输出重名歧义、输入/输出上限、共享来源的重复因子与整表注解；检查错误返回而不是部分结果。
- 报告与协议：正常与空公式的逐字 Markdown 断言、引号/反斜线/换行/动态反引号围栏、非法输入不输出半份报告；14 项 JSON 集成测试检查新旧字段并存、精确错误文本、整批失败与边界类型。
### 发布、远程 CI 与独立安装回执

- **发布**：`moon publish` 返回 `Server status 200 OK`，check / package zip / extract check 通过。随后回读 <https://mooncakes.io/api/v0/modules/niuniu513-ask/moon-howwhy>：`version=0.5.0`、`latest=0.5.0`、`build_status=success`、`yanked=false`，创建时间 `2026-12-21T14:52:47.382805+00:00`，校验和 `a86cc8492f36d37ae9f103c5669ccf803acc301679bc718a780dbf35766cf544`。此前注册表中已有旧版 `0.4.0`，所以本次新能力使用 `0.5.0`，不覆盖既有版本。
- **GitHub**：`main` 已推送至 <https://github.com/niuniu513-ask/moon-howwhy>；发布提交 `8c9ca7daa8893d932f04a9b40cd992a370799d6f` 上有附注标签 `v0.5.0`，并已创建 <https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.5.0>。
- **线上 CI**：<https://github.com/niuniu513-ask/moon-howwhy/actions/runs/50827053958> 在相同的 `8c9ca7d` 提交上 `completed / success`。同一组新功能的较早提交 `675634c` 对应 run [50826641010](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/50826641010)，同样成功；发布提交后的这次成功是最终远程回归回执。
- **独立消费**：在仓库外的新模块 `D:/moonbit/_scratch/consumer-050/verify` 中声明 `niuniu513-ask/moon-howwhy@0.5.0`，执行 `moon add` 从注册表下载该版本。`moon test --deny-warn --target js -j 1` 实际输出 `Total tests: 4, passed: 4, failed: 0`。四项分别调用公开的 `conditional_probability` / `probability_impacts`、`best_deletion_plans` / `deletion_plan_markdown` / `audit_markdown`、`equi_join` / `select_in` / `rename_column` / `relation_annotation`，以及 `process_json` 的按需扩展；不是只在仓库内部跑自测。
- **下载物完整性**：独立模块实际下载的 `0.5.0` 包有 51 个文件（50 个清单文件加清单自身）。用 `_scratch/check_consumer_hash_050.py` 按 LF 规范化对 50 个文件逐一比较 SHA-256：`manifest_version 0.5.0 manifest_files 50 downloaded 51 mismatches []`；下载的 `moon.mod` 的版本字段为 `0.5.0`。该清单对应发布提交时的源码，后续仅更新文档回执不等同于重发包。

以上区分本地实现证据、注册表回读、GitHub Actions 与独立模块实装；官方终审结论仍由主办方给出。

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
