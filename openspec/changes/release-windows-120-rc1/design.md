## Decisions

### 1. 六插件锁定与组装一致性
- `sources.json` 与 `VERSION.json` 唯一权威地锁定 6 个插件源码提交与 tgz SHA-256；`scripts/assemble.py`、`scripts/build-package.ps1`、`scripts/verify-package.ps1` 与 `portable/setup.ps1` 均从清单核验 6 个插件（`dsh-meeting-workspace`、`@local/data-expert`、`@local/aimem-memory`、`@local/playwrightme-connection`、`@local/ds-privacy`、`dsh-email-copilot`）。
- `dsh_email` 上游先补齐 `package/locale/{zh,en}.json` 与 `./locale/*.json` 导出并升级至 `0.2.4`，避免同号不同码并保持安装页中英展示统一。

### 2. 纯 `node.exe` Web 回退架构（不破坏桌面端）
- **按需本机解包 `app.asar`**：`app/resources/app.asar` 与 `app.asar.unpacked` 保持原样并持续通过 `asarSha256` 校验。仅当执行 `setup.ps1 -Web`、`setup-web.cmd` 或桌面 CLI 探活失败自动回退时，由随包 Python 运行 `scripts/unpack-asar.py` 使用 `\\?\` 长路径前缀解包至临时目录，合并 `app.asar.unpacked`（Windows 用 `robocopy`，非 Windows 用复制），成功后原子落盘并写入 `.asar-sha256` 标记（Fail-Closed，避免半解包目录被误认就绪）。
- **无 Junction 驱动 CLI**：通过 `scripts/web-cli.mjs` 导入解包后的 `@deepseek-ai/dsh-desktop-host/lib/cli.js` 并显式调用其导出的 `runDesktopCli(join(root, 'app', 'resources', 'runtime'))`，替代 `app-unpacked\runtime -> ..\runtime` 联接，消除受管终端联接权限依赖且不改官方源码。
- **隔离 `web-home` 与插件运行时路径**：
  - 默认 `DSH_HOME=%ROOT%web-home`、`DSH_PROFILE=web`，不污染 `%USERPROFILE%\.dsh`；显式设置 `DSH_HOME` 时沿用用户路径。
  - 为 `@local/aimem-memory` 建立 `web-home\dsh-runtimes\dsh-primary-runtime` 目录联接指向 `app\resources\runtime\primary-runtime`；若策略禁止创建联接，自动回退复制 `dependencies\python`。
  - `start-dsh-web.cmd` 与 Web 模式安装显式注入 `DSH_INSTALL_DIR=%ROOT%app\resources\app-unpacked\dsh`、`DS_PRIVACY_PYTHON`、`PLAYWRIGHTME_RUNTIME`，并将随包 Python 目录前置到 `PATH`（使 `@local/data-expert` 也能定位随包 Python 3.12）。
- **桌面 CLI 探活与自动回退**：`setup.ps1` 非 `-Web` 模式先执行 `dsh.cmd --version` 校验输出匹配 `\d+\.\d+\.\d+`。若退出非零或出现 EDR 静默退出（退出码 `0` 且无有效版本号输出），打印清晰诊断并自动切入 Web 回退模式完成全部 6 个插件安装与资产同步；不留半安装状态。

### 3. 发布边界与回退策略
- 保留 `v1.1.0` 为 GitHub `Latest` 及 `README.md` 默认正式入口；`v1.2.0-rc.1` 发布为 Pre-release（`--prerelease --latest=false`），并在发布说明与 README 候选区标明测试地址、Web 回退用法及 Windows 待测项。
