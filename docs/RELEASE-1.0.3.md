# DSH Portable 1.0.3

发布日期：2026-12-10。基线：DSH Desktop 0.2.2-rc.5（Windows x64）。

## 变更

- AIMEM 升级到 `@local/aimem-memory 0.1.23`。
- 移除 `/aimem` 斜杠文档面板：不再有 `/aimem-documents` 输入源、客户端 chunk 和文档 RPC host；需要看文件时在对话里描述，模型按需调用本机文档工具。
- 新增左侧「本地记忆」面板（`sidebar.panellist` + `main`）：
  - 状态区只读展示结论记忆、候选、证据、向量覆盖、邮件授权、上次同步、冲突。
  - LLM 区可配置 DSH provider、模型、直连 Base URL / API Key、自动晋级阈值、只允许 DSH 外发。
  - 「初始化消化」打开新对话并填入四步访谈；「增量消化」填入一次 `sync_now(include_outlook=true)` 指令。两者都只填草稿，不自动发送。
- 新增 `aimem/admin` 本人 RPC 和 `configure_llm` MCP 工具；密钥不回传界面。
- `@aimem` 保留为显式召回入口。

## 验证

- Node：`client.test.cjs` + `aimem-admin.test.cjs` + `index.test.mjs` 11 通过、1 条件跳过；打包树 runner 4/4。
- Python：`test_plugin_runtime.py` 24 项通过。
- 隔离 profile 安装 0.1.23 后，Desktop UI 实测侧栏「本地记忆」可见，面板数字与库一致；两个按钮均正确填入新对话草稿；`/aimem` 不再出现文档面板，`@aimem` 补全正常。
- 独立复审（1+1）发现并修复 2 个 P1：LLM 保存不再物化默认来源、空白名单不再反显为已勾选；补充了回归测试。
- OpenSpec 变更 `aimem-sidebar-digest-panel` 通过 `validate --strict` 并归档。

## 产物

- `DSH-Portable-1.0.3-win-x64.zip`（543,352,943 字节）
- SHA256 `A22EC7B69D85C87336ECFDE6560DB29C6FF564C47E32277D6B8C58A405495F6A`
- 插件：meeting 0.2.8、data-expert 0.1.2、aimem 0.1.23、playwright 0.1.6。

## 升级

用 1.0.3 覆盖解压后重新运行 `setup.cmd`；已有 `home` 数据（会话、AIMEM 台账、技能）保留。若只升级 AIMEM，可退出 DSH 后：

```powershell
dsh plugin --profile desktop remove @local/aimem-memory
dsh plugin --profile desktop add '<包>\plugins\local-aimem-memory-0.1.23.tgz'
```

## 未覆盖

真实 Outlook 回填、LLM 抽取费用路径、真实账号会话、无 VC++ 运行库的纯净 Windows 镜像、Playwright 扩展 Token。
