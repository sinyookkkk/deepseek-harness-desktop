---
description: "面向自用的 Tauri 2 桌面外壳：在 Windows x64 上从内置运行时启动 dsh Web UI，并通过 Import Runtime 更新运行时。"
---

# DeepSeek Harness Tauri 外壳

[English](README.md) | 中文

## 摘要

本应用是面向 Windows 10/11 x64 的 Tauri 2 小型外壳，用于承载 dsh Web UI。它把内置的单文件 dsh 运行时作为受监督的 sidecar 启动，在 WebView2 中加载带令牌的 `dsh web` URL，并在窗口关闭时终止整个 sidecar 进程树。安装包是自包含的：安装后既不需要本仓库，也不需要系统 Node。

## 构建

步骤 1 的 Harness runtime 构建需要 Node 24.22.3 x64、pnpm 11.28.5，且 Harness 依赖已安装。步骤 2 的 Desktop 安装包构建需要 PowerShell 7、Rust 工具链和 Tauri CLI（本应用记录的 `cargo tauri --version` 为 2.12.6）；Desktop 脚本会为安装包自行准备 Node/pnpm 工具链。

```powershell
pwsh scripts/build-installer.ps1
```

构建分为两个独立步骤，必须先完成步骤 1，再执行步骤 2：

**步骤 1：在 `deepseek-harness` 仓库根目录编译 runtime**

```powershell
node --version # 应为 v24.22.3
pnpm --version # 应为 11.28.5
pnpm exec tsx scripts/build-exe-for-python-sdk.ts --targets=node24-win-x64
```

该命令生成 `deepseek-harness/dist-exe/deepseek-harness-sdk-runtime-win-x64.exe` 和同目录的 `-rg.exe` sidecar，并同步更新 Harness 的 Python SDK runtime 产物。

**步骤 2：在 `deepseek-harness-desktop` 仓库根目录编译安装包**

```powershell
pwsh scripts/build-installer.ps1
```

Desktop 脚本只消费步骤 1 已生成的 runtime，不会再进入 Harness 仓库编译。默认从同级 `../deepseek-harness/dist-exe/` 读取；若两个仓库不在同级目录，先设置：

```powershell
$env:DSH_HARNESS_REPO = 'E:\workspace\deepseek-harness'
```

随后脚本将 runtime 复制到 `resources/runtime/`，准备随包携带的 Node 24.22.3 和 pnpm 11.28.5，再由 `cargo tauri build` 编译外壳并生成 NSIS 安装包。

GitHub Release 工作流不检出你的本地 Harness 仓库，而是明确使用 `DSH_DESKTOP_RUNTIME_MODE=pinned`，在构建前下载固定的 `runtime-v0.2.3-alpha.4` 到 `dist-exe/`。因此，本地安装包与 GitHub Actions 安装包的 runtime 来源可能不同；要让远端发布也包含新 runtime，需要先发布/更新对应 runtime asset，并更新 workflow pin。该固定 asset 包含 plugin-market Worker 路径修复：单文件 runtime 的 Worker 入口使用文件系统路径，并规范化 pkg 快照盘符。

2026-11-27 该资产已按 harness 源码重新构建并重新上传，标签与版本串不变，因此 pin 继续有效：`deepseek-harness-sdk-runtime-win-x64.exe` 现为 `sha256 c031d8b2a278f00cc0711fe20805d3ce8e390e0902d6e6f2070f286c62585c89`（149,551,104 字节）。新增盘符拼写修复：URL 拼法的 Windows 路径（如 `/E:/repo/x`，聊天链接与 Markdown 目标使用的形式）现在解析为 `E:/repo/x`，不再解析为不存在的 `C:\E:\repo\x`，文件链接与图片目标因此恢复正常。`-rg.exe` sidecar 与上次上传逐字节相同。

2026-12-09 种子运行时升到 harness 0.2.3-alpha.4 并以 `runtime-v0.2.3-alpha.4` 发布：`deepseek-harness-sdk-runtime-win-x64.exe` 为 `sha256 d719e160458702675d33bd44419866392f79db01b2ce79c820419c2ea83a6be3`（150,744,064 字节，`--version` 输出 `0.2.3-alpha.4`）。`-rg.exe` sidecar 仍与 0.2.3-alpha.2 上传逐字节相同。

重新构建 `dist-exe/` 后要刷新已安装的应用，请先关闭应用，再运行 `pwsh scripts/update-installed-runtime.ps1`。脚本会在版本相同时同时替换种子运行时和已记录的运行时；只替换 `resources/runtime/` 不会影响已安装应用的运行时选择。

NSIS 安装包写入应用目录下的 `target/release/bundle/nsis/`。生成的载荷、`target/` 和安装包输出不提交。

## 代码签名

默认情况下安装包不签名。配置下面的凭据后，CI 可用 Azure Trusted Signing 签名：`scripts/sign-cloud.ps1` 作为 Tauri `signCommand` 签应用二进制和安装包；脚本会跳过 NSIS 插件 DLL，内置 runtime 可执行文件保持未签名。没有凭据时，CI 和本地构建都会产出未签名安装包。要在发布时强制签名，添加凭据并把 `.github/workflows/release.yml` 中的 `DSH_DESKTOP_REQUIRE_SIGNING` 设为 `1`。

设置这些仓库 Secrets：

- `AZURE_TENANT_ID`
- `AZURE_CLIENT_ID`
- `AZURE_CLIENT_SECRET`

设置这些仓库 Variables：

- `AZURE_TRUSTED_SIGNING_ENDPOINT`，例如 `https://weu.codesigning.azure.net`
- `AZURE_TRUSTED_SIGNING_ACCOUNT`
- `AZURE_TRUSTED_SIGNING_PROFILE`

服务主体需要在 Trusted Signing 账号上拥有 Trusted Signing Certificate Profile Signer 角色。账号需要完成身份验证并创建 Public Trust 证书 profile。启用签名时，在 workflow 中加入 `cargo install trusted-signing-cli --locked`；本地签名构建也用同样方式安装并设置相同环境变量。

## 安装

预编译安装包发布在 [Releases 页面](https://github.com/sinyookkkk/deepseek-harness-desktop/releases)。只有在需要自行生成安装包或刷新种子运行时时才需要从源码构建。

按用户安装（`currentUser` 模式）不需要提权，并注册卸载项。安装包包含种子运行时以及 Node、npm、npx、pnpm 工具链。WebView2 bootstrapper 会在系统尚无 WebView2 时下载运行时。

卸载会删除已安装的应用及其内置资源。`$DSH_HOME` 不属于安装内容，保持不变。

## 运行时选择与 Import

启动时优先使用 `%LOCALAPPDATA%\ai.deepseek.harness.desktop-tauri\runtimes\current.json` 记录的运行时；记录缺失或无效时回退到内置种子运行时。种子运行时永不修改。

**Import Runtime…** 打开文件对话框，只接受同时具备同名 `-rg.exe` sidecar、且 `--version` 能输出语义化版本的 `deepseek-harness-sdk-runtime-win-x64.exe`。有效导入会把两个文件复制到 `runtimes/<version>/`，把该版本记录为当前版本，并提示重启。上一版本的目录保留。无效导入不改变当前选择。新导入的运行时首次启动失败时，外壳恢复上一版本；没有上一版本时删除记录，改用内置种子运行时。首次启动成功后该选择被标记为稳定，之后的失败只报告错误，不再改变选择。

内置种子通过重新构建来更新：使用更新的 `dist-exe` 或更新的已发布 wheel。对于外壳没有安装过的 dsh 运行时，Import 是更新途径。

## 工具链固定

内置工具链为 Node 24.22.3（含 npm 与 npx）和 pnpm 11.28.5，两个下载都在解压前校验。外壳把内置的 `resources/node` 与 `resources/pnpm` 追加到继承的 `PATH` 之后，因此用户已安装的 Node 保持优先，内置工具链补齐其余条目。`pnpm.cmd` shim 通过内置 Node 运行 pnpm。

代理 shell 通过 `childEnv` 继承 sidecar 环境，且两个 Windows shell 适配器都不是登录 shell（`pwsh -NoProfile`、`bash -c`），因此追加的条目会保留到代理 shell 命令中。

## 配置

外壳读取 `%LOCALAPPDATA%\ai.deepseek.harness.desktop-tauri\config.toml`。缺失字段均为可选；首次运行时创建该文件。

```toml
workspace = 'C:\Users\you'
# dsh_home = 'C:\Users\you\.dsh'
# node_dir = 'C:\path\to\node'
# pnpm_dir = 'C:\path\to\pnpm'
```

`workspace` 是 sidecar 的工作目录。`dsh_home` 作为 `DSH_HOME` 传入；省略时使用 dsh 默认值。`node_dir` 与 `pnpm_dir` 覆盖内置工具链位置。首次启动会从随附的 `web` 模板初始化专用的 `desktop-tauri` profile。sidecar 的 stderr 追加写入 `logs/sidecar.log`，令牌值会被脱敏；stdout 仅用于解析入口 URL，从不落盘。

## 已知限制

- 仅支持 Windows x64；未配置 Azure Trusted Signing 凭据时外壳不签名，面向自用。
- 没有自动更新源、托盘图标、账号登录或多实例管理。Import Runtime 是 v1 的运行时更新机制。
- 重启会中断正在执行的回合。会话日志仍然持久，但进行中的回合可能丢失。
- PyPI 种子 wheel 可能落后于当前发布；本地构建的运行时请使用 Import Runtime。
- `dsh web:` stdout 行是展示约定。外壳最多等待 90 秒，只接受带 `token` 参数的 loopback URL；启动失败时报告 stderr 尾部。
- WebView2 是系统组件。系统尚未安装 WebView2 时，bootstrapper 需要网络访问。

## 实测数据

- 安装包（0.2.3-alpha.4）：103.9 MB（`DeepSeek Harness_0.2.3-alpha.4_x64-setup.exe`，108,979,614 字节）。
- 安装后占用：246.0 MB（257,930,686 字节）。

- 运行时更新载荷：`dsh.exe` 143.8 MB（150,744,064 字节）加 `dsh-rg.exe` 5.2 MB（5,429,760 字节）；导入会把两者复制到 `runtimes/<version>/`。
- 种子运行时：来自 `runtime-v0.2.3-alpha.4` release asset 的 0.2.3-alpha.4；`--version` 输出 `0.2.3-alpha.4`，URL 行为 `dsh web: http://127.0.0.1:<port>/?token=<token>`。
- 代理 shell PATH 检查：在没有系统 Node 的 `PATH` 下，`node --version`、`npm --version`、`npx --version`、`pnpm --version` 都能从内置目录解析；不需要安装器写入用户 PATH。

## 许可证

MIT，见 [LICENSE](LICENSE)。
