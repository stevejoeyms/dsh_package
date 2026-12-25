## Why
用户要求重新打包：同步各仓库最新 `main`，新增 Jira 助手与 PPT 专家插件，升级邮件助手与 Playwright。

## Scope
- 威胁模型：`T1` 单人本机 Windows 终端。
- 锁定八个上游提交（见 `sources.json`）。`dsh-jira`、`dsh-ppt` 补齐中英 `locale`，`dsh-jira` 客户端入口改为 `./client.js`。
- PPT 离线包与 `use_ppt_expert.cmd` 作为同一 Release 的单独资产，不进 ZIP。
- 构建并在 Windows 上验收 `1.2.0-rc.2` Pre-release，`v1.1.0` 仍为 Latest。

## Non-Goals
- 不升级 DSH 桌面版本，不改 `app.asar`，不改打包流程结构。
