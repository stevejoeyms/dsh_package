# ds_aimem / @local/aimem-memory 0.1.23

验证环境：Windows x64、DSH Desktop 0.2.2-rc.5、Harness Python 3.12.14。

## 结论

0.1.23 起为 P1（面板体验），不再是 P0：文档斜杠面板已移除，侧栏「本地记忆」面板可直接加载；mcp 版本未约束仍是上游风险；本地 BGE 资产不在仓库里，上游默认包只能走字面/FTS/图谱（分发包 1.0.2 起已自行补齐，见问题 4）。

## 问题 1：npm files 漏了 3 个文件，插件 import 失败（0.1.23 已关闭）

**现象**

安装后启动 DSH，stderr 出现：

~~~text
dsh: warning: 1 entry did not activate
aimem-memory-bundle (@local/aimem-memory): failed to import:
Error [ERR_MODULE_NOT_FOUND]: Cannot find module
...\node_modules\@local\aimem-memory\document-panel-host.js
imported from ...\node_modules\@local\aimem-memory\index.js
~~~

插件页显示该 bundle “未运行”，@aimem 客户端不出现。

**根因**

package.json 的 files 列表：

~~~json
"files": [
  "index.js",
  "client.cjs",
  "plugin_runtime.py",
  "sync_receipt.py",
  "embedding_runtime.py",
  "cordis.patch.yml",
  "icon.svg",
  "locale",
  "src",
  "vendor",
  "embed",
  "licenses",
  "THIRD-PARTY.md"
]
~~~

没有：

- document-panel-host.js（index.js 直接 import）
- document-panel.cjs
- client.document-panel.js（client.cjs 运行时 require）

上游 build_release.py 会显式把这几个文件塞进 tgz，但直接从 dsh-plugin 目录 npm pack 不会；package.json 没有 prepack，导致“源码包”和“发布包”行为不一致。

**建议修复**

- files 增加 document-panel-host.js、document-panel.cjs、client.document-panel.js。
- prepack 中执行：

~~~powershell
Copy-Item document-panel.cjs client.document-panel.js -Force
~~~

- 增加 pack 冒烟：npm pack → 解包断言 3 个文件存在 → 在干净 DSH profile 安装 → import 成功。

**分发包当前做法**

0.1.20–0.1.22 补齐 3 个文件；0.1.23 不再 import 文档面板，删除 `document-panel-host.js` / `document-panel.cjs` / `client.document-panel.js`，改由 `aimem-admin.js` 提供面板 RPC，`files` 显式包含它。该问题关闭。

**验收**

~~~text
1 entry did not activate 不再出现
插件页 aimem 组件显示运行中
@aimem 客户端进入 __DSH_BOOT__
~~~

## 问题 2：mcp 2.x 不兼容，代码仍用 FastMCP

**现象**

若 vendor 中安装的是 mcp 2.x：

~~~text
ModuleNotFoundError: No module named 'mcp.server.fastmcp'
This is mcp 2.x, where FastMCP was renamed to MCPServer
~~~

**根因**

插件代码 import mcp.server.fastmcp.FastMCP；mcp 2.x 改名/改 API。package.json 没有声明 mcp 依赖或版本范围，vendor 由人工准备，容易装成 2.x。

**建议修复**

- 在 package.json/README 固定：mcp>=1.28,<2。
- 或适配 mcp 2.x 的 MCPServer API。
- build_release.py 的 requirements lock 中锁定 mcp 1.x。
- 启动时检查 mcp.__version__，给出明确错误。

**分发包当前做法**

vendor 固定 mcp 1.30.0；已实测 initialize/tools/list/status 正常。

## 问题 3：build-assets 不在仓库，发布不可复现

**现象**

build_release.py 断言以下目录存在：

~~~text
dsh-plugin/build-assets/site-packages
dsh-plugin/build-assets/local-embed/bin
dsh-plugin/build-assets/local-embed/models
dsh-plugin/build-assets/licenses
dsh-plugin/build-assets/requirements-win-amd64-py312.lock
~~~

但 .gitignore 忽略了 dsh-plugin/build-assets/，仓库中没有这些资产，无法从源码复现 README 里的单文件 tgz。

**建议修复**

- 提供 build-assets 的下载脚本 + SHA256 清单；或
- 把必需资产上传到 GitHub Release，并在 build 脚本中按哈希拉取；或
- 把向量资产改为可选安装，不阻塞基础包构建。

**验收**

在干净 clone 上执行一条构建命令即可产出 tgz，且哈希稳定。

## 问题 4：上游不提供 build-assets，默认包无本地 BGE

**现象**

status 返回：

~~~json
{
  "plugin": { "bundled_bge": false },
  "embedding": { "status": "disabled" },
  "vector_index_ready": false
}
~~~

**根因**

embed/bin/llama-server.exe 与 embed/bge-small-zh-v1.5-q8_0.gguf 未随包；_can_embed() 为 false。

**影响**

- 记忆台账、FTS5、原文证据、图谱、偏好快照、文档面板、Outlook 点名读取都正常。
- 语义相似召回弱化；依赖向量的查询可能少召回。

**建议修复**

- 如果宣称“支持本地 BGE”，必须在 release 中提供 embed 资产，或在安装器中提供带哈希的可选下载。
- status/UI 明确显示“向量未启用”及启用方法，而不是静默降级。
- 文档写清模型许可、体积、最低内存。

**分发包 1.0.2 的补齐**

- 已从 llama.cpp b13099 官方 Windows x64 CPU Release 取 `llama-server` 及最小 DLL 集，从 `CompendiumLabs/bge-small-zh-v1.5-gguf` 取 512 维 q8_0 模型。
- 随包附 Microsoft VC++ 2015-2022 x64 运行库，避免目标机未装 Redistributable。
- 许可与逐文件 SHA256 写入插件 `licenses/PROVENANCE.md`；AIMEM 版本升至 0.1.22。
- 干净安装后实测：`bundled_bge=true`、`embedding.status=ok`、`vector_index_ready=true`、`recall` 命中 `match=semantic`。

## 问题 5：package.json 缺少 engines.dsh

建议增加：

~~~json
"engines": { "dsh": ">=0.2.2-rc.5 <0.3.0" }
~~~

## 问题 6：README 与发布形态不一致

README 说“插件是 Windows 试点，本仓库提供源码，不是可直接安装的 Windows 包”；同时又描述单文件 tgz 安装。建议明确：

- 哪个文件是推荐安装物；
- 源码目录是否能直接 npm pack；
- 哪些功能在没有 build-assets 时会降级。

## 分发包当前 workaround

1. 0.1.20–0.1.22 补 document-panel-host.js、document-panel.cjs、client.document-panel.js；0.1.23 改为移除文档面板，`files` 显式包含 `aimem-admin.js`。
2. vendor 固定 mcp 1.30.0。
3. 1.0.2 起随包 BGE 资产（llama.cpp b13099 + BGE GGUF + VC++ 运行库 + licenses）；早期 1.0.0/1.0.1 未打包。
4. vendor 含 jieba、pywin32、zstandard、pypdf、pydantic/starlette/uvicorn/httpx 等。

1.0.1 起分发包已把 python-docx 1.2.0、openpyxl 3.1.5、lxml 6.1.3、et-xmlfile 2.0.0、pypdf 6.12.2 加入 vendor，docx/xlsx 预览已实测；1.0.2 起再加入本地 BGE（llama-server + GGUF），语义召回已实测。

## 给维护者的最小 PR 清单

- [x] files 与 import 对齐（0.1.23：移除文档面板，加入 aimem-admin.js）
- [ ] 固定 mcp<2（或适配 2.x）
- [ ] 提供 build-assets 获取方式，保证 clone 可复现
- [x] BGE 资产：分发包 1.0.2 已随包 + 哈希 + 许可（上游仓库仍建议提供 build-assets 脚本）
- [ ] 增加 engines.dsh
- [ ] 修正 README 的安装物说明
- [ ] CI：pack → 干净 profile 安装 → import/MCP tools 冒烟

## 1.0.2 冒烟补充（2026-12-09）

在隔离 profile 安装 0.1.22 后：

- MCP `tools/list` 返回 10 个工具（remember/recall/graph/email/status 等）。
- 记住偏好后 `prompt-preferences.json` 写入 language/verbosity；记住事实后 `memory_embedding` 写入 1 行 512 维向量。
- `recall` 命中 `match: semantic`（score 约 0.77）；sync 后图谱 3 节点/2 边。sync 前图谱为空，属派生索引尚未投影，不是失败。
- 未授权 Outlook 时 `email_search`/`email_read` 返回 `disabled`，不连接邮箱。
- docx/xlsx 预览分别返回 `paragraph:1` 和 `sheet:Sheet!A1`；`sync_now()` 返回 `embedding.status=ok`、`vector_index_ready=true`。
- 未发现新增阻断问题；BGE 资产和许可已由分发包 1.0.2 补齐。
## 0.1.23 侧栏面板改造（2026-12-10）

**改动**

- 删除 `/aimem-documents` 输入源、两个客户端 chunk 和文档 RPC host；`@aimem` 保留。
- 新增左侧「本地记忆」入口（`sidebar.panellist` id=aimem）和主面板（`main` key=aimem）。
- 面板状态区只读展示台账/证据/向量/邮件授权/上次同步/冲突；LLM 区可配置 provider/model/Base URL/Key/阈值/外发白名单。
- 新增 `aimem/admin` 本人 RPC（`status` / `saveLlm`），Node 与 Python 双层校验；密钥不回传。
- 新增 `configure_llm` MCP 工具，供「初始化消化」访谈在用户确认后写入模型配置。
- 两个按钮只把指令填进新对话草稿，不自动发送；初始化是访谈，增量是直接执行，增量指令可直接作定时任务 prompt。

**验证（Windows x64 + DSH 0.2.2-rc.5 + 隔离 profile）**

- 0.1.23 tgz 77,036,786 B，SHA-256 `7B50B34703C7A60309388EEBC6F6DDD84366637A847D49A6577DB34D48588C95`；`dsh plugin add --offline --ignore-scripts` 成功。
- 侧栏「本地记忆」可见；面板实测 结论记忆 2 / 证据 2 / 向量 2/2 / 邮件未授权 / 冲突 0。
- 「初始化消化」打开新对话并填入四组问题与当前快照；「增量消化」填入 `sync_now(include_outlook=true)` 指令；两者均未自动发送。
- `/aimem` 不再出现 `aimem-documents`；`@aimem` 补全仍正常。
- Node 11 通过 + 1 条件跳过；Python `test_plugin_runtime` 24 项通过；OpenSpec `aimem-sidebar-digest-panel` strict 校验通过。

**仍存在的上游问题**

- build-assets 仍不在仓库，clone 无法复现 tgz（问题 3）。
- package.json 仍缺 `engines.dsh`（问题 5）。
- 真实 Outlook 回填与 LLM 抽取费用路径未在本轮验证。

## 0.1.24 模型绑定改造（2026-12-10）

- **问题**：面板让用户单独配 provider / 模型 / Base URL / API Key，等于维护第二份模型设置。更关键的是默认 provider `deepseek-account` 走 OAuth 账号态（`x-dsh-auth-token` 头、动态模型目录、版本/配额门控），Python 的 OpenAI 兼容直连**根本连不上**，这套配置在默认环境里是死路。
- **改法**：新增 `dsh-plugin/aimem-llm-bridge.js`。插件在宿主进程里起 127.0.0.1 随机端口 + 32 字节随机 token 的桥；Python 侧 `aimem.llm.chat` 改为 POST `/chat`，宿主用 `ctx.llm.prepareCall(...)` + `BlockAssembler` 调 `agentDefaultModel.currentSelection()` 选中的模型。鉴权、路由、重试、配额都在 DSH 侧，aimem 不再持有任何凭据。
- **配置面收敛**：`llm` 只剩 `enabled` / `allowed_sources` / `timeout_s` 等偏好；`admin_set_llm` 只接受三字段并在同一次原子写里清除历史 `provider/model/base_url/api_key`；`configure_llm` 去掉 provider/model；`sync_now` 去掉 per-call 覆盖。
- **降级**：无 `ctx.llm` → `no_llm_service`；未选模型 → `no_model_selected`；桥不可达 → `bridge_unavailable`；都只让 `llm.status=disabled`，规则与向量照常。
- **测试**：Node 18 项（新增 `aimem-llm-bridge.test.cjs` 6 项：token、非回环、无模型、无服务、空请求、env 不携带凭据）；Python 30 + 208 项；打包树 `e2e_llm_bridge.py` 证明两类提示词各一次调用、证据标签 `llm:deepseek-account/deepseek-flash`、重放 0 调用。
- **教训**：面板上的“可选模型”如果和宿主已有模型选择重叠，迟早变成第二份真相；先确认宿主有没有该能力（`ctx.llm`），再决定是解析凭据还是直接转调。

## 0.1.25 模型目录选择 + 通用提示词（2026-12-10）

- **问题**：0.1.24 把消化模型绑成“完全跟随 DSH 当前选择”，面板只有一行只读文字。用户判断是“无法判断、不灵活”：想换消化模型就得改 DSH 全局默认；另外初始化/增量提示词写死了客户名、上线日期、09:00 和一个不存在的 `$python ... outlook select` 命令，换个项目就不适用。
- **改法**：
  - 目录来自宿主 `ctx.llm.listProviders()` + `listModels(provider)`，面板下拉首项「跟随 DSH 当前模型」，其余按 provider 分组；保存写可选 `llm.provider` + `llm.model` pin（两个都有才生效），选「跟随」清除。
  - `aimem/admin` 新增只读 `models`（60 s 缓存、5 s 单 provider 超时、单个 provider 失败只降级该项，不启动 Python）；桥 `POST /chat` 接受 `model` pin，格式非法回 `invalid_model`，`GET /models` 供 MCP `list_models`。
  - 提示词：初始化只问三件事（来源 / Outlook 回填起点 / 每日任务），增量直接 `sync_now(include_outlook=true)`；删除客户名、写死日期/时间、假命令与 A/B/C 选项。
- **一致性**：pin 只存路由名，不存端点/密钥；跟随模式不随请求下发 model，DSH 中途换模型下一次就生效；证据标签用响应里的实际 `provider/model`。
- **测试**：Node 27 项（桥 12 / 面板 9 / admin 5 / index 1）+ 打包树 runner 6/6；Python 36 + 208 项；打包树 e2e 4 次桥调用（2 次带 pin），两种证据标签并存，重放 0 调用。
- **教训**：把“选择”与“凭据”分开——目录读宿主、只存路由名；“跟随全局默认”可以作为首项，但不能是唯一选项。

## 0.1.26 移除晋级阈值 + 同步收尾晋级（2026-12-11）

- **问题（两件事，第二件更严重）**：
  1. 面板上的「自动晋级阈值」是没人会调的第二个旋钮，默认值从首个版本起一直是 `0.0`（写入即生效）。把它调高不会让模型事实更安全，只会让规则事实停在候选，而插件从不跑 `digest()`，也没有任何复核界面。
  2. 模型抽出的 `llm:*` 事实永远按 `candidate` 写入，而 `recall` 只读 active；插件路径又不调用 `digest()`，所以「置信度 ≥0.9 自动晋级」在实际使用中从未发生——模型抽出的事实永远不可召回，用户以为记了、其实查不到。
- **改法**：
  - 面板删除阈值输入、保存校验与 `threshold` 字段；`aimem/admin` 的 `saveLlm` 白名单只留 `enabled`/`allowed_sources`/`model`，带 `threshold` 回 `invalid_request`；status 不再返回 `llm.threshold`；MCP `configure_llm` 的 schema 去掉 `auto_promote_threshold`（传入会被 FastMCP 丢弃，不写配置键）。
  - `Config.auto_promote_threshold` 保留，默认 `0`，仅核心/CLI 可见；面板保存不覆盖 `config.json` 里已有的值。
  - `scheduler.sync()` 收尾新增 `promote_llm_candidates()`：每次同步把 `llm:*` 且 `confidence >= 0.9` 的候选置为 active；幂等、可补升级前遗留的候选，不复活 `rejected`/`retracted`，不动规则/邮件/文档候选。`digest()` 复用同一常量 `LLM_AUTO_PROMOTE = 0.9`，避免两处漂移。
- **验证**（真实 DSH 插件运行时 + 隔离台账）：
  - 安装 0.1.26 后宿主自动重启 MCP 子进程；`sync_now` 正常，status 的 `llm` 不再含 threshold。
  - 真模型（`deepseek-account/deepseek-flash`）抽 3 条（0.95 / 0.95 / 0.9），一次 `sync` 后全部 active，`store.search(status="active")` 命中。
  - 单测覆盖：0.9 边界晋级、0.89/0.5 留候选、rejected/retracted 不复活、非 LLM 的 0.99 候选不动、同一轮新抽出的事实也能晋级、重复 sync 晋级 0 行。
- **测试**：Node 27 项通过（+1 条件跳过）、`test_plugin_runtime` 37 项、`src/aimem/tests` 210 项通过（3 跳过）；OpenSpec 变更 `aimem-promote-llm-facts` 通过 `validate --all --strict` 并归档。
- **产物**：`local-aimem-memory-0.1.26.tgz`，79,823,029 字节，SHA-256 `B08551908CB6C2B5089FE521449E0C3318D51054FAC54B27B63B6C1F2BE1FB5E`。便携包 1.0.5 仍含 0.1.25，0.1.26 随 1.0.6 再打包。
- **教训**：置信度阈值只有在「写候选 → 复核/晋级」是闭环时才有意义；只写候选、没有晋级路径，等于把事实静默丢掉。默认值为 0 的阈值也不要再做成 UI 旋钮。

