## Why
团队需要一套同步各仓库最新 `main` 提交的新候选包：升级会议助手至 `0.4.0`、新增第六个插件邮件助手（`dsh-email-copilot` `0.2.4`），并针对企业受管 Windows 终端（如 SkyGuard / Bitdefender 导致 `DeepSeek Harness.exe` 静默以 ExitCode=0 退出）提供不依赖桌面宿主、纯用随包 `node.exe` 启动 Web 端与离线安装插件的回退通道。

## Scope
- 威胁模型：`T1` 单人本机 Windows 终端（含受管安全软件环境）；不覆盖多租户公网服务。
- 锁定六个上游仓库远端 `main`：`ds_plugin`（`0.4.0`）、`dsh_email`（`0.2.4`，已补齐中英 `locale`）、以及 `ds_aimem`、`ds_analysis`、`ds_playwright`、`ds_privacy` 最新 `main`。
- 保持 DSH 桌面端 `0.3.0-rc.1`、Playwright 扩展 `0.5.0`、ASR/BGE 资产和默认 `%USERPROFILE%\.dsh` 桌面续接不变。
- 新增纯 `node.exe` Web 回退通道：`scripts/unpack-asar.py`、`scripts/web-cli.mjs`、`setup-web.cmd`、`start-dsh-web.cmd`，并在 `setup.ps1` 增加 `dsh.cmd` 探活与自动/手动 Web 回退。
- 构建并验收 `1.2.0-rc.1`，发布为 GitHub Pre-release（保留 `v1.1.0` 为 Latest）。

## Non-Goals
- 不升级 DSH 官方桌面版本（不切 `0.3.0-rc.4`），不修改官方 `app.asar` 内容。
- 不将 `app-unpacked/` 预解包打入 ZIP（避免体积膨胀和 Windows 260 字符解压失败）。
- 不覆盖 GitHub `releases/latest` 或默认在线安装器默认目标，不删除历史发布包。

## Assumptions
- 本次构建与自动化验收在 macOS 上完成；Windows 实机（含 EDR 静默退出终端上的 Web 模式、会议录音、Outlook、浏览器与邮件助手）仍需按 `docs/E2E.md` 补齐实测证据后方可考虑转正。
