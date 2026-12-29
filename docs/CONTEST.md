# 2026 年 12 月 MoonBit 黑客松官方规则核实

核实日期：2026-12-04（Asia/Shanghai）。本文件只核实规则，不构成报名或官方认定。

## 一手来源

1. 官方首页：https://moonbitlang.github.io/Hackathon2026/ （首页明确「当前赛季：十二月赛」）。原始 HTML：hack2026-current.html；网页文字与链接：homepage-evidence.json。
2. 首页所链章程：https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd （页面显示「最近修改: 12月1日 14:04」）。charter-full.json 是页面已加载的结构化内容，覆盖第一章至6.2标题，并非完整全章；charter-sections7-10.txt 保存第七至十章的可见文字，charter-sections3-4.txt、charter-acceptance.txt 保存关键段落。
3. 首页所链报名表：https://bxup9uklfcb.feishu.cn/share/base/form/shrcnWUMlgpbwHaXgzV7HmNhNhg （标题「2026 MoonBit 国产基础软件开源大赛-12月黑客松 项目申报」）。form-evidence.json。

## 已核实事实

- 当前为十二月赛；首页明确「本期十二月赛 · 报名与验收日期以官方通知为准」。章程第八章仍仅列8、9、10月旧赛程，不能用其旧日期推断12月截止。
- 2026年12月起奖励调整：启动支持为价值300元 MoonBit365 Token，验收奖励500元。首页写初审通过后的第二天发放Token；章程第五、六章仍夹有150+350旧文，但明确注释12月调整见第六章，不能继续将500元全部当作十二月现金支持。
- 允许原创，也允许成熟语言生态优秀开源库的 MoonBit 移植或重写。重视真实可用、清晰边界、文档、测试、持续维护。
- 新项目不得直接重复「已经存在且功能高度重合、维护状态良好的成熟项目」；须查 Mooncakes。已有相关方向应先评估维护、扩展、协作，另建类似项目须说明理由。申报章节还要求「当前类似的项目在 mooncakes.io 上并不存在」。因此有限查重结论不能变成官方通过保证。
- 个人或团队参赛，团队最多3人。章程3.2仍写「每位参赛者原则上提交一个参赛项目」，12月表单写「问卷仅能提交三次，可以重复修改」。次数不等同明确项目额度；本次未取得覆盖该冲突的12月专项官方说明。可以本地开发两个独立项目，但不能据此承诺同一参赛者可以两个同时立项。
- 章程要求申报书人工撰写、一页 Markdown、至少3个完整预期场景、项目目标/通用性/核心功能/原创或移植或参考及来源许可说明。AI可辅助代码、接口、测试、文档；参赛者须掌握目标、实现路径和质量。
- 完成支持九项：MoonBit主实现、公开GitHub与清晰记录、核心功能、可复现README、CI覆盖检查构建测试、可运行示例、核心路径测试、Mooncakes发布、OSI许可证及来源合规。
- 当前所核实的章程验收段只要求清晰、合理开发历史，未出现「至少10个提交」这一数值。不可把历史说明里的数值当作已经核实的12月硬门槛。
- 重复提交、拆分或机械更新不算实质生态贡献；无意义提交/空提交造记录不合规。
- 本地构建准备代码、测试、文档、许可证和CI配置；GitHub公开、持续远程历史、实际线上CI、Mooncakes发布已完成，官方审核结论仍属外部待办，不能把仓库通过自查称作已通过官方验收。

## 明确未解项

- 12月的具体报名、补正和验收截止日期。
- 一人多项目数量：章程原则上一项与表单三次提交的关系。
- 表单标题为12月，但隐私说明残留「11月黑客松」；已保存原文，不擅自修正。
- 章程写新项目验收后自动参与季度，表单仍给参与/不参与季度选项；正式申报时按官方说明确认。

## 2026-12-27 验收通知复核

- 用户于 2026-12-27 转达当期验收指南：已通过初审的选手验收前无需再提交表格，继续开发并将内容上传 GitHub；验收依据 **2026-12-31 23:59 的仓库快照**，验收在 **2027 年 1 月第一周**进行。
- 当期九项要求：MoonBit 主要实现且 `moonc ≥ 1.0.0-rc3`；公开 GitHub 与清晰提交；源码完成核心功能；README 可复现；CI 覆盖检查/构建/测试；至少一个可运行示例；完整核心测试；发布 Mooncakes；OSI 许可证与来源合规。该编译器门槛取代此前本地沿用旧的 0.10.14 口径。
- 参照项目 <https://github.com/Milky2018/abc2midi> 被官方说明为约 70 分水平，仅作完成度与代码质量参照，不构成通过保证或官方评分。
- 已将官方工具链装入独立目录并实测 `moonc v1.0.0-rc3+59b6157b9`；0.5.1 重新验证、发布状态和逐项证据见 `docs/VALIDATION.md` 与 `docs/ACCEPTANCE.md`。2026-12-27 晚修复本机 MSVC x64 Build Tools 后，`scripts/verify.ps1` 已实测 Native、JS、WasmGC、Wasm 四目标各 164 项测试通过，脚本与文档为发布后补记。本次不需要重新填报名表，`申报书.md` 不再改动。

## 当前状态（2026-12-27）

- 仓库：<https://github.com/niuniu513-ask/moon-howwhy>，PUBLIC，默认分支 main，MIT，历史提交持续保留。
- 0.5.0 的功能与独立消费证据保留在 `docs/VALIDATION.md`；0.5.1 为验收工具链兼容补丁，2026-12-27 已发布到 [Mooncakes](https://mooncakes.io/docs/niuniu513-ask/moon-howwhy)、推送附注标签 `v0.5.1` 与 [GitHub Release](https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.5.1)，相关 [GitHub Actions](https://github.com/niuniu513-ask/moon-howwhy/actions) 运行通过，独立 consumer 4/4。详细回执见 `docs/VALIDATION.md`。
- 报名：12 月报名表已成功提交（记录已含 GitHub ID、项目与仓库链接）；申报书 `申报书.md` 依参赛者要求不再修改，不随仓库发布。
- 九项验收标准逐条自检见 `docs/ACCEPTANCE.md`；官方审核结论尚未出具，不能将自检等同于官方通过。
- 本次验收快照为 2026-12-31 23:59，后续补正、验收安排与季度参与/奖金发放以官方最新通知为准；本次交付不猜填其他未知日期。

## 当前增量：0.6.0（2026-12-29）

- 不重新报名或提交表格，不动申报书；继续按 rc3 工具链开发、验证、推送并发布。0.6.0 新增下一次核对记录的单步方差收益排名与公开 `InspectionPriority`，新增严格公共 JSON 解码和批处理 `include_inspection_priorities`，并用独立世界枚举对账新增数学。
- 四目标 Native/JS/WasmGC/Wasm 各 173 项通过；oracle 新增 48 组公式/69 候选比较，CLI 15 项端到端回归；JS 插桩覆盖 1462/1510 = 96.8%。完整实际输出见 `docs/verification-0.6.0.log`，数学/矩阵/审计修复与诚实边界见 `docs/VALIDATION.md`、`docs/ACCEPTANCE.md` 和 `docs/DESIGN.md`。
- 发布与远程状态（2026-12-29）：四个分主题提交已推送，最终发布提交 `a0c0045`；[CI run 52450081818](https://github.com/niuniu513-ask/moon-howwhy/actions/runs/52450081818) `completed / success`。附注标签 `v0.6.0` 与 [GitHub Release](https://github.com/niuniu513-ask/moon-howwhy/releases/tag/v0.6.0) 已公开；Mooncakes 回读 `latest_version=0.6.0`、`build_status=success`、`yanked=false`、checksum `e485798335e9e8c488077efe9ba4d8669ce789c72338615f3873a0800c48fbfb`。仓库外新 consumer 从注册表安装后 6/6 测试通过，下载副本 55/55 清单文件哈希匹配，清单自身也相同；完整回执见 `docs/VALIDATION.md`。之后仅追踪文档与验收记录，不重新报名或改动申报书。
- 快照仍为 2026-12-31 23:59，最终验收/奖励由主办方依据当期通知认定；这里只记录已实际执行与回读的结果。
