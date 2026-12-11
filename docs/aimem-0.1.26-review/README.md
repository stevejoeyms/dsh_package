# aimem 0.1.26 之后的第二层改动：差异总账与评审底稿（2026-12-11）

> 一句话：从 `a378733`（0.1.23）算起，随包文件 75 个里有 26 个被动过（18 改 + 8 新增），另有 43 个删除。其中「我」这一批是 0.1.26（`b4551c8`，git 可查、已随 1.0.6 发出）；另一批是 11 个文件改写 + 6 个新模块（955 行），**目前只存在于本目录的 4 个文件里**——不在 git、不在任何 tgz、本机也找不到运行痕迹。本目录是给下一个评审模型用的底稿，不是发布物。
>
> **要直接交给外部模型**：给 [AIMEM-REVIEW-ALL-IN-ONE.md](AIMEM-REVIEW-ALL-IN-ONE.md) 这一个文件就够——它是「说明书 + 四份原件全文」的合成版（388 KB / 7,327 行），不依赖任何链接。只想给要点、不给原文时，给 [REVIEW-BRIEF.md](REVIEW-BRIEF.md)。

## 1. 这份底稿要解决什么

同一份 aimem 插件，先后被两组模型改过：

1. 我（第一组）：0.1.23 → 0.1.26，四个提交，已推 `origin/main`，已随分发包 1.0.6 发出。
2. 另一组模型（非最初那个版本）：在 0.1.26 之上又做了一层——质量分裁决、脱敏、邮件历史回填、运行时新鲜度、可观测性与面板文案。这一层**没有提交、没有打版本号、没有随包**，只有本目录的 4 个文本文件（含完整 diff 与新增文件全文）。

所以需要一份"合起来的账"：从 `a378733` 起算到底差多少、哪些是谁改的、哪些是实证、哪些只是文档里的说法，交给下一个模型整体 review，再决定并入与否、怎么并入。

## 2. 三个状态

| 代号 | 是什么 | 出处 | 可追溯性 |
| --- | --- | --- | --- |
| **A** | 基线 0.1.23 | 提交 `a378733`（2026-12-09 克隆），随 1.0.3/1.0.4/1.0.5 | git 可查；注意 `__init__.py` 当时仍写 `0.1.22` |
| **B** | 0.1.26＝我的四个提交 | 提交 `b4551c8`，已推 origin/main；1.0.6 随包；本机 profile 09:05 安装 | git 可查；tgz 唯一一份（79,823,029 B） |
| **C** | 文档里的"当前运行版" | 只有 `01`–`04` 四个文件 + 75 文件 SHA-256 清单（指纹 `d27f9f4b`） | **不可查**：不在 git、不在 tgz、不在本机 profile |

我的四个提交：

| 提交 | 时间 | 内容 |
| --- | --- | --- |
| `ba5f7b7` | 12-10 21:27 | 删 `/aimem` 文档面板，换成左侧「本地记忆」面板 |
| `d79cc07` | 12-10 22:06 | 消化改走宿主 `ctx.llm`（回环桥 + 每进程 token） |
| `c73d63b` | 12-10 22:35 | 模型从 DSH 目录下拉选择，可跟随可 pin |
| `b4551c8` | 12-11 09:14（09:50 推） | 删「自动晋级阈值」；模型事实在 `sync()` 收尾晋级 |

另一组模型自称的四个 OpenSpec 变更（均不在 `work/ds_aimem/openspec` 里）：
`bootstrap-cac-memory-loop`（无代码）、`no-review-gate-and-mail-watermark`、`mail-history-backfill`、`fix-backfill-runtime-and-observability`。

## 3. 差异总账

### 3.1 分阶段

| 区间 | 文件 | 行 | 说明 |
| --- | --- | --- | --- |
| A → B（我） | 51 | +4216 / −942 | `git diff --stat a378733..b4551c8`，含测试与 OpenSpec 文档 |
| B → C（另一组） | 11 改 + 6 新 | 净 +416（11 文件）＋ 955（新模块） | 新模块约 42 KB |
| A → C（合计） | 75 文件里 26 个（18 改 + 8 新），另删 43 | 净增约 4.6k 行 | 43 删＝`document-panel-host.js` + `src/aimem/tests/` 整目录（42 个文件） |

### 3.2 文件级（以 C 的 75 文件清单为口径）

- 49 个与 A 完全一致（未动）；
- 18 个被改过，其中 7 个是我改的、到 C 仍是字节一致（`index.js`、`package.json`、`README.md`、`__init__.py`、`llm.py`、`kg_extract.py`、`llm_extract.py`）；
- 8 个新增：`aimem-admin.js`、`aimem-llm-bridge.js`（我）；`promote_policy.py`、`redact.py`、`email/plan_spec.py`、`email/migrate.py`、`email/backfill.py`、`runtime_freshness.py`（另一组）。

另一组那 11 个改写文件的行数（B → C，净）：

| 文件 | B | C | 净 |
| --- | --- | --- | --- |
| `client.cjs` | 561 | 634 | +73 |
| `plugin_runtime.py` | 1264 | 1359 | +95 |
| `src/aimem/scheduler.py` | 771 | 955 | +184 |
| `src/aimem/db.py` | 223 | 248 | +25 |
| `sync_receipt.py` | 58 | 71 | +13 |
| `src/aimem/config.py` | 135 | 142 | +7 |
| `src/aimem/mcp_server.py` | 339 | 345 | +6 |
| `src/aimem/email/progress.py` | 119 | 124 | +5 |
| `src/aimem/email/outlook_com.py` | 411 | 414 | +3 |
| `src/aimem/ledger.py` | 289 | 292 | +3 |
| `src/aimem/email/backend.py` | 66 | 68 | +2 |

新模块行数：backfill 333、promote_policy 190、plan_spec 152、migrate 142、runtime_freshness 81、redact 57，合计 955。

### 3.3 运行态（C 独有的数据/配置形态）

- 库 schema 4 → 5：`memory` 加 `quality` / `quality_at` / `decay_at` 三列；新增 `review_decision`（裁决审计）；新增 `outlook_progress_index` / `outlook_backfill_gap` / `outlook_dense_state`（回填三表）；`meta.runtime_code_fingerprint`。
- `config.json` 加 `quality`（0.68 / 0.50 / 30 天 / 噪音否决）、`email.history`、`email.budget`（40 窗 / 240 s / 3 错）；`embedding.provider=local-bge`；`llm` 不再有 `base_url`/`api_key`。
- 状态机扩展：除了 active/candidate，还出现 `rejected` / `weak`（带 TTL，到期转 `retracted` 而不删除）。

## 4. 谁改了什么

| 块 | 归属 | 证据 | 主要文件 |
| --- | --- | --- | --- |
| 侧栏记忆面板取代 `/aimem` 文档面板 | 我 | `ba5f7b7` | `client.cjs`（115→561）、`index.js`、`aimem-admin.js` |
| 消化走宿主桥 / DSH 模型目录 | 我 | `d79cc07`、`c73d63b` | `aimem-llm-bridge.js`、`llm.py`、`kg_extract.py`、`llm_extract.py` |
| 删晋级阈值 + 同步收尾晋级 | 我 | `b4551c8` | `scheduler.py`、`config.py`、`plugin_runtime.py`、面板文案、MCP schema |
| 五因子质量分裁决（替代阈值） | 另一组 | 仅 `03`/`04` | `promote_policy.py`、`db.py`、`ledger.py`、`config.py`、`scheduler.py` 接线 |
| 落库前凭据脱敏 | 另一组 | 仅 `03`/`04` | `redact.py`、`ledger.py`（+3 行） |
| 邮件历史回填（709 轮 → 1 轮） | 另一组 | 仅 `04` | `plan_spec.py`、`migrate.py`、`backfill.py`、`outlook_com.py`、`progress.py`、`backend.py` |
| 运行时新鲜度 + 可观测性 + 面板文案 | 另一组 | 仅 `04` | `runtime_freshness.py`、`mcp_server.py`、`plugin_runtime.py`、`sync_receipt.py`、`client.cjs` |
| 测试套件移出包 | 另一组 | 仅 `01` §5/§7 | 删 `src/aimem/tests/`（42 个文件），74 用例留在工作区 `aimem-memory-dev/tests/`（同样不在库内） |

一句话读法：**B 是"插件能用、模型能选、事实能晋级"；C 是"事实按质量分三态裁决、凭据不再落库、邮件历史一轮追平、运行时代码是否过期可见"。**

## 5. 我核对过什么（可复现）

已用本机文件与 git 逐项对齐，结论与 `01方案.txt` 的清单口径一致：

1. **清单可信**：把 `01` 附录 A 的 75 个 SHA-256 与 `a378733` 树比对，得到 49 未变 / 18 改 / 8 新，与文档自称的 49/18/8 完全吻合；与 B 树比对得到 58 一致 / 11 不同 / 6 缺失——正好是"另一组的 11 改 + 6 新"。
2. **0.1.26 只有一份**：`work/artifacts/local-aimem-memory-0.1.26.tgz`（09:05:27，79,823,029 B）内容即 B，不含 `promote_policy`/`redact`/`backfill`/`runtime_freshness`。
3. **本机运行版就是 B**：profile 里 `client.cjs` / `plugin_runtime.py` / `scheduler.py` / `index.js` 的 SHA-256 与 B 完全一致；运行中的 MCP 子进程加载的正是这份代码。
4. **C 不在版本管理里**：`ds_aimem` 只有 `a378733` + 我的 4 个提交，无其它分支、无 stash、`fsck --unreachable` 也没有相关提交；`openspec/changes` 只有我那 4 个归档。
5. **本机没有 C 的代码**：Desktop、`.dsh`、`C:\dshpkg` 全量搜过，没有 `promote_policy.py`，也没有 `aimem-memory-dev`。
6. **本机库是 A/B 形态**：`~/.aimem/memory.db` 的 `schema_version=4`、35 张表、无 `review_decision`、`memory` 无 quality 三列、`status` 只有 2 行 active、LLM 事实 0 条——与 `01` 里"1995 封邮件 / 2038 条 active"的实测不在同一个库。

复现命令（在 `work/ds_aimem` 干净检出上）：

```powershell
git diff --stat a378733..b4551c8
git archive --format=tar -o base.tar a378733   # 再逐文件 SHA-256 与 01 附录 A 比对
```

一个容易踩的坑：`work/artifacts/local-aimem-memory-0.1.23.tgz`（12-10 21:26 生成）**不是** `a378733` 的产物——它是我改面板中途打的快照，里面已经有 `aimem-admin.js`、`client.cjs` 已 552 行。要基线只能用 git 的 `a378733`，别用这个 tgz。

## 6. 对分发包的影响（评审时要先定这个）

- **R1 版本号撞车**：`0.1.26` 已被 B 占用并随 1.0.6 发布。C 若要发布必须升号（建议 `0.1.27` + 分发包 `1.0.7`），否则"同号不同码"会复现——这正是 `01` §1.1 自己点出的那次事故。
- **R2 已发布的 1.0.6 不含 C**：装 1.0.6 的用户没有质量分裁决、没有回填、没有新鲜度横幅；面向用户的文案仍是"置信度 ≥0.9 晋级"这一套。
- **R3 库形态不可逆风险**：B 的 `db.py` 仍写 `schema_version='4'`。若用户库已被 C 升到 5，再跑 B 会把版本号写回 4（`01` §2.4 实测过这个现象），quality 三列、`review_decision`、回填三表变孤儿数据，而 B 也不认识 `weak`/`rejected`/`retracted` 这些状态。
- **R4 C 没有版本管理**：全部证据就是这 4 个文件。丢了就没了；要落地只能按 `04` 复刻。
- **R5 包内不再有测试**：C 删掉 `src/aimem/tests/` 整目录，74 个用例留在工作区且未入库——分发包从此无法在用户机器上自证。

## 7. 文档自检：三处对不上，评审时按实测走

1. **"出厂 0.1.26 已含质量分裁决 + 脱敏"不成立**。`01` §1.1 这么说，但 `04` 把 `promote_policy.py`/`redact.py` 列为"相对出厂 tgz 新增"，且磁盘上唯一的 0.1.26 tgz 里没有它们。以 `04` 为准：整层 C 都是在 B 之上加的。
2. **`01` §1.2/§4.1 的"旧行数"不是 `a378733` 的数**：文档写 `client.cjs` 432（实际 115）、`index.js` 280（实际 81）、`plugin_runtime.py` 1093（实际 976）、`README.md` 108（实际 96）。其余文件只差末尾换行，可见该列是估的，不能当基线引用。
3. **`01` §4.2 说 `llm_extract.py` 在锚定后调 `redact`**，但清单里 `llm_extract.py` 与 B 字节一致——最终树没有这处改动；脱敏点实际在 `ledger.py`（`add_evidence`/`add_memory`，+3 行）。

## 8. 给评审模型的问题清单

1. C 这一层要不要并入？并入的话版本号怎么定（0.1.27 / 1.0.7），旧库 schema 4 怎么迁移、能否回滚？
2. 质量分三态（≥0.68 晋级 / 0.50–0.68 弱记忆 30 天 TTL / <0.50 否决）与原来"置信度 ≥0.9"相比，语义变了多少？49 条标定样本够不够？五因子权重（0.45/0.20/0.15/0.10/0.10）是否可解释、可调？
3. `weak → retracted` 的 TTL 设计（不删除，因确定性 ID 会让删除的记忆"复活"）是否值得保留？`retracted` 会不会污染检索？
4. 脱敏只做在 `ledger` 落库口：文档链路、邮件链路、知识图谱是否都经过这里？三类正则（长凭据 / 裸钥 / PEM）误伤正常文本的风险有多大？
5. 邮件回填：33 天跨度上限、40 窗 / 240 s 预算、密集退化最多 8 级，对 Outlook/Exchange 的负载与失败重试是否可接受？`gap` 登记与水位迁移在多机/多账号下是否安全？
6. `runtime_freshness` 只报告不重启：stale 横幅会不会长期骚扰用户？9 个关键文件的内容哈希口径够不够（新增模块会不会漏）？
7. 包内测试被移出：是否要恢复一个最小 pytest 冒烟入口，否则每次发版只能靠人工？
8. `04` 与 `02`/`03` 的基线矛盾（见 §7 第 1 条）要不要先在文档里定稿，再谈复刻？

## 9. 复刻与核对路径

- 想整体复刻：拿 `a378733` 树，先应用 `02host.txt`（4 个文件 diff + 2 个新文件全文），再应用 `03pythoncore.txt`（14 个文件 diff + 6 个新模块全文），删掉 §3.1 列的 43 个文件，最后与 `01` 附录 A 的 75 个 SHA-256 逐一比对。
- 只想看"最后一层做了什么"：看 `04session.txt`——它以 B（出厂 0.1.26）为基准，恰好是"11 个文件 + 6 个新模块"，与我在 §3.2 用哈希算出来的边界完全重合。所以 **B + 04 = C**，不需要再叠 `02`/`03`。
- 各文件的 EOL 元数据（`# EOL:` 行）必须遵守，否则字节比对不过。

## 10. 本目录材料

| 文件 | 内容 | 覆盖范围 |
| --- | --- | --- |
| [AIMEM-REVIEW-ALL-IN-ONE.md](AIMEM-REVIEW-ALL-IN-ONE.md) | **单文件全量版**：评审说明书 + 四份原件逐字节全文（388 KB，7,327 行），含「评审完怎么打包回库」 | 直接外发评审 |
| [REVIEW-BRIEF.md](REVIEW-BRIEF.md) | 说明书单独版：任务、三状态、总账、约束、自检、Q1–Q9、期望输出、附件索引 | 只想给要点时 |
| [01方案.txt](01方案.txt) | 复盘与复刻指南：基线、文件清单、四个变更的 Why/What、数据流、逐文件要点、验证证据、75 文件 SHA-256 清单 | 全局 |
| [02host.txt](02host.txt) | 宿主/面板层：0.1.23 → C 的 unified diff（4 个文件）+ 2 个新 JS 全文 | 宿主 |
| [03pythoncore.txt](03pythoncore.txt) | Python 核心层：14 个文件 diff + 6 个新 Python 模块全文 | 核心 |
| [04session.txt](04session.txt) | 最后一层：B → C 的 11 个文件 diff + 6 个新模块全文 | 增量层 |

> 文件名与文档内部引用不完全一致（文档里叫 `02-host.diff` / `03-python-core.diff` / `04-session-hotfix.diff`），按顺序对应即可。
