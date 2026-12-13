# 验证记录

日期：2026-12-09。环境：Windows 11 x64，DSH Desktop 0.2.2-rc.5。

## 最终产物

- 1.0.3：`DSH-Portable-1.0.3-win-x64.zip`（543,352,943 字节），SHA256 `A22EC7B69D85C87336ECFDE6560DB29C6FF564C47E32277D6B8C58A405495F6A`
- 1.0.2（历史）：`DSH-Portable-1.0.2-win-x64.zip`（543,708,660 字节），SHA256 `4287E9FCC6A2713CDFC64978E47ED1B9E3703E4D30C54B030F8E88F5D7E19AA6`

## 端到端结果

| 场景 | 方法 | 结果 |
| --- | --- | --- |
| 便携启动 | 复制安装目录，改应用标识 + `DSH_DESKTOP_USER_DATA`，独立 `DSH_HOME` | 通过；主窗口、`dsh web` 正常 |
| 与已安装版共存 | 已安装版保持运行，启动便携副本 | 通过；无单实例冲突 |
| 离线安装 | 空目录解压最终 ZIP，运行 `setup.cmd` | 通过；4 插件、9 技能、Playwright 配置 |
| 在线安装器 | `install.ps1 -Destination ... -NoLaunch -NoShortcut`（latest） | 通过；下载 543,708,660 字节，SHA256 校验通过，安装 1.0.2 |
| 中文/空格路径 | `C:\DSH 测试 安装\DSH-Portable` 解压 + 安装 + 启动 | 通过；profile 内绝对路径正确 |
| 插件加载 | 主界面 `__DSH_BOOT__` / 插件页 | meeting、aimem、playwright 客户端均加载；data-expert 安装且无异常 |
| 会议助手 | 侧栏「会议助手」、悬浮胶囊 | 通过；UI 按钮出现 |
| AIMEM | `python -I -S -B plugin_runtime.py` + MCP `initialize`/`tools/list` | 通过；返回 memory/recall/graph/email/status 等工具 |
| data-expert | 自带 Python `-m ba_da_engine.cli list-ops` | 通过；返回 8 个算子 |
| Playwright | 内置 `node.exe ...\@playwright\mcp\cli.js --help` | 通过；运行时可用 |

| AIMEM 文档 | 安装后 documents file 预览 docx/xlsx | 通过（1.0.1 起随包 python-docx/openpyxl/lxml/pypdf） |
| AIMEM BGE | 干净安装后 `status`、`remember`、`recall`、`sync_now` | 通过（1.0.2 起随包；`bundled_bge=true`、`match=semantic`、`vector_index_ready=true`） |
| data-expert Python | 安装后 import win32com.client + list-ops | 通过（1.0.1 起随包 pywin32） |

## 修复记录

1. data-expert `cordis.patch.yml` 映射 → 顶层数组，否则 DSH 拒绝安装。
2. data-expert 工具注册缺少 `output`，且旧 `handler` 不生效 → `execute` + `output`。
3. aimem 的 npm 包缺少 `document-panel-host.js` / `client.document-panel.js`，导致 bundle import 失败；补齐后 AIMEM 激活。
4. aimem vendor 使用 `mcp 2.x` 时 FastMCP 不存在；固定 `mcp<2`（实测 1.30.0）。
5. PowerShell 5.1 传非 ASCII 原生参数会转码；setup 改为在包根目录下用 ASCII 相对路径调用 CLI，中文路径安装验证通过。

## 未覆盖

- 真实模型对话全链路（最终包 `home` 无账号配置）。
- 会议真机双轨录音、蓝牙热切换、长会恢复。
- Playwright 扩展 Token 连接真实 Edge/Chrome、内网 SSO。
- 无 VC++ 运行库的全新 Windows 镜像（1.0.2 已随包运行库，但未在纯净镜像回归）。
- data-expert Excel COM 真机回归（pywin32 已随包；仍可用 OpenPyXL 路径）。

## 1.0.2 补充：AIMEM 本地 BGE

- 插件升级到 0.1.22，新增 llama.cpp b13099 CPU 服务、`bge-small-zh-v1.5-q8_0.gguf`（512 维 CLS pooling）、所需 DLL、Microsoft VC++ 运行库及许可/来源文件。
- 干净解压 1.0.2 ZIP → `setup.ps1 -NoPause -NoShortcut` 离线安装成功，4 个插件均安装。
- 在线安装器从最新 Release 下载 1.0.2，`SHA256SUMS.txt` 校验通过并完成离线插件安装。
- AIMEM `status` 返回 `bundled_bge: true`；`remember` 后 `memory_embedding` 写入 1 行 512 维向量。
- `recall("客户C合同评审是什么时候？")` 命中证据 `match: semantic`（score 约 0.70），证明不是仅 FTS。
- `sync_now()` 返回 `embedding: {status: ok}`、`vector_index_ready: true`；退出后无残留 `llama-server.exe`。
- `/health` 200、`/v1/embeddings` 返回 512 个浮点数；带中文的模型路径也通过。

## 1.0.2 四插件隔离冒烟

在独立 `DSH_HOME`（`C:\dshpkg\plugin-lab`）中用 `dsh.cmd plugin add --offline` 安装 4 个 tgz，不接入真实账号、会议录音或浏览器扩展。

| 插件 | 覆盖 | 结果 |
| --- | --- | --- |
| `dsh-meeting-workspace` 0.2.8 | 全部 JS 语法；4 个 native 测试文件；WAV 编解码；ASR 工厂状态；`apply` 路由注册 | 通过；22 个 native 测试全过；`apply` 注册 19 条路由；ASR 为 `unprepared`（模型需首次使用时下载，符合设计） |
| `@local/data-expert` 0.1.2 | `list-ops`；CSV/XLSX ingest；G1/G2/calc/G3/G4；8 个算子；4 种 render；JS wrapper；pywin32 | 通过；8/8 算子返回结果；G3 仅因测试数据“12 月不完整”给出 1 条 WARN，无 blocker；G4 PASS；html/md/xlsx/docx 均生成 |
| `@local/aimem-memory` 0.1.22 | MCP `tools/list`；偏好快照；remember/recall；图谱；Outlook 未授权；sync；docx/xlsx 预览；BGE | 通过；10 个 MCP 工具；偏好快照写入 language/verbosity；`recall` 命中 `semantic`（score 0.77）；sync 后图谱 3 节点/2 边；未授权邮件工具按设计返回 `disabled` |
| `@local/playwrightme-connection` 0.1.6 | `readRuntime`；Edge/Chrome 两种注册配置；`apply` 注册；实际 MCP `initialize`/`tools/list` | 通过；注册 1 个 `playwright_me` stdio server；25 个浏览器工具；未连接真实扩展（无 Token） |

细节：

- 四个插件共 31 个 `.js/.cjs` 文件 `node --check` 全部通过。
- meeting：`readWave` 接受 1 秒 16 kHz/16-bit/单声道 WAV（32,000 字节 PCM），拒绝错误采样率与非 WAV；`native/recorder-health`、`recorder-protocol`、`recorder-recovery`、`teams-monitor` 共 22 个测试通过。
- data-expert：CSV 12 行、XLSX 2 行均可 ingest；`M01/M02/M03/M04/M05/M06/M07/M08` 全部执行；`M07` 控制平衡通过；`data_expert_exec` 的 `execute`/`output` 注册正常；`win32com.client` 从包内 pywin32 导入成功。
- aimem：`remember` 偏好后生成 `prompt-preferences.json`（language=用英文回答，verbosity=保持简洁）；`remember` 事实后向量化 1 行；`memory_graph` 在 sync 后返回 3 节点/2 边；`email_search`/`email_read` 未授权时返回 `outlook_access_disabled`；docx/xlsx 预览分别返回 `paragraph:1` 与 `sheet:Sheet!A1`。
- playwright：`serverConfig` 对 Edge/Chrome 生成正确的 `--extension --browser` 参数和各自的 credential 引用；实际 `cli.js --help` 正常；MCP 返回 25 个 `browser_*` 工具。

未发现 1.0.2 阻断问题；上述 WARN/未授权/未下载均为测试环境或设计内行为。

运行时模块来源见 [RUNTIME-NOTES.md](RUNTIME-NOTES.md)；四个插件的上游缺陷清单见 [PLUGIN-ISSUES.md](PLUGIN-ISSUES.md)。

## 1.0.3 补充：AIMEM 0.1.23 侧栏面板（2026-12-10）

- 变更记录：`ds_aimem/openspec/changes/aimem-sidebar-digest-panel`（proposal/design/tasks + dsh-plugin delta spec），`openspec validate --strict` 通过后归档。
- 插件包：`local-aimem-memory-0.1.23.tgz`，77,036,786 字节，SHA-256 `7B50B34703C7A60309388EEBC6F6DDD84366637A847D49A6577DB34D48588C95`。
- 隔离 profile 安装 0.1.23；左侧「本地记忆」面板实测可见，状态区显示 结论记忆 2 / 证据 2 / 向量 2/2 / 邮件未授权 / 冲突 0。
- 「初始化消化」打开新对话并填入四组访谈问题与当前快照；「增量消化」填入 `sync_now(include_outlook=true)` 指令；两者都只填草稿，不自动发送。
- `/aimem` 不再出现 `aimem-documents`；`@aimem` 补全仍正常。
- Node：11 通过 + 1 条件跳过（打包树 runner 4/4）；Python：`test_plugin_runtime` 24 项通过。
- 未覆盖：真实 Outlook 回填、LLM 抽取费用路径、真实账号会话。

## 1.0.4 补充：AIMEM 0.1.24 改用 DSH 当前模型（2026-12-10）

- 变更记录：`ds_aimem/openspec/changes/aimem-dsh-model-binding`，`validate --all --strict` 通过后归档；主规格新增「DSH Model Binding」、以「Owner-Only Digest Preferences」替换原 LLM 配置要求、更新「Guided LLM Tool」。
- 插件包：`local-aimem-memory-0.1.24.tgz`，78,864,506 字节，SHA-256 `A09175748B98F5654FAD0E2DC9798D6B0A392777C231CFCEDEA9F82CCB8724F7`。
- 面板不再有 provider / 模型 / Base URL / API Key 输入，只读显示 `deepseek-account / deepseek-flash`；`saveLlm` 只接受 `enabled`/`allowed_sources`/`threshold`，带模型字段返回 `invalid_request`；旧配置字段在保存时被清除。
- 宿主桥（`aimem-llm-bridge.js`）：6 项单测覆盖 token 校验、无模型、无 `ctx.llm`、空请求、关闭后拒连、env 不携带凭据。
- 打包树 e2e `e2e_llm_bridge.py`：打包运行时 → 假桥 → 台账，两类提示词各一次调用，证据标签 `llm:deepseek-account/deepseek-flash`，二次同步 0 次模型调用，`config.json` 只剩消化偏好。
- Node：`client.test.cjs` + `aimem-admin.test.cjs` + `aimem-llm-bridge.test.cjs` + `index.test.mjs` 共 18 项通过（打包树 admin runner 4/4）；Python：`test_plugin_runtime` 30 项、`src/aimem/tests` 208 项通过（3 跳过）。
- 产物：`DSH-Portable-1.0.4-win-x64.zip`（545,137,870 字节），SHA256 `C9D88D235B703B618C086B23871E54D56F74EBE2B3A102A28FA069FD6E382AD8`。
- 未覆盖：真实签名账号下的模型调用（本轮只用假桥验证协议与落账）、真实 Outlook 回填、LLM 费用路径。

## 1.0.5 补充：AIMEM 0.1.25 模型目录选择 + 通用提示词（2026-12-10）

- 变更记录：`ds_aimem/openspec/changes/aimem-model-picker-and-generic-digest-prompts`，`validate --all --strict` 通过后归档。主规格：MODIFIED「DSH Model Binding」「Owner-Only Digest Preferences」「One-Click Digest Entries」；REMOVED「Guided LLM Tool」，ADDED「Guided LLM Tools」。
- 插件包：`local-aimem-memory-0.1.25.tgz`，79,822,750 字节，SHA-256 `47bf24b82ec129897f93911183100912c70a1c5e4641c8ba1ed004ebc0dd7263`。
- 面板：「消化模型」改为下拉，选项来自 `ctx.llm.listProviders()` + `listModels()`（DSH 设置里那套目录），首项「跟随 DSH 当前模型」；另有「刷新列表」。选中具体模型后 `config.json` 写 `llm.provider` + `llm.model`；选「跟随」保存时清除。
- 宿主：新增只读 `aimem/admin` 动作 `models`（60 s 缓存、5 s 单 provider 超时、单 provider 失败标 `error`、不启动 Python）；桥 `POST /chat` 接受 `model:{provider,model}` pin，非法 pin 回 `invalid_model`，`GET /models` 供 MCP `list_models`。
- 提示词：初始化只问三件事（来源 / Outlook 回填起点 / 每日任务），增量直接 `sync_now(include_outlook=true)`；删除客户名、写死日期、写死 09:00、`$python ... outlook select` 假命令和 A/B/C 选项。
- Node：`client.test.cjs` 9 项 + `aimem-llm-bridge.test.cjs` 12 项 + `aimem-admin.test.cjs` 5 项（+1 条件跳过）+ `index.test.mjs` = 27 通过；打包树 admin runner 6/6（含 pin 保存与清除）。
- Python：`test_plugin_runtime` 36 项、`src/aimem/tests` 208 项通过（3 跳过）。
- 打包树 e2e `e2e_llm_bridge.py`：4 次桥调用（2 次带 pin），证据标签两种（`llm:deepseek-account/deepseek-flash`、`llm:zai-coding-cn/glm-5.3`），无变化重放 0 次模型调用，`config.json` 的 `llm` 键为 `allowed_sources/enabled/model/provider/timeout_s`。
- 产物：`DSH-Portable-1.0.5-win-x64.zip`（546,093,943 字节，8,913 个文件），SHA256 `094767BF911892AE1DD2A400D17DAF3DD185286CED2CB7A60827994D52B36C8B`。
- 未覆盖：真实签名账号下的模型目录与模型调用（本轮用假宿主目录与假桥）、真实 Outlook 回填、1.0.5 便携包实机 UI 截图。

## 1.0.6 补充：AIMEM 0.1.26 移除晋级阈值 + 同步收尾晋级（2026-12-11）

- 变更记录：`ds_aimem/openspec/changes/aimem-promote-llm-facts`，`validate --all --strict` 通过后归档。主规格：MODIFIED「Owner-Only Digest Preferences」，ADDED「Sync-End Fact Promotion」。
- 插件包：`local-aimem-memory-0.1.26.tgz`，79,823,029 字节，SHA-256 `B08551908CB6C2B5089FE521449E0C3318D51054FAC54B27B63B6C1F2BE1FB5E`。
- 面板 / RPC：删除「自动晋级阈值」输入与校验；`saveLlm` 只接受 `enabled`/`allowed_sources`/`model`，带 `threshold` 回 `invalid_request`；status 的 `llm` 不再含 threshold；MCP `configure_llm` schema 去掉 `auto_promote_threshold`，不写配置键。
- 核心：`Config.auto_promote_threshold` 保留默认 0（仅核心/CLI）；`scheduler.py` 新增 `promote_llm_candidates()`，`sync()` 收尾把 `llm:*` 且 `confidence>=0.9` 的候选置 active，幂等、可补历史、不复活 rejected/retracted、不动非 LLM 候选；`digest()` 复用 `LLM_AUTO_PROMOTE`。
- 实测：真实 DSH 插件运行时下 `sync_now` 正常；真模型抽 3 条（0.95/0.95/0.9）一次 `sync` 后全部 active 并可 `search(status=active)` 命中；隔离安装测试 0.95 晋级、0.5 留候选、规则候选不动。
- Node：`client.test.cjs` 9 项 + `aimem-llm-bridge.test.cjs` 12 项 + `aimem-admin.test.cjs` 5 项（+1 条件跳过）+ `index.test.mjs` = 27 通过；Python：`test_plugin_runtime` 37 项、`src/aimem/tests` 210 项通过（3 跳过）。
- 产物：`DSH-Portable-1.0.6-win-x64.zip`（546,996,201 字节，8,913 个文件），SHA256 `714EDE6C39303FD8774B51DD82202EA0D218F053AA42B14D6B3167717E4A8DA1`。
- 隔离安装：payload 内 `setup.ps1` 离线安装 4 个插件成功，装上 aimem 0.1.26；安装目录含 `aimem-llm-bridge.js`/`aimem-admin.js`，`plugin_runtime.py` 无 `auto_promote_threshold`，`scheduler.py` 含 `promote_llm_candidates`。
- 未覆盖：1.0.6 实机 UI 截图（app 与 1.0.5 相同，未重复启动 GUI 冒烟）；真实 Outlook 回填。

## 1.1.0-rc.9 补充：playwrightme 0.1.10 与冷装验收（2026-12-13）

- 插件包：`local-playwrightme-connection-0.1.10.tgz`，11,889 字节，SHA-256 `BD990D0DEFE4BFD1B1A39BA66989130652DF436C0845D3CD2E5771BF4605E9C3`。
- 修复：宿主 `lib/policy.js` 改从 `invocation.peer.principal` 取调用方（DSH 0.3 把调用方移到了这里），浏览器端改从 RPC 信封的 `result.value.status` 取状态；owner 判定收敛成 `ownerOf()`/`isOwner()`，新增 `test/guard.cjs` 6 条断言。
- 产物：`DSH-Portable-1.1.0-rc.9-win-x64.zip`（716,324,851 字节，8,278 项），SHA256 `A11EC6E9B87128DD09075770F34439C307A9BE1E7417D5FE8C80E7D061E1BA18`；`verify-package.ps1 -ExpectedVersion 1.1.0-rc.9` → RESULT PASS（5 个 tgz 逐个 SHA256、asar、ASR 三件；`version-sha` 仍为既有 deferred 项）。
- 冷装（rc.8 实例原地升级）：`setup.ps1` 退出码 0；五插件 aimem 0.1.30 / meeting 0.3.0 / data-expert 0.1.9 / ds-privacy 0.1.1 / **playwrightme 0.1.10**；四个 `client.js` 全部 HTTP 200；`VERSION.json` 的 `packageVersion` 与 `releaseAsset` 与包内一致，`asarSha256` 与 rc.8 相同（本版只换插件 tgz）。
- 「浏览器连接 → 测试连接」：`POST /api/playwrightme/check → 200`，面板显示「连接通过。业务系统登录状态需另行确认。」；MCP 侧 `browser_tabs`、`browser_navigate(http…)` 均放行（前者读类无需确认，后者证明 owner 判定与工具守卫都通过）。非 `http(s)` 目标的 `browser_navigate` 仍要求逐次确认，属设计内行为。
- 未覆盖：真实业务系统登录态；数据专家 G1–G5、会议 ASR/纪要、隐私脱敏未在 rc.9 重跑（app.asar 与其余四个 tgz 均未变）。

## 1.1.0-rc.10 集成复核（2026-12-13）

基于 [rc.9 现场记录](REVIEW-1.1.0-rc.9.md) 与五仓 main 重新打包。新组合通过 macOS 自动回归，Windows 就地升级见 [rc.10 Windows 实测](E2E-REPORT-2026-12-13-rc10.md)。详见 [命令和结果](../openspec/changes/assemble-windows-rc/verification.md)。

| 复核项 | 结论 |
| --- | --- |
| 浏览器调用方和连接状态 | 优先读取 peer 身份，身份缺失拒绝。响应有 value 时只读内部状态。保留面板「连接通过」和实际探测两项断言 |
| 授权和取消 | 执行许可一次有效。已修复前置检查异常后没有结果事件导致继续拒绝。未知目标保留单次确认，无法确认时拒绝 |
| 复核与导出 | 缺字段与服务不可用已区分。Excel 锁定时其他格式继续输出。PDF 仍需另装 reportlab |
| 隐私 | 未新增姓名、地址和订单号识别，已提示分享前复查。模型保护须选择专用路由 |
| 安装页和启动 | 五包中英文说明随包校验。实机要等桌面完成加载、五项可见再判定，调试端口可连不算成功。上轮临时探针未入库 |
| 版本核验 | L4 以外部清单核验 ZIP 大小、摘要、来源和内部清单。ZIP 内不保存自己的最终散列 |
| 升级 | 正常 pnpm 链接不触发清锁。修复外部开发链接时只移除链接，保留原目录 |

上轮 U-1 至 U-4 仍需受管浏览器、音频设备、真实受保护上游和 Outlook 授权。U-5 为可选 PDF。U-6 至 U-8 仍需无缓存断网安装、独立 Windows 中文路径和旧版升级实测。1.0.x 包内独立会话不自动迁移。
### Windows 就地升级实测（2026-12-13）

- 取件：Release 资产 716,485,336 字节，SHA-256 `05C80C5721838ECE9A1928971938D1C83DAB5625080839715D1228CBB6FADDDA`，与 Release 的 `SHA256SUMS.txt`、仓库 `VERSION.json` 三方一致。
- `run-gates.ps1 -Only L4 -Strict` → PASS；`verify-package.ps1 -ReleaseManifest` → 39 项全过（含 `version-sha`、`version-size` 和六个 `manifest-*`），8,278 条目。
- 就地升级 rc.9 → rc.10：`setup.ps1` 退出 0，五插件 0.1.31 / 0.3.1 / 0.1.11 / 0.1.3 / 0.1.12，四个 `client.js` 全部 200，`policy.js` 读 `peer.principal`，会话与配置保留。
- 界面：插件页五项中文说明与包内 `locale/zh.json` 一致；`@` 菜单「插件」分组五项齐全；「测试连接」`POST /api/playwrightme/check → 200` 且面板显示「连接通过」；会议端点 200；`data_expert_exec list-ops` 8 个算子；AIMem `active=16`、`bundled_bge=true`、无 stale runtime。
- 缺陷 E-1：`run-gates.ps1 -Only L2,L3` 在 Windows 失败——`mcp-smoke.py` 用 `-I -S` 重执行自己，且随包 Python 3.12.14 没有 pywin32。旁装 pywin32 后 L2 `MCP-SMOKE OK`、L3 `MCP-SYNC OK` 都通过，说明包本身合规，待修的是门。
- 深度 e2e（同日补跑，逐项见 [rc.10 报告 §11](E2E-REPORT-2026-12-13-rc10.md)）：本地记忆 LLM 消化 8 条草稿、0 错误（active 19 / candidate 25，图谱 53/68）；浏览器助手 `browser_navigate` 检索命中 15 处（`browser_type`/`browser_evaluate` 按设计拒绝，本会话审批禁用）；数据专家用公开 2,823 行数据跑到 G5 PASS（3 目标 / 16 断言 / 3 覆盖，全 `supported`）并导出 html/md/xlsx/docx/pptx/drawio，Excel 被占用时其余四种照常输出、xlsx 单独 `FAILED_IO`；会议助手导入 180 秒录音，19 段转写 35 秒、纪要再 45 秒，标题与决策/待办/未决齐全。
- 新发现：F-2 纪要关键项 3/3 落「待核」（2 条 `ERR_MISSING_EVIDENCE`，因引文与转写差一个「的」字）；F-3 中英混说专名错 8 处（pywin32、macOS 等）；F-4 记忆召回在抽象查询上漂移；F-1 任务型指令被记为「决策」，停在 candidate。
- 未覆盖：`setup.ps1` 的 pnpm 链接漂移规则（本机 profile 是普通目录）、同版本幂等重跑、真实业务登录态、独立 Windows 中文路径、断网安装、Outlook 回填、会议真实设备录音。

## rc.11 本机复核

本轮只更新会议助手至 0.3.2，其余四个 tgz 沿用相同摘要。rc.10 的 Windows 数据只作基线。

| 反馈 | 修复和验证 |
| --- | --- |
| 音频误判 | 整段峰值和持续静音计时已合入。补上告警恢复当帧的计时重置。原生代码编译和探针回放通过，Windows 设备复验见 [E2E](E2E.md) |
| F-2 纪要 | 在 Mac 导入 70 秒三人合成会议，随包模型转写 7 段，通过测试适配器调用真实 Codex 模型，提取 1 项范围决定、2 项具名且有期限的行动、2 项未决问题。两种复制格式均无待核原因。保留严谨引文核对，缺字仍可能待核。[样例及边界](https://github.com/stevejoeyms/ds_plugin/blob/9e031e9cbd0e4e54b400195069ce8a2536a67e80/openspec/changes/refine-shareable-minutes/verification.md) |
| F-3 专名 | 补充术语表指引。未更换 ASR 模型，同音字和中英文混说仍要核对 |
| E-1 隔离验收 | 确认 AIMem 归档有 pywin32。客户端补上模块、DLL 目录。真实 tgz 路径检测及删除 DLL 的反例通过，尚需在 Windows 用原命令验证实际加载、L2/L3 |
| F-1 与 F-4 | 指令误记和抽象召回偏移保留待评估。样本不足以证明调整全局召回阈值有益，本版未改记忆策略 |

在 Mac 隔离配置上用真实 DSH CLI 运行 rc.10 安装、升级、重装、外部链接修复四步，配置和历史标记均保留。Windows 桌面、真实双轨和实际 DeepSeek 路由未在本轮验证。

## rc.12 模型判断与模板

会议助手 0.3.3 替换 rc.11 的语义规则。模型处理建议与决定、任务归属、相对期限。程序负责格式、确认状态与引文定位。自动模式由模型在同一次请求中从五种内置场景中选取，个人提示只在手动选用时发送。

同一段 70 秒三人合成会议用随包模型在 Mac 转写，通过临时 Codex CLI 适配器生成两版。自动选为项目同步，自定义版按要求先写门店影响。两版均有 1 项决定、2 项具名且有期限的行动、2 个未决问题。纯文本、富文本检查通过。[两版样例](https://github.com/stevejoeyms/ds_plugin/blob/main/openspec/changes/model-led-minutes/verification.md)。模型仍可能误解引文，特别是指代不清、长会跨段改口时，转发前应核对。

Windows 实机仍需复核音频、桌面模型与模板切换、隔离 L2/L3。rc.11 及更早版本的实测数据仅作历史记录。
