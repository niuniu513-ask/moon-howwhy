# 参与开发

## 环境

- MoonBit 工具链：2026-12-27 按当期验收指南在 `moon 0.1.20261218`、`moonc v1.0.0-rc3+59b6157b9`、`moonrun 0.1.20261218` 上重新验证；编译器最低版本为 `1.0.0-rc3`。较早的 0.5.0 记录使用 `moonc v0.10.21+06da1ed44`，保留在 `docs/VALIDATION.md` 作为历史证据。
- Node.js：仅 `scripts/cli.mjs` 与 JS 目标运行需要。
- Python 3.10+：仅 `scripts/oracle.py` 独立核对需要，只用标准库。
- Native（Windows）：需要 MSVC x64 Build Tools（Visual C++ 生成工具和 Windows SDK）。`scripts/verify.ps1` 检测到未加载的 MSVC 环境时会用 `vswhere` 找到并导入 `vcvars64.bat`；也可在 Developer Command Prompt 中运行，或通过 `-VcVars` / `MOON_VCVARS` 指定路径。提交前须跑通 native/js/wasm/wasm-gc 四个目标的测试。

## 常用命令

```powershell
moon check --deny-warn --target all -j 1
moon build --deny-warn --target native -j 1
moon test --deny-warn --target native -j 1
moon run cmd/demo --target native
moon test --deny-warn --target js -j 1
moon test --deny-warn --target wasm -j 1
moon test --deny-warn --target wasm-gc -j 1
moon run cmd/demo --target js
moon bench --target js --release
moon test --enable-coverage --target js -j 1
moon coverage analyze
```

oracle 与 CLI 依赖 JS 构建产物，先构建再运行：

```powershell
moon build cmd/demo cmd/batch --target js
node scripts/cli.mjs examples.json
python scripts/oracle.py
```

`scripts/verify.ps1` 把格式/接口检查、四目标构建/测试/演示、oracle 和两套 JSON CLI 示例串成一条可复现流水线（Windows 自动加载 MSVC x64 环境）。

## 代码约定

- 只用 MoonBit 标准库，不引入第三方运行依赖；新增依赖需要在 PR 里说明理由并更新 `THIRD_PARTY_NOTICES.md`。
- 公开 API 必须有中文 `///` 文档：说明语义、参数、返回值、错误条件和限制。`moon check --deny-warn` 在缺少文档或存在警告时失败。
- 所有可能失败的操作返回 `Result[T, String]`，错误信息写明具体上限，不静默截断、不回绕、不返回「看起来完整」的结果。
- 内部不变量：多项式展开、去重、按因子序列排序；关系按单元格排序并合并同值行。公开操作对传入记录重新校验并复制数组，调用方不应并发修改传入数组。

## 测试要求

- 新增公开函数必须同时提交：语义测试、边界测试、每条 `Err` 分支的触发测试。
- 排序、合并、去重这类「结果集合」行为要断言确定性：相同输入必须给出相同顺序。
- 依赖随机性的用例必须固定种子；当前测试不使用随机数。
- 改动语义时同步更新 `docs/DESIGN.md`、`README.md` 的边界段落与 `CHANGELOG.md`。

## 提交与 PR

- 提交信息用祈使句，前缀 `feat:` / `fix:` / `test:` / `docs:` / `chore:`。
- 一个提交只做一件事；格式化与语义改动分开提交。
- PR 描述写清：改了什么、为什么、如何验证（贴出实际命令与输出摘要）。
- 合并前必须：`moon fmt --check` 通过、四目标测试通过、CI 绿灯、`docs/VALIDATION.md` 与 `docs/ACCEPTANCE.md` 中受影响的证据更新。
