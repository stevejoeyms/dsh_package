# aimem 换版评审：全量单文件（说明书 + 四个原件）

> **这一份是什么**：把「评审说明书」和四份原件按顺序合成一个文件，目的是能一次性交给外部模型，不依赖仓库、不依赖任何链接。
>
> **任务**：两次更新（B = 0.1.26 已发布；C = 0.1.26 之上未入库的一层）做整体 review，指出要修/要优化的问题，然后把修好的最新版打包回对应仓库——`ds_aimem` 出 0.1.27，`dsh_package` 出 1.0.7（步骤见 §A 的 §11）。
>
> **怎么读**：先读 §A（说明书：任务、三状态、总账、约束、Q1–Q9、期望交付物、落地命令）；要核对代码细节再往下翻 §B–§E。四份原件用四反引号围栏包住，渲染不会串行。
>
> **体积**：整份约 392 KB / 7264 行。上下文紧张时只读 §A + §E——§E 恰好覆盖「B 之上新增的那一层」，是本次评审重点。
>
> **原件位置**：仓库 `dsh_package` 的 `docs/aimem-0.1.26-review/`；本文件是同目录的 `AIMEM-REVIEW-ALL-IN-ONE.md`。内容逐字节粘贴，未做改写。

## 目录

| 段 | 内容 | 行数 | 字节 | SHA-256 前 16 位 |
| --- | --- | --- | --- | --- |
| §A | 评审说明书（REVIEW-BRIEF.md） | 214 | 19864 | cd237a3e58aafcba |
| §B | 原件一：方案与复刻指南（01方案.txt） | 407 | 38137 | e88cbb7872b36ed9 |
| §C | 原件二：宿主/面板层 diff（02host.txt） | 2014 | 115496 | ae8e38c45989dccc |
| §D | 原件三：Python 核心层 diff（03pythoncore.txt） | 2713 | 131504 | 0f02dc6bfab585b2 |
| §E | 原件四：最后一层（B → C）（04session.txt） | 1916 | 96512 | 8926dcac10fd8ec4 |

---

## §A 评审说明书

# aimem 换版评审说明书（交给外部模型的一份纸）

> 给拿到这份文档的模型：你的任务是**整体评审 aimem 插件从 0.1.23 到「当前运行版」的全部改动**，判断能不能并入分发包、以什么版本号并入、需要补什么。你不需要这个项目的任何前置对话——本文件自包含，所有数字都标注了来源与复核方法。
>
> 先读这五行：
> 1. 改动分两批：**B = 0.1.26（已在 git、已随 1.0.6 发布）**、**C = B 之上的第二层（不在 git、不在任何 tgz、只有 4 个文本文件）**。
> 2. 从 A（0.1.23）到 C 合计：75 个随包文件里 **8 新增 / 18 改写 / 49 未动**，另删 **43** 个（document-panel-host.js + 42 个测试）。
> 3. C 那层是 **11 个文件改写 + 6 个新模块（955 行）**，含质量分裁决、落库前脱敏、邮件历史回填、运行时新鲜度。
> 4. 已验证：C 的 75 文件 SHA-256 清单里，**58 个与 B 字节一致、11 个不同、6 个不存在**——边界干净，没有第三层。
> 5. 关键矛盾：0.1.26 这个版本号被 B 占用并已发布；C 要发布必须升号（建议 0.1.27 + 分发包 1.0.7），且旧库 schema 4/5 的兼容要单独设计。

---

## 1. 一分钟背景

**aimem 是什么**：@local/aimem-memory，DSH Desktop 的本地记忆插件（Python MCP + Node 宿主插件 + 侧栏面板）。SQLite 是唯一权威事实源，图谱与向量只是可重建索引。它随分发包 DSH-Portable（仓库 stevejoeyms/dsh_package）发给最终用户，当前分发包版本 1.0.6。

**为什么会有两批改动**：

- 第一批（B）是插件本体重构：删掉 /aimem 文档面板换成侧栏面板、消化改走宿主的 ctx.llm（密钥不落盘）、模型从 DSH 目录里选、删掉「自动晋级阈值」并让模型事实在同步收尾晋级。改动走了 4 个 OpenSpec 变更，有测试、有提交、有发布。
- 第二批（C）是运行一段时间后暴露的问题修复与能力补强：单阈值无分辨力导致 49 条候选永久滞留；邮件水位从未真正启用、两年历史在旧结构下要扫 709 轮；长驻 MCP 进程不热加载导致「代码改对了但行为没变」；以及一条 MCP 令牌被明文写进库。这批改动**没有进版本管理**，只留下 4 个自包含的复盘文档（合起来就是一份可复刻的补丁包）。

**你现在要判断的事**：C 这一层值不值得并入、以什么方式并入、并入后分发包与文档要怎么动；同时复核 B 有没有被 C 无意改坏，以及两批改动之间有没有语义冲突（最典型：B 删掉了阈值，C 又引入了质量分三态，两者边界是否清楚）。

**评完之后要做什么**：把结论落成代码，而不是只交一份意见——在 `ds_aimem` 修出 0.1.27 并打插件包，在 `dsh_package` 出 1.0.7 并重新打包发布。两条链都要提交、打标签、验证（步骤与检查点见 §11）。

---

## 2. 三个状态（A / B / C）

| 代号 | 含义 | 出处 | 可追溯性 |
| --- | --- | --- | --- |
| **A** | 基线 0.1.23 | 提交 a378733（2026-12-09），随分发包 1.0.3–1.0.5 | git 可查。注意 src/aimem/__init__.py 当时仍写 0.1.22，版本号与包名不一致是历史遗留 |
| **B** | 0.1.26 = 我的四个提交 | 提交 b4551c8（已推 origin/main）；tgz 79,823,029 B；本机 profile 09:05 安装；随 1.0.6 发布 | 完全可查：git、tgz、已安装树三方哈希一致 |
| **C** | 文档里的「当前运行版」 | 只有 4 个文本文件 + 75 文件 SHA-256 清单（联合指纹 d27f9f4b） | **不可查**：不在 git、不在 tgz、不在本机已安装树 |

B 的四个提交：

| 提交 | 时间 | 内容 |
| --- | --- | --- |
| ba5f7b7 | 12-10 21:27 | 删 /aimem 文档面板，换成左侧「本地记忆」面板 |
| d79cc07 | 12-10 22:06 | 消化改走宿主 ctx.llm（127.0.0.1 回环桥 + 每进程 token） |
| c73d63b | 12-10 22:35 | 模型从 DSH 的 listProviders/listModels 下拉选择，可跟随可 pin |
| b4551c8 | 12-11 09:14（09:50 推） | 删「自动晋级阈值」；sync() 收尾把 llm:* 且 confidence>=0.9 的候选置 active |

C 自称的四个 OpenSpec 变更（仓库存放地均不存在）：bootstrap-cac-memory-loop（宣称无代码改动）、no-review-gate-and-mail-watermark、mail-history-backfill、fix-backfill-runtime-and-observability。

---

## 3. 两批改动各做了什么

### 3.1 B（我）：宿主/面板重构 + 模型桥 + 阈值移除

| 块 | 落点 | 要点 |
| --- | --- | --- |
| 侧栏面板 | client.cjs（115→561 行）、index.js、新 aimem-admin.js | 纯 React.createElement（平台不给 htm）；初始化/增量两个入口只填草稿不自动发送；admin RPC 只允许 owner，请求键白名单 |
| 模型桥 | 新 aimem-llm-bridge.js、llm.py、kg_extract.py、llm_extract.py | Python 不再持有 key，经 AIMEM_LLM_BRIDGE_URL/TOKEN 调宿主 ctx.llm；配置里 base_url/api_key 被禁止并清除 |
| 阈值移除 | scheduler.py、config.py、plugin_runtime.py、面板文案、MCP schema | 默认阈值一直是 0；调高只会让规则事实变永久候选，而插件从不跑 digest()、没有复核入口。改为同步收尾按 confidence>=0.9 晋级（幂等、可追溯） |

### 3.2 C（另一组）：质量分裁决 + 脱敏 + 回填 + 新鲜度

| 块 | 落点 | 要点 |
| --- | --- | --- |
| 五因子质量分裁决 | 新 promote_policy.py（190 行）、db.py、ledger.py、config.py、scheduler.py | 0.45·conf + 0.20·predicate + 0.15·anchored + 0.10·repeated + 0.10·source − 噪音；≥0.68 晋级，0.50–0.68 弱记忆（30 天 TTL，到期转 retracted 而非删除），<0.50 否决；含明文凭据硬否决；每条写 review_decision 审计（policy_ver=q1） |
| 落库前脱敏 | 新 redact.py（57 行）、ledger.py | 三类正则（≥16 位 KEY=VALUE、sk-/ghp_/xox 裸钥、PEM 私钥）；_tag 取 SHA-256 前 8 位不可还原；幂等；确定性 ID 用脱敏后的值 |
| 邮件历史回填 | 新 email/plan_spec.py（152）、email/migrate.py（142）、email/backfill.py（333）；改 outlook_com.py、progress.py、backend.py | 四模式历史范围（recent_days/absolute/interval/all）；窗口跨度上限 1 天 → 33 天；水位迁移（继承旧进度 + 缺口登记）；plan_windows 纯决策只读库、run_batch 墙钟预算（40 窗 / 240 s / 3 错）；密集退化跨度减半最多 8 级；CAS 按时刻比较 |
| 运行时新鲜度 | 新 runtime_freshness.py（81 行）、mcp_server.py、plugin_runtime.py | 启动时冻结关键模块内容 SHA-256，status 透出 stale_runtime / code_fingerprint / disk_fingerprint；只报告不自动重启 |
| 可观测性与文案 | sync_receipt.py、client.cjs、plugin_runtime.py | 回执白名单补 12 个回填字段 + failures；被动同步合并继承邮件段（不被 disabled 覆盖）；面板加 MailRunSummary 进度与 stale 警示横幅；指令文案改为「预算批次」语义 |

---

## 4. 差异总账（可直接引用）

| 区间 | 文件 | 行 | 说明 |
| --- | --- | --- | --- |
| A → B | 51 | +4216 / −942 | git diff --stat a378733..b4551c8，含测试与 OpenSpec 文档 |
| B → C | 11 改 + 6 新 | 净 +416（11 文件）＋ 955（新模块） | 新模块约 42 KB |
| A → C | 75 文件里 26 个（8 新 / 18 改），另删 43 | 净增约 4.6k 行 | 43 删 = document-panel-host.js + src/aimem/tests/ 整目录（42 个文件） |

C 改写的 11 个文件（B 行数 → C 行数）：client.cjs 561→634、plugin_runtime.py 1264→1359、scheduler.py 771→955、db.py 223→248、sync_receipt.py 58→71、config.py 135→142、mcp_server.py 339→345、email/progress.py 119→124、email/outlook_com.py 411→414、ledger.py 289→292、email/backend.py 66→68。

新模块：backfill.py 333、promote_policy.py 190、plan_spec.py 152、migrate.py 142、runtime_freshness.py 81、redact.py 57，合计 955 行。

---

## 5. 已核实的事实（可以直接采信，也可自行复核）

1. **C 的清单可信**：01 附录 A 的 75 个 SHA-256 与 A 树比对得 49/18/8（与文档自称一致），与 B 树比对得 58 一致 / 11 不同 / 6 缺失——正好等于「C 相对 B 的改动面」。
2. **0.1.26 只有一份**：79,823,029 B，内容就是 B，不含 promote_policy / redact / backfill / runtime_freshness。
3. **本机运行版是 B**：profile 里 4 个关键文件的 SHA-256 与 B 逐字节一致，运行中的 MCP 子进程加载的就是这份。
4. **C 不在版本管理里**：ds_aimem 只有 a378733 + B 的 4 个提交，无其它分支、无 stash、git fsck --unreachable 无相关对象。
5. **本机没有 C 的代码**：Desktop、.dsh、C:/dshpkg 全量搜索无 promote_policy.py / runtime_freshness.py，也没有文档里提到的 aimem-memory-dev 工作区。
6. **本机库是 A/B 形态**：~/.aimem/memory.db 的 schema_version=4、35 张表、无 review_decision、memory 无 quality 三列、只有 2 行 active、0 条 LLM 事实。文档里「1995 封邮件 / 2038 条 active」的实测不在这个库。

因此：**C 的全部证据 = 本目录 4 个文本文件**。它们自包含（完整 diff + 新文件全文 + 75 文件哈希清单），但没有可运行的树。

---

## 6. 必须知道的发布约束

- **R1 版本号撞车**：0.1.26 已被 B 占用并随分发包 1.0.6 发布。C 要发必须升 0.1.27（分发包 1.0.7），否则「同号不同码」重演——这正是 01 自己记录的那次事故。
- **R2 1.0.6 不含 C**：装 1.0.6 的用户没有质量分裁决、没有回填、没有新鲜度横幅，文案仍是「置信度 ≥0.9 晋级」。
- **R3 库形态不可逆**：B 的 db.py 仍写 schema_version=4。若用户库已被 C 升到 5，再跑 B 会把版本号写回 4（01 §2.4 实测过），quality 三列 / review_decision / 回填三表变孤儿，且 B 不认识 weak/rejected/retracted。
- **R4 C 没有版本管理**：4 个文件丢了就没了；要落地只能按 04 复刻。
- **R5 包内不再有测试**：C 删掉 src/aimem/tests/（42 文件），74 个用例留在工作区且未入库——分发包从此无法在用户机器上自证。
- **R6 分发包文档只写了 B**：RELEASE-1.0.6.md、TEST-REPORT.md、PLAYBOOK.md、PLUGIN-ISSUES.md 均未描述 C。并入时要一并更新。

---

## 7. 文档自检：已知 3 处对不上（别被带偏）

1. **01 §1.1 说「出厂 0.1.26 已含质量分裁决 + 脱敏」不成立**：04 把这两个模块列为「相对出厂 tgz 新增」，磁盘上唯一的 0.1.26 tgz 也没有它们。以 04 为准——整层 C 都在 B 之上。
2. **01 §1.2/§4.1 的「旧行数」不是 A 的数**：client 432（实 115）、index 280（实 81）、plugin_runtime 1093（实 976）、README 108（实 96）。其余文件只差末尾换行，说明该列是估的，不能当基线。
3. **01 §4.2 说 llm_extract.py 锚定后调 redact**，但该文件与 B 字节一致——最终树没有这处改动，脱敏实际只在 ledger.py 落库口（+3 行）。

---

## 8. 待评审的问题（请逐条给结论）

| 编号 | 问题 | 背景 |
| --- | --- | --- |
| Q1 | C 并入还是只摘取一部分？ | 全并入、只并质量分+脱敏、只并回填，三条路成本差很多 |
| Q2 | 版本号与发布节奏 | 0.1.27 + 1.0.7？要不要先发预发布让用户试 |
| Q3 | 质量分三态的语义 | ≥0.68 晋级 / 0.50–0.68 弱记忆 30 天 TTL / <0.50 否决；与 B 的「置信度 ≥0.9」并存还是替代；五因子权重是否可解释可调；49 条标定样本够不够 |
| Q4 | weak → retracted 的 TTL | 不删除是因为确定性 ID 会让删除的记忆复活；retracted 会不会污染检索 |
| Q5 | 脱敏的覆盖面与误伤 | 只做在 ledger 落库口，文档链路/邮件链路/图谱是否都经过；三类正则误伤正常文本的风险 |
| Q6 | 回填的负载语义 | 33 天上限、40 窗/240 s、密集退化 8 级，对 Outlook/Exchange 是否可接受；gap 登记与水位迁移在多机/多账号下是否安全 |
| Q7 | 新鲜度只报告不重启 | stale 横幅会不会长期骚扰；9 个关键文件的内容哈希口径够不够 |
| Q8 | schema 4/5 的兼容策略 | 旧代码遇新库（写回 4）、新代码遇旧库（迁移幂等？可回滚？）；是否要做一次性备份 |
| Q9 | 测试与文档 | 包内测试被移除要不要恢复最小冒烟；分发包 4 份文档怎么补 |

---

## 9. 复刻与验证路径

- **整体复刻**：拿 A 树 → 应用 02host.txt（4 文件 diff + 2 个新 JS 全文）→ 应用 03pythoncore.txt（14 文件 diff + 6 个新模块全文）→ 删除 43 个文件 → 与 01 附录 A 的 75 个 SHA-256 逐一比对。各文件的 # EOL: 元数据必须遵守，否则字节比对不过。
- **只看最后一层**：04session.txt 以 B 为基准，恰好是「11 改 + 6 新」，与哈希边界完全重合。所以 **B + 04 = C**，不需要再叠 02/03。
- **复核数字**（在 ds_aimem 干净检出上）：

```powershell
git diff --stat a378733..b4551c8
git archive --format=tar -o base.tar a378733    # 再逐文件 SHA-256 与 01 附录 A 比对
```

- **坑**：仓库里 work/artifacts/local-aimem-memory-0.1.23.tgz（12-10 21:26 打的）**不是** A——那是改面板中途的快照，里面已有 aimem-admin.js、client.cjs 552 行。基线只能用 git 的 a378733。

---

## 10. 期望你交回什么

1. **结论表**：并入 / 部分并入 / 不并入，以及推荐版本号与发布方式。
2. **逐块 findings**：每条给 [P0/P1/P2] + 证据（文件:行 或 diff 段）+ 建议改法。至少覆盖：质量分裁决、脱敏、回填、新鲜度、回执合并、面板文案、schema 迁移。
3. **两批改动的交互检查**：B 的阈值移除与 C 的质量分裁决是否重复/冲突；B 的桥与 C 的 model_tag/redact 接线是否一致；B 的面板与 C 的面板改写是否互相覆盖。
4. **合并计划**：分支策略、提交拆分、版本号、数据库迁移与回滚、需要补的测试、4 份分发包文档的更新点。
5. **文档勘误清单**：已知 3 处 + 你新发现的。
6. **需要人拍板的问题**：无法从证据推出的，单独列出来问。

**最终产物**（评审通过后必须交出来，缺一不可）：`ds_aimem` 上 0.1.27 的提交与 `aimem-memory-0.1.27-win-x64.tgz`；`dsh_package` 上 1.0.7 的提交、`v1.0.7` 标签、`DSH-Portable-1.0.7-win-x64.zip` + `SHA256SUMS.txt`；以及 4 份分发包文档的更新。

**边界**：评审阶段只读。不要改生产 profile、不要动 `~/.aimem` 里的真实库、不要重启正在跑的 DSH。要动手时开分支、升版本号、在干净 profile 里验证；真机升级前先备份 `~/.aimem/memory.db`（schema 4→5 没有自动回滚）。

---

## 11. 落地路径：把最新版打包回库

评完不是终点。整条链是：复刻/修复 → 插件包 0.1.27 → 分发包 1.0.7 → 发布。每一步都给了命令和「过了才算完」的检查点。

### 11.1 ds_aimem：出 0.1.27

1. 开分支：`git switch -c aimem/0.1.27`，不要在 main 上直接复刻。
2. 复刻：按 §9 用 `04session.txt` 把 C 叠到当前树（B + 04 = C）；`02`/`03` 只在回看上游基线时参考，不要再叠一遍。
3. 按评审结论修：findings 里的 P0/P1 先修，P2 记进 TODO。
4. 版本号两处必须一致：`src/aimem/__init__.py` 的 `__version__` 与 `dsh-plugin/package.json` 的 `version`；`build_release.py` 会 `assert` 两者相等，不一致直接失败。
5. 打插件包：`python dsh-plugin/build_release.py --out-dir dist` → `dist/aimem-memory-0.1.27-win-x64.tgz`。
   - allowlist 在脚本里，host 文件是显式列表；C 新增的都是 Python 模块，`src/aimem` 下的 `.py` 自动收录、`tests/` 与非 `.py` 自动跳过，**不用改 allowlist**。
   - 不要把 `document-panel-host.js` 之类旧文件带回来：脚本不拦，但面板会重复注册。
6. 测试（发版门槛）：
   - Node：`node --test dsh-plugin/*.test.cjs`（B 时 27 通过 + 1 跳过；C 重写了面板，这组必须继续全绿）
   - Python：`python -m pytest dsh-plugin/test_plugin_runtime.py`（B 时 37 项）、`python -m pytest src/aimem`（B 时 210 通过 / 3 跳过）
   - C 的 74 个用例在工作区 `aimem-memory-dev/tests/`（未入库、本机已不存在）；要复跑得先把这套测试找回来，否则 §6-R5 的「包内无自证」会延续到 0.1.27。
7. 冒烟：`& <harness python> -I -S -B plugin_runtime.py status`，看 `bundled_bge`、`schema_version`、`stale_runtime`。
8. 提交并推：功能提交与版本提交分开，`git push origin aimem/0.1.27`；合回 main 后按仓库习惯打标签。

### 11.2 dsh_package：出 1.0.7

1. 新 tgz 放进 payload：`<payload>/plugins/local-aimem-memory-0.1.27.tgz`，旧的 0.1.26 删掉，别两份共存。
2. 改 `scripts/build-package.ps1`：默认 `$Version = '1.0.7'`，required 列表里的 tgz 名换成 0.1.27。
3. 改 payload 的 `VERSION.json`（`version: 1.0.7`、`aimem: 0.1.27`）与 `setup.ps1` 里引用的 tgz 名。
4. 构建 zip：`pwsh -File scripts/build-package.ps1 -PayloadDir "<payload>" -Version 1.0.7`。
5. 校验（最容易漏）：zip 内 `plugins/` 只有 0.1.27；`setup.ps1` 引用 0.1.27；`VERSION.json` 是 1.0.7；文件数、字节数、`Get-FileHash` 写进 `SHA256SUMS.txt`。
6. 文档：新增 `docs/RELEASE-1.0.7.md`；更新 `README.md`（下载名与版本表）、`docs/TEST-REPORT.md`、`docs/PLUGIN-ISSUES.md`、`docs/PLAYBOOK.md`、`docs/BUILD.md`（第 3 节的版本号与 allowlist 段）、`docs/plugin-issues/ds_aimem.md`。
7. 隔离安装冒烟：解压新 zip → `setup.cmd -NoPause -NoShortcut` → 4 个插件装好、aimem 0.1.27、`status` 里 `stale_runtime=false`；装完删掉 payload 里生成的 `home/`、`setup.log`。
8. 发布：`git tag v1.0.7` 并推标签；GitHub Release 上传 zip 与 `SHA256SUMS.txt`；确认 `/releases/latest` 指向 v1.0.7。

### 11.3 顺序、回滚与版本号纪律

- **顺序不能颠倒**：插件 tgz 先出，分发包后打。payload 是「已解压的树」，换了 tgz 必须重新打包，不能只替换 payload 里一个文件。
- **回滚**：`ds_aimem` 回退合并提交；`dsh_package` 回退到上一个 tag 重建 zip；用户侧回滚插件用 `dsh plugin add` 旧 tgz，但**库 schema 5 不会自己退回 4**（见 §6-R3），这一点必须提前告知用户。
- **版本号纪律**：0.1.26 / 1.0.6 已发出，不要复用；任何「同号改码」都会让面板缓存、MCP 子进程与文档全部对不上。

---

## 12. 附件清单（与本文件同目录）

| 文件 | 内容 | 什么时候看 |
| --- | --- | --- |
| 01方案.txt | 复盘与复刻指南：基线、文件清单、四个变更的 Why/What、数据流、逐文件要点、验证证据、75 文件 SHA-256 清单 | 先读；要全貌 |
| 02host.txt | 宿主/面板层 diff（4 文件）+ 2 个新 JS 全文 | 看面板与桥 |
| 03pythoncore.txt | Python 核心层 diff（14 文件）+ 6 个新模块全文 | 看核心逻辑 |
| 04session.txt | 最后一层：B → C 的 11 文件 diff + 6 个新模块全文 | 只想看增量时只读这个 |

> 文档内部把它们叫作 02-host.diff / 03-python-core.diff / 04-session-hotfix.diff，按顺序对应。

术语速查：**候选（candidate）**=已入账但未生效；**active**=可被 recall 读到；**weak**=质量分 0.50–0.68 的弱记忆，带 30 天 TTL；**retracted**=到期或撤回，保留行但不可召回；**水位（watermark）**=某文件夹已扫到的时间点；**缺口（gap）**=迁移后需要补扫的时间段；**新鲜度（freshness）**=长驻进程内的代码指纹与磁盘是否一致。

---

## §B 原件一：方案与复刻指南

来源：`docs/aimem-0.1.26-review/01方案.txt`（38137 字节，407 行，SHA-256 前 16 位 `e88cbb7872b36ed9`）。用途：全貌、基线、四个变更的 Why/What、逐文件要点、75 文件 SHA-256 清单。

````text
aimem 插件改造复盘与复刻指南（0.1.23 → 0.1.26+会话修复层）
给评审者：本包共 4 个文件，自包含，不需要任何脚本或本机环境即可评审。 目标：让你在旧版本（0.1.23）上逐文件复刻出与当前运行版本完全一致的代码，并理解每处改动的方案动机。 配套文件：

02-host.diff — 宿主/面板层：4 个文件的完整 unified diff + 2 个新增 JS 文件全文
03-python-core.diff — Python 核心层：14 个文件的完整 unified diff + 6 个新增 Python 模块全文
04-session-hotfix.diff — 会话修复层（最后一个 OpenSpec 变更）：相对出厂 0.1.26 tgz 的 11 文件 diff + 6 个新模块全文
复刻路径：拿 0.1.23 源码树，按 02、03 应用（每个 FILE 段是标准 unified diff，n=3 上下文；NEW FILE 段直接整文件创建），再删除第 6 节列出的废弃文件，即得到最终状态。04 用于单独评审/核对最后一层修复，不必重复应用（02+03 已含其全部结果）。 字节级保证：02+03 已在本地做过"应用→与最终树逐字节比对"验证，75 个文件全部一致（含 CRLF/LF 与文件末尾换行差异，见各段 # EOL: 元数据行）。

1. 版本基线与差异总览
1.1 三个基线
基线	来源	说明
旧版 0.1.23	plugins/local-aimem-memory-0.1.23.tgz（2026-12-10 19:08）	你手上"之前版本"的完整源码，本包所有 a/ 侧 diff 以此为基准
出厂 0.1.26	plugins/local-aimem-memory-0.1.26.tgz（2026-12-11 09:05）	升级包：含宿主重构+LLM桥+质量分裁决+脱敏，但不含邮件回填三模块与运行时新鲜度
当前运行版	home/profiles/desktop/node_modules/@local/aimem-memory（指纹 d27f9f4b）	出厂 0.1.26 + 本会话四个 OpenSpec 变更中的后两个（回填、运行时修复）+ UI/UX 修复
注意：package.json 与 __init__.py 的版本号都是 0.1.26，但当前运行版比出厂 tgz 多了 6 个新模块和 11 个文件的修改——版本号相同不代表代码相同，这正是本次事故根因之一（见 §4.4）。

1.2 文件级差异清单（0.1.23 → 当前）
新增 8 个文件（全文在 02/03 的 PART 2）：

文件	大小	职责	属于哪个变更
aimem-admin.js	6.1KB	宿主 admin RPC 服务（owner 鉴权、busy 门、模型目录读取）	0.1.26 升级
aimem-llm-bridge.js	14.2KB	回环 HTTP 桥：Python 经宿主 ctx.llm 调模型，密钥不落盘	0.1.26 升级
src/aimem/promote_policy.py	7.8KB	五因子质量分裁决器（promote/weak/reject 三态 + TTL）	no-review-gate
src/aimem/redact.py	2.1KB	凭据脱敏（落库前最后一道，幂等）	no-review-gate
src/aimem/email/plan_spec.py	6.8KB	历史范围配置解析（4 模式 + 按文件夹覆盖 + 非法即拒）	mail-history-backfill
src/aimem/email/migrate.py	7.1KB	水位迁移（继承旧进度 + 缺口登记）	mail-history-backfill
src/aimem/email/backfill.py	15.5KB	预算批次调度（plan_windows + run_batch + 密集退化）	mail-history-backfill
src/aimem/runtime_freshness.py	2.9KB	运行时新鲜度自检（内容指纹冻结/对比）	fix-backfill-runtime
修改 18 个文件（diff 在 02/03 的 PART 1）：

文件	旧行数→新行数	hunk数	主要改动
client.cjs	432→634	22	面板整体重写（htm→createElement）+ 进度组件 + 新鲜度横幅 + 指令文案修正
index.js	280→96	9	宿主入口瘦身：admin/LLM桥拆出，删除队列与文档面板
plugin_runtime.py	1093→1359	21	窗口物化、回填接线、admin_status 增强、新鲜度、PluginApi 包装
src/aimem/scheduler.py	756→955	28	回填分支、续扫修复、质量分裁决接线、脱敏接线
src/aimem/llm.py	223→380	12	DSH 注册表解析→宿主桥调用（bridge chat）
src/aimem/db.py	222→248	6	schema 4→5（3 新列 + review_decision 表 + 回填三表）
src/aimem/config.py	139→142	6	删 base_url/api_key，加 quality 配置块
sync_receipt.py	57→71	2	回执合并语义（被动同步不覆盖邮件摘要）
src/aimem/mcp_server.py	338→345	1	status 透出 freshness
src/aimem/ledger.py	288→292	4	落库前脱敏 + 确定性 ID 用脱敏值
src/aimem/kg_extract.py	201→192	5	走桥调用、model_tag
src/aimem/llm_extract.py	128→123	5	走桥调用、锚定后脱敏
src/aimem/email/outlook_com.py	410→414	3	跨度上限 1天→33天、返回 last_received
src/aimem/email/progress.py	118→124	2	CAS 按时刻比较、游标取整到分钟
src/aimem/email/backend.py	65→68	1	协议加 last_received/truncated
package.json	45→51	5	版本、files、inject 依赖、devDeps
README.md	108→102	14	面板用法、回填说明、Regular 提示词更新
src/aimem/__init__.py	3→3	1	版本号 0.1.22→0.1.26
删除 43 个文件（复刻时直接删，无需 diff）：

document-panel-host.js（/aimem 文档面板宿主，0.1.23 起移除该功能）
src/aimem/tests/ 整个目录（42 个文件：测试与 fixtures 不再随包发布；持久化测试套件移到工作区 aimem-memory-dev/tests/，见 §7）
未变 49 个文件：extract/* 适配器、document_* 本地文档链路、graph/relations/retrieval/embed 等核心不动。

1.3 配置与数据库差异（复刻后需要知道的运行态变化）
config.json 新增键（旧→新）：

email.history：{"mode":"absolute","from":"2025-01-01T00:00:00+08:00"}（本机实际值；四种模式见 §4.3）
email.budget：{"max_windows_per_folder":40,"wall_ms":240000,"stop_on_errors":3}
quality：{"promote_at":0.68,"weak_at":0.50,"weak_ttl_days":30,"reject_noise":true}
embedding.provider="local-bge"（替代旧的 base_url/api_key/model 三键，旧键会被清除）
llm 不再有 base_url/api_key；provider/model 只是可选 pin，跟随 DSH 目录
数据库 schema 4→5（全部 ADD COLUMN / CREATE TABLE IF NOT EXISTS，不重建表）：

memory 加 3 列：quality REAL、quality_at TEXT、decay_at TEXT
新表 review_decision（裁决审计，memory_id 主键）
新表 outlook_progress_index、outlook_backfill_gap、outlook_dense_state（回填三表，由 migrate.ensure_tables / backfill 建）
meta.runtime_code_fingerprint：长驻进程启动时冻结的代码指纹（新鲜度审计）
2. 方案层：四个 OpenSpec 变更的 Why / What
按时间顺序，每个变更都走了 proposal → design → tasks → spec deltas → 验证 → 归档的完整流程。

2.1 bootstrap-cac-memory-loop（运维基线，不改代码）
Why：0.1.26 装好后没有任何可复现的端到端流程；LLM 抽取从未真正运行（llm_extract_state=0 行）；邮件无文件夹级水位。
What：清空历史台账（21 张业务表点名逆序 DELETE + VACUUM，先在线备份）、建立 OpenSpec 规格体系（5 能力 19 需求 26 场景）、四段标准流程闭环取证。
对复刻的意义：无代码改动，但它确立的验收标准（锚定通过率 100%、二次同步 no_change、integrity_check=ok）是后面所有变更的回归基线。
2.2 no-review-gate-and-mail-watermark（取消人工评审 + 邮件水位激活）
Why：①晋升阈值硬编码 0.9，49 条候选永久滞留（实测全落在 0.60–0.85，21 条堆在 0.85 同一档——单阈值无分辨力）；②邮件水位引擎完整但启用条件依赖一个从未被写过的配置键，outlook_progress 恒 0 行；③巡检发现 1 条 active 记忆 + 9 条 evidence 明文持久化了 MCP 令牌。
What：
A. promote_policy.py 五因子质量分裁决器（置信度 0.45 + 谓词 0.20 + 锚定 0.15 + 复述 0.10 + 来源 0.10 − 噪音惩罚），三态 promote/weak/reject；weak 带 30 天 TTL，到期转 retracted 而非删除（确定性 ID 会让删除的记忆"复活"，降级才可逆）。
B. plugin_outlook_recent_days 首次运行物化为绝对 UTC 起点写回 config（滑动窗口会让水位永远追不上 now，增量退化成全量重扫）；窗口扫描从"按索引截断"改为"按 last_received 续扫"。
C. redact.py 在 add_evidence/add_memory 落库前脱敏（锚定校验必须用原文，所以脱敏只能在锚定之后）；历史数据一次性重写。
D. digest 快照失败不再静默吞异常；_migrate 不再吞所有错误。
实测结果：49 候选 → 20 promote / 11 weak / 18 reject；9 文件夹水位建立；全库明文凭据 0。
2.3 mail-history-backfill（邮件历史回填：709 轮 → 1 轮）
Why：用户要消化 2025–2026 两年邮件，旧结构在数学上不可行：每轮每文件夹只扫 1 个窗口且 batch_minutes=1440（1 天），709 天=709 轮≈30 天；scan_window 硬性拒绝 >1 天窗口；改起点会换 scope_key 导致旧进度"看起来归零"；密集窗口抛异常后永久卡死。
关键实测：扫描耗时由邮件数决定而非跨度（1 天 151ms / 33 天 130ms）——1 天粒度是纯结构性浪费。
What：三个新模块（plan_spec / migrate / backfill，见 §4.3）+ 跨度上限放宽到 33 天 + 密集退化（跨度减半，最多 8 级）+ 真机暴露的 6 个缺陷修复（datetime 导入缺失、CAS 字符串比较永不推进、续扫游标带秒被判非法、零长度窗口、单封失败整窗回退、密集深度每窗加深）。
实测结果：9 文件夹 146 窗口 39.6 秒扫完，email_index 1995 封、证据 18552 条、active 53→2038。
重要备注：本变更的验证当时由脚本直调完成，常驻 MCP 进程仍跑旧代码——这个断裂由下一个变更修复。
2.4 fix-backfill-runtime-and-observability（运行时新鲜度 + 可观测性，本会话主体）
Why（根因实锤）：长驻 stdio MCP 进程不热加载已 import 的模块。代码改对了，运行中的服务仍是旧进程（PID 15780），252 条 sync_log 零 windows_* 字段、schema_version 被旧 db 模块写回 '4'。此前"双源文件"假设（GATE-D-05）被证伪：单一包副本，pyc 反汇编确认 LOAD_CONST '5'。
What：
6 项代码修复：a) 密集以 truncated 状态表达而非异常；b) 同分钟超限原地死循环 → floored<=scan_start 即密集；c) 续扫游标 +1min 跳过同分钟剩余邮件 → floor(last_received) 含该分钟重扫；d) plan_windows 前向窗口预算 count=per_folder-gap_budget 无缺口时恒假 → 显式累计 gap_used；e) _ingest_mail_hits 缺 decisions 键 KeyError → setdefault；f) 回执白名单补 12 个回填字段 + failures 明细。
runtime_freshness.py：启动冻结关键模块 SHA-256（内容级，不用 mtime——OneDrive 会误报），status 透出 stale_runtime/code_fingerprint/disk_fingerprint/hint；不自动重启、不拒绝服务。
两个数据链路真 bug：被动同步把 latest.outlook 覆盖为 disabled（→ record() 合并继承）；PluginApi.status 包装层吞掉基类新增的 freshness 字段（→ 显式并入）。
UI/UX：stale_runtime 警示横幅、MailRunSummary 进度组件、初始化指令改为预算批次语义（旧文案还在教"每天只推进一天"）、LLM 表单阈值文案修正（旧写"置信度≥0.9"，实际质量分≥0.68）、增量指令补进度回报要求。
持久化测试套件 74/74（fake_backend 驱动真实代码路径，不依赖 Outlook COM）。
实测结果：重启后 stale_runtime=false、指纹 d27f9f4b 双侧一致、schema 自愈 '5'；MCP sync_now 回执首次完整透传 windows 9/9、caught_up 9、errors=0、wall_ms=2531；email_index 1998 零重复；recall/graph/embedding 四段闭环。
3. 实现方式：架构与数据流
3.1 进程拓扑（复刻后必须理解）
Code block


DSH Desktop (Electron 宿主, Node)
 ├─ index.js（插件宿主入口）
 │   ├─ aimem-admin.js   ← owner-only RPC：status / saveLlm / models
 │   ├─ aimem-llm-bridge.js ← 回环 HTTP 桥（127.0.0.1 随机端口 + token）
 │   └─ spawn python plugin_runtime.py（长驻 stdio MCP 子进程）
 │        ├─ mcp_server.Api（recall/remember/sync_now/status…）
 │        ├─ PluginApi（包装层：注入本地授权/桥环境变量）
 │        └─ scheduler → email.backfill → outlook_com（COM 只读）
 └─ client.cjs（Web 面板，classic script，无构建步骤）
      └─ ctx.connection.rpc → /api aimem/admin → 短命 python admin-status 进程
关键点：

长驻 MCP 进程不热加载。改任何 .py 后必须重启该进程才生效。重启方式已实锤：dsh-mcp-client connection.ts 的 onclose→scheduleReconnect 会自动重拉（~1s），Stop-Process 旧 python PID 即安全重启；重启后 10–30s 内 MCP 工具短暂不可用属正常。
admin-status 是独立短命进程，每次面板刷新都新起一个 python 读库。所以它能看到"磁盘最新代码"，而长驻服务可能还是旧的——新鲜度对比正是利用这一点：admin 进程算磁盘指纹，与长驻进程落库的内存指纹比对。
LLM 调用走宿主桥：Python 不持有密钥，经 AIMEM_LLM_BRIDGE_URL/TOKEN 调宿主 ctx.llm；模型目录来自 DSH catalog。base_url/api_key 在配置里被禁止并清除。
client.cjs 是 classic script，宿主直接伺服，无打包步骤；面板刷新即生效。require() 只有平台种子模块（react 可用，htm 不可用——所以新版全部用 React.createElement）。
3.2 邮件回填数据流（新）
Code block


sync_now(include_outlook=true)
 → load_local()：_materialize_history_window（recent_days 一次性物化）
 → scheduler._has_history_intent(ecfg)?
    ├─ 否 → 旧路径（每轮每文件夹 1 窗口，行为不变）
    └─ 是 → _sync_email_backfill:
         plan_spec.resolve_all（非法配置 → InvalidHistoryPlan 整体失败）
         backfill.plan_windows（纯决策，只读 DB）:
           migrate.migrate（继承旧水位 + 登记缺口）
           缺口优先切片（≤33天/窗）→ 前向窗口（共享预算，gap_used 显式累计）
           密集退化：dense_depth 每轮最多 +1，跨度减半
         backfill.run_batch（墙钟预算 + 错误上限）:
           每窗执行时以真实 covered_to 重锚定
           _scan_email_window → backend.scan_window（≤33天，返回 last_received/truncated）
           truncated → 不推进水位，置 dense；否则续扫 floor(last_received)
           完整覆盖 → advance()（CAS 按时刻比较）
           单封失败不回退整窗（失败率>50%才回退），failures 记明细
 → sync_receipt.record（白名单透传计数；被动同步合并继承旧邮件段）
 → admin_status 投影 outlook.last_run → 面板 MailRunSummary
3.3 质量分裁决数据流（新）
Code block


LLM 抽取 → 锚定校验（quote 必须在原文逐字命中，用原文）
 → redact.redact（落库前脱敏，确定性 ID 用脱敏值）
 → add_memory(status=candidate)
 → promote_policy.rescore（sync 与 digest 共用）:
    quality = 0.45*conf_norm + 0.20*predicate_w + 0.15*anchored
            + 0.10*repeated + 0.10*source_w − noise_penalty
    ≥0.68 → active；0.50–0.68 → candidate+decay_at(30d)；<0.50 → rejected
    含未脱敏凭据 → 硬 reject
    每条写 review_decision 审计（policy_ver=q1）
 → TTL 到期：candidate+decay_at<now → retracted + note ttl-expired
4. 逐文件改动详解（复刻时的注意事项）
4.1 宿主层（02-host.diff）
package.json：version 0.1.23→0.1.26；files 加 aimem-admin.js/aimem-llm-bridge.js、删 document-panel-host.js；devDependencies jsdom→react+react-test-renderer；dsh.client.inject 从 1 项扩到 5 项（connection/locale/ui-input-trigger/ui-layout/ui-workspace）。注意旧文件末尾无换行、新文件有（EOL 元数据已标注）。

index.js（280→96 行，大幅瘦身）：

删除：INSTRUCTIONS 两段 canned 指令（移到 client.cjs 的 buildInitializePrompt/buildIncrementalPrompt）、dsh-queue 队列机制（resolveQueueDir/takeQueuedInstruction）、documentService/createDocumentRunner 接线、admin 内联实现。
新增：import aimem-admin.js 的 adminService/createAdminRunner、aimem-llm-bridge.js 的 createLlmBridge；apply() 里先起桥（llm.listen→env 注入）、再挂 MCP fiber、再挂 admin RPC（catalog 读取共享）、最后注册偏好 systemPrompt context（order 130）。
launchOptions 保留 DSH_PYTHON 解析逻辑；桥环境变量经 env() 注入子进程。
新文件是 CRLF（旧 LF），EOL 元数据已标注。
client.cjs（432→634 行，整体重写）：

渲染方式：htm 模板 → 纯 React.createElement（平台种子模块没有 htm）。
新增组件：MailRunSummary（窗口进度条 role=progressbar、追平数、剩余天数/轮数、错误、密集提示、error_type/detail、失败明细折叠≤5 条）；stale_runtime 警示横幅（role=alert，指纹对比+重启指引）。
指令文案：buildInitializePrompt 改为预算批次语义（40 窗/轮×33 天/窗，remaining_days/est_rounds_remaining 续跑），替换旧"每目录每天最多推进 1 天"；buildIncrementalPrompt 补进度回报字段与 stale_runtime 提醒；LLM 表单阈值文案改"质量分≥0.68 生效 / 0.50–0.68 弱记忆 30 天 TTL / 更低否决"。
summarize() 增补 last_run 进度与 stale 警告。
@aimem 触发器保留；/aimem 文档面板移除。
挂载：status.outlook.last_run 存在时渲染 MailRunSummary。
README.md：面板用法、回填说明（email.history 四模式）、Regular 提示词改用增量指令原文。新文件末尾无换行。

aimem-admin.js（新，146 行）：owner 鉴权（peer.principal.kind==='owner' + 三重 signal 检查）、busy 门、请求白名单校验（status 只许 1 键；saveLlm 只许 enabled/allowed_sources/model，pin 必须 provider+model 双键且形状合法；allowed_sources 只许 'dsh'）、models 动作免 busy 门（只读目录）、createAdminRunner 用 spawn 短命 python admin-status/admin-set-llm，8KB 请求/512KB 响应/30s 超时上限。文件末尾无换行。

aimem-llm-bridge.js（新，~370 行）：127.0.0.1 随机端口 HTTP 服务，token 鉴权；/chat 转发 ctx.llm；catalog 读 listProviders/listModels；describeSelection 给出当前 DSH 路由（注入 AIMEM_LLM_PROVIDER/MODEL）；dispose 关闭并 abort 所有在途请求。

4.2 Python 核心层（03-python-core.diff）
src/aimem/init.py：版本号一行。

src/aimem/config.py：llm 默认块删 provider/base_url/api_key/model 四键（保留 timeout_s/max_batch_chars/allowed_sources/extract_kg）；新增 quality 默认块（0.68/0.50/30/true）；save() 序列化 quality；auto_promote_threshold 注释改"仅配置文件/CLI，面板不再写"。

src/aimem/db.py：SCHEMA_VERSION '4'→'5'；_MEMORY_EXTRA_COLUMNS 三列幂等 ADD COLUMN；DDL 加 review_decision 表；init_db 补列逻辑。复刻注意：旧库升级靠 init_db 自动迁移，不要手工重建 memory 表。

src/aimem/llm.py（223→380 行）：resolve() 从"DSH 注册表文件解析"改为"桥优先"——有 AIMEM_LLM_BRIDGE_URL 时 ep.bridge=True，chat() 走 _bridge_chat（HTTP POST 到回环桥，带 token）；新增 model_tag()（provider/model 标识，供证据溯源与去重哈希）；无桥时保留直连兜底（显式 provider/model pin）。这是密钥不落盘的关键。

src/aimem/llm_extract.py / kg_extract.py：调用改走 llm.chat（自动经桥）；model_tag 用 llm.model_tag()；llm_extract 在锚定校验后、入库前调 redact。

src/aimem/ledger.py：add_evidence/add_memory 内部落库前 redact；确定性 ID stable_id 用脱敏后的值计算（同一凭据始终落到同一 REDACTED 标签）。

src/aimem/scheduler.py（756→955 行，最大改动）：

顶部保留 LLM_AUTO_PROMOTE=0.9 常量但不再引用（兼容旧外部脚本导入）。
_sync_email_folders 开头加 _has_history_intent 分支 → _sync_email_backfill（新函数 ~140 行：resolve_all→budget→身份校验→plan_windows→run_batch→计数汇总）。
_scan_email_window：补 datetime 导入；返回 RecentEmailScan(truncated)；续扫游标 floor(last_received)（不是 +1min）；floored<=scan_start 判密集。
_ingest_mail_hits：counters.setdefault("decisions",{})；失败明细记录 'ingest(%d): %s'[:200]，cap 20。
裁决接线：sync 收尾调 promote_policy.rescore（cfg.quality）。
复刻注意：密集判定、游标取整、gap_used 累计这三处是"看起来能跑但语义错"的高危点，务必按 diff 逐行核对（对应 FIX-D-04 / BF-D-04 / 预算恒假 bug）。
src/aimem/email/outlook_com.py：_MAX_SCAN_HOURS=792（33 天）；scan_window 返回 last_received；跨度校验放宽。

src/aimem/email/progress.py：advance() CAS 先把库中 covered_to 解析成 datetime 再比较（字符串字典序≠时间序，混合时区偏移时彻底错乱）；_minute() 向下取整。

src/aimem/email/backend.py：协议 dataclass 加 last_received/truncated 字段。

src/aimem/mcp_server.py：Api.status 末尾 update(runtime_freshness.freshness(self.conn))，异常时 stale_runtime=None+freshness_error。

plugin_runtime.py（1093→1359 行）：

启动即 _freshness.memory_fingerprint()（必须在任何业务调用前）。
load_local：prepared 判定改为"sources 是 dict"（只写 LLM 配置的 config.json 不算来源授权）；_materialize_history_window（writer_lock 下一次性物化，失败打 stderr 不阻断）。
sync_now 签名改 keyword-only include_outlook；_sync_and_record 白名单补 12 个回填字段+failures。
admin_status：投影 outlook.last_run（17 计数字段+failures 前 5 每条 error≤200 字符）；新鲜度三字段（stored meta 指纹 vs 磁盘指纹）。
**PluginApi.status 包装层显式并入 freshness（FIX-D-06：包装层覆盖基类方法会静默吞掉基类新增字段——改基类必须核对所有 override）。
admin_main 命令分发位置调整（admin-status/admin-set-llm 提前）。
sync_receipt.py：record() 合并语义——新 report 的 outlook.status 为 None/disabled 时，继承旧 latest.outlook（若有有效 status）。展示"最近一次有效运行"需要合并而非最后写入胜出（FIX-D-05）。

4.3 六个新 Python 模块（全文在 03 PART 2，此处只讲设计要点）
promote_policy.py：五因子权重与扣分项见 §2.2；阈值标定过程（49 条 dry-run 分布 0.435–0.735，取 0.70/0.60 试算后定 0.68/0.50）；weak 不删除的原因（确定性 ID 复活问题）；POLICY_VERSION='q1' 写审计。

redact.py：三类正则（KEY=VALUE 凭据≥16 位、sk-/ghp_/xox 裸钥、PEM 私钥块）；_tag=sha256 前 8 位不可还原；幂等（已脱敏文本再跑不变）；contains_secret 供裁决硬拦截。

email/plan_spec.py：四模式 recent_days/absolute/interval/all；优先级 folder_plans > email.history > plugin_outlook_history_from > plugin_outlook_recent_days；InvalidHistoryPlan 整体失败绝不静默回落（历史上静默回落正是水位从未启用的根因）；MAX_SPAN_HOURS=792。

email/migrate.py：不反算旧 key（穷举 floor 不可靠），显式索引表 outlook_progress_index 登记 (folder,store_id,folder_id,floor,scope_key)；迁移四分支（already_present/fresh/inherited/inherited_with_gap）；缺口 [新floor,旧floor) 登记待补扫；先继承再登记自己（否则把自己当历史）。

email/backfill.py：DEFAULT_BUDGET（40 窗/240s/3 错误）；plan_windows 纯决策只读 DB，now 统一冻结（否则各文件夹 ceiling 不一致出现缝隙）；缺口与前向共享预算（gap_used 显式累计）；run_batch 每窗重锚定、truncated 不推进、失败率>50%才回退整窗、failures cap 20 每条 error≤200 字符；dense_depth 每轮最多+1、上限 8 级（33天/2^8≈3小时）。

runtime_freshness.py：_CRITICAL_RELS 7 个模块 + plugin_runtime.py + sync_receipt.py；disk_fingerprint 按文件名排序联合 SHA-256（缺失文件记 <missing>）；memory_fingerprint 进程内缓存；freshness() 对比+落库 meta.runtime_code_fingerprint+hint。不自动重启、不拒绝服务——重启是有损操作，决定权留给用户。

4.4 会话修复层单独视图（04-session-hotfix.diff）
如果你只想评审"最后一个变更做了什么"，看 04：它以出厂 0.1.26 tgz 为基准，11 个修改文件 + 6 个新模块。与 02+03 的关系：04 ⊂ (02+03 的结果)，应用 02+03 后无需再应用 04。04 的价值是把"升级包自带的改动"与"本会话修复"干净地分开。

5. 复刻操作步骤（在旧版本上）
解压 local-aimem-memory-0.1.23.tgz 得到 package/ 源码树（vendor/embed/licenses 原样保留，本包不涉及）。
应用 02-host.diff PART 1 的 4 个 FILE 段（标准 unified diff，patch -p1 或逐段手工核对均可；注意各段 # EOL: 元数据指定的目标行尾与末尾换行）。
按 PART 2 创建 aimem-admin.js、aimem-llm-bridge.js（整文件， honoring EOL 元数据）。
应用 03-python-core.diff PART 1 的 14 个 FILE 段。
按 PART 2 创建 6 个新 Python 模块。
删除：document-panel-host.js、src/aimem/tests/ 整目录（42 文件）。
核对：75 个文件与 final_manifest.json（本包附带哈希清单，见 §8）逐一比对 SHA-256。
运行态配置（不属于代码复刻，但复刻后首次运行需要）：config.json 加 email.history/email.budget/quality 三块（值见 §1.3）；旧 llm.base_url/api_key 与 embedding.base_url/api_key/model 会被新代码清除，无需手工删。
重启长驻 MCP 进程（杀 python PID 即可，宿主 ~1s 自动重拉），然后 status 验证 stale_runtime=false、schema_version='5'。
6. 删除清单（43 个文件）
Code block


document-panel-host.js
src/aimem/tests/__init__.py
src/aimem/tests/test_adapters.py
src/aimem/tests/test_candidates.py
src/aimem/tests/test_chat_decisions.py
src/aimem/tests/test_decision_restore.py
src/aimem/tests/test_decision_sync.py
src/aimem/tests/test_decisions.py
src/aimem/tests/test_document_directory.py
src/aimem/tests/test_document_local_cli.py
src/aimem/tests/test_document_local_worker.py
src/aimem/tests/test_document_once.py
src/aimem/tests/test_document_panel_worker.py
src/aimem/tests/test_document_recall.py
src/aimem/tests/test_document_xlsx.py
src/aimem/tests/test_dreaming.py
src/aimem/tests/test_email_ingest.py
src/aimem/tests/test_evidence_retrieval.py
src/aimem/tests/test_graph.py
src/aimem/tests/test_graph_paths.py
src/aimem/tests/test_kg_extract.py
src/aimem/tests/test_ledger.py
src/aimem/tests/test_local_embed.py
src/aimem/tests/test_mcp_api.py
src/aimem/tests/test_msg_cursor.py
src/aimem/tests/test_outlook_mailitem.py
src/aimem/tests/test_outlook_progress.py
src/aimem/tests/test_outlook_setup.py
src/aimem/tests/test_owner_chat.py
src/aimem/tests/test_preferences.py
src/aimem/tests/test_relation_projection.py
src/aimem/tests/test_relations.py
src/aimem/tests/test_sync.py
src/aimem/tests/test_sync_lock.py
src/aimem/tests/test_tokenizer.py
src/aimem/tests/test_v11.py
src/aimem/tests/fixtures/claude_code/demo-proj/sess-0001.jsonl
src/aimem/tests/fixtures/codex/sessions/2026/11/20/rollout-2026-11-20T01-00-00-00000000-0000-0000-0000-000000000001.jsonl
src/aimem/tests/fixtures/dsh/sessions/--demo-proj--/session-0001/session.jsonl
src/aimem/tests/fixtures/generic_md/notes/team.md
src/aimem/tests/fixtures/kiro/sessions/abc123def4567890/sess_1111-2222/messages.jsonl
src/aimem/tests/fixtures/kiro/sessions/abc123def4567890/sess_1111-2222/session.json
src/aimem/tests/fixtures/qoder/projects/demo-app/sess-q1.jsonl
7. 验证与回归证据（评审时可引用的事实）
持久化测试套件：aimem-memory-dev/tests/（fake_backend.py 5KB + run_all.py 25KB），一条命令复跑：python -I -S -B tests/run_all.py。74/74 全绿（plan_spec 16 + migrate 6 + 矩阵 T1–T10 22 + 计数器 D1–D14 14 + runtime-fix E1–E9 16）。合成后端驱动真实 migrate/backfill/progress/scheduler 代码路径，不依赖 Outlook COM。
真机 E2E（重启后）：stale_runtime=false、指纹 d27f9f4b 双侧一致、schema_version='5'；sync_now(include_outlook=true) 回执 windows_total=9/done=9/caught_up=9/remaining_days≈0/est_rounds_remaining=0/wall_ms=2531；new=2 真实新邮件、errors=0；9 新键水位推进、9 旧键不动；email_index 1996→1998 与 new=2 对账一致、duplicate_index=0；quick_check/integrity_check=ok；明文凭据 0；HARD_DENY 代码级强制（extraction_policy.py 含 email_outlook/generic_xlsx）；sync_enabled 保持 false；recall/graph/embedding 四段闭环。
幂等：二次同步 new=0 seen=0 outcome=no_change wall_ms=1046。
回执合并：include_outlook 同步后再跑被动同步，admin last_run 仍显示 windows 9/9 caught_up 9（不被 disabled 覆盖）。
偏差沉淀（FIX-D-01..07，评审时值得重点看的经验教训）：
长驻进程不热加载是"代码对了但行为没变"类故障的第一排查项（先核进程启动时间 vs 文件 mtime）。
回执白名单是隐私边界也是可观测性瓶颈——扩白名单而非删白名单。
合成测试必须走真实续扫/预算装配路径，等价装配漏传 budget 会掩盖真 bug。
"无法前进"判定要用 floored<=scan_start 而非 step>=window.end（后者几乎永不触发）。
持久化回执会被后续被动同步覆盖——展示"最近一次有效运行"需要合并语义而非最后写入胜出。
包装层覆盖基类方法时，基类新增输出字段会被静默吞掉——改基类必须核对所有 override。
行为变更后必须同步清理面向用户的指令与文案——过时引导比没有引导更糟。
8. 最终树 SHA-256 清单（75 文件，核对用）
完整清单见本文档末尾附录 A（75 文件逐一列出）。

关键文件短哈希（前 16 位）：

文件	sha256[:16]
client.cjs	7fd6fe7b6d447c37
plugin_runtime.py	39f38bbda7003159
sync_receipt.py	b685a078b957b4d4
src/aimem/scheduler.py	16657d7a47d8b27c
src/aimem/db.py	187743e75e664f5f
src/aimem/runtime_freshness.py	54761b1e4bb77155
src/aimem/email/backfill.py	bb30706d25c46270
运行时联合指纹（runtime_freshness 口径，9 文件）：d27f9f4b（内存=磁盘）。

9. 评审建议关注点（按风险排序）
scheduler.py 的续扫/密集/预算三处语义（§4.2）——历史上这三个点各出过一个"看起来能跑"的真 bug，diff 里都有注释标明旧行为何错。
progress.py 的时刻比较——字符串比较陷阱在 migrate 与 advance 两处都出现过（BF-D-04）。
plugin_runtime.py 的 PluginApi.status 包装——确认 freshness 显式并入（FIX-D-06）。
sync_receipt.py 的合并语义——确认被动同步不覆盖邮件段（FIX-D-05）。
redact 的位置——必须在锚定之后、落库之前；确定性 ID 用脱敏值。
client.cjs 的指令文案——初始化/增量两段 prompt 与后端行为一致（预算批次、质量分阈值、进度字段）。
runtime_freshness 的边界——只报告不重启；指纹用内容哈希不用 mtime。
附录 A：完整 SHA-256 清单（75 文件）
Code block


cc31c76102832b3829166735f7a85994a355ae66349e501410aab4911d281160  README.md
dfee7d479a354a20b8d1bf2bb3404b79a99801364ef48fd90922ee0ebe95e7ee  aimem-admin.js
4244c8ceec17ed16c5d80a73e946d17cbbd41ef60edf666a740606516bf2953b  aimem-llm-bridge.js
7fd6fe7b6d447c3755ce922397abd461c35920e2b6ff696836f13f66708f35b4  client.cjs
7eb2113d5ce201d116b57a9d07801b4affd8a6f4d3ec5def948ad23427eb18fe  cordis.patch.yml
9a33768a44e05f4557674d2171e631c09e537ae310f188882d6d3d9722006e73  embedding_runtime.py
59e3d4cbb5b4dec8c96e59649c6c4f65867dd9cae634eef2937988b235b15768  icon.svg
25b5631d0a20c015a54e060b2e7c9d8d84ea0293eb2d6f669d1a2454008a83da  index.js
6fa772dcd158f252959ee0484796220857f01df838a1f8b1f7fc674ca92958ef  locale/en.json
df5145205b4ed355678894a7a9801ba4dea3d57bf80c6a8e1598781651a07b27  locale/zh.json
6f08a3985183f2c5b0aa67536eb43d4dc6461be70580027476353178ba0560f9  package.json
39f38bbda7003159136daebfab02ea3cea9f9326e7e5aa9dba103e7a9334bc18  plugin_runtime.py
5e61af6b870bbad10a13737feff999de69751d28fa87da3a237e4198816e43cf  src/aimem/__init__.py
b2dd4917c4023ab49cab1a4526860cae1be841da4401cd58681a5a8b3135ff1b  src/aimem/backup.py
5b646de12048b9fd50afe0ea72601b48b0127bc9110cc7dd57f333ae3c226c40  src/aimem/candidates.py
4e1d129b98ecfe6cada41e5c76f75c24ddf292abfa7a00d6cdf04d23ef1b4b79  src/aimem/chat_decisions.py
ae257d7d122387a833ed7a94993e32167d6d8a8913e6a8b98e09c9e4c1cc5859  src/aimem/chat_recall.py
f7473890d37067e7cbc9b1b7c300b6c88f8f5ebaecef9f41eada3e5cb1dbdf2a  src/aimem/cli.py
ebf1659fbcf257baeb144cf4cdce232e29ae0b1662bdf6227364d2d190cd71d9  src/aimem/config.py
187743e75e664f5fbc8313fadfe7dca7c0034eeb6bbc2af6271f8287100f376a  src/aimem/db.py
3f7d5cac7fe1f92406273c270cfa881e0ca7839b87d4df5c7e3025b28a575ced  src/aimem/decisions.py
2cfaab16ddcccd929c920874ffce9f4c47eb538a4f12f2e1b692feebcf39e813  src/aimem/document_attachment_worker.py
660714f272603e09f6ae6ad4a41a26222c7c195416562fbe62829136f266df51  src/aimem/document_directory.py
e6bc135d43031c2e652c35c9eaf28fb8e7f63865cc12b2cd91e32b264c16b419  src/aimem/document_local_cli.py
ffb71a6df96ef2280b2d6b7b33edb6b4dfece164e5977b8ac49db34ecefadbdb  src/aimem/document_local_worker.py
f4541b3c8e1348640dce37c75c721374acd8227ec46a00da7794c7382524c388  src/aimem/document_once.py
65b201646d21eaf433aa115966ed24c7f8814543188aba45fd432d64840c2330  src/aimem/document_panel_worker.py
20989b377cb54f87a4a107397fa1f081a81ac8cb968bd713140c63349289aab1  src/aimem/document_recall.py
5c2b79b8d081ac1b0c4960338a4485f74fd93a7e9df048623ad4c84b2d17528f  src/aimem/document_xlsx.py
81e82fe4ae27268bfdcbe72667f004cebf9c8a8a758cc3d32aee35f52060c6a3  src/aimem/dreaming.py
3f6430bc17679d73c814478d88a227f0bc4d8e407c9541812ad38b51e9affecc  src/aimem/email/__init__.py
82564e881d06f8f2db1532c0ac77a56d91de8c28c5aec7902c44e4f1aed8f1fc  src/aimem/email/backend.py
bb30706d25c4627089b9720a9a1d6d9db450d500487e2c82e84b83ef248a7da3  src/aimem/email/backfill.py
f71fb0b942afd88740bba6a2ca37ce35c9f3af4a45a01fcc305871af91542b23  src/aimem/email/ingest.py
7a5491415009452ff81eb873d89e1eb152d7e834138d011ec57efc9503440883  src/aimem/email/local_setup.py
d289ab82d717771ea4595f7acf78b524b971e7a8d5f675035a8c8564c0e645b3  src/aimem/email/migrate.py
a7f32a10d7ae7ee2c90aab0e4cebfe480f306635e5455a9d83d92215e8dfa0ba  src/aimem/email/outlook_com.py
f5a3a108d9b82d169a5cffb814b9fca9b37004589c24031cc9a9bb0916de72cb  src/aimem/email/plan_spec.py
89398ca854e284da43893af05e82c1e5d4cd5bc910be061d3cfc13d173ece344  src/aimem/email/progress.py
0c4e88dbbae1b81ab92ca6f01231fbad15e22a7bc6083d7b95d50136968f8f5f  src/aimem/email/scope.py
fe441abb7a145a762b8ac3a94ef634726ea526b9cb625c82a1902906b9adb134  src/aimem/embed.py
2ae96d125d6e0f89647898209261ee8691a99ff44dd2cb8d4446df1fd523f45e  src/aimem/entity.py
bcafbf576d8309c0d5f80227ca51b4e722059fa8bb8441638c01d4c21fbfdc8b  src/aimem/extract/__init__.py
614a7a7eae81767006dbd1cf8fa93b1f3aee9a5dfba96c7681bbea7a9ba6ba10  src/aimem/extract/base.py
b857d2568237f53f9f680907363a620e4b138d5e14bcfeafc79f24f25c256a32  src/aimem/extract/claude_code.py
18ea32a1c1cf49d4c898b0b49d533b8a78964fc49d3b910d639497e6c82ee520  src/aimem/extract/codex.py
1ff7d621cd5f9d457134bfca1ebaa2aa34d3937a68c125784cab6afa03bbf4bf  src/aimem/extract/copilot_cli.py
abb1e80b1b2d41fb4fda131f5c3dab05fbe7cd605c48fac6a9b431cba43f8f30  src/aimem/extract/dsh.py
28ecb4a957b5fff746a9f595fa1fc8bf75a2433f2fd4a8e507305e03324cc051  src/aimem/extract/generic.py
e986a1778517bc231c2b2f9d743754cf743784748e4e48a8744bd3b79cf03ab3  src/aimem/extract/kiro.py
247422c8ae9c0006aeb69953d76347e82f1889e485c67c51d2bf3db874fa02d0  src/aimem/extract/metabuddy.py
2bd105ad1908ebc4701ae81b5caccf6f4a54814a30b3e1bccf9120bbf4356641  src/aimem/extract/registry.py
0e9a43fb2a7da1b2976f5e40acc5d06986a4ba130cf46c9298026565e42e913a  src/aimem/extract/vscode_copilot.py
c7bd59a870d02666678dc8b8d7d9d1ddb4a44e985ab69281fd1da970a2085633  src/aimem/extraction_policy.py
77f293fa1583161f92c1d5584752b172690b8c22a1798de8ba9286fdeba15412  src/aimem/graph.py
b28d1f1a6e8c65b220befd70c6a744c6bbe4c426ee5cc29523a41037c01c74ab  src/aimem/kg_extract.py
35d8fa23b6ec0746621356c4b60d827391401bc691e4cdbfa03c7f52bf4c2907  src/aimem/ledger.py
a74d464bcc726b692dc070464907d0c6c33c092738efb8a0fc2ac26b661beb5e  src/aimem/llm.py
62b266190fd1982182106dc436016ad01469c71a431e0575a0208c146a602873  src/aimem/llm_extract.py
df3edc5864bd6d9dabab91d6f4e9618bae455318dfaf424f36a7688c9b3705fe  src/aimem/mcp_server.py
c201ad20d00833349e892acb4bf738e72426108f551ff758f28bb8f2bbfac5be  src/aimem/msg_cursor.py
7d220872e0860c9b6f3f54a07acde1480a810bac3d3a1262989af398f083b829  src/aimem/owner_chat.py
f518a4e7833fe96184d188f1c5d11a57fc403406c9f491c4ea2a0ae1ecee0e7c  src/aimem/owner_recall_lab.py
e9f8433642747701f2e573ff203f4c02a5224351a075e8a472039a3589fa62c5  src/aimem/preferences.py
bface55507c5339965ed2b65fc3ef8c1dc55e569c9b0098980f25f0f40e01258  src/aimem/promote_policy.py
3d0a48001ca81db42a411a463c5e27b784da930156ee8223174dec151289c50d  src/aimem/redact.py
357e9ee17b273ead3b11dbf6b1a96317f5857a49fdba29b6021a60a8bc3a1b3f  src/aimem/relation_projection.py
e502118b1257a9abd0b4bb3728253e55007e0815f6a77e4405a633e747f87d05  src/aimem/relations.py
c02cd5723ea740c66c455e4474941c73a3a46a5f9c8942e9a056d596670bc86d  src/aimem/retrieval.py
54761b1e4bb771554c97341b60df2042aedf04c1848b770f7c7decffbae4747c  src/aimem/runtime_freshness.py
16657d7a47d8b27c2052dac1db06329cfcf12e63f60972c407e2e50c41b78dc9  src/aimem/scheduler.py
d8af3bc0a5eadddbf8eb759920efe6a61518d8c19282ef6ff269e5b358f4dfa0  src/aimem/sync_lock.py
5d944a16a5527977b9768024b431e7ce97a007e915dd9931f21c8550a46cc763  src/aimem/tokenizer.py
a991c5ea0438209c93e2132bf4f0bd8f1ff51f3e6f02fa5dd74325b4904ed172  src/aimem/util.py
b685a078b957b4d4b6da8507f48a73754d7d0aa1210c99fefd4e095face4f519  sync_receipt.py
````

---

## §C 原件二：宿主/面板层 diff

来源：`docs/aimem-0.1.26-review/02host.txt`（115496 字节，2014 行，SHA-256 前 16 位 `ae8e38c45989dccc`）。用途：面板与桥的逐行改动 + 2 个新 JS 全文。

````text
# PART 1 — unified diff (old 0.1.23 -> FINAL current), host/UI layer
# Diffs are LF-normalized and always end with a newline; per-file EOL metadata specifies exact target bytes.

====================================================================================================
### FILE: package.json
====================================================================================================
# EOL: old=LF new=LF; old_final_newline=False new_final_newline=True
--- a/package.json
+++ b/package.json
@@ -1,6 +1,6 @@
 {
   "name": "@local/aimem-memory",
-  "version": "0.1.23",
+  "version": "0.1.26",
   "private": true,
   "type": "module",
   "license": "MIT",
@@ -14,6 +14,8 @@
   "files": [
     "index.js",
     "client.cjs",
+    "aimem-admin.js",
+    "aimem-llm-bridge.js",
     "plugin_runtime.py",
     "sync_receipt.py",
     "embedding_runtime.py",
@@ -24,11 +26,11 @@
     "vendor",
     "embed",
     "licenses",
-    "THIRD-PARTY.md",
-    "document-panel-host.js"
+    "THIRD-PARTY.md"
   ],
   "devDependencies": {
-    "jsdom": "^29.0.0"
+    "react": "^18.3.1",
+    "react-test-renderer": "^18.3.1"
   },
   "dsh": {
     "bundle": {
@@ -38,7 +40,11 @@
       "platform": "web",
       "immediately": true,
       "inject": [
-        "@deepseek-ai/dsh-client-ui-input-trigger"
+        "@deepseek-ai/dsh-client-connection",
+        "@deepseek-ai/dsh-client-locale",
+        "@deepseek-ai/dsh-client-ui-input-trigger",
+        "@deepseek-ai/dsh-client-ui-layout",
+        "@deepseek-ai/dsh-client-ui-workspace"
       ]
     }
   }

====================================================================================================
### FILE: index.js
====================================================================================================
# EOL: old=LF new=CRLF; old_final_newline=True new_final_newline=True
--- a/index.js
+++ b/index.js
@@ -1,98 +1,13 @@
-import { spawn } from 'node:child_process'
-import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
+import { existsSync, readFileSync } from 'node:fs'
 import { createRequire } from 'node:module'
 import { homedir } from 'node:os'
 import { dirname, join } from 'node:path'
 import { fileURLToPath, pathToFileURL } from 'node:url'
-import { createDocumentRunner, documentService } from './document-panel-host.js'
+import { adminService, createAdminRunner } from './aimem-admin.js'
+import { createLlmBridge } from './aimem-llm-bridge.js'
 
 export const name = 'aimem-memory'
 export const inject = ['tools', 'systemPrompt']
-
-const ADMIN_ACTIONS = new Set(['status', 'saveLlm', 'initialize', 'incremental'])
-const MAX_CLI_OUTPUT = 512 * 1024
-const LLM_SOURCES = new Set(['dsh', 'dsh_sessions'])
-const QUEUE_TTL = 10 * 60 * 1000
-
-// Two canned instructions live here, not in the client bundle, so the UI only
-// names an action and the wording stays next to the runtime that executes it.
-const INSTRUCTIONS = {
-  initialize: [
-    '【aimem 初始化消化】按下面的顺序向我提问，一次只问一组，每个问题给出编号选项。我全部答完之前，不要执行任何同步。',
-    '',
-    '问题 1｜消化哪些来源？（可多选）',
-    '  A. DSH 会话历史（本机 ~/.dsh/sessions）',
-    '  B. Outlook 邮件（当前已授权的 9 个文件夹，不含子文件夹）',
-    '  C. 本地文档（当前版本没有这条路径，选 C 我只会说明限制）',
-    '',
-    '问题 2｜Outlook 从哪里开始扫？',
-    '  A. 只扫最近 3 天（风险最小，历史留空，之后每天增量自然补上）',
-    '  B. 从 2026-01-01 开始回填（约 340 天 × 9 个文件夹；每目录每天最多推进 1 天，要多次增量才能跑完）',
-    '  C. 从 2025-12-18 开始回填（覆盖 CAC 首个生产上线，需要更多轮）',
-    '  D. 我指定日期（我回复 YYYY-MM-DD）',
-    '',
-    '问题 3｜是否启用 LLM 抽取（结论层）？',
-    '  A. 不启用，只做规则抽取（零模型费用）',
-    '  B. 启用，允许外发来源只限 dsh，用 aimem 面板里保存的模型',
-    '',
-    '问题 4｜要不要建每天自动增量的定时任务？',
-    '  A. 不建，我手动点面板上的「增量消化」',
-    '  B. 建，每天固定时间跑一次只含邮箱的增量',
-    '',
-    '我回复「开始」以后，按顺序执行：',
-    '  1. 用 mcp__aimem_local__configure_sources 落实来源开关与 Outlook 访问。只开关已在本机选定的文件夹，不能新增文件夹。',
-    '  2. 回填起点不能用 MCP 写入。请输出一行可直接复制的本地命令给我（plugin_runtime.py outlook select --folder <精确路径> --history-from <ISO>），并说明这一步会自动授权同步。',
-    '  3. 需要定时任务时调用 schedule_create，并告诉我定时任务只是投递提醒，不代表同步真的成功。',
-    '  4. 用一张「本次确认的设置」清单收尾：来源、Outlook 起点、LLM 开关、定时任务、下一步该点什么。',
-    '  5. 不要展开邮件正文，不要创建文件，不要改动 aimem 的 config.json。',
-  ].join('\n'),
-  incremental: [
-    '【aimem 增量消化】跑一次增量整理，只报统计，不读邮件原文。',
-    '',
-    '1. 调用一次 mcp__aimem_local__sync_now，传 include_outlook=true（只有在 Outlook 授权可用时才带这个参数；返回 not_configured 就如实说明，不要重试）。',
-    '2. 等回执，然后报告：新增、更新、跳过、错误各多少；哪些目录还没扫完（folders_pending / recheck_folders_pending 或回执里的进度字段）；vector_index_ready 是否为 true。',
-    '3. 还有目录没扫完时，明确写出「还差 X 天，明天再点一次增量消化」。',
-    '4. 不要建或改定时任务，不要改配置，不要展开或粘贴邮件正文。',
-    '5. 全部完成后用三行收尾：本次结论 / 还差多少 / 下次建议。',
-  ].join('\n'),
-}
-
-export function resolveQueueDir(env = process.env) {
-  return join(env.AIMEM_HOME || join(homedir(), '.aimem'), 'dsh-queue')
-}
-
-/**
- * Hand one instruction to the next chat session that can render it. The panel
- * drains this directory, so a request made before any conversation exists is
- * not lost; entries older than the TTL are dropped.
- */
-export function takeQueuedInstruction(env = process.env) {
-  const dir = resolveQueueDir(env)
-  let names = []
-  try {
-    names = readdirSync(dir).filter(file => file.endsWith('.json')).sort()
-  } catch {
-    return undefined
-  }
-  for (const file of names) {
-    const path = join(dir, file)
-    let entry
-    try {
-      entry = JSON.parse(readFileSync(path, 'utf8'))
-    } catch {
-      rmSync(path, { force: true })
-      continue
-    }
-    const age = Date.now() - Number(entry?.createdAt ?? 0)
-    if (!(age >= 0 && age < QUEUE_TTL) || typeof entry?.text !== 'string' || entry.text === '') {
-      rmSync(path, { force: true })
-      continue
-    }
-    rmSync(path, { force: true })
-    return { action: entry.action === 'initialize' ? 'initialize' : 'incremental', text: entry.text }
-  }
-  return undefined
-}
 
 // The runtime writes this snapshot after every sync; it holds only the typed
 // preference fields (language / verbosity / answer order), never raw facts.
@@ -107,7 +22,7 @@
   }
 }
 
-export function launchOptions(env = process.env) {
+export function launchOptions(env = process.env, extra = {}) {
   if (process.platform !== 'win32' || process.arch !== 'x64') {
     throw Error('aimem-memory needs Windows x64 DeepSeek Harness Desktop')
   }
@@ -122,7 +37,7 @@
   for (const key of ['DSH_HOME', 'AIMEM_HOME']) if (env[key]) childEnv[key] = env[key]
   return { serverName: 'aimem_local', transport: 'stdio', command,
     args: ['-I', '-S', '-B', fileURLToPath(new URL('./plugin_runtime.py', import.meta.url))],
-    env: childEnv, startupTimeoutMs: 45000, toolCallTimeoutMs: 900000,
+    env: { ...childEnv, ...extra }, startupTimeoutMs: 45000, toolCallTimeoutMs: 900000,
     failOnStartupError: true }
 }
 
@@ -147,126 +62,27 @@
   throw Error('Harness MCP bridge was not found in the Desktop installation')
 }
 
-/**
- * Run one short admin command of the bundled runtime. `stdin` carries an
- * optional JSON payload; stdout must end with exactly one JSON object.
- */
-export function createAdminRunner(launch = launchOptions, env = process.env) {
-  return (args, signal, options = {}) => new Promise((resolve, reject) => {
-    signal?.throwIfAborted()
-    const { command, args: prefix, env: childEnv } = launch(env)
-    const system = Object.fromEntries(Object.entries(process.env).filter(([k]) => /^(systemroot|windir|temp|tmp)$/i.test(k)))
-    const child = spawn(command, [...prefix, ...args], {
-      shell: false, windowsHide: true, env: { ...system, ...childEnv }, stdio: ['pipe', 'pipe', 'ignore'],
-    })
-    const chunks = []
-    let bytes = 0
-    let invalid = false
-    const stop = () => { invalid = true; child.kill() }
-    const timer = setTimeout(stop, 60000)
-    signal?.addEventListener('abort', stop, { once: true })
-    child.stdout.on('data', (chunk) => {
-      bytes += chunk.length
-      if (bytes > MAX_CLI_OUTPUT) stop()
-      else chunks.push(chunk)
-    })
-    child.stdin.on('error', stop)
-    child.on('error', () => { invalid = true })
-    child.on('close', (code) => {
-      clearTimeout(timer)
-      signal?.removeEventListener('abort', stop)
-      if (invalid || code !== 0) return reject(Error('aimem admin command failed'))
-      const text = Buffer.concat(chunks).toString('utf8').trim()
-      const line = text.split(/\r?\n/u).filter(Boolean).at(-1) ?? ''
-      try { resolve(JSON.parse(line)) }
-      catch { reject(Error('aimem admin command returned no JSON')) }
-    })
-    child.stdin.end(typeof options.stdin === 'string' ? options.stdin : '')
+export async function apply(ctx) {
+  // Every model call is answered by the harness: the pinned route when the owner
+  // pinned one, otherwise the DSH selection. The runtime only receives a loopback
+  // endpoint plus this process's token.
+  const llm = createLlmBridge(ctx, {
+    load: async () => import(pathToFileURL(resolveBridge(process.env, '@deepseek-ai/dsh-llm')).href),
   })
-}
-
-const error = (code) => ({ ok: false, error: code })
-const fail = (value, fallback) =>
-  (typeof value?.error === 'string' && /^[a-z_]{1,48}$/u.test(value.error) ? value.error : fallback)
-
-export function createAdminHandler({ run, queue = takeQueuedInstruction, env = () => process.env }) {
-  const lifetime = new AbortController()
-  let busy = false
-  const allowed = (peer, signal) =>
-    !lifetime.signal.aborted && peer?.principal?.kind === 'owner' && peer.signal?.aborted === false && signal?.aborted !== true
-  return {
-    dispose() { lifetime.abort() },
-    async admin(invocation, request, signal) {
-      const peer = invocation?.peer
-      if (!allowed(peer, signal)) return error('forbidden')
-      if (!request || typeof request !== 'object' || Array.isArray(request)
-        || typeof request.action !== 'string' || !ADMIN_ACTIONS.has(request.action)) {
-        return error('invalid_request')
-      }
-      if (busy) return error('busy')
-      busy = true
-      try {
-        const scope = AbortSignal.any([signal, peer.signal, lifetime.signal])
-        if (request.action === 'status') {
-          const status = await run(['admin-status'], scope)
-          if (status?.ok !== true) return error(fail(status, 'operation_failed'))
-          return { ok: true, result: status.result }
-        }
-        if (request.action === 'saveLlm') {
-          const llm = request.llm
-          if (!llm || typeof llm !== 'object' || Array.isArray(llm)) return error('invalid_request')
-          const { enabled, provider, model, allowed_sources: sources, auto_promote_threshold: threshold } = llm
-          if (typeof enabled !== 'boolean'
-            || typeof provider !== 'string' || provider.length > 64
-            || typeof model !== 'string' || model.length > 128
-            || !Array.isArray(sources) || sources.length > 8
-            || sources.some(item => typeof item !== 'string' || !LLM_SOURCES.has(item))
-            || typeof threshold !== 'number' || !Number.isFinite(threshold) || threshold < 0 || threshold > 1) {
-            return error('invalid_request')
-          }
-          const saved = await run(['admin-set-llm'], scope, {
-            stdin: JSON.stringify({ enabled, provider, model, allowed_sources: sources, auto_promote_threshold: threshold }),
-          })
-          if (saved?.ok !== true) return error(fail(saved, 'operation_failed'))
-          const status = await run(['admin-status'], scope)
-          return { ok: true, result: status?.ok === true ? status.result : {} }
-        }
-        const action = request.action
-        const text = INSTRUCTIONS[action]
-        const dir = resolveQueueDir(env())
-        mkdirSync(dir, { recursive: true })
-        writeFileSync(join(dir, `${Date.now()}-${process.pid}-${Math.random().toString(36).slice(2, 8)}.json`),
-          JSON.stringify({ action, text, createdAt: Date.now() }), 'utf8')
-        return { ok: true, result: { action, delivered: false } }
-      } catch {
-        return error('operation_failed')
-      } finally { busy = false }
-    },
+  let bridgeEnv = {}
+  try {
+    bridgeEnv = llm.env(await llm.listen())
+    ctx.on('dispose', () => llm.close())
+  } catch {
+    llm.close()
   }
-}
-
-export function adminService({ TypertRemoteService, Remote }, runner) {
-  const handler = createAdminHandler(runner)
-  const initializers = []
-  class AimemAdmin extends TypertRemoteService {
-    constructor(ctx) {
-      super(ctx, 'aimemAdmin', { namespace: 'aimem' })
-      for (const initialize of initializers) initialize.call(this)
-      ctx.on('dispose', () => handler.dispose())
-    }
-    admin(request, signal) { return handler.admin(this.ctx.invocation, request, signal) }
-  }
-  Remote(AimemAdmin.prototype.admin, { kind: 'method', name: 'admin', static: false, private: false, addInitializer: fn => initializers.push(fn) })
-  return AimemAdmin
-}
-
-export async function apply(ctx) {
-  const bridge = await import(pathToFileURL(resolveBridge()).href)
-  const fiber = ctx.plugin(bridge, launchOptions())
+  const options = () => launchOptions(process.env, bridgeEnv)
+  const mcp = await import(pathToFileURL(resolveBridge()).href)
+  const fiber = ctx.plugin(mcp, options())
   await fiber.await()
   const protocol = await import(pathToFileURL(resolveBridge(process.env, '@deepseek-ai/dsh-typert-protocol')).href)
-  await ctx.plugin(documentService(protocol, createDocumentRunner(launchOptions))).await()
-  await ctx.plugin(adminService(protocol, createAdminRunner(launchOptions))).await()
+  await ctx.plugin(adminService(protocol, createAdminRunner(options),
+    request => llm.catalog.read({ refresh: request?.refresh === true }))).await()
   // Re-read every assembly: a revoked or emptied snapshot stops injecting, and a
   // temporary instruction never lands here because it never enters the ledger.
   if (ctx.systemPrompt?.context) {

====================================================================================================
### FILE: client.cjs
====================================================================================================
# EOL: old=LF new=LF; old_final_newline=True new_final_newline=True
--- a/client.cjs
+++ b/client.cjs
@@ -1,431 +1,633 @@
 'use strict';
 
-// DSH serves this as a classic script. The loader materializes the factory
-// before Cordis applies the plugin; registration itself belongs to its effect.
+// DSH serves this as a classic script. Only platform seed modules are
+// available to require(); htm is not one of them, so this panel is written
+// with plain React.createElement calls.
 window.__ModuleLoader__.load({
   id: '@local/aimem-memory',
   factory(require) {
-    const name = 'aimem';
-    const marker = '@' + name;
-    const PANEL_ID = 'aimem';
-    const NS = 'aimem';
-    const candidate = {
-      name,
-      label: marker,
-      description: 'Search personal memory',
+    const loaded = require('react');
+    const React = loaded && loaded.createElement ? loaded : loaded.default;
+    const h = React.createElement;
+    const { useCallback, useEffect, useMemo, useRef, useState } = React;
+
+    const NS = 'aimem.panel';
+    const MARK = '@' + 'aimem';
+    const FONT = 'var(--dsw-font-family, system-ui, "Segoe UI", "Microsoft YaHei", sans-serif)';
+    const TEXT = 'var(--dsw-alias-label-primary, #1f2329)';
+    const MUTED = 'var(--dsw-alias-label-secondary, #646a73)';
+    const FAINT = 'var(--dsw-alias-label-tertiary, #8f959e)';
+    const LINE = 'var(--dsw-alias-border-l2, rgba(31,35,41,.12))';
+    const CARD = 'var(--dsw-alias-card-fill, rgba(31,35,41,.035))';
+    const ACCENT = 'var(--dsw-alias-state-business-primary, #3370ff)';
+    const DANGER = 'var(--dsw-alias-state-error-primary, #d83931)';
+    const ERROR_TEXT = {
+      forbidden: '没有权限执行这个操作。',
+      busy: '上一项操作还没结束，请稍后再试。',
+      invalid_request: '配置格式不正确，请检查后重试。',
+      operation_failed: '本机记忆服务执行失败，请查看插件日志。',
+      unsupported_source: '来源不在允许列表内。',
     };
 
-    // Locale dictionaries are resolved through locale.bind(NS), so the panel
-    // follows the DSH language instead of hard-coding one.
-    const zh = {
-      sendTitle: '新开对话并发送',
-      sendHint: '点确定会新开一个空白对话，把这条指令填进输入框并回车发送。',
-      send: '确定',
-      cancel: '取消',
-      initTitle: '【aimem 初始化消化】按下面的顺序向我提问，一次只问一组，每个问题给出编号选项。我全部答完之前，不要执行任何同步。',
-      initQ1: '问题 1｜消化哪些来源？（可多选）\n  A. DSH 会话历史（本机 ~/.dsh/sessions）\n  B. Outlook 邮件（已授权的 9 个文件夹，不含子文件夹）\n  C. 本地文档（当前版本没有这条路径，选 C 我只说明限制）',
-      initQ2: '问题 2｜Outlook 从哪里开始扫？\n  A. 只扫最近 3 天（风险最小，历史留空，之后每天增量自然补上）\n  B. 从 2026-01-01 开始回填（约 340 天 × 9 个文件夹；每目录每天最多推进 1 天，要多次增量才能跑完）\n  C. 从 2025-12-18 开始回填（覆盖 CAC 首个生产上线，需要更多轮）\n  D. 我指定日期（我回复 YYYY-MM-DD）',
-      initQ3: '问题 3｜是否启用 LLM 抽取（结论层）？\n  A. 不启用，只做规则抽取（零模型费用）\n  B. 启用，允许外发来源只限 dsh，用 aimem 面板里保存的模型',
-      initQ4: '问题 4｜要不要建每天自动增量的定时任务？\n  A. 不建，我手动点面板上的「增量消化」\n  B. 建，每天固定时间跑一次只含邮箱的增量',
-      initDo: '我回复「开始」以后，按顺序执行：\n  1. 用 mcp__aimem_local__configure_sources 落实来源开关与 Outlook 访问。只开关已在本机选定的文件夹，不能新增文件夹。\n  2. 回填起点不能用 MCP 写入。请输出一行可直接复制的本地命令给我（plugin_runtime.py outlook select --folder <精确路径> --history-from <ISO>），并说明这一步会自动授权同步。\n  3. 需要定时任务时调用 schedule_create，并说明定时任务只是投递提醒，不代表同步真的成功。\n  4. 用一张「本次确认的设置」清单收尾：来源、Outlook 起点、LLM 开关、定时任务、下一步该点什么。\n  5. 不要展开邮件正文，不要创建文件，不要改动 aimem 的 config.json。',
-      incrTitle: '【aimem 增量消化】跑一次增量整理，只报统计，不读邮件原文。',
-      incrBody: '1. 调用一次 mcp__aimem_local__sync_now，传 include_outlook=true（只有在 Outlook 授权可用时才带这个参数；返回 not_configured 就如实说明，不要重试）。\n2. 等回执，然后报告：新增、更新、跳过、错误各多少；哪些目录还没扫完（folders_pending / recheck_folders_pending 或回执里的进度字段）；vector_index_ready 是否为 true。\n3. 还有目录没扫完时，明确写出「还差 X 天，明天再点一次增量消化」。\n4. 不要建或改定时任务，不要改配置，不要展开或粘贴邮件正文。\n5. 全部完成后用三行收尾：本次结论 / 还差多少 / 下次建议。',
-      panel: '本地记忆',
-      title: 'aimem 本地记忆',
-      subtitle: '个人台账、邮件授权与 LLM 消化。所有操作只在本机执行。',
-      loading: '正在读取…',
-      error: '读取失败',
-      refresh: '刷新',
-      llmTitle: 'LLM 消化（结论层）',
-      llmEnabled: '启用 LLM 提取',
-      llmHint: '关闭时只保留规则抽取；开启后被动同步也会调用模型并产生费用。',
-      provider: '供应商',
-      model: '模型',
-      sources: '允许外发的来源',
-      sourcesHint: 'Outlook 与本地文档不允许走这条路径，只能填 dsh。',
-      threshold: '自动晋级阈值',
-      save: '保存配置',
-      saving: '保存中…',
-      saved: '已保存',
-      saveFailed: '保存失败',
-      actionTitle: '消化',
-      initButton: '初始化消化',
-      initHint: '新开一个对话，用问答确认「消化什么、从哪里开始」。',
-      incrButton: '增量消化',
-      incrHint: '新开一个对话，立即执行一次增量同步（含邮件）。',
-      sending: '已打开新对话，正在发送…',
-      started: '已发送',
-      statusTitle: '状态',
-      memories: '结论记忆',
-      evidence: '证据',
-      vectors: '向量覆盖',
-      emails: '邮件授权',
-      lastSync: '上次同步',
-      conflicts: '待裁决冲突',
-      none: '—',
+    /** One sidebar glyph; the shell passes its requested square edge. */
+    function MemoryIcon(props) {
+      const size = props && props.size ? props.size : 18;
+      const active = Boolean(props && props.active);
+      return h('svg', {
+        width: size, height: size, viewBox: '0 0 24 24', fill: 'none',
+        'aria-hidden': 'true', focusable: 'false',
+      },
+      h('path', {
+        d: 'M12 3c4.4 0 8 2.2 8 5v8c0 2.8-3.6 5-8 5s-8-2.2-8-5V8c0-2.8 3.6-5 8-5Z',
+        stroke: active ? ACCENT : 'currentColor', strokeWidth: 1.6,
+      }),
+      h('path', { d: 'M4 8c0 2.8 3.6 5 8 5s8-2.2 8-5', stroke: active ? ACCENT : 'currentColor', strokeWidth: 1.6 }),
+      h('path', { d: 'M4 12.5c0 2.8 3.6 5 8 5s8-2.2 8-5', stroke: active ? ACCENT : 'currentColor', strokeWidth: 1.6, opacity: .55 }));
+    }
+
+    function delay(ms) {
+      return new Promise(resolve => setTimeout(resolve, ms));
+    }
+
+    /** 最近一次邮件同步的可观测摘要：进度、剩余工作量、失败根因（R-EMAIL-10）。 */
+    function MailRunSummary(props) {
+      const run = props.run || {};
+      const total = Number(run.windows_total) || 0;
+      const done = Number(run.windows_done) || 0;
+      const failed = Number(run.windows_failed) || 0;
+      const caughtUp = Number(run.caught_up) || 0;
+      const pending = Number(run.folders_pending) || 0;
+      const remaining = run.remaining_days && typeof run.remaining_days === 'object'
+        ? Object.values(run.remaining_days).reduce((a, b) => a + (Number(b) || 0), 0) : 0;
+      const rounds = Number(run.est_rounds_remaining) || 0;
+      const errs = (Number(run.errors) || 0) + (Number(run.ingest_errors) || 0);
+      const ok = run.status === 'ok';
+      const pctText = total ? Math.round((done / total) * 100) + '%' : '—';
+      const failures = Array.isArray(run.failures) ? run.failures : [];
+      const [open, setOpen] = useState(false);
+      return h('div', { style: { marginTop: 10, padding: '10px 12px', background: CARD, borderRadius: 8 } },
+        h('div', { style: { display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' } },
+          h('span', { style: { fontSize: 13, fontWeight: 600, color: TEXT } }, '最近邮件同步'),
+          h('span', { style: { fontSize: 12, color: ok ? ACCENT : DANGER } },
+            ok ? '完成' : String(run.status || '未知')),
+          total ? h('span', { style: { fontSize: 12, color: MUTED } },
+            '窗口 ' + done + '/' + total + '（' + pctText + '）'
+            + (failed ? '，失败 ' + failed : '')
+            + '，追平文件夹 ' + caughtUp
+            + (pending ? '，待续 ' + pending : '')) : null,
+          run.wall_ms != null ? h('span', { style: { fontSize: 12, color: FAINT } },
+            (Number(run.wall_ms) / 1000).toFixed(1) + 's') : null),
+        total ? h('div', {
+          style: { marginTop: 6, height: 4, borderRadius: 2, background: LINE, overflow: 'hidden' },
+          role: 'progressbar', 'aria-valuenow': done, 'aria-valuemin': 0, 'aria-valuemax': total,
+        }, h('div', { style: { width: pctText, height: '100%', background: failed ? DANGER : ACCENT } })) : null,
+        h('div', { style: { marginTop: 6, fontSize: 12, color: MUTED } },
+          '新增 ' + (Number(run.new) || 0) + ' 封'
+          + (remaining > 0 ? '；剩余约 ' + remaining.toFixed(1) + ' 天历史'
+            + (rounds ? '，预计还需 ' + rounds + ' 轮' : '') : '；历史已追平')
+          + (errs ? '；错误 ' + errs : '')
+          + (Number(run.dense_windows) ? '；密集窗口 ' + run.dense_windows + '（下轮自动细化）' : '')),
+        run.error_type ? h('div', { style: { marginTop: 4, fontSize: 12, color: DANGER } },
+          run.error_type + (run.error_detail ? '：' + String(run.error_detail).slice(0, 200) : '')) : null,
+        failures.length ? h('div', { style: { marginTop: 6 } },
+          h('button', {
+            style: { ...S.ghost, fontSize: 12, padding: '2px 8px' },
+            onClick: () => setOpen(!open),
+            'aria-expanded': open,
+          }, (open ? '收起' : '展开') + '失败明细（' + failures.length + '）'),
+          open ? h('ul', { style: { margin: '6px 0 0', paddingLeft: 18, fontSize: 12, color: MUTED } },
+            failures.map((f, i) => h('li', { key: i, style: { marginBottom: 4 } },
+              h('span', { style: { color: TEXT } }, String(f.folder || '?') + ' [' + String(f.kind || '?') + '] '),
+              String(f.error || '').slice(0, 200)))) : null) : null);
+    }
+
+    function fmtTime(value) {
+      if (!value) return '无';
+      const text = String(value);
+      return text.length >= 16 ? text.slice(0, 16).replace('T', ' ') : text;
+    }
+
+    function pct(part, total) {
+      if (!total) return '0%';
+      return Math.round((part / total) * 100) + '%';
+    }
+
+    function summarize(status) {
+      if (!status) return '状态尚未读取。';
+      const mail = status.outlook && status.outlook.enabled
+        ? status.outlook.folders + ' 个已授权文件夹'
+        : '未授权';
+      const run = status.outlook && status.outlook.last_run;
+      const runText = run
+        ? '；最近邮件同步：窗口 ' + (run.windows_done || 0) + '/' + (run.windows_total || 0)
+          + '，追平 ' + (run.caught_up || 0) + ' 个文件夹'
+          + (run.est_rounds_remaining ? '，预计还需 ' + run.est_rounds_remaining + ' 轮' : '，历史已追平')
+        : '';
+      return '结论记忆 ' + status.active + ' 条 / 候选 ' + status.candidates
+        + ' 条；证据 ' + status.evidence + ' 条；向量覆盖 ' + status.embedded_active + '/' + status.active
+        + '（' + pct(status.embedded_active, status.active) + '）；邮件 ' + mail
+        + '；上次成功同步 ' + fmtTime(status.last_success_at)
+        + runText
+        + (status.stale_runtime ? '；注意：插件代码已更新但服务仍在跑旧代码，需要重启' : '')
+        + (status.llm && status.llm.enabled ? '；LLM 已启用' : '；LLM 未启用') + '。';
+    }
+
+    function routeLabel(provider, model) {
+      if (provider && model) return provider + ' / ' + model;
+      return model || provider || '';
+    }
+
+    function modelNote(llm) {
+      const model = (llm && llm.model) || {};
+      const label = routeLabel(model.provider, model.model);
+      if (!label) return '模型：还没读到 DSH 的模型（可在「本地记忆」面板里选）。';
+      if (model.source === 'configured') return '模型：已固定 ' + label + '。';
+      return '模型：跟随 DSH 当前模型（' + label + '）。';
+    }
+
+    function buildIncrementalPrompt() {
+      return [
+        '请做一次本地记忆的增量消化，直接执行，不用问我。',
+        '',
+        '1. 调用 sync_now(include_outlook=true)；返回 busy 就按 retry_after_ms 等一次再重试，仍然 busy 就停下说明。',
+        '2. 只报告这次真实发生的变化：各来源的新增/跳过/错误数、邮件新增/已见/错误、向量补齐数、图谱变化和耗时。',
+        '   邮件部分还要报进度：windows_done/windows_total、caught_up（追平的文件夹数）、remaining_days 与',
+        '   est_rounds_remaining（还剩多少历史、预计几轮）；有 failures 或 error_detail 就照实摘录原因。',
+        '   status 里 stale_runtime=true 时提醒我重启插件（代码改了但服务还在跑旧代码）。',
+        '3. 没有变化就直接说「无变化」。',
+        '4. Outlook 还没授权时，include_outlook=true 会返回 not_configured，这是预期结果，照实说一句继续。',
+        '5. 不要新建或修改定时任务，也不要修改来源、授权或模型配置，不要删除任何记忆或证据。',
+      ].join('\n');
+    }
+
+    function buildInitializePrompt(status) {
+      const mail = status && status.outlook && status.outlook.enabled
+        ? '已授权（' + status.outlook.folders + ' 个文件夹）'
+        : '未授权';
+      const llm = status && status.llm && status.llm.enabled ? '已启用' : '未启用';
+      return [
+        '请帮我完成本地记忆的第一次消化：先看现状，只问我需要决定的事，然后一次跑完。',
+        '',
+        '当前状态：' + summarize(status),
+        '邮件授权：' + mail + '。',
+        'LLM 抽取：' + llm + '；' + modelNote(status && status.llm),
+        '',
+        '第一步，先问我这三件事，一次问完，我按编号回答；能从上面状态确定的就不用重复问：',
+        '1. 这次消化哪些来源：只 DSH 会话，还是再加上 Outlook 邮件？',
+        '2. Outlook 从什么时候开始回填：只扫最近几天，还是给我一个开始日期？',
+        '   回填起点在本机配置的 email.history 里声明（absolute/interval/recent_days/all 四种模式）。',
+        '   一次同步按预算批次推进：每文件夹每轮最多 40 个窗口、每窗口最长 33 天，两年历史通常一轮扫完；',
+        '   没扫完会报 remaining_days 和 est_rounds_remaining，再跑增量即可续上，进度不会丢。',
+        '3. 要不要建一个每日增量任务？要的话几点跑；不要就跳过。',
+        '',
+        '第二步，收到回答后按顺序做，并逐项回报：',
+        '1. 用 configure_sources 设好来源；Outlook 只能使用本机已授权的文件夹，你不能自己新增。',
+        '2. 需要模型时调用 configure_llm(enabled=true, allowed_sources=["dsh"])；模型可以在「本地记忆」面板里选，也可以先用 list_models 看 DSH 提供哪些，再用 configure_llm(model="provider/model") 固定。不要传 base URL 或密钥。',
+        '3. 调用 sync_now(include_outlook=...)：需要邮件就传 true，返回 busy 按 retry_after_ms 等一次再试。',
+        '4. 需要定时任务就用 schedule_create，提示词用下面这段「增量消化」原文。',
+        '5. 最后给我确认清单：来源、回填起点、台账/证据/向量数量、邮件新增、失败项；数字只写工具真实返回的，拿不到就说拿不到。',
+        '',
+        '增量消化指令：',
+        buildIncrementalPrompt(),
+      ].join('\n');
+    }
+
+    const S = {
+      page: {
+        height: '100%', overflowY: 'auto', background: 'var(--dsw-alias-bg-base, #fff)',
+        color: TEXT, fontFamily: FONT, padding: '28px 32px 48px', boxSizing: 'border-box',
+      },
+      wrap: { maxWidth: 880, margin: '0 auto' },
+      h1: { margin: 0, fontSize: 22, fontWeight: 600, letterSpacing: '-.01em' },
+      sub: { margin: '6px 0 0', fontSize: 13, color: MUTED },
+      section: { marginTop: 28 },
+      sectionHead: { display: 'flex', alignItems: 'baseline', justifyContent: 'space-between', gap: 12, marginBottom: 12 },
+      h2: { margin: 0, fontSize: 15, fontWeight: 600 },
+      hint: { fontSize: 12, color: FAINT },
+      grid: { display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(150px, 1fr))', gap: 10 },
+      card: { background: CARD, border: '1px solid ' + LINE, borderRadius: 10, padding: '12px 14px' },
+      cardLabel: { fontSize: 12, color: MUTED, marginBottom: 6 },
+      cardValue: { fontSize: 20, fontWeight: 600, lineHeight: 1.2 },
+      cardHint: { fontSize: 11, color: FAINT, marginTop: 6 },
+      form: { border: '1px solid ' + LINE, borderRadius: 12, padding: 16, background: CARD },
+      row: { display: 'flex', gap: 12, flexWrap: 'wrap', alignItems: 'flex-end', marginBottom: 12 },
+      field: { display: 'flex', flexDirection: 'column', gap: 6, minWidth: 160, flex: '1 1 200px' },
+      label: { fontSize: 12, color: MUTED },
+      input: {
+        height: 34, borderRadius: 8, border: '1px solid ' + LINE, background: 'var(--dsw-alias-bg-base, #fff)',
+        color: TEXT, padding: '0 10px', fontSize: 13, fontFamily: FONT, outline: 'none', width: '100%', boxSizing: 'border-box',
+      },
+      check: { display: 'flex', alignItems: 'center', gap: 8, fontSize: 13, color: TEXT, cursor: 'pointer' },
+      button: {
+        height: 34, padding: '0 14px', borderRadius: 8, border: '1px solid ' + LINE,
+        background: 'var(--dsw-alias-bg-base, #fff)', color: TEXT, fontSize: 13, fontFamily: FONT,
+        cursor: 'pointer', whiteSpace: 'nowrap',
+      },
+      primary: {
+        height: 36, padding: '0 18px', borderRadius: 8, border: '1px solid ' + ACCENT,
+        background: ACCENT, color: '#fff', fontSize: 13, fontWeight: 600, fontFamily: FONT, cursor: 'pointer',
+      },
+      ghost: {
+        height: 36, padding: '0 16px', borderRadius: 8, border: '1px solid ' + LINE,
+        background: 'transparent', color: TEXT, fontSize: 13, fontWeight: 600, fontFamily: FONT, cursor: 'pointer',
+      },
+      big: { display: 'flex', gap: 12, flexWrap: 'wrap', alignItems: 'center' },
+      note: { fontSize: 12, color: MUTED, lineHeight: 1.7, margin: '10px 0 0' },
+      banner: {
+        marginTop: 14, borderRadius: 8, padding: '9px 12px', fontSize: 12,
+        border: '1px solid ' + LINE, background: 'rgba(51,112,255,.06)', color: TEXT,
+      },
+      error: { borderColor: 'rgba(216,57,49,.35)', background: 'rgba(216,57,49,.07)', color: DANGER },
+      divider: { height: 1, background: LINE, margin: '18px 0' },
+      kbd: {
+        fontFamily: 'ui-monospace, SFMono-Regular, Consolas, monospace', fontSize: 12,
+        background: 'var(--dsw-alias-bg-layer-1, rgba(31,35,41,.06))', borderRadius: 4, padding: '1px 5px',
+      },
+      details: { marginTop: 4 },
+      summary: { fontSize: 12, color: MUTED, cursor: 'pointer', userSelect: 'none' },
+      modelRow: {
+        display: 'flex', flexDirection: 'column', gap: 6, padding: '10px 12px',
+        borderRadius: 8, border: '1px solid ' + LINE,
+        background: 'var(--dsw-alias-bg-base, #fff)',
+      },
+      modelValue: {
+        fontFamily: 'ui-monospace, SFMono-Regular, Consolas, monospace', fontSize: 13,
+        fontWeight: 600, color: TEXT, wordBreak: 'break-all',
+      },
     };
 
-    const en = {
-      sendTitle: 'Open a new chat and send',
-      sendHint: 'OK opens a blank chat, fills this instruction into the composer and sends it.',
-      send: 'OK',
-      cancel: 'Cancel',
-      initTitle: 'aimem initialization. Ask me the questions below in order, one group at a time, each with numbered options. Run no sync until I answer everything.',
-      initQ1: 'Q1 What should be digested?\n  A. DSH session history\n  B. Outlook mail (the 9 authorized folders, no subfolders)\n  C. Local documents (not supported in this version)',
-      initQ2: 'Q2 Where should Outlook start?\n  A. Last 3 days only (safest; history stays empty)\n  B. Backfill from 2026-01-01 (~340 days x 9 folders; one day per folder per run)\n  C. Backfill from 2025-12-18 (includes the first CAC production launch)\n  D. A date I give you (YYYY-MM-DD)',
-      initQ3: 'Q3 Enable LLM extraction (conclusion layer)?\n  A. No, rule extraction only (no model cost)\n  B. Yes, outbound sources limited to dsh, using the model saved in the aimem panel',
-      initQ4: 'Q4 Create a daily incremental schedule?\n  A. No, I will click Incremental myself\n  B. Yes, one mail-only incremental at a fixed time each day',
-      initDo: 'After I reply start, do this in order:\n  1. Call configure_sources for the chosen sources and Outlook access; only toggle folders already selected locally.\n  2. The backfill start cannot be written through MCP: give me one copyable local command (plugin_runtime.py outlook select --folder <exact path> --history-from <ISO>) and say it also grants sync.\n  3. If a schedule is wanted, use schedule_create and say a schedule is only a reminder, not proof of a sync.\n  4. Close with a confirmed-settings list: sources, Outlook start, LLM switch, schedule, next step.\n  5. Do not print mail bodies, create files, or edit config.json.',
-      incrTitle: 'aimem incremental. Run one incremental pass and report statistics only, no mail bodies.',
-      incrBody: '1. Call sync_now once with include_outlook=true (only when Outlook access is available; report not_configured instead of retrying).\n2. From the receipt report: new, updated, skipped and error counts; which folders are still pending (folders_pending / recheck_folders_pending or equivalent); whether vector_index_ready is true.\n3. If folders remain, say how many days are left and that another incremental is needed.\n4. Do not create or edit schedules, do not change config, do not print mail bodies.\n5. Close with three lines: result / remaining / next step.',
-      panel: 'Memory',
-      title: 'aimem local memory',
-      subtitle: 'Personal ledger, Outlook grants and LLM digestion. Everything stays on this machine.',
-      loading: 'Loading…',
-      error: 'Could not read',
-      refresh: 'Refresh',
-      llmTitle: 'LLM digestion (conclusion layer)',
-      llmEnabled: 'Enable LLM extraction',
-      llmHint: 'Off keeps rule-only extraction. On means passive syncs also call the model.',
-      provider: 'Provider',
-      model: 'Model',
-      sources: 'Sources allowed to leave',
-      sourcesHint: 'Outlook and local documents are never sent through this path; use dsh only.',
-      threshold: 'Auto-promote threshold',
-      save: 'Save',
-      saving: 'Saving…',
-      saved: 'Saved',
-      saveFailed: 'Save failed',
-      actionTitle: 'Digest',
-      initButton: 'Initialize',
-      initHint: 'Opens a new chat that asks what to digest and where to start.',
-      incrButton: 'Incremental',
-      incrHint: 'Opens a new chat and runs one incremental sync, Outlook included.',
-      sending: 'New chat opened, sending…',
-      started: 'Sent',
-      statusTitle: 'Status',
-      memories: 'Memories',
-      evidence: 'Evidence',
-      vectors: 'Vectors',
-      emails: 'Outlook grants',
-      lastSync: 'Last sync',
-      conflicts: 'Conflicts',
-      none: '—',
-    };
-
-    const text = (parts) => parts.join('\n');
-
-    const INSTRUCTION_KEYS = {
-      initialize: ['initTitle', 'initQ1', 'initQ2', 'initQ3', 'initQ4', 'initDo'],
-      incremental: ['incrTitle', 'incrBody'],
-    };
-
-    const instructionFor = (action, t) =>
-      text((INSTRUCTION_KEYS[action] ?? INSTRUCTION_KEYS.incremental).map(key => t(key)));
-
-    function createAdminClient(connection) {
-      return async (payload, signal) => {
-        const reply = await connection.rpc.call('/api', 'aimem/admin', { args: { request: payload } }, signal);
-        if (reply?.ok !== true) throw new Error(reply?.error?.message || 'aimem admin call failed');
-        const value = reply.value;
-        if (value?.ok !== true) throw new Error(value?.error || 'aimem admin call failed');
-        return value.result;
+    function Card(props) {
+      return h('div', { style: S.card },
+        h('div', { style: S.cardLabel }, props.label),
+        h('div', { style: { ...S.cardValue, color: props.tone || TEXT } }, props.value),
+        props.hint ? h('div', { style: S.cardHint }, props.hint) : null);
+    }
+
+    function ErrorBanner(props) {
+      if (!props.text) return null;
+      return h('div', { style: { ...S.banner, ...S.error } }, props.text);
+    }
+
+    const FOLLOW = 'follow';
+
+    function routeKey(provider, model) {
+      return provider + '|' + model;
+    }
+
+    function splitRoute(key) {
+      if (!key || key === FOLLOW) return null;
+      const index = key.indexOf('|');
+      if (index <= 0 || index === key.length - 1) return null;
+      return { provider: key.slice(0, index), model: key.slice(index + 1) };
+    }
+
+    function LlmForm(props) {
+      const initial = props.initial;
+      const [form, setForm] = useState(initial);
+      const [busy, setBusy] = useState(false);
+      const [message, setMessage] = useState('');
+      const catalog = props.catalog || { state: 'loading', providers: [] };
+
+      useEffect(() => { setForm(initial); }, [initial]);
+
+      const set = (key, value) => setForm(current => ({ ...current, [key]: value }));
+
+      const save = async () => {
+        setBusy(true);
+        setMessage('');
+        try {
+          await props.onSave({
+            enabled: form.enabled,
+            allowed_sources: form.allowDsh ? ['dsh'] : [],
+            model: splitRoute(form.modelKey),
+          });
+          setMessage('已保存。');
+        } catch (error) {
+          setMessage(error && error.message ? error.message : '保存失败。');
+        } finally {
+          setBusy(false);
+        }
       };
-    }
-
-    /** Sidebar row icon: a stacked booklet glyph in the system stroke style. */
-    function PanelIcon({ size }) {
-      const h = require('react/jsx-runtime');
-      const path = (d, key) => h.jsx('path', { d, key }, key);
-      return h.jsx('svg', {
-        width: size,
-        height: size,
-        viewBox: '0 0 24 24',
-        fill: 'none',
-        stroke: 'currentColor',
-        strokeWidth: 1.6,
-        strokeLinecap: 'round',
-        strokeLinejoin: 'round',
-        'aria-hidden': true,
-      }, [
-        path('M5 4.5h9.5a2.5 2.5 0 0 1 2.5 2.5v11.5H7.5A2.5 2.5 0 0 1 5 16V4.5Z', 'body'),
-        path('M5 16.5A2.5 2.5 0 0 1 7.5 14H17', 'spine'),
-        path('M8.5 8h5', 'line1'),
-        path('M8.5 11h3.5', 'line2'),
-        path('M18.5 8.5h.5a1.5 1.5 0 0 1 1.5 1.5v9', 'tail'),
-      ]);
-    }
-
-    /**
-     * The main panel. `startDigest(action)` is injected by apply() and owns the
-     * session hop, so the component stays a pure view over the admin RPC.
-     */
-    function createMemoryPanel(React, html, call, language, t, startDigest) {
-      const { useEffect, useState, useCallback, useSyncExternalStore } = React;
-
-      let cachedSnapshot;
-      function useLanguage() {
-        return useSyncExternalStore(
-          (notify) => language.subscribe(notify),
-          () => {
-            const snapshot = language.getSnapshot();
-            if (cachedSnapshot === undefined || cachedSnapshot.locales !== snapshot.locales
-              || cachedSnapshot.revision !== snapshot.revision) cachedSnapshot = snapshot;
-            return snapshot;
-          },
-        );
+
+      const groups = catalog.providers || [];
+      const known = groups.some(provider => (provider.models || [])
+        .some(model => routeKey(provider.id, model.id) === form.modelKey));
+      const orphan = form.modelKey !== FOLLOW && !known;
+      const catalogHint = catalog.state === 'error'
+        ? '模型目录读取失败（' + (catalog.error || 'unknown') + '）；仍然可以保存「跟随 DSH」。'
+        : catalog.available === false
+          ? '当前宿主没有可读的模型目录（' + (catalog.error || 'no_llm_service') + '）：消化会如实降级，规则与本地向量照常。'
+          : '选「跟随」不写 pin，DSH 换模型后下一次消化立刻生效；选具体模型就固定用它。';
+
+      return h('div', { style: S.form },
+        h('div', { style: S.field },
+          h('span', { style: S.label }, '消化模型（选项来自 DSH 的模型目录）'),
+          h('div', { style: { display: 'flex', gap: 8, alignItems: 'center', flexWrap: 'wrap' } },
+            h('select', {
+              style: { ...S.input, flex: '1 1 260px', cursor: 'pointer' },
+              value: form.modelKey,
+              onChange: event => set('modelKey', event.target.value),
+            },
+              h('option', { value: FOLLOW },
+                '跟随 DSH 当前模型' + (form.defaultLabel ? '（' + form.defaultLabel + '）' : '')),
+              groups.map(provider => h('optgroup', {
+                key: provider.id,
+                label: provider.name && provider.name !== provider.id
+                  ? provider.name + '（' + provider.id + '）' : provider.id,
+              },
+                (provider.models || []).map(model => h('option', {
+                  key: routeKey(provider.id, model.id), value: routeKey(provider.id, model.id),
+                }, model.name && model.name !== model.id
+                  ? model.name + '（' + model.id + '）' : model.id)),
+                provider.error ? h('option', { value: '', disabled: true },
+                  '这个 provider 的目录读不到（' + provider.error + '）') : null)),
+              orphan ? h('option', { value: form.modelKey },
+                (form.modelLabel || form.modelKey) + '（不在当前列表）') : null),
+            h('button', {
+              style: { ...S.button, opacity: catalog.state === 'loading' ? .6 : 1 },
+              disabled: catalog.state === 'loading',
+              onClick: props.onRefreshModels,
+            }, catalog.state === 'loading' ? '读取中…' : '刷新列表')),
+          h('span', { style: S.hint }, catalogHint)),
+
+        h('label', { style: { ...S.check, margin: '14px 0' } },
+          h('input', {
+            type: 'checkbox', checked: form.enabled,
+            onChange: event => set('enabled', event.target.checked),
+          }),
+          '启用 LLM 消化（同步时用当前模型抽结论、实体和关系）'),
+
+        h('div', { style: { ...S.hint, marginTop: -8, marginBottom: 10 } },
+          '同步收尾按质量分自动裁决（置信度、谓词、锚定、复述、来源五因子加权）：'
+          + '≥0.68 生效，0.50–0.68 为弱记忆（可召回、30 天 TTL），更低否决。阈值可在本机配置 quality 里调。'),
+
+        h('label', { style: { ...S.check, margin: '0 0 8px' } },
+          h('input', {
+            type: 'checkbox', checked: form.allowDsh,
+            onChange: event => set('allowDsh', event.target.checked),
+          }),
+          '只允许 DSH 会话外发（推荐）'),
+        form.allowDsh ? null : h('div', {
+          style: { ...S.hint, marginTop: -6, marginBottom: 10 },
+        }, '未勾选 = 不允许任何来源外发，LLM 消化不会调用模型。'),
+
+        h('div', { style: { ...S.row, marginTop: 14, marginBottom: 0 } },
+          h('button', {
+            style: { ...S.primary, opacity: busy ? .6 : 1, cursor: busy ? 'default' : 'pointer' },
+            disabled: busy, onClick: save,
+          }, busy ? '保存中…' : '保存配置'),
+          message ? h('span', { style: { fontSize: 12, color: message.startsWith('已保存') ? MUTED : DANGER } }, message) : null));
+    }
+
+    function MemoryPanel(props) {
+      const api = props.api;
+      const [status, setStatus] = useState(null);
+      const [error, setError] = useState('');
+      const [loading, setLoading] = useState(true);
+      const [digestBusy, setDigestBusy] = useState('');
+      const [notice, setNotice] = useState('');
+      const [catalog, setCatalog] = useState({ state: 'loading', providers: [], available: true, error: '' });
+      const digestGuard = useRef('');
+
+      const loadCatalog = useCallback(async refreshNow => {
+        if (typeof api.models !== 'function') {
+          setCatalog({ state: 'error', providers: [], available: false, error: 'unsupported' });
+          return;
+        }
+        setCatalog(current => ({ ...current, state: 'loading', error: '' }));
+        try {
+          const snapshot = await api.models(refreshNow ? { refresh: true } : undefined);
+          setCatalog({
+            state: 'ready',
+            providers: Array.isArray(snapshot.providers) ? snapshot.providers : [],
+            available: snapshot.available !== false,
+            error: snapshot.reason || '',
+            selection: snapshot.selection || null,
+          });
+        } catch (reason) {
+          setCatalog({
+            state: 'error', providers: [], available: false,
+            error: reason && reason.message ? reason.message : 'unavailable',
+          });
+        }
+      }, [api]);
+
+      const refresh = useCallback(async () => {
+        setLoading(true);
+        setError('');
+        try {
+          setStatus(await api.status());
+        } catch (reason) {
+          setError(reason && reason.message ? reason.message : '读取本地记忆状态失败。');
+        } finally {
+          setLoading(false);
+        }
+        await loadCatalog(false);
+      }, [api, loadCatalog]);
+
+      useEffect(() => { refresh(); }, [refresh]);
+
+      const saveLlm = useCallback(async payload => {
+        const next = await api.saveLlm(payload);
+        setStatus(current => current ? { ...current, llm: { ...current.llm, ...next } } : current);
+      }, [api]);
+
+      const start = useCallback(async kind => {
+        if (digestGuard.current) return;
+        digestGuard.current = kind;
+        setDigestBusy(kind);
+        setNotice('');
+        setError('');
+        try {
+          const result = await api.startDigest(kind, status);
+          setNotice(result.message);
+        } catch (reason) {
+          setError(reason && reason.message ? reason.message : '无法打开新对话。');
+        } finally {
+          digestGuard.current = '';
+          setDigestBusy('');
+        }
+      }, [api, status]);
+
+      const llm = status && status.llm ? status.llm : {
+        enabled: false, allowed_sources: [],
+        model: { provider: '', model: '', label: '', source: 'dsh' },
+        default: { provider: '', model: '', label: '' },
+        bridge: { available: false, reason: 'not_injected' },
+      };
+      const model = llm.model || {};
+      const fallback = llm.default || {};
+      const initial = useMemo(() => ({
+        enabled: Boolean(llm.enabled),
+        allowDsh: Array.isArray(llm.allowed_sources) && llm.allowed_sources.indexOf('dsh') >= 0,
+        modelKey: model.source === 'configured' && model.provider && model.model
+          ? routeKey(model.provider, model.model) : FOLLOW,
+        modelLabel: model.label || '',
+        defaultLabel: fallback.label || '',
+      }), [llm.enabled, JSON.stringify(llm.allowed_sources),
+        model.provider, model.model, model.label, model.source, fallback.label]);
+
+      if (loading && !status) {
+        return h('div', { style: S.page }, h('div', { style: S.wrap },
+          h('h1', { style: S.h1 }, '本地记忆'),
+          h('p', { style: S.sub }, '正在读取本机台账…')));
       }
 
-      const row = (label, value) => html`
-        <div style=${{display: 'flex', justifyContent: 'space-between', gap: '12px', padding: '4px 0', fontSize: '13px'}}>
-          <span style=${{color: 'var(--dsw-alias-label-secondary)'}}>${label}</span>
-          <span style=${{fontVariantNumeric: 'tabular-nums'}}>${value}</span>
-        </div>`;
-
-      const card = (children) => html`
-        <section style=${{border: '1px solid var(--dsw-alias-border-l1)', borderRadius: '8px', padding: '14px 16px', marginBottom: '14px'}}>${children}</section>`;
-
-      const heading = (value) => html`<h2 style=${{fontSize: '13px', fontWeight: 600, margin: '0 0 10px'}}>${value}</h2>`;
-
-      const inputStyle = { fontSize: '13px', padding: '5px 8px', border: '1px solid var(--dsw-alias-border-l1)', borderRadius: '6px', background: 'transparent', color: 'inherit', width: '100%', boxSizing: 'border-box' };
-      const labelStyle = { fontSize: '12px', color: 'var(--dsw-alias-label-secondary)', display: 'block', marginBottom: '4px' };
-      const hintStyle = { fontSize: '12px', color: 'var(--dsw-alias-label-secondary)', margin: '0 0 12px' };
-      const primaryStyle = { padding: '7px 14px', borderRadius: '6px', border: 'none', background: 'var(--dsw-alias-interactive-bg-primary, #3b6cf6)', color: '#fff', fontSize: '13px' };
-      const secondaryStyle = { padding: '7px 14px', borderRadius: '6px', border: '1px solid var(--dsw-alias-border-l1)', background: 'transparent', color: 'inherit', fontSize: '13px' };
-      const overlayStyle = { position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.35)', display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: 1000 };
-
-      return function AimemMemoryPanel() {
-        useLanguage();
-        const [status, setStatus] = useState(null);
-        const [failure, setFailure] = useState(null);
-        const [busy, setBusy] = useState(false);
-        const [note, setNote] = useState(null);
-        const [draft, setDraft] = useState(null);
-        const [confirming, setConfirming] = useState(null);
-
-        const load = useCallback(async (signal) => {
-          try {
-            const value = await call({ action: 'status' }, signal);
-            if (signal?.aborted) return;
-            setStatus(value);
-            setDraft((current) => current && current.dirty ? current : {
-              dirty: false,
-              enabled: value?.llm?.enabled === true,
-              provider: value?.llm?.provider || '',
-              model: value?.llm?.model || '',
-              sources: Array.isArray(value?.llm?.allowed_sources) && value.llm.allowed_sources.length > 0
-                ? value.llm.allowed_sources.join(',') : 'dsh',
-              threshold: String(value?.llm?.auto_promote_threshold ?? 0),
-            });
-            setFailure(null);
-          } catch (error) {
-            if (!signal?.aborted) setFailure(error instanceof Error ? error.message : String(error));
-          }
-        }, []);
-
-        useEffect(() => {
-          const controller = new AbortController();
-          void load(controller.signal);
-          return () => controller.abort();
-        }, [load]);
-
-        const edit = (field) => (event) => {
-          const value = event.target.type === 'checkbox' ? event.target.checked : event.target.value;
-          setDraft((current) => ({ ...current, [field]: value, dirty: true }));
-        };
-
-        const save = async () => {
-          if (!draft) return;
-          setBusy(true);
-          setNote(null);
-          try {
-            await call({
-              action: 'saveLlm',
-              llm: {
-                enabled: draft.enabled === true,
-                provider: String(draft.provider || '').trim(),
-                model: String(draft.model || '').trim(),
-                allowed_sources: String(draft.sources || '').split(/[,\s]+/u).filter(Boolean),
-                auto_promote_threshold: Number(draft.threshold || 0),
-              },
-            });
-            setNote(t('saved'));
-            setDraft((current) => ({ ...current, dirty: false }));
-            await load(undefined);
-          } catch (error) {
-            setNote(t('saveFailed') + ': ' + (error instanceof Error ? error.message : String(error)));
-          } finally {
-            setBusy(false);
-          }
-        };
-
-        const confirmSend = async () => {
-          const action = confirming;
-          setConfirming(null);
-          if (action === null) return;
-          setBusy(true);
-          setNote(t('sending'));
-          try {
-            const outcome = await startDigest(action);
-            setNote(outcome?.text ? outcome.text : t('started'));
-            await load(undefined);
-          } catch (error) {
-            setNote(String(error instanceof Error ? error.message : error));
-          } finally {
-            setBusy(false);
-          }
-        };
-
-        const disabled = busy || !draft;
-
-        return html`
-          <div style=${{padding: '28px 32px', maxWidth: '780px', margin: '0 auto', overflowY: 'auto', height: '100%', boxSizing: 'border-box'}}>
-            <header style=${{marginBottom: '18px'}}>
-              <div style=${{display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '12px'}}>
-                <h1 style=${{fontSize: '18px', fontWeight: 600, margin: 0}}>${t('title')}</h1>
-                <button type="button" style=${secondaryStyle} disabled=${busy} onClick=${() => { void load(undefined); }}>${t('refresh')}</button>
-              </div>
-              <p style=${{...hintStyle, margin: '6px 0 0'}}>${t('subtitle')}</p>
-            </header>
-
-            ${failure ? card(html`<div style=${{fontSize: '13px'}}>${t('error')}: ${failure}</div>`) : null}
-
-            ${card(html`
-              <h2 style=${{fontSize: '13px', fontWeight: 600, margin: '0 0 8px'}}>${t('statusTitle')}</h2>
-              ${row(t('memories'), status?.memories ?? t('none'))}
-              ${row(t('evidence'), status?.evidence ?? t('none'))}
-              ${row(t('vectors'), status?.vectors ?? t('none'))}
-              ${row(t('emails'), status?.emails ?? t('none'))}
-              ${row(t('lastSync'), status?.last_sync || t('none'))}
-              ${row(t('conflicts'), status?.conflicts ?? t('none'))}
-            `)}
-
-            ${card(html`
-              ${heading(t('llmTitle'))}
-              <label style=${{display: 'flex', alignItems: 'center', gap: '8px', fontSize: '13px', marginBottom: '4px'}}>
-                <input type="checkbox" checked=${draft?.enabled === true} onChange=${edit('enabled')} disabled=${disabled} />
-                ${t('llmEnabled')}
-              </label>
-              <p style=${hintStyle}>${t('llmHint')}</p>
-              <div style=${{display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '10px', marginBottom: '10px'}}>
-                <div><span style=${labelStyle}>${t('provider')}</span><input style=${inputStyle} value=${draft?.provider ?? ''} onChange=${edit('provider')} placeholder="beacon-1" disabled=${disabled} /></div>
-                <div><span style=${labelStyle}>${t('model')}</span><input style=${inputStyle} value=${draft?.model ?? ''} onChange=${edit('model')} placeholder="deepseek-v4.1-flash" disabled=${disabled} /></div>
-                <div><span style=${labelStyle}>${t('sources')}</span><input style=${inputStyle} value=${draft?.sources ?? ''} onChange=${edit('sources')} placeholder="dsh" disabled=${disabled} /></div>
-                <div><span style=${labelStyle}>${t('threshold')}</span><input style=${inputStyle} value=${draft?.threshold ?? ''} onChange=${edit('threshold')} placeholder="0" disabled=${disabled} /></div>
-              </div>
-              <p style=${hintStyle}>${t('sourcesHint')}</p>
-              <button type="button" style=${primaryStyle} disabled=${disabled} onClick=${() => { void save(); }}>${busy ? t('saving') : t('save')}</button>
-            `)}
-
-            ${card(html`
-              ${heading(t('actionTitle'))}
-              <div style=${{display: 'flex', gap: '10px', flexWrap: 'wrap'}}>
-                <button type="button" style=${primaryStyle} disabled=${busy} onClick=${() => setConfirming('initialize')}>${t('initButton')}</button>
-                <button type="button" style=${secondaryStyle} disabled=${busy} onClick=${() => setConfirming('incremental')}>${t('incrButton')}</button>
-              </div>
-              <p style=${{...hintStyle, margin: '10px 0 0'}}>${t('initHint')}</p>
-              <p style=${{...hintStyle, margin: '4px 0 0'}}>${t('incrHint')}</p>
-              ${note ? html`<p style=${{fontSize: '12px', margin: '10px 0 0'}}>${note}</p>` : null}
-            `)}
-
-            ${confirming === null ? null : html`
-              <div style=${overlayStyle} role="dialog" aria-modal="true">
-                <div style=${{background: 'var(--dsw-alias-bg-l1, #fff)', color: 'inherit', borderRadius: '10px', padding: '20px', width: 'min(680px, 90vw)', maxHeight: '80vh', overflowY: 'auto', boxShadow: '0 12px 40px rgba(0,0,0,0.25)'}}>
-                  <h3 style=${{fontSize: '14px', fontWeight: 600, margin: '0 0 8px'}}>${t('sendTitle')}</h3>
-                  <p style=${{fontSize: '12px', color: 'var(--dsw-alias-label-secondary)', margin: '0 0 10px'}}>${t('sendHint')}</p>
-                  <pre style=${{whiteSpace: 'pre-wrap', fontFamily: 'inherit', fontSize: '12.5px', lineHeight: 1.55, margin: '0 0 14px', padding: '12px', background: 'var(--dsw-alias-bg-l2, rgba(0,0,0,0.04))', borderRadius: '8px'}}>${instructionFor(confirming, t)}</pre>
-                  <div style=${{display: 'flex', gap: '10px', justifyContent: 'flex-end'}}>
-                    <button type="button" style=${secondaryStyle} onClick=${() => setConfirming(null)}>${t('cancel')}</button>
-                    <button type="button" style=${primaryStyle} onClick=${() => { void confirmSend(); }}>${t('send')}</button>
-                  </div>
-                </div>
-              </div>`}
-          </div>`;
-      };
+      return h('div', { style: S.page },
+        h('div', { style: S.wrap },
+          h('div', { style: S.sectionHead },
+            h('div', null,
+              h('h1', { style: S.h1 }, '本地记忆'),
+              h('p', { style: S.sub }, '本机台账、证据与向量；LLM 只在你允许的来源上抽取。')),
+            h('button', { style: S.button, onClick: refresh, disabled: loading }, loading ? '刷新中…' : '刷新')),
+
+          error ? h(ErrorBanner, { text: error }) : null,
+          notice ? h('div', { style: S.banner }, notice) : null,
+          status && status.stale_runtime ? h('div', {
+            style: { ...S.banner, borderLeft: '3px solid ' + DANGER, color: DANGER },
+            role: 'alert',
+          }, '插件代码在本进程启动后被修改，当前服务仍在运行旧代码（指纹 '
+            + (status.code_fingerprint || '?') + ' ≠ 磁盘 ' + (status.disk_fingerprint || '?')
+            + '）。请重启 aimem 插件或 DSH 使新代码生效；重启前同步结果可能不符合最新配置。') : null,
+
+          h('section', { style: S.section },
+            h('div', { style: S.sectionHead },
+              h('h2', { style: S.h2 }, '状态'),
+              h('span', { style: S.hint }, status && status.home ? status.home : '')),
+            h('div', { style: S.grid },
+              h(Card, { label: '结论记忆', value: status ? status.active : '—', hint: '已生效，可被召回' }),
+              h(Card, { label: '候选', value: status ? status.candidates : '—', hint: '等待晋级或被否决' }),
+              h(Card, { label: '证据', value: status ? status.evidence : '—', hint: '原文摘录条数' }),
+              h(Card, {
+                label: '向量覆盖', value: status ? status.embedded_active + '/' + status.active : '—',
+                hint: status ? pct(status.embedded_active, status.active) + '（本地 BGE）' : '',
+              }),
+              h(Card, {
+                label: '邮件授权', value: status && status.outlook && status.outlook.enabled ? '已授权' : '未授权',
+                hint: status && status.outlook && status.outlook.enabled
+                  ? status.outlook.folders + ' 个文件夹'
+                  : '需先在本机授权文件夹',
+              }),
+              h(Card, {
+                label: '待裁决冲突', value: status ? status.conflicts : '—',
+                tone: status && status.conflicts ? DANGER : TEXT, hint: '并列保留，不自动裁决',
+              })),
+            h('p', { style: S.note },
+              '上次成功同步：' + (status ? fmtTime(status.last_success_at) : '—')
+              + (status && status.last_error ? '；最近错误：' + status.last_error : '')
+              + '。回填起点：' + (status && status.outlook && status.outlook.history_from
+                ? status.outlook.history_from : '未设置（只扫最近 ' + (status ? status.sync_days : 3) + ' 天）') + '。'),
+            status && status.outlook && status.outlook.last_run
+              ? h(MailRunSummary, { run: status.outlook.last_run }) : null),
+
+          h('section', { style: S.section },
+            h('div', { style: S.sectionHead },
+              h('h2', { style: S.h2 }, 'LLM 消化'),
+              h('span', { style: S.hint }, '模型来自 DSH 目录；关闭时只跑规则与本地向量')),
+            status ? h(LlmForm, {
+              initial, catalog,
+              onRefreshModels: () => loadCatalog(true),
+              onSave: saveLlm,
+            }) : null),
+
+          h('section', { style: S.section },
+            h('div', { style: S.sectionHead },
+              h('h2', { style: S.h2 }, '消化'),
+              h('span', { style: S.hint }, '点击后打开新对话，指令已填进输入框，确认后按 Enter 发送')),
+            h('div', { style: S.big },
+              h('button', {
+                style: { ...S.primary, opacity: digestBusy ? .6 : 1 },
+                disabled: Boolean(digestBusy),
+                onClick: () => start('initialize'),
+              }, digestBusy === 'initialize' ? '正在打开…' : '初始化消化'),
+              h('button', {
+                style: { ...S.ghost, opacity: digestBusy ? .6 : 1 },
+                disabled: Boolean(digestBusy),
+                onClick: () => start('incremental'),
+              }, digestBusy === 'incremental' ? '正在打开…' : '增量消化')),
+            h('p', { style: S.note },
+              '初始化 = 访谈：先问你这次消化哪些来源、Outlook 从哪开始回填、要不要建每日任务，收到回答后跑一次完整消化。'
+              + '增量 = 执行：不提问，直接 sync_now(include_outlook=true) 并只回报统计；这段指令也可以直接用作定时任务的 prompt。'),
+            h('p', { style: S.note },
+              '两个按钮都只是把指令填进新对话的输入框，不会替你发送；发送前可以改。')),
+
+          h('div', { style: S.divider }),
+          h('p', { style: S.note },
+            '聊天里仍然可以直接说「记住…」「上次说好的…」，或输入 ',
+            h('span', { style: S.kbd }, MARK), ' 作为显式召回入口。'),
+        ));
     }
 
     return {
-      inject: ['slots', 'locale', 'connection'],
+      name: 'aimem',
+      inject: ['inputTriggers', 'connection', 'slots', 'locale', 'uiWorkspace'],
       apply(ctx) {
-        const React = require('react');
-        const html = (require('htm').default ?? require('htm'))(React.createElement);
-        const call = createAdminClient(ctx.connection);
-        const t = ctx.locale.bind(NS);
-
-        // ---- @aimem inline trigger (kept: it is a text marker, not a panel) ----
-        const source = {
+        const candidate = { name: 'aimem', label: MARK, description: 'Search personal memory' };
+        ctx.effect(() => ctx.inputTriggers.registerSource({
           trigger: '@',
           name: 'aimem-memory',
           order: 1,
           showGroupTitle: false,
-          candidates(_session, { query, quoted, drilled, signal }) {
+          async candidates(_session, { query, quoted, drilled, signal }) {
             if (signal.aborted || quoted || drilled || !query) return [];
-            return name.startsWith(query.toLowerCase()) ? [candidate] : [];
+            return 'aimem'.startsWith(query.toLowerCase()) ? [candidate] : [];
           },
           onPick({ candidate: picked, action }) {
-            if (action !== 'pick' || picked.name !== name) return undefined;
-            return { text: marker + ' ' };
+            if (action !== 'pick' || picked.name !== 'aimem') return undefined;
+            return { text: MARK + ' ' };
+          },
+        }), 'aimem: @ source');
+
+        ctx.effect(() => ctx.locale.register(NS, {
+          zh: { panel: '本地记忆' },
+          en: { panel: 'Memory' },
+        }), 'aimem: dictionaries');
+        const t = ctx.locale.bind(NS);
+
+        const call = async (request, signal) => {
+          const reply = await ctx.connection.rpc.call('/api', 'aimem/admin', { args: { request } }, signal);
+          if (!reply || reply.ok !== true) {
+            const failure = reply && reply.error;
+            const code = failure && (failure.code || failure.message);
+            throw new Error(ERROR_TEXT[code] || (failure && failure.message) || '本地记忆服务不可用。');
+          }
+          const value = reply.value;
+          if (!value || value.ok !== true) {
+            const code = value && value.error;
+            throw new Error(ERROR_TEXT[code] || (code ? String(code) : '本地记忆操作失败。'));
+          }
+          return value.result;
+        };
+
+        const api = {
+          status: () => call({ action: 'status' }),
+          models: options => call({ action: 'models', ...options && options.refresh ? { refresh: true } : {} }),
+          saveLlm: async payload => {
+            const result = await call({ action: 'saveLlm', payload });
+            return result.llm;
+          },
+          startDigest: async (kind, status) => {
+            const prompt = kind === 'initialize'
+              ? buildInitializePrompt(status)
+              : buildIncrementalPrompt();
+            ctx.uiWorkspace.startSession(undefined, { prompt, whenDraftExists: 'replace' });
+            return {
+              message: kind === 'initialize'
+                ? '已请求打开新对话并填入「初始化消化」指令；确认后按 Enter 发送。若没有跳转，请先确认当前工作区可用。'
+                : '已请求打开新对话并填入「增量消化」指令；确认后按 Enter 发送。若没有跳转，请先确认当前工作区可用。',
+            };
           },
         };
-        ctx.inject(['inputTriggers'], (scoped) => {
-          try {
-            scoped.effect(() => scoped.inputTriggers.registerSource(source), 'aimem: @ source');
-          } catch (_error) {
-            // A conflicting registration must not take the panel down.
-          }
-        });
-
-        ctx.effect(() => ctx.locale.register(NS, { zh, en }), 'aimem: dictionaries');
-
-        /**
-         * Open a fresh chat, fill the instruction into its composer and send it.
-         * The draft is the host's own channel: requestDraftInitialization puts
-         * the text into the real composer, then submit('queue','click') runs the
-         * same admission path as the Enter key. A session whose inputs are not
-         * mounted yet is retried while the navigation settles.
-         */
-        const startDigest = async (action, attempt = 0) => {
-          const instruction = instructionFor(action, t);
-          const workspace = ctx.get('uiWorkspace');
-          const conversation = ctx.get('conversation');
-          const sessions = ctx.get('sessions');
-          if (!workspace || !conversation || !sessions) throw new Error('conversation services unavailable');
-          workspace.startSession(undefined, { prompt: instruction, clearPreviousDraft: true });
-          try {
-            ctx.layout?.selectPanel(null);
-          } catch (_error) {
-            // Returning to the chat is cosmetic; the draft path still works.
-          }
-          const sessionId = workspace.mainReference?.sessionId;
-          const binding = sessionId === undefined ? undefined : sessions.binding(sessionId);
-          if (sessionId === undefined || binding === undefined) {
-            if (attempt < 6) {
-              await new Promise(resolve => setTimeout(resolve, 120));
-              return startDigest(action, attempt + 1);
-            }
-            return { text: t('started') };
-          }
-          if (attempt === 0) conversation.input.requestDraftInitialization(binding, { prompt: instruction, clearPreviousDraft: true });
-          conversation.input.for(binding.ctx).submit('queue', 'click');
-          return { text: t('started') };
-        };
-
-        // ---- sidebar entry ----
+
+        ctx.effect(() => ctx.slots.inject('main', () => ctx.slots.register({
+          name: 'main', key: 'aimem', locale: NS,
+          inject: () => ({ api }),
+        }, MemoryPanel)), 'aimem: main panel');
+
         ctx.effect(() => ctx.slots.inject('sidebar.panellist', () => ctx.slots.register({
-          name: 'sidebar.panellist',
-          id: PANEL_ID,
-          order: 10,
-          label: () => ctx.locale.resolveText({ zh: zh.panel, en: en.panel }),
-          locale: NS,
-        }, PanelIcon)), 'aimem: sidebar entry');
-
-        // ---- main panel ----
-        const MemoryPanel = createMemoryPanel(React, html, call, ctx.locale, t, startDigest);
-        ctx.effect(() => ctx.slots.inject('main', () => ctx.slots.register({
-          name: 'main',
-          key: PANEL_ID,
-          locale: NS,
-        }, MemoryPanel)), 'aimem: main panel');
+          name: 'sidebar.panellist', id: 'aimem', order: 10, locale: NS,
+          label: () => t('panel'),
+        }, MemoryIcon)), 'aimem: sidebar entry');
       },
     };
   },

====================================================================================================
### FILE: README.md
====================================================================================================
# EOL: old=CRLF new=LF; old_final_newline=True new_final_newline=False
--- a/README.md
+++ b/README.md
@@ -4,69 +4,65 @@
 
 本地 BGE 运行时已随包提供（`embed/bin/llama-server.exe` + `embed/bge-small-zh-v1.5-q8_0.gguf`，512 维、CLS pooling）。向量化时插件仅在本机回环地址临时启动服务，结束后退出；不需要另外下载模型、安装 Python 包或联网。插件 `status` 的 `bundled_bge` 应为 `true`，同步回执的 `vector_index_ready` 应为 `true`。
 
+## 左侧「本地记忆」面板（0.1.23）
+
+安装后在左侧栏点「本地记忆」，主区打开面板：
+
+- **状态区**：结论记忆、候选、证据、向量覆盖、邮件授权、上次同步、待裁决冲突。只读，不触发同步。
+- **LLM 消化区**：模型下拉，选项来自 DSH 的模型目录（`ctx.llm.listProviders()` + `listModels()`），首项是「跟随 DSH 当前模型」；另有启用开关和只允许 DSH 会话外发。保存后只写本机 `config.json` 的消化偏好和可选的 `provider/model` pin；这里没有 Base URL 或密钥输入。
+- **消化区**：两个按钮，都会新开一个对话并把完整指令填进输入框；确认后按 Enter 发送。
+  - **初始化消化**：访谈式。模型先问三件事（这次消化哪些来源、Outlook 从哪开始回填、要不要建每日任务），你按编号回答后它才执行一次完整消化：`configure_sources` → `sync_now(include_outlook=…)` → 需要时 `configure_llm` → 需要时 `schedule_create` → 给确认清单。提示词不含客户名、写死日期或本机路径。
+  - **增量消化**：执行式。不问问题，直接 `sync_now(include_outlook=true)`，只回报统计与剩余进度。这段指令原文就是给定时任务用的 prompt。
+
+`/aimem` 斜杠文档面板已在 0.1.23 移除；需要看某个文件时，直接在对话里描述路径和要查的内容，模型会按需调用本地文档工具。`@aimem` 仍保留，作为显式召回入口。
+
 ## 导入与使用
 
-1. **全新安装**：Harness → 插件 → 添加插件 → 安装第三方插件，填写 `aimem-memory-0.1.23-win-x64.tgz` 的绝对路径，不用解压。
+1. **全新安装**：Harness → 插件 → 添加插件 → 安装第三方插件，填写 `local-aimem-memory-0.1.23.tgz` 的绝对路径，不用解压。
 2. **覆盖升级（避免 Windows 文件占用 `EPERM`）**：完全退出 DSH Desktop 后执行（或先在 UI 卸载旧版、重启 Desktop 后再装新包）：
+
    ```powershell
    dsh plugin --profile desktop remove @local/aimem-memory
-   dsh plugin --profile desktop add '<绝对路径>\aimem-memory-0.1.23-win-x64.tgz'
+   dsh plugin --profile desktop add '<绝对路径>\local-aimem-memory-0.1.23.tgz'
    ```
-3. 直接说「增量同步一次本地记忆，只报统计」；@aimem 仍是可选快捷入口，不是权限控制。同步不会创建定时任务。
-4. `mcp__aimem_local__status` 可看最后一次尝试、最后成功、无变化、部分失败、向量与偏好快照状态。模型可用 `recall` 查本机台账原文；邮件只能点名读（`email_search` / `email_read` / `email_ingest`）。已有旧 MCP 不受这份配置控制。
+
+3. 打开左侧「本地记忆」面板；先看状态，再决定「初始化消化」或「增量消化」。
+4. 直接说「增量同步一次本地记忆，只报统计」也可以；`@aimem` 是可选快捷入口，不是权限控制。同步不会自动创建定时任务。
+5. `mcp__aimem_local__status` 可看最后一次尝试、最后成功、无变化、部分失败、向量与偏好快照状态。模型可用 `recall` 查本机台账原文；邮件只能点名读（`email_search` / `email_read` / `email_ingest`）。已有旧 MCP 不受这份配置控制。
 
 本包提供 `remember` 与 `recall` 工具：明确表达偏好、要求或事实时可通过 `remember` 即时入库；普通对话里提到此前聊过、决定过、约定过的事或已消化入库的邮件时，由模型自行决定调用 `recall`（融合字面/FTS5、本地 BGE 向量、图谱邻域并按来源去重），返回最多三条带出处原文与已生效结论。**被引用的原文会进入当前对话、随会话保存，并跟着分享或导出一起走**，和把内容贴进聊天是同一种代价。未入库的 Outlook 邮件仍需本地选定文件夹后再同步或点名读取。是否调用取决于模型判断，不是硬性保证。升级不改写配置，也不删除本地台账。
 
-本机 CLI 可按证据查询；同步回执的 `vector_index_ready` 仅表示本地索引刷新成功，不代表聊天授权。
+## 本机文档（按需，无面板）
 
-### 实体与关系（0.1.22）
-
-同步时可用你自己的模型从会话里抽实体与有向关系，落进派生图谱。本体是封闭的（项目、人、系统、表、字段、文档），关系也是封闭的（参与、负责、依赖、确认、改期、引用）；不做开放域抽取。每条实体和关系必须带逐字原句，原句在原文里找不到就整条丢弃；关系两端必须同时是本次抽到的实体。实体只做字面归一（大小写、空白、NFC）和显式别名，**不做相似度自动合并、不做后缀裁剪**（“客户A中心”不会并成“CAC”）。冲突并列保留，不裁决成唯一结论。抽取结果是派生数据：证据被删，边随之消失；图谱只重建不手改。
-
-用哪个模型由你定：默认跟随 `~/.aimem/config.json` 的 `llm.provider` / `llm.model`，可从 DSH 供应商注册表解析 baseURL 和 key（key 只在内存里，不写进 aimem 配置）。单次换模型用 `sync_now(provider="…", model="…")`，结果按模型分别记账、并列保留。不想把会话发给模型，就把 `llm.enabled` 设为 false（默认关闭；插件尊重你的配置，不会自己打开）。注意：开启 `llm.enabled` 后，**被动每日同步也会执行 `llm_extract` / `kg_extract`，会产生模型调用费用**。抽取失败自动退回规则关系，不影响同步。
-
-云端抽取默认不发送任何来源。只需在现有 `llm` 配置中加 `"allowed_sources": ["dsh"]`（例：只允许 DSH），并设 `"enabled": true`。允许项的粒度是采集源；请勿把混有不应外发内容的采集源加入。Outlook 与通用 xlsx 不允许走这条抽取路径。模型抽出的事实先以 `candidate` 写入，其中由模型自报置信度 `>= 0.9` 且原文引句校验通过的事实会在 `digest` 时**自动晋级为 `active`**（进入 `recall` 的 `memory` 段，但**不会**注入偏好快照），低置信候选保留为 `candidate`；可通过 `auto_promote_threshold` 或配置收紧，不要求人工审核。旧偏好快照会在新版本中失效，下一次同步重建。
-
-图谱支持只读 `memory_graph(evidence_only=True)` 在聊天中按需查询，也可用于本地关系排查、核对原句和导出：例如 `aimem graph --node "报价系统" --rel "依赖" --depth 2 --evidence-only`。普通聊天的 `recall` 同时融合 1–2 跳图谱邻域与证据/台账检索。
-
-### 偏好快照
-
-同步会把台账里 `偏好` 谓词的事实归成三个字段——语言、详略、回答顺序——写进 `~/.aimem/prompt-preferences.json`。宿主每次组装会话前重读这个文件，所以新会话立即生效。快照里只有这三条短指令，不含原句；“这次用英文”这类临时指令不进台账，自然也不进快照。把 `preferences.enabled` 设为 false 后写空文本，不再注入。
-
-## 侧栏面板（0.1.23 起）
-
-左侧栏的插件区多了一项 **本地记忆**，点开是 aimem 主面板，四块内容：
-
-- **状态**：结论记忆 / 证据 / 向量覆盖 / 邮件授权（几个文件夹、recent_only 还是 backfill）/ 上次成功同步 / 待裁决冲突。
-- **LLM 消化**：开关、供应商、模型、允许外发来源、自动晋级阈值。保存只写 `config.json` 的 `llm` 块，不动 Outlook 授权和台账；允许外发来源仅限 `dsh`，Outlook 和本地文档不给走。密钥不落盘，由 DSH 供应商注册表在内存里解析。
-- **初始化消化**：弹窗先给你看完整的问答指令，点确定后新开一个对话、把指令填进输入框并自动发送。对话里模型会先问四组问题（消化哪些来源 / Outlook 从哪里开始扫 / 要不要开 LLM / 要不要建定时任务），你答完回「开始」它才执行 `configure_sources`。
-- **增量消化**：同样先弹窗确认，然后新开对话自动发送，模型只调一次 `sync_now(include_outlook=true)` 并回报统计。
-
-`/aimem-documents` 那个斜杠面板已在本版移除：`/aimem` 不再有可选项，本地文档证据只保留下面的命令行入口。`@aimem` 快捷文本仍然可用。
-
-## 本地文档证据（仅命令行）
-
-0.1.23 起本地文档没有图形面板，只有命令行入口。源文件不上传、不调用模型、不进主库。
-
-### PowerShell 入口
-
-用 DSH Host 上的 Harness Python 3.12 和插件目录里的 `plugin_runtime.py`。以下 `$python`、`$pluginRuntime` 填实际绝对路径；`$store` 指向自己创建的专用空目录，放在源目录之外，不使用共享网盘。
+0.1.23 不再提供 `/aimem-documents` 输入源和文档面板。需要预览、索引或检索本机文档时，在对话里说清路径和目的，让模型调用工具；也可以直接用命令行：
 
 ```powershell
 & $python -I -S -B $pluginRuntime documents --help
 & $python -I -S -B $pluginRuntime documents file $file
-# 例如选取 Excel 的第 1 个工作表 A1:L20（工作表、行列编号均从 1 开始）
 & $python -I -S -B $pluginRuntime documents file $xlsx --xlsx-window 1 1 1 20 12
 & $python -I -S -B $pluginRuntime documents file $file --save --project '示例' --store $store
 & $python -I -S -B $pluginRuntime documents directory $folder --project '示例' --store $store
-& $python -I -S -B $pluginRuntime documents directory $folder --apply --project '示例' --store $store
 & $python -I -S -B $pluginRuntime documents search 'UAT 日期是哪天？' --project '示例' --store $store
 & $python -I -S -B $pluginRuntime documents retract $candidateId --project '示例' --store $store
 ```
 
 仅在交互式终端输入 `yes` 后写入；预览不建库。目录只看当前层，先列新增、修改、删除；确认后索引新增或修改，未变跳过，失败可重试。旧摘录和被删除文件的摘录不会自动撤回。支持 UTF-8 文本/Markdown、Word 正文、文本 PDF（无 OCR）、受限大小的 XLSX（仅可见单元格，公式只读缓存）。返回最多三条摘录，带行、段落、页或单元格定位。索引只保存受限摘录，不是对整份文件的全文保证。
 
-不改源文件，不上传，不调用模型，不做摘要或判断，不进主库或 Dreaming。存储是独立 SQLite，包含被确认的原文摘录和路径，不应共享该数据库。撤回影响后续检索，不会清除旧输出或备份。文件查证须显式打开面板。
+不改源文件，不上传，不调用模型，不做摘要或判断，不进主库或 Dreaming。存储是独立 SQLite，包含被确认的原文摘录和路径，不应共享该数据库。撤回影响后续检索，不会清除旧输出或备份。
+
+## 实体与关系
+
+同步时可用你自己的模型从会话里抽实体与有向关系，落进派生图谱。本体是封闭的（项目、人、系统、表、字段、文档），关系也是封闭的（参与、负责、依赖、确认、改期、引用）；不做开放域抽取。每条实体和关系必须带逐字原句，原句在原文里找不到就整条丢弃；关系两端必须同时是本次抽到的实体。实体只做字面归一（大小写、空白、NFC）和显式别名，**不做相似度自动合并、不做后缀裁剪**（“华东客户中心”不会并成“华东”）。冲突并列保留，不裁决成唯一结论。抽取结果是派生数据：证据被删，边随之消失；图谱只重建不手改。
+
+模型来自 DSH 的模型目录，不由 aimem 维护凭据：面板里可以选「跟随 DSH 当前模型」（默认，DSH 换模型下一次消化就生效），也可以固定目录里的任意 `provider/model`。调用由宿主 `ctx.llm` 执行；aimem 只保存路由名，不保存 Base URL 或 API Key。每次抽到的结论按实际 `provider/model` 记账，换模型就是新一批，旧批次并存。不想把会话发给模型，就把 `llm.enabled` 设为 false（默认关闭；插件尊重你的配置，不会自己打开）。注意：开启 `llm.enabled` 后，**被动每日同步也会执行 `llm_extract` / `kg_extract`，会产生模型调用费用**。抽取失败自动退回规则关系，不影响同步。
+
+云端抽取默认不发送任何来源。面板勾选「只允许 DSH 会话外发」等价于 `"allowed_sources": ["dsh"]`；允许项的粒度是采集源，请勿把混有不应外发内容的采集源加入。Outlook 与通用 xlsx 不允许走这条抽取路径。模型抽出的事实先以 `candidate` 写入，其中由模型自报置信度 `>= 0.9` 且原文引句校验通过的事实会在**每次 `sync` 收尾自动晋级为 `active`**（进入 `recall` 的 `memory` 段，但**不会**注入偏好快照），低置信候选保留为 `candidate`。这里不要求人工审核，也没有面板开关；`config.json` 里的 `auto_promote_threshold` 只影响规则候选，默认 0。旧偏好快照会在新版本中失效，下一次同步重建。
+
+图谱支持只读 `memory_graph(evidence_only=True)` 在聊天中按需查询，也可用于本地关系排查、核对原句和导出：例如 `aimem graph --node "报价系统" --rel "依赖" --depth 2 --evidence-only`。普通聊天的 `recall` 同时融合 1–2 跳图谱邻域与证据/台账检索。
+
+## 偏好快照
+
+同步会把台账里 `偏好` 谓词的事实归成三个字段——语言、详略、回答顺序——写进 `~/.aimem/prompt-preferences.json`。宿主每次组装会话前重读这个文件，所以新会话立即生效。快照里只有这三条短指令，不含原句；“这次用英文”这类临时指令不进台账，自然也不进快照。把 `preferences.enabled` 设为 false 后写空文本，不再注入。
 
 ## Outlook 与本地查询
 
@@ -95,14 +91,12 @@
 - aimem decision show CAC UAT：读已投影事项及状态，不发送给模型。
 - aimem decision retract-evidence <evidence_id>：撤销这条证据对决策的影响，重导不会重新产生该影响；不删除历史原文。
 
-要分批回填，用本地 `outlook select --history-from` 或在 email 配置增加 `"plugin_outlook_history_from": "2026-01-01T00:00:00+08:00"`（示例，按授权范围调整）。每次显式启用 Outlook 同步后，最多完成每目录一个前向窗口，并独立补扫已扫描过的最近 72 小时；`folders_pending` 与 `recheck_folders_pending` 分别表示待续跑。未配置起点时只扫近期邮件，每目录最多 50 封，不能视为历史回填。
+要分批回填，用本地 `outlook select --history-from` 或在 email 配置增加 `"plugin_outlook_history_from": "2026-01-01T00:00:00+08:00"`（示例，按授权范围调整）。每次显式启用 Outlook 同步后，最多完成每目录一个前向窗口，并独立扫已扫描过的最近 72 小时；`folders_pending` 与 `recheck_folders_pending` 分别表示待续跑。未配置起点时只扫近期邮件，每目录最多 50 封，不能视为历史回填。
 
-项目规则默认留空，示例与阶段验收见[项目状态](../docs/STATUS.md)及 [OpenSpec 变更](../openspec/changes/vnext-chat-memory-sync/proposal.md)。只识别明确格式和配置来源；旧 active 不是正式结论，不自动猜普通邮件里的结论。
+## Regular 与定时任务
 
-## Regular（用户管理，不自动切换）
+在验证你自己的隔离日程后，再选择 Regular 或现有 Windows 任务其中一个作为写入方。Regular 投递给模型，不保证工具执行。建议直接使用面板「增量消化」的指令原文：
 
-在验证你自己的隔离日程后，再选择 Regular 或现有 Windows 任务其中一个作为写入方。Regular 投递给模型，不保证工具执行。建议提示：
-
-> 只调用一次 mcp__aimem_local__sync_now，传入 `include_outlook=false`，执行增量整理及已接入的消化（决策投影、图谱和向量刷新）；报告状态和计数，不读 Outlook 或返回原文，不创建或修改任务。
+> 请做一次本地记忆的增量消化，直接执行，不用问我。调用一次 sync_now(include_outlook=true)；返回 busy 就按 retry_after_ms 等一次再重试。只报告各来源与邮件的新增/跳过/错误数、向量补齐数、图谱变化和耗时；没有变化就说「无变化」。不要新建或修改定时任务，也不要删除任何记忆或证据。
 
 真正完成看同步回执及落库，不看模型回复。导入、卸载均不管理日程，也不删除本地数据库。


# PART 2 — NEW FILES, complete content (create as-is; honor EOL metadata)

====================================================================================================
### NEW FILE (complete): aimem-admin.js
====================================================================================================
# EOL: LF; final_newline=True; content_lines=146
import { spawn } from 'node:child_process'

const MAX_REQUEST = 8192
const MAX_RESPONSE = 512 * 1024
const TIMEOUT_MS = 30000
const PROVIDER_SHAPE = /^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$/
const MODEL_SHAPE = /^[A-Za-z0-9][A-Za-z0-9._:/@+-]{0,159}$/
const error = (code) => ({ ok: false, error: code })

function authorized(peer, signal, lifetime) {
  return !lifetime.signal.aborted && peer?.principal?.kind === 'owner'
    && peer.signal?.aborted === false && signal?.aborted === false
}

// A pin is a catalog route name only; endpoints and keys never enter the payload.
function validPin(pin) {
  if (pin === null) return true
  if (!pin || typeof pin !== 'object' || Array.isArray(pin)) return false
  const keys = Object.keys(pin)
  if (keys.length !== 2 || !keys.includes('provider') || !keys.includes('model')) return false
  return PROVIDER_SHAPE.test(pin.provider) && MODEL_SHAPE.test(pin.model)
}

// The model route belongs to the harness: a save carries preferences plus an optional pin.
function validSave(payload) {
  if (!payload || typeof payload !== 'object' || Array.isArray(payload)) return false
  const keys = Object.keys(payload)
  if (keys.some(k => !['enabled', 'allowed_sources', 'model'].includes(k))) return false
  if (typeof payload.enabled !== 'boolean') return false
  if (payload.model !== undefined && !validPin(payload.model)) return false
  if (payload.allowed_sources !== undefined) {
    const list = payload.allowed_sources
    if (!Array.isArray(list) || list.length > 8 || list.some(x => x !== 'dsh')) return false
  }
  return true
}

export function createAdminHandler(run, readModels) {
  const lifetime = new AbortController()
  let busy = false
  return {
    dispose() { lifetime.abort() },
    async admin(invocation, request, signal) {
      const peer = invocation?.peer
      if (!authorized(peer, signal, lifetime)) return error('forbidden')
      if (!request || typeof request !== 'object' || Array.isArray(request)) return error('invalid_request')
      if (Buffer.byteLength(JSON.stringify(request)) > MAX_REQUEST) return error('invalid_request')
      const { action } = request
      if (action === 'models') {
        // A catalog read is side-effect free: it never starts Python and never holds the busy gate.
        if (Object.keys(request).some(key => key !== 'action' && key !== 'refresh')
          || (request.refresh !== undefined && typeof request.refresh !== 'boolean')) return error('invalid_request')
        if (typeof readModels !== 'function') return error('unsupported')
        try {
          const result = await readModels({ refresh: request.refresh === true })
          if (!authorized(peer, signal, lifetime)) return error('forbidden')
          return { ok: true, result }
        } catch {
          return error('operation_failed')
        }
      }
      if (action === 'status') {
        if (Object.keys(request).length !== 1) return error('invalid_request')
      } else if (action === 'saveLlm') {
        if (Object.keys(request).length !== 2 || !validSave(request.payload)) return error('invalid_request')
      } else {
        return error('invalid_request')
      }
      if (busy) return error('busy')
      busy = true
      try {
        const result = await run(action, request.payload, AbortSignal.any([signal, peer.signal, lifetime.signal]))
        if (!result || result.ok !== true) {
          return error(typeof result?.error === 'string' && /^[a-z_]{1,40}$/.test(result.error)
            ? result.error : 'operation_failed')
        }
        if (!authorized(peer, signal, lifetime)) return error('forbidden')
        return { ok: true, result }
      } catch {
        return error('operation_failed')
      } finally {
        busy = false
      }
    },
  }
}

export function createAdminRunner(launch) {
  return (action, payload, signal) => new Promise((resolve, reject) => {
    signal.throwIfAborted()
    const { command, args, env: launchEnv } = launch()
    const env = {}
    for (const [key, value] of Object.entries(process.env)) {
      if (/^(systemroot|windir|temp|tmp|dsh_home|aimem_home)$/i.test(key)) env[key] = value
    }
    // The status read reports the harness model through this loopback bridge.
    Object.assign(env, launchEnv || {})
    const child = spawn(command, [...args, action === 'saveLlm' ? 'admin-set-llm' : 'admin-status'], {
      shell: false, windowsHide: true, env, stdio: ['pipe', 'pipe', 'ignore'],
    })
    const chunks = []
    let bytes = 0
    let invalid = false
    const stop = () => { invalid = true; child.kill() }
    const timer = setTimeout(stop, TIMEOUT_MS)
    signal.addEventListener('abort', stop, { once: true })
    child.stdout.on('data', (chunk) => {
      bytes += chunk.length
      if (bytes > MAX_RESPONSE) stop()
      else chunks.push(chunk)
    })
    child.stdin.on('error', stop)
    child.on('error', () => { invalid = true })
    child.on('close', (code) => {
      clearTimeout(timer)
      signal.removeEventListener('abort', stop)
      if (invalid || code !== 0) return reject(Error('aimem admin operation did not complete'))
      try {
        const text = Buffer.concat(chunks).toString('utf8').trim().split(/\r?\n/).pop()
        resolve(JSON.parse(text))
      } catch {
        reject(Error('invalid aimem admin response'))
      }
    })
    if (signal.aborted) stop()
    else child.stdin.end(action === 'saveLlm' ? JSON.stringify(payload) : '')
  })
}

export function adminService({ TypertRemoteService, Remote }, run, readModels) {
  const handler = createAdminHandler(run, readModels)
  const initializers = []
  class AimemAdmin extends TypertRemoteService {
    constructor(ctx) {
      super(ctx, 'aimemAdmin', { namespace: 'aimem' })
      for (const initialize of initializers) initialize.call(this)
      ctx.on('dispose', () => handler.dispose())
    }
    admin(request, signal) { return handler.admin(this.ctx.invocation, request, signal) }
  }
  Remote(AimemAdmin.prototype.admin, {
    kind: 'method', name: 'admin', static: false, private: false,
    addInitializer: fn => initializers.push(fn),
  })
  return AimemAdmin
}


====================================================================================================
### NEW FILE (complete): aimem-llm-bridge.js
====================================================================================================
# EOL: LF; final_newline=True; content_lines=354
import { createServer } from 'node:http'
import { randomBytes, timingSafeEqual } from 'node:crypto'

// The plugin host owns the model route: every aimem model call is answered by the
// harness LLM service, either on a pinned provider/model from the harness catalog
// or on the model DSH currently selects. The Python runtime only receives this
// loopback endpoint and a per-process token, never a credential.

const MAX_BODY = 4 * 1024 * 1024
const MAX_CONCURRENCY = 6
const CALL_TIMEOUT_MS = 180000
const CATALOG_TTL_MS = 60000
const CATALOG_TIMEOUT_MS = 5000
const LOOPBACK = new Set(['127.0.0.1', '::1', '::ffff:127.0.0.1'])
const PROVIDER_SHAPE = /^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$/
const MODEL_SHAPE = /^[A-Za-z0-9][A-Za-z0-9._:/@+-]{0,159}$/

/** One machine code the Python runtime can branch on. */
class BridgeError extends Error {
  constructor(code) {
    super(code)
    this.code = code
  }
}

/** Read the harness model selection, tolerating a host without the service. */
export function describeSelection(ctx) {
  const service = ctx.get('agentDefaultModel')
  if (!service || typeof service.currentSelection !== 'function') return undefined
  try {
    const selected = service.currentSelection()
    if (!selected || typeof selected.provider !== 'string' || typeof selected.model !== 'string') return undefined
    if (!selected.provider || !selected.model) return undefined
    return { provider: selected.provider, model: selected.model }
  } catch {
    return undefined
  }
}

/** One valid provider/model pin, or `undefined` when the request carries none. */
export function readPin(payload) {
  const raw = payload?.model
  if (raw === undefined || raw === null) return undefined
  if (typeof raw !== 'object' || Array.isArray(raw)) throw new BridgeError('invalid_model')
  const keys = Object.keys(raw)
  if (keys.length !== 2 || !keys.includes('provider') || !keys.includes('model')) {
    throw new BridgeError('invalid_model')
  }
  const provider = typeof raw.provider === 'string' ? raw.provider.trim() : ''
  const model = typeof raw.model === 'string' ? raw.model.trim() : ''
  if (!PROVIDER_SHAPE.test(provider) || !MODEL_SHAPE.test(model)) throw new BridgeError('invalid_model')
  return { provider, model }
}

const MAX_PROVIDERS = 40
const MAX_MODELS = 500
const MAX_CATALOG_ID = 200

/**
 * Reject a catalog entry the way the llm service would, without trusting it.
 * A route the save and chat validators would refuse must never reach the
 * dropdown, or the user's pick would fail after it looked valid.
 */
function catalogModel(model) {
  if (!model || typeof model.id !== 'string' || !model.id || model.id.length > MAX_CATALOG_ID) return undefined
  if (!MODEL_SHAPE.test(model.id)) return undefined
  const name = typeof model.name === 'string' && model.name ? model.name.slice(0, 120) : model.id
  const entry = { id: model.id, name }
  if (typeof model.description === 'string' && model.description) {
    entry.description = model.description.slice(0, 400)
  }
  const badge = model.badge
  if (badge && typeof badge.text === 'string' && badge.text) {
    entry.badge = {
      text: badge.text.slice(0, 40),
      ...typeof badge.tone === 'string' && badge.tone ? { tone: badge.tone } : {},
    }
  }
  return entry
}

function withDeadline(promise, ms) {
  let timer
  const deadline = new Promise((_resolve, reject) => {
    timer = setTimeout(() => reject(new BridgeError('catalog_timeout')), ms)
  })
  return Promise.race([Promise.resolve(promise), deadline])
    .finally(() => clearTimeout(timer))
}

/**
 * Read the harness model catalog, cached for a short while.
 * @param ctx - plugin context; `llm` is read per refresh so a restart heals itself.
 * @param options.ttlMs - how long one snapshot stays fresh.
 * @param options.timeoutMs - per-provider deadline; one slow provider must not hide the rest.
 */
export function createModelCatalog(ctx, options = {}) {
  const ttl = Number.isFinite(options.ttlMs) ? options.ttlMs : CATALOG_TTL_MS
  const timeoutMs = Number.isFinite(options.timeoutMs) ? options.timeoutMs : CATALOG_TIMEOUT_MS
  let cached
  let inflight
  let inflightGeneration = -1
  let generation = 0

  async function load() {
    const selection = describeSelection(ctx)
    const llm = ctx.get('llm')
    if (!llm || typeof llm.listProviders !== 'function' || typeof llm.listModels !== 'function') {
      return { available: false, reason: 'no_llm_service', providers: [], selection: selection || null }
    }
    let providers
    try {
      providers = llm.listProviders()
    } catch {
      return { available: false, reason: 'catalog_unavailable', providers: [], selection: selection || null }
    }
    // One slow provider must not delay the rest: every catalog is read concurrently
    // and each has its own deadline.
    const entries = await Promise.all((Array.isArray(providers) ? providers : [])
      .slice(0, MAX_PROVIDERS)
      .map(async (provider) => {
        const id = typeof provider?.id === 'string' ? provider.id : ''
        // Same rule as the pin validators: an id that cannot be saved is not offered.
        if (!id || id.length > 80 || !PROVIDER_SHAPE.test(id)) return undefined
        const entry = {
          id, name: typeof provider?.name === 'string' && provider.name ? provider.name.slice(0, 120) : id,
          models: [],
        }
        try {
          const models = await withDeadline(llm.listModels(id), timeoutMs)
          entry.models = (Array.isArray(models) ? models : [])
            .slice(0, MAX_MODELS).map(catalogModel).filter(Boolean)
        } catch (error) {
          entry.error = error instanceof BridgeError ? error.code : 'unavailable'
        }
        return entry
      }))
    return {
      available: true, providers: entries.filter(Boolean),
      selection: selection || null, fetchedAt: Date.now(),
    }
  }

  return {
    /**
     * @param refresh - drop the cached snapshot first (the panel refresh button).
     * @returns the catalog; never rejects.
     */
    async read({ refresh = false } = {}) {
      if (refresh) {
        // A refresh supersedes an in-flight read: the old result must neither be
        // returned nor re-cached, or the button would show the pre-refresh list.
        generation += 1
        cached = undefined
      }
      if (cached && Date.now() - cached.at < ttl) return cached.value
      const current = generation
      if (inflight && inflightGeneration === current) return inflight
      inflightGeneration = current
      inflight = load()
        .catch(() => ({ available: false, reason: 'catalog_unavailable', providers: [], selection: null }))
        .then(value => {
          if (current === generation) cached = { at: Date.now(), value }
          return value
        })
        .finally(() => {
          if (current === generation && inflightGeneration === current) inflight = undefined
        })
      return inflight
    },
  }
}

function bearer(request) {
  const header = request.headers?.authorization
  if (typeof header !== 'string' || !header.toLowerCase().startsWith('bearer ')) return ''
  return header.slice(7).trim()
}

function sameToken(expected, actual) {
  const a = Buffer.from(expected, 'utf8')
  const b = Buffer.from(actual, 'utf8')
  return a.length === b.length && timingSafeEqual(a, b)
}

function readBody(request) {
  return new Promise((resolve, reject) => {
    const chunks = []
    let bytes = 0
    request.on('data', chunk => {
      bytes += chunk.length
      if (bytes > MAX_BODY) {
        reject(new BridgeError('body_too_large'))
        request.destroy()
        return
      }
      chunks.push(chunk)
    })
    request.on('end', () => {
      try {
        resolve(JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}'))
      } catch {
        reject(new BridgeError('invalid_json'))
      }
    })
    request.on('error', () => reject(new BridgeError('invalid_request')))
  })
}

/**
 * Serve one loopback bridge for this plugin lifetime.
 * @param ctx - plugin context; `llm` and `agentDefaultModel` are read per request.
 * @param options.load - async loader returning `{ createUserMessage, BlockAssembler }`.
 */
export function createLlmBridge(ctx, options = {}) {
  const token = randomBytes(32).toString('hex')
  const lifetime = new AbortController()
  const catalog = createModelCatalog(ctx, options.catalog || {})
  let active = 0
  let closed = false

  async function harness() {
    if (typeof options.load !== 'function') throw new BridgeError('no_llm_service')
    try {
      return await options.load()
    } catch {
      throw new BridgeError('no_llm_service')
    }
  }

  async function complete(payload, signal) {
    const messages = Array.isArray(payload?.messages) ? payload.messages : []
    const turns = messages
      .filter(item => item && typeof item === 'object')
      .map(item => ({ role: String(item.role || 'user'), content: String(item.content ?? '') }))
      .filter(item => item.content.length > 0)
    if (turns.length === 0) throw new BridgeError('empty_request')
    const llm = ctx.get('llm')
    if (!llm || typeof llm.prepareCall !== 'function') throw new BridgeError('no_llm_service')
    const route = readPin(payload) || describeSelection(ctx)
    if (!route) throw new BridgeError('no_model_selected')

    const { createUserMessage, BlockAssembler } = await harness()
    const system = turns.filter(item => item.role === 'system').map(item => item.content).join('\n\n')
    const conversation = turns.filter(item => item.role !== 'system').map(item => createUserMessage({
      content: [{ type: 'text', text: item.content }],
      source: { kind: 'user' },
    }))
    if (conversation.length === 0) throw new BridgeError('empty_request')

    const maxTokens = Number.isInteger(payload?.max_tokens) && payload.max_tokens > 0
      ? Math.min(payload.max_tokens, 32000) : undefined
    const config = { provider: route.provider, model: route.model, ...maxTokens === undefined ? {} : { maxTokens } }
    const call = await llm.prepareCall(config, signal)
    const assembler = new BlockAssembler()
    const request = { ...call.config, messages: conversation, ...system ? { system } : {}, signal }
    for await (const chunk of call.stream(request)) assembler.push(chunk)
    const finish = assembler.finish
    if (finish?.kind === 'error') throw new BridgeError(finish.failure?.code || 'model_call_failed')
    if (finish?.kind === 'aborted') throw new BridgeError('aborted')
    const content = assembler.blocks()
      .filter(block => block.type === 'text')
      .map(block => block.text)
      .join('')
    if (!content) throw new BridgeError('empty_result')
    return { content, model: route }
  }

  async function handle(request, response) {
    const reply = (status, body) => {
      if (response.writableEnded) return
      try {
        response.writeHead(status, { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' })
        response.end(JSON.stringify(body))
      } catch {
        response.destroy()
      }
    }
    if (!LOOPBACK.has(request.socket?.remoteAddress || '')) return reply(403, { ok: false, error: 'forbidden' })
    if (closed || lifetime.signal.aborted) return reply(503, { ok: false, error: 'closed' })
    if (!sameToken(token, bearer(request))) return reply(401, { ok: false, error: 'unauthorized' })
    const path = (request.url || '').split('?')[0]
    if (request.method === 'GET' && path === '/status') {
      const route = describeSelection(ctx)
      return reply(200, route
        ? { ok: true, available: true, model: route }
        : { ok: true, available: false, reason: 'no_model_selected' })
    }
    if (request.method === 'GET' && path === '/models') {
      const query = new URLSearchParams((request.url || '').split('?')[1] || '')
      const snapshot = await catalog.read({ refresh: query.get('refresh') === '1' })
      return reply(200, { ok: true, ...snapshot })
    }
    if (request.method !== 'POST' || path !== '/chat') return reply(404, { ok: false, error: 'not_found' })
    if (active >= MAX_CONCURRENCY) return reply(429, { ok: false, error: 'busy' })
    active += 1
    const deadline = AbortSignal.timeout(CALL_TIMEOUT_MS)
    const signal = AbortSignal.any([deadline, lifetime.signal])
    try {
      const payload = await readBody(request)
      const result = await complete(payload, signal)
      reply(200, { ok: true, content: result.content, model: result.model })
    } catch (error) {
      // Surface a harness failure code when it is a safe token, so the runtime
      // can tell a quota refusal from a broken route.
      const harness = typeof error?.code === 'string' && /^[A-Z0-9_]{3,40}$/.test(error.code)
        ? error.code : ''
      const code = error instanceof BridgeError ? error.code
        : harness || (signal.aborted ? 'timeout' : 'model_call_failed')
      reply(200, { ok: false, error: code })
    } finally {
      active -= 1
    }
  }

  const server = createServer((request, response) => {
    handle(request, response).catch(() => { try { response.destroy() } catch {} })
  })
  server.on('clientError', (_error, socket) => { socket.destroy() })

  return {
    /** Bind to an ephemeral loopback port. */
    async listen() {
      await new Promise((resolve, reject) => {
        server.once('error', reject)
        server.listen(0, '127.0.0.1', () => {
          server.off('error', reject)
          resolve()
        })
      })
      const address = server.address()
      return `http://127.0.0.1:${address.port}`
    },
    /** Environment handed to the Python runtime. */
    env(url) {
      const route = describeSelection(ctx)
      return {
        AIMEM_LLM_BRIDGE_URL: url,
        AIMEM_LLM_BRIDGE_TOKEN: token,
        ...route ? { AIMEM_LLM_PROVIDER: route.provider, AIMEM_LLM_MODEL: route.model } : {},
      }
    },
    /** The harness catalog, shared with the owner-only admin surface. */
    catalog,
    close() {
      if (closed) return
      closed = true
      lifetime.abort()
      server.close()
      server.closeAllConnections?.()
    },
    get token() { return token },
  }
}
````

---

## §D 原件三：Python 核心层 diff

来源：`docs/aimem-0.1.26-review/03pythoncore.txt`（131504 字节，2713 行，SHA-256 前 16 位 `0f02dc6bfab585b2`）。用途：14 个文件 diff + 6 个新模块全文（质量分/脱敏/回填/新鲜度）。

````text
# PART 1 — unified diff (old 0.1.23 -> FINAL current), all changed Python files
# Diffs are LF-normalized and always end with a newline; per-file EOL metadata specifies exact target bytes.

====================================================================================================
### FILE: src/aimem/__init__.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/__init__.py
+++ b/src/aimem/__init__.py
@@ -1,3 +1,3 @@
 """aimem: AI 个人记忆台账。SQLite 是唯一权威事实源，图谱只是可重建的派生索引。"""
 
-__version__ = "0.1.22"
+__version__ = "0.1.26"

====================================================================================================
### FILE: src/aimem/config.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/config.py
+++ b/src/aimem/config.py
@@ -1,10 +1,9 @@
 """配置：默认 ~/.aimem，AIMEM_HOME 可覆盖；config.json 简单可读。
 
-LLM 配置走“DSH 供应商注册表”（通用，不绑死供应商）：
-- llm.provider 填 DSH 里的 provider 名（如 dnova / nova / openrouter），
-  运行时从 ~/.dsh 配置解析 baseURL / key / model，key 不落 aimem 配置；
-- 显式 llm.base_url + llm.api_key 优先（无 DSH 环境的机器直连）；
-- DSH 挂载 MCP 时经 env AIMEM_LLM_PROVIDER / AIMEM_LLM_MODEL 注入，优先级最高。
+LLM 模型来自 DSH 的模型目录：llm.provider / llm.model 是可选的 pin（两个都有才
+生效），不写就跟随 DSH 当前选择。插件用宿主 ctx.llm 调用，aimem 只保存“要不要
+消化 / 允许哪些来源外发”这类偏好；auto_promote_threshold 只是核心/CLI 的配置文件项，
+面板和 MCP 不再暴露。base_url / api_key 永不允许，旧配置里的这两个键会被清除。
 """
 from __future__ import annotations
 
@@ -33,7 +32,7 @@
     home: Path = field(default_factory=default_home)
     db_path: Path = None  # type: ignore[assignment]
     tokenizer: str = "auto"                # auto -> jieba 可用则用，否则 bigram
-    auto_promote_threshold: float = 0.0    # 0 = 全自动生效（社区实践；要人审闸门就调高）
+    auto_promote_threshold: float = 0.0    # 0 = 全自动生效；仅配置文件/CLI，面板不再写
     email_auto_promote: bool = True
     max_body_chars: int = 8000
     sources: dict = field(default_factory=lambda: {
@@ -62,10 +61,6 @@
     })
     llm: dict = field(default_factory=lambda: {
         "enabled": False,
-        "provider": "",            # DSH provider 名，如 "dnova"；或显式 base_url+api_key
-        "base_url": "",
-        "api_key": "",
-        "model": "",
         "timeout_s": 90,
         "max_batch_chars": 6000,
         "allowed_sources": [],     # 仅明确列出的采集源可发送给抽取模型
@@ -74,8 +69,8 @@
             "enabled": True,
             "exclude_sources": ["email_outlook", "generic_xlsx"],
         },
-        # 实体/关系抽取（封闭本体）。provider/model 留空则跟随上面的 llm.provider/model。
-        "extract_kg": {"enabled": True, "provider": "", "model": ""},
+        # 实体/关系抽取（封闭本体）。模型同样来自 DSH 目录，不单独指定端点。
+        "extract_kg": {"enabled": True},
     })
     preferences: dict = field(default_factory=lambda: {
         "enabled": True,             # 关闭后不生成偏好快照、不注入会话
@@ -91,6 +86,13 @@
         "daily": True,
     })
     decisions: dict = field(default_factory=lambda: {"projects": {}})
+    # 无人工评审：自动裁决策略（质量分阈值 + 弱记忆 TTL）。见 promote_policy.py
+    quality: dict = field(default_factory=lambda: {
+        "promote_at": 0.68,
+        "weak_at": 0.50,
+        "weak_ttl_days": 30,
+        "reject_noise": True,
+    })
     graph_business_relations: bool = True
     retention_days: int = 0          # evidence 保留天数；0 = 不清理（默认只 dry-run 报告）
 
@@ -134,6 +136,7 @@
             "retention_days": self.retention_days,
             "graph_business_relations": self.graph_business_relations,
             "decisions": self.decisions,
+            "quality": self.quality,
         }
         (self.home / "config.json").write_text(
             json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")

====================================================================================================
### FILE: src/aimem/db.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/db.py
+++ b/src/aimem/db.py
@@ -3,13 +3,23 @@
 v2（0.1.1）新增：memory.batch_id / extractor_version（批次纠错）、
 entity_alias（实体归一）、conflict（矛盾挂起）、llm_extract_state（防重）、
 memory_embedding / query_cache（语义召回）。旧库 init_db 时自动迁移。
+v5（0.1.27）新增：memory.quality / quality_at / decay_at（自动裁决与 TTL）、
+review_decision（无人工评审的裁决审计）。全部为 ADD COLUMN / CREATE TABLE，
+不重建 memory 表，不破坏既有 CHECK 与索引。
 """
 from __future__ import annotations
 
 import sqlite3
 from pathlib import Path
 
-SCHEMA_VERSION = "4"
+SCHEMA_VERSION = "5"
+
+# 自动裁决新增列（幂等 ADD COLUMN；旧库在 init_db 时补齐）
+_MEMORY_EXTRA_COLUMNS = (
+    ("quality", "REAL"),
+    ("quality_at", "TEXT"),
+    ("decay_at", "TEXT"),
+)
 
 DDL = """
 CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
@@ -40,6 +50,16 @@
 CREATE UNIQUE INDEX IF NOT EXISTS idx_memory_fact ON memory(subject, predicate, value, scope);
 CREATE INDEX IF NOT EXISTS idx_memory_batch ON memory(batch_id);
 
+CREATE TABLE IF NOT EXISTS review_decision (
+  memory_id  TEXT PRIMARY KEY,
+  action     TEXT NOT NULL CHECK (action IN ('promote','weak','reject','expire')),
+  quality    REAL,
+  reason     TEXT,
+  policy_ver TEXT NOT NULL,
+  decided_at TEXT NOT NULL
+);
+CREATE INDEX IF NOT EXISTS idx_review_decision_action ON review_decision(action, decided_at);
+
 CREATE TABLE IF NOT EXISTS evidence (
   evidence_id  TEXT PRIMARY KEY,
   kind         TEXT NOT NULL,
@@ -189,14 +209,20 @@
 
 
 def _migrate(conn: sqlite3.Connection) -> None:
-    """v1 -> v2：给已存在的 memory 表补列（幂等）。"""
+    """v1 -> v2 / v4 -> v5：给已存在的 memory 表补列（幂等）。"""
     try:
         cols = {r[1] for r in conn.execute("PRAGMA table_info(memory)")}
         for col in ("batch_id", "extractor_version"):
             if col not in cols:
                 conn.execute("ALTER TABLE memory ADD COLUMN %s TEXT" % col)
+        # v5：自动裁决列。ADD COLUMN 不重建表，不触碰既有 CHECK。
+        for col, typ in _MEMORY_EXTRA_COLUMNS:
+            if col not in cols:
+                conn.execute("ALTER TABLE memory ADD COLUMN %s %s" % (col, typ))
     except Exception:
-        pass
+        # 表不存在（全新库）时无-op；其它错误不得静默——交给上层 init_db 暴露。
+        if conn.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='memory'").fetchone():
+            raise
 
 
 def init_db(conn: sqlite3.Connection) -> None:

====================================================================================================
### FILE: src/aimem/ledger.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/ledger.py
+++ b/src/aimem/ledger.py
@@ -12,6 +12,7 @@
 import sqlite3
 
 from .db import fts_delete, fts_insert
+from .redact import redact
 from .util import clip, now_iso, stable_id
 
 _VALID_STATUS = ("candidate", "active", "superseded", "retracted", "rejected")
@@ -33,10 +34,12 @@
     def add_evidence(self, *, kind, source_type, source_id, locator="", speaker="",
                      ts="", excerpt="", content_hash="") -> str:
         eid = stable_id("ev", source_type, source_id, locator, content_hash or clip(excerpt, 64))
+        # 凭据脱敏：证据落库即不可还原。指纹仍用原文 content_hash，保持幂等。
+        excerpt = clip(redact(excerpt), 600)
         cur = self.conn.execute(
             "INSERT OR IGNORE INTO evidence(evidence_id, kind, source_type, source_id, locator,"
             " speaker, ts, excerpt, content_hash, created_at) VALUES(?,?,?,?,?,?,?,?,?,?)",
-            (eid, kind, source_type, source_id, locator, speaker, ts, clip(excerpt, 600),
+            (eid, kind, source_type, source_id, locator, speaker, ts, excerpt,
              content_hash, now_iso()),
         )
         if cur.rowcount and excerpt:   # 证据全文索引（原始归档层可检索）
@@ -58,7 +61,8 @@
                    status="candidate", confidence=0.5, source_type, source_id=None,
                    evidence_id=None, note=None, batch_id=None, extractor_version=None, commit=True):
         """返回 (memory_id, inserted, status)。同事实重复写入幂等；撤回后不复活。"""
-        value = clip(value, 300)
+        # 凭据脱敏在确定性 ID 之前：同一凭据始终落到同一个 <REDACTED:xxxx> 标签。
+        value = clip(redact(value), 300)
         mid = stable_id("mem", subject, predicate, value, scope)
         now = now_iso()
         row = self.conn.execute("SELECT * FROM memory WHERE memory_id=?", (mid,)).fetchone()

====================================================================================================
### FILE: src/aimem/llm.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/llm.py
+++ b/src/aimem/llm.py
@@ -1,13 +1,14 @@
-"""LLM 调用层（仅用于提取与查询扩展）：OpenAI 兼容 chat/completions，零第三方依赖。
-
-配置解析（通用，不绑死供应商；优先级从高到低）：
-1) 环境变量 AIMEM_LLM_BASE_URL / AIMEM_LLM_API_KEY / AIMEM_LLM_MODEL / AIMEM_LLM_PROVIDER
-   -- DSH 挂载 MCP 时经 cordis.patch.yml 的 env 注入，换模型只改 DSH 配置；
-2) ~/.aimem/config.json 的 llm.base_url / llm.api_key（显式直连）；
-3) llm.provider（或 env AIMEM_LLM_PROVIDER）-> 读 DeepSeek Harness 供应商注册表：
-   ~/.dsh/profiles/*/cordis.patch.yml 与 ~/.dsh/*.yml 的 provider 块
-   （baseURL / apiKeyEnv / models）+ ~/.dsh/.credentials.yaml 的 key 值。
-   key 只在内存中使用，不写进 aimem 配置。
+"""LLM 调用层（仅用于提取、查询扩展与初筛）：零第三方依赖。
+
+模型归属 DSH，aimem 只保存一个可选的 provider/model 路由名，绝无端点或密钥：
+1) 桥（首选）：DSH 插件在宿主进程里起一个 127.0.0.1 回环服务，用宿主自己的
+   ctx.llm 调模型。配置里 pin 了 provider/model 就每次请求带上它；没 pin 就由宿主
+   实时读 DSH 的模型选择。子进程只拿到本次启动的 URL 与随机 token
+   （AIMEM_LLM_BRIDGE_URL / AIMEM_LLM_BRIDGE_TOKEN），鉴权、路由、重试、配额全在
+   DSH 侧。
+2) 直连（仅在无桥的 CLI/测试环境）：env AIMEM_LLM_BASE_URL / AIMEM_LLM_API_KEY /
+   AIMEM_LLM_MODEL；或 env AIMEM_LLM_PROVIDER -> 读 DSH provider 注册表取地址与
+   apiKeyEnv（~/.dsh 的 yml + .credentials.yaml），key 只在内存中使用。
 
 任何失败抛 LLMError，调用方必须降级，规则管道不受影响。
 """
@@ -25,15 +26,85 @@
 
 
 _CACHE: dict = {}
+# 最近一次“跟随模式”桥响应用的真实模型（比进程启动时的 env 更准）。
+_LIVE: dict = {"provider": "", "model": ""}
+# 路由名必须同时满足桥与配置写入端的形状，否则不当作 pin（避免静默降级）。
+_ROUTE_PROVIDER = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$")
+_ROUTE_MODEL = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._:/@+-]{0,159}$")
 FENCE = chr(96) * 3
+
+
+def valid_route(provider, model) -> bool:
+    """两个非空字符串且形状合法，才是一个能下发的 provider/model pin。"""
+    if not isinstance(provider, str) or not isinstance(model, str):
+        return False
+    return bool(_ROUTE_PROVIDER.match(provider.strip())) and bool(_ROUTE_MODEL.match(model.strip()))
 
 
 def clear_cache() -> None:
     _CACHE.clear()
+    _LIVE["provider"] = _LIVE["model"] = ""
 
 
 def _dsh_home() -> Path:
-    return Path.home() / ".dsh"
+    # A portable Harness keeps its profile outside the user home.
+    return Path(os.environ.get("DSH_HOME") or Path.home() / ".dsh")
+
+
+def _bridge(env=None) -> dict:
+    """本次进程的模型桥描述；没有桥返回空 dict。只认回环地址。"""
+    env = os.environ if env is None else env
+    url = (env.get("AIMEM_LLM_BRIDGE_URL") or "").strip().rstrip("/")
+    token = (env.get("AIMEM_LLM_BRIDGE_TOKEN") or "").strip()
+    if not url or not token:
+        return {}
+    if not (url.startswith("http://127.0.0.1:") or url.startswith("http://localhost:")):
+        return {}
+    return {"url": url, "token": token,
+            "provider": (env.get("AIMEM_LLM_PROVIDER") or "").strip(),
+            "model": (env.get("AIMEM_LLM_MODEL") or "").strip()}
+
+
+def _bridge_chat(ep: dict, messages: list, *, max_tokens: int,
+                 temperature: float, timeout_s: int) -> str:
+    """把一次补全转给宿主桥；有 pin 用 pin，否则宿主用当前 DSH 模型作答。"""
+    payload = {
+        "messages": [{"role": str(m.get("role") or "user"),
+                      "content": str(m.get("content") or "")} for m in messages],
+        "max_tokens": int(max_tokens),
+        "temperature": float(temperature),
+    }
+    # 只有配置里的 pin 才随请求下发；跟随模式不带，DSH 中途换模型下一次就生效。
+    if ep.get("pinned") and ep.get("provider") and ep.get("model"):
+        payload["model"] = {"provider": ep["provider"], "model": ep["model"]}
+    req = urllib.request.Request(
+        ep["base_url"] + "/chat",
+        data=json.dumps(payload, ensure_ascii=False).encode("utf-8"),
+        headers={"Content-Type": "application/json",
+                 "Authorization": "Bearer " + ep["api_key"]},
+        method="POST")
+    try:
+        with urllib.request.urlopen(req, timeout=max(5, int(timeout_s))) as resp:
+            data = json.loads(resp.read().decode("utf-8", errors="replace"))
+    except Exception as e:
+        raise LLMError("bridge_unavailable: %s" % str(e)[:200])
+    if not isinstance(data, dict) or data.get("ok") is not True:
+        code = str((data or {}).get("error") or "") if isinstance(data, dict) else ""
+        raise LLMError("model_call_failed: %s" % (code[:120] or "no_result"))
+    actual = data.get("model")
+    if isinstance(actual, dict):
+        if actual.get("provider"):
+            ep["provider"] = str(actual["provider"])
+        if actual.get("model"):
+            ep["model"] = str(actual["model"])
+        # A pinned answer must not become the fallback route for later follow-mode calls.
+        if not ep.get("pinned"):
+            if actual.get("provider"):
+                _LIVE["provider"] = str(actual["provider"])
+            if actual.get("model"):
+                _LIVE["model"] = str(actual["model"])
+    return str(data.get("content") or "")
+
 
 
 def scan_provider_blocks(text: str) -> dict:
@@ -120,19 +191,43 @@
 def resolve(llm_cfg: dict, *, provider: str = None, model: str = None) -> dict:
     """解析出 {base_url, api_key, model}；解析不了抛 LLMError。结果带缓存。
 
-    provider/model 是单次调用的显式覆盖（“这次换别的模型”），优先级高于环境
-    变量与配置；只覆盖本次调用，不写回任何配置。
+    有模型桥时只用桥。provider/model 的优先级：本次调用的 want > 配置里的 pin >
+    最近一次桥响应的真实模型 > 进程启动时的 env 默认值；只有 pin（want 或配置）
+    才标记 pinned，由 _bridge_chat 随请求下发。无桥时才走直连环境变量或 DSH
+    provider 注册表。
     """
     llm_cfg = llm_cfg or {}
     env = os.environ
     want_provider = (provider or "").strip()
     want_model = (model or "").strip()
+    bridge = _bridge(env)
     ck = (llm_cfg.get("provider"), llm_cfg.get("base_url"), llm_cfg.get("api_key"),
           llm_cfg.get("model"), want_provider, want_model,
           env.get("AIMEM_LLM_PROVIDER"), env.get("AIMEM_LLM_BASE_URL"),
-          env.get("AIMEM_LLM_API_KEY"), env.get("AIMEM_LLM_MODEL"))
+          env.get("AIMEM_LLM_API_KEY"), env.get("AIMEM_LLM_MODEL"),
+          bridge.get("url"), bridge.get("token"))
     if ck in _CACHE:
         return _CACHE[ck]
+
+    if bridge:
+        want_route = (want_provider and want_model)
+        cfg_provider = str(llm_cfg.get("provider") or "").strip()
+        cfg_model = str(llm_cfg.get("model") or "").strip()
+        cfg_route = bool(cfg_provider and cfg_model and valid_route(cfg_provider, cfg_model))
+        if want_route and not valid_route(want_provider, want_model):
+            raise LLMError("invalid_model: provider/model 路由名不合法")
+        if want_route:
+            route = {"provider": want_provider.strip(), "model": want_model.strip()}
+        elif cfg_route:
+            route = {"provider": cfg_provider, "model": cfg_model}
+        else:
+            route = None
+        out = {"bridge": True, "base_url": bridge["url"], "api_key": bridge["token"],
+               "provider": route["provider"] if route else (_LIVE["provider"] or bridge["provider"]),
+               "model": route["model"] if route else (_LIVE["model"] or bridge["model"] or "dsh"),
+               "pinned": bool(route)}
+        _CACHE[ck] = out
+        return out
 
     if want_provider:
         # 显式 provider 压过 env/config 的 base_url+key：仍走 DSH 注册表取地址与
@@ -173,10 +268,72 @@
     return out
 
 
+def bridge_status(timeout_s: int = 3) -> dict:
+    """桥的健康状态与宿主当前模型；没有桥返回 {}。只读，不触发模型调用。"""
+    ep = _bridge()
+    if not ep:
+        return {}
+    req = urllib.request.Request(
+        ep["url"] + "/status",
+        headers={"Authorization": "Bearer " + ep["token"]}, method="GET")
+    try:
+        with urllib.request.urlopen(req, timeout=max(2, int(timeout_s))) as resp:
+            data = json.loads(resp.read().decode("utf-8", errors="replace"))
+    except Exception:
+        return {"available": False, "reason": "unreachable"}
+    if not isinstance(data, dict) or data.get("ok") is not True:
+        return {"available": False, "reason": "rejected"}
+    model = data.get("model") if isinstance(data.get("model"), dict) else {}
+    return {"available": True,
+            "provider": str(model.get("provider") or ""),
+            "model": str(model.get("model") or ""),
+            "reason": str(data.get("reason") or "")}
+
+
+def bridge_models(timeout_s: int = 5) -> dict:
+    """宿主目录里的 provider/model 清单（只读，不触发模型调用）；没有桥返回 {}。"""
+    ep = _bridge()
+    if not ep:
+        return {}
+    req = urllib.request.Request(
+        ep["url"] + "/models",
+        headers={"Authorization": "Bearer " + ep["token"]}, method="GET")
+    try:
+        with urllib.request.urlopen(req, timeout=max(2, int(timeout_s))) as resp:
+            data = json.loads(resp.read().decode("utf-8", errors="replace"))
+    except Exception:
+        return {"available": False, "reason": "unreachable"}
+    if not isinstance(data, dict) or data.get("ok") is not True:
+        return {"available": False, "reason": "rejected"}
+    out = {"available": bool(data.get("available")),
+           "providers": data.get("providers") if isinstance(data.get("providers"), list) else [],
+           "selection": data.get("selection") if isinstance(data.get("selection"), dict) else {}}
+    if data.get("reason"):
+        out["reason"] = str(data["reason"])
+    return out
+
+
+def model_tag(llm_cfg: dict, *, provider: str = None, model: str = None) -> str:
+    """本次调用会用的模型标识（"provider/model"），用于证据溯源与去重哈希。"""
+    try:
+        ep = resolve(llm_cfg) if provider is None and model is None \
+            else resolve(llm_cfg, provider=provider, model=model)
+    except LLMError:
+        return ""
+    name = str(ep.get("model") or "").strip()
+    route = str(ep.get("provider") or "").strip()
+    if route and name:
+        return route + "/" + name
+    return name or route or ""
+
+
 def chat(llm_cfg: dict, messages: list, *, max_tokens: int = 2000,
          temperature: float = 0.2, timeout_s: int = 90,
          provider: str = None, model: str = None) -> str:
     ep = resolve(llm_cfg, provider=provider, model=model)
+    if ep.get("bridge"):
+        return _bridge_chat(ep, messages, max_tokens=max_tokens,
+                            temperature=temperature, timeout_s=timeout_s)
     body = {"model": ep["model"], "messages": messages,
             "max_tokens": int(max_tokens), "temperature": float(temperature)}
     req = urllib.request.Request(

====================================================================================================
### FILE: src/aimem/llm_extract.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/llm_extract.py
+++ b/src/aimem/llm_extract.py
@@ -41,28 +41,23 @@
 
 
 def state_hash(cfg, body: str) -> str:
-    llm_cfg = cfg.llm or {}
-    tag = "%s|%s|%s" % (llm_cfg.get("provider") or llm_cfg.get("base_url") or "",
-                        llm_cfg.get("model") or "", llm_cfg.get("api_key") or "")
-    return content_hash(tag + "\n" + body)
+    from . import llm
+    return content_hash(llm.model_tag(cfg.llm or {}) + "\n" + body)
 
 
-def call(cfg, body: str, *, provider: str = None, model: str = None):
-    """HTTP 调用（并发段）。返回 (model_tag, raw_output)；失败抛 LLMError。
+def call(cfg, body: str):
+    """模型调用（并发段）。返回 (model_tag, raw_output)；失败抛 LLMError。
 
-    provider/model 是单次调用的显式覆盖（"这次换别的模型"），不写回配置。
+    模型由配置的 pin 或 DSH 当前选择决定，这里不做任何 per-call 覆盖。
     """
     from . import llm
     llm_cfg = cfg.llm or {}
-    # 只有真的覆盖时才带 kwargs：不带覆盖的调用保持老签名（桩/旧后端可替换）。
-    opts = {"provider": provider, "model": model} if (provider or model) else {}
     out = llm.chat(llm_cfg, [
         {"role": "system", "content": PROMPT},
         {"role": "user", "content": body},
     ], max_tokens=int(llm_cfg.get("max_tokens") or 2000),
-       timeout_s=int(llm_cfg.get("timeout_s") or 90), **opts)
-    model_tag = llm.resolve(llm_cfg, **opts)["model"]
-    return model_tag, out
+       timeout_s=int(llm_cfg.get("timeout_s") or 90))
+    return llm.model_tag(llm_cfg), out
 
 
 def ingest(cfg, store, *, body, raw_out, model_tag, h, key, project, scope,

====================================================================================================
### FILE: src/aimem/kg_extract.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/kg_extract.py
+++ b/src/aimem/kg_extract.py
@@ -64,31 +64,22 @@
     return body if len(body.strip()) >= 40 else ""
 
 
-def state_hash(cfg, body: str, *, provider: str = "", model: str = "") -> str:
-    llm_cfg = cfg.llm or {}
-    kg = _kg_cfg(cfg)
-    tag = "|".join([kg.get("provider") or provider or llm_cfg.get("provider")
-                    or llm_cfg.get("base_url") or "",
-                    kg.get("model") or model or llm_cfg.get("model") or "",
-                    llm_cfg.get("api_key") or "", "kg-v%s" % PROMPT_VERSION])
+def state_hash(cfg, body: str) -> str:
+    from . import llm
+    tag = "|".join([llm.model_tag(cfg.llm or {}), "kg-v%s" % PROMPT_VERSION])
     return content_hash(tag + "\n" + body)
 
 
-def call(cfg, body: str, *, provider: str = "", model: str = ""):
-    """HTTP 调用（并发段）。返回 (model_tag, raw_output)；失败抛 LLMError。"""
+def call(cfg, body: str):
+    """模型调用（并发段）。返回 (model_tag, raw_output)；失败抛 LLMError。"""
     from . import llm
-    kg = _kg_cfg(cfg)
     llm_cfg = cfg.llm or {}
-    want_provider = kg.get("provider") or provider or ""
-    want_model = kg.get("model") or model or ""
-    opts = ({"provider": want_provider, "model": want_model}
-            if (want_provider or want_model) else {})
     out = llm.chat(llm_cfg, [
         {"role": "system", "content": PROMPT},
         {"role": "user", "content": body},
     ], max_tokens=int(llm_cfg.get("max_tokens") or 2000),
-       timeout_s=int(llm_cfg.get("timeout_s") or 90), **opts)
-    return llm.resolve(llm_cfg, **opts)["model"], out
+       timeout_s=int(llm_cfg.get("timeout_s") or 90))
+    return llm.model_tag(llm_cfg), out
 
 
 def _evidence(store, key, quote, model_tag) -> str:

====================================================================================================
### FILE: plugin_runtime.py
====================================================================================================
# EOL: old=CRLF new=LF; old_final_newline=True new_final_newline=True
--- a/plugin_runtime.py
+++ b/plugin_runtime.py
@@ -5,7 +5,10 @@
 
 warnings.filterwarnings("ignore", category=SyntaxWarning, message=r"invalid escape sequence")
 
+import json
 import os
+import re
+import sqlite3
 import sys
 from pathlib import Path
 
@@ -27,21 +30,73 @@
 from aimem.mcp_server import Api, _ensure_utf8, build_server
 from aimem.sync_lock import SyncBusy, sync_lock
 
+# 启动即冻结关键模块内容指纹（R-EMAIL-10）：此后磁盘代码再被修改，
+# status 会报 stale_runtime=true 提示重启。必须在任何业务调用之前。
+from aimem import runtime_freshness as _freshness
+_freshness.memory_fingerprint()
+
 def load_local() -> tuple[Config, bool]:
     cfg = Config.load()
-    prepared = (cfg.home / "config.json").is_file()
+    # A config.json written only for LLM settings is not a source authorization.
+    try:
+        raw = json.loads((cfg.home / "config.json").read_text(encoding="utf-8"))
+    except Exception:
+        raw = {}
+    prepared = isinstance(raw, dict) and isinstance(raw.get("sources"), dict)
     if not prepared:
         cfg.sources = {"dsh": str(Path(os.environ.get("DSH_HOME") or Path.home() / ".dsh") / "sessions")}
     # The legacy CLI setting is not a plugin sync grant. This override is
     # in-memory only; only an authorized, explicit sync_now call can enable it.
     cfg.email = {**cfg.email, "sync_enabled": False, "scoped_folders": _local_outlook_grant(cfg.email)}
-    # Extraction uses whatever the user configured for this home (llm.provider/model
-    # resolved through the DSH registry, key kept in memory). Never persist the
-    # runtime-only overrides below; never expand queries against a remote service.
+    _materialize_history_window(cfg)
+    # The model follows the harness selection (host ctx.llm bridge); the plugin
+    # stores only digest preferences. Never persist the runtime-only overrides
+    # below; never expand queries against a remote service.
     cfg.llm = {**cfg.llm}
     cfg.embedding = {"enabled": True, "provider": "local-bge",
                      "allow_remote_query_expansion": False}
     return cfg, prepared
+
+
+HISTORY_DAYS_KEY = "plugin_outlook_recent_days"
+HISTORY_FROM_KEY = "plugin_outlook_history_from"
+
+
+def _materialize_history_window(cfg) -> None:
+    """把"最近 N 天"一次性物化成绝对 UTC 起点，写回 config.json。
+
+    没有这一步，"N 天"是滑动窗口，水位 covered_to 永远追不上 now，
+    增量同步就退化成每次全量重扫。只写一次，之后水位自己向前推进。
+    """
+    email = cfg.email or {}
+    if HISTORY_FROM_KEY in email:
+        return
+    days = email.get(HISTORY_DAYS_KEY)
+    if not isinstance(days, (int, float)) or isinstance(days, bool):
+        return
+    from datetime import datetime, timedelta, timezone
+
+    floor = (datetime.now(timezone.utc) - timedelta(days=max(1, int(days))))
+    floor = floor.replace(second=0, microsecond=0)
+    try:
+        from aimem.config import Config as _C
+        fresh = _C.load()
+        if HISTORY_FROM_KEY in fresh.email:
+            cfg.email[HISTORY_FROM_KEY] = fresh.email[HISTORY_FROM_KEY]
+            return
+        fresh.email[HISTORY_FROM_KEY] = floor.isoformat()
+        with writer_lock(fresh.home):
+            doc = json.loads((fresh.home / "config.json").read_text(encoding="utf-8"))
+            if HISTORY_FROM_KEY not in (doc.get("email") or {}):
+                doc.setdefault("email", {})[HISTORY_FROM_KEY] = floor.isoformat()
+                (fresh.home / "config.json").write_text(
+                    json.dumps(doc, ensure_ascii=False, indent=2) + chr(10),
+                    encoding="utf-8")
+        cfg.email[HISTORY_FROM_KEY] = floor.isoformat()
+        cfg.email["window_materialized_at"] = floor.isoformat()
+    except Exception as exc:  # 物化失败不能阻断同步，但必须可见
+        print("aimem outlook window materialization skipped: %s" % type(exc).__name__,
+              file=sys.stderr)
 
 
 @contextmanager
@@ -98,7 +153,7 @@
                 "note": "This does not enable Outlook sync, delete existing data or schedule sync."}
 
 
-def sync_now(provider: str = "", model: str = "", *, include_outlook: bool = False) -> dict:
+def sync_now(*, include_outlook: bool = False) -> dict:
     cfg, _ = load_local()
     try:
         with sync_lock(cfg.db_path):
@@ -112,12 +167,12 @@
                     return {"status": "not_configured", "outcome": "not_started",
                             "outlook": {"status": "disabled", "reason": "outlook_access_not_granted"}}
                 latest.email["sync_enabled"] = True
-            return _sync_and_record(latest, provider=provider, model=model)
+            return _sync_and_record(latest)
     except SyncBusy:
         return {"status": "busy", "outcome": "not_started", "retry_after_ms": 3000}
 
 
-def _sync_and_record(cfg, *, provider: str = "", model: str = ""):
+def _sync_and_record(cfg):
     from aimem.scheduler import refresh_local_index, sync
     from aimem.util import now_iso
     from sync_receipt import record
@@ -125,15 +180,22 @@
     # The caller holds the database lock through receipt commit.
     report = {"status": "failed", "phase": "ingest", "started_at": now_iso()}
     try:
-        s = sync(cfg, provider=provider, model=model)
+        s = sync(cfg)
         report["sources"] = {name: {k: val for k, val in result.items()
             if k in ("status", "files", "parsed", "skipped", "errors", "inserted", "decisions")}
             for name, result in s["sources"].items()}
+        # 回填批次的计数与摘要必须完整透传（R-EMAIL-10）：只报 new/seen 时
+        # 用户看不到进度（windows_*）、失败原因（failures/error_detail）与
+        # 剩余工作量（remaining_days/est_rounds_remaining）。白名单仍是隐私边界：
+        # 这些字段全部是计数、区间与截断摘要，不含邮件正文与本机绝对路径。
         report["outlook"] = {k: val for k, val in s.get("email", {}).items()
                              if k in ("status", "new", "seen", "skipped_non_mail", "errors", "error_type",
-                                      "decisions", "folders", "folders_failed", "folders_pending", "batches_completed",
-                                      "recheck_folders_pending", "recheck_batches_completed", "recheck_errors",
-                                      "dense_windows", "folders_identity_changed", "folders_binding_invalid")}
+                                      "error_detail", "decisions", "folders", "folders_failed", "folders_pending",
+                                      "batches_completed", "recheck_folders_pending", "recheck_batches_completed",
+                                      "recheck_errors", "dense_windows", "folders_identity_changed",
+                                      "folders_binding_invalid", "ingest_errors", "windows_total", "windows_done",
+                                      "windows_failed", "deferred", "caught_up", "remaining_days",
+                                      "est_rounds_remaining", "aborted", "wall_ms", "failures")}
         report["dreaming"] = s["dreaming"]
         # Model extraction is opt-in through config; report counters, never text.
         if s.get("llm"):
@@ -624,7 +686,14 @@
         counts = self.store.counts()
         folders = self._outlook_folders()
         snap = preferences.load(self.cfg)
-        return {"counts": counts, "maintenance": read(self.conn), "plugin": {
+        # 运行时新鲜度（R-EMAIL-10）：长驻进程内存指纹 vs 当前磁盘指纹。
+        freshness = {}
+        try:
+            from aimem import runtime_freshness
+            freshness = runtime_freshness.freshness(self.conn)
+        except Exception as exc:
+            freshness = {"stale_runtime": None, "freshness_error": str(exc)[:120]}
+        return {"counts": counts, "maintenance": read(self.conn), **freshness, "plugin": {
                 "configured": prepared, "sources": sorted(self.cfg.sources),
                 "outlook_sync": False, "outlook_sync_mode": "explicit_per_run",
                 "outlook_access": _outlook_access(self.cfg.email),
@@ -634,6 +703,7 @@
                 "memory_graph_tool": "evidence_only",
                 "preferences": {"enabled": bool((self.cfg.preferences or {}).get("enabled", True)),
                                 "injected": bool(snap.get("text"))},
+                "llm": _digest_prefs(self.cfg),
                 "scheduling": "Harness Regular + passive daily sync"}}
 
     def _can_embed(self) -> bool:
@@ -850,6 +920,274 @@
         return out
 
 
+ADMIN_SOURCES = (
+    "dsh", "claude_code", "codex", "kiro", "qoder", "qoder_cn",
+    "vscode_copilot", "metabuddy", "copilot_cli",
+)
+
+
+def _admin_readonly_conn(db_path: Path):
+    """Open the ledger without creating it or taking a write lock."""
+    return sqlite3.connect(db_path.resolve().as_uri() + "?mode=ro", uri=True)
+
+
+def _admin_count(conn, sql: str, params: tuple = ()) -> int:
+    try:
+        row = conn.execute(sql, params).fetchone()
+        return int(row[0]) if row else 0
+    except sqlite3.Error:
+        return 0
+
+
+def _model_label(provider: str, model: str) -> str:
+    return "%s / %s" % (provider, model) if provider and model else (model or provider)
+
+
+def _digest_prefs(cfg) -> dict:
+    """Digest preferences plus the effective and the harness default route; never any credential."""
+    from aimem.llm import bridge_status
+    llm = cfg.llm or {}
+    live = bridge_status()
+    default_provider = str(live.get("provider") or os.environ.get("AIMEM_LLM_PROVIDER") or "").strip()
+    default_model = str(live.get("model") or os.environ.get("AIMEM_LLM_MODEL") or "").strip()
+    pinned_provider = str(llm.get("provider") or "").strip()
+    pinned_model = str(llm.get("model") or "").strip()
+    # A shape-invalid pin can never be sent; report it as follow-mode instead of lying.
+    pinned = bool(pinned_provider and pinned_model
+                  and PROVIDER_SHAPE.match(pinned_provider) and MODEL_SHAPE.match(pinned_model))
+    provider = pinned_provider if pinned else default_provider
+    model = pinned_model if pinned else default_model
+    return {
+        "enabled": llm.get("enabled") is True,
+        "allowed_sources": [x for x in (llm.get("allowed_sources") or []) if isinstance(x, str)],
+        "model": {"provider": provider, "model": model, "label": _model_label(provider, model),
+                  "source": "configured" if pinned else "dsh"},
+        "default": {"provider": default_provider, "model": default_model,
+                    "label": _model_label(default_provider, default_model)},
+        "bridge": {"available": bool(live.get("available")),
+                   "reason": str(live.get("reason") or ("" if live else "not_injected"))},
+    }
+
+
+def admin_status() -> dict:
+    """Read-only panel snapshot: ledger, vectors, mail grant, last run, digest preferences."""
+    cfg = Config.load()
+    home = cfg.home
+    db_path = Path(cfg.db_path)
+    status: dict = {
+        "ok": True, "version": "0.1.26", "home": str(home), "db": db_path.is_file(),
+        "memories": {}, "active": 0, "candidates": 0, "evidence": 0,
+        "embedded_active": 0, "embedding_model": "", "conflicts": 0,
+        "last_success_at": None, "last_attempt_at": None, "last_error": None,
+        "sources": sorted(cfg.sources or {}), "sync_days": int((cfg.email or {}).get("sync_days", 3) or 3),
+        "outlook": {"enabled": False, "folders": 0, "history_from": None},
+        "llm": _digest_prefs(cfg),
+        "embedding": {"provider": "local-bge", "ready": False},
+    }
+    try:
+        email = cfg.email or {}
+        folders = _local_outlook_grant(email)
+        status["outlook"] = {
+            "enabled": _outlook_access(email),
+            "folders": len(folders),
+            "history_from": email.get("plugin_outlook_history_from") or None,
+        }
+        status["sources"] = sorted((cfg.sources or {}).keys())
+    except Exception:
+        pass
+    if not db_path.is_file():
+        return status
+    try:
+        conn = _admin_readonly_conn(db_path)
+        try:
+            if _table_exists(conn, "memory"):
+                for name, count in conn.execute(
+                        "SELECT status, COUNT(*) FROM memory GROUP BY status").fetchall():
+                    status["memories"][str(name)] = int(count)
+                status["active"] = int(status["memories"].get("active", 0))
+                status["candidates"] = int(status["memories"].get("candidate", 0))
+            status["evidence"] = _admin_count(conn, "SELECT COUNT(*) FROM evidence")
+            if _table_exists(conn, "memory_embedding"):
+                status["embedded_active"] = _admin_count(
+                    conn,
+                    "SELECT COUNT(*) FROM memory_embedding e JOIN memory m"
+                    " ON m.memory_id = e.memory_id WHERE m.status='active'")
+                row = conn.execute(
+                    "SELECT model FROM memory_embedding WHERE model IS NOT NULL LIMIT 1").fetchone()
+                if row and row[0]:
+                    status["embedding_model"] = str(row[0])
+            status["conflicts"] = _admin_count(
+                conn, "SELECT COUNT(*) FROM conflict WHERE resolved=0")
+            if _table_exists(conn, "plugin_sync_receipt"):
+                row = conn.execute(
+                    "SELECT last_success_at, last_attempt_at, last_error, latest"
+                    " FROM plugin_sync_receipt WHERE id=1").fetchone()
+                if row:
+                    status["last_success_at"], status["last_attempt_at"], status["last_error"] = row[:3]
+                    # 面板可见的回填进度摘要（R-EMAIL-10）：只取计数与区间，不含正文/路径。
+                    try:
+                        latest = json.loads(row[3]) if row[3] else {}
+                        ol = latest.get("outlook") or {}
+                        if isinstance(ol, dict) and ol.get("status") not in (None, "disabled"):
+                            status["outlook"]["last_run"] = {
+                                k: ol.get(k) for k in (
+                                    "status", "new", "seen", "errors", "ingest_errors",
+                                    "windows_total", "windows_done", "windows_failed",
+                                    "caught_up", "folders_pending", "dense_windows",
+                                    "remaining_days", "est_rounds_remaining", "wall_ms",
+                                    "error_type", "error_detail")
+                                if ol.get(k) is not None}
+                            fails = ol.get("failures")
+                            if isinstance(fails, list) and fails:
+                                status["outlook"]["last_run"]["failures"] = [
+                                    {"folder": f.get("folder"), "kind": f.get("kind"),
+                                     "error": str(f.get("error") or "")[:200]}
+                                    for f in fails[:5] if isinstance(f, dict)]
+                    except Exception:
+                        pass
+            # 运行时新鲜度（R-EMAIL-10）：admin 是独立短命进程，对比「长驻服务启动时
+            # 冻结并落库的指纹」与「当前磁盘指纹」，不一致说明服务跑的是旧代码。
+            try:
+                from aimem import runtime_freshness as _rf
+                disk_fp = _rf.disk_fingerprint()
+                stored = conn.execute(
+                    "SELECT value FROM meta WHERE key='runtime_code_fingerprint'").fetchone() \
+                    if _table_exists(conn, "meta") else None
+                if stored and stored[0]:
+                    status["stale_runtime"] = stored[0] != disk_fp
+                    status["code_fingerprint"] = stored[0][:8]
+                    status["disk_fingerprint"] = disk_fp[:8]
+            except Exception:
+                pass
+            status["embedding"]["ready"] = bool(status["embedding_model"])
+        finally:
+            conn.close()
+    except sqlite3.Error:
+        status["db"] = False
+    return status
+
+
+def _admin_text(value, limit: int):
+    if not isinstance(value, str):
+        return None
+    value = value.strip()
+    if len(value) > limit or any(ord(ch) < 32 or ord(ch) == 127 for ch in value):
+        return None
+    return value
+
+
+def _read_config_data(path: Path) -> dict:
+    if not path.is_file():
+        return {}
+    try:
+        data = json.loads(path.read_text(encoding="utf-8"))
+        return data if isinstance(data, dict) else {}
+    except Exception:
+        return {}
+
+
+def _write_config_data(path: Path, data: dict) -> None:
+    path.parent.mkdir(parents=True, exist_ok=True)
+    tmp = path.with_name(path.name + ".tmp")
+    tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
+    os.replace(tmp, path)
+
+
+ADMIN_LLM_FIELDS = ("enabled", "allowed_sources", "model")
+# Old direct-connect fields are never a pin: only a provider/model route name is.
+LEGACY_LLM_FIELDS = ("base_url", "api_key")
+PROVIDER_SHAPE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$")
+MODEL_SHAPE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._:/@+-]{0,159}$")
+
+
+def _admin_pin(value):
+    """None clears the pin, a {provider, model} dict sets it, anything else is invalid."""
+    if value is None:
+        return True, None
+    if not isinstance(value, dict) or set(value) != {"provider", "model"}:
+        return False, None
+    provider, model = value.get("provider"), value.get("model")
+    if not isinstance(provider, str) or not isinstance(model, str):
+        return False, None
+    provider, model = provider.strip(), model.strip()
+    if not PROVIDER_SHAPE.match(provider) or not MODEL_SHAPE.match(model):
+        return False, None
+    return True, {"provider": provider, "model": model}
+
+
+def admin_set_llm(payload) -> dict:
+    """Patch digest preferences and an optional catalog pin; never an endpoint or key."""
+    if not isinstance(payload, dict) or not payload:
+        return {"ok": False, "error": "invalid_request"}
+    unknown = set(payload) - set(ADMIN_LLM_FIELDS)
+    if unknown:
+        return {"ok": False, "error": "invalid_request", "fields": sorted(unknown)}
+    enabled = payload.get("enabled")
+    if not isinstance(enabled, bool):
+        return {"ok": False, "error": "invalid_request", "field": "enabled"}
+    pin_given = "model" in payload
+    pin_ok, pin = _admin_pin(payload.get("model")) if pin_given else (True, None)
+    if not pin_ok:
+        return {"ok": False, "error": "invalid_request", "field": "model"}
+    sources = payload.get("allowed_sources", None)
+    if sources is not None:
+        if not isinstance(sources, list) or len(sources) > 8:
+            return {"ok": False, "error": "invalid_request", "field": "allowed_sources"}
+        if not all(isinstance(item, str) and item in ADMIN_SOURCES for item in sources):
+            return {"ok": False, "error": "unsupported_source"}
+        sources = list(dict.fromkeys(sources))
+
+    home = Config().home
+    path = home / "config.json"
+    with writer_lock(home):
+        data = _read_config_data(path)
+        llm = data.get("llm")
+        llm = dict(llm) if isinstance(llm, dict) else {}
+        # An endpoint or key is never a valid aimem setting.
+        for key in LEGACY_LLM_FIELDS:
+            llm.pop(key, None)
+        if pin_given:
+            if pin is None:
+                llm.pop("provider", None)
+                llm.pop("model", None)
+            else:
+                llm["provider"] = pin["provider"]
+                llm["model"] = pin["model"]
+        else:
+            kept_provider = str(llm.get("provider") or "").strip()
+            kept_model = str(llm.get("model") or "").strip()
+            if not (kept_provider and kept_model
+                    and PROVIDER_SHAPE.match(kept_provider) and MODEL_SHAPE.match(kept_model)):
+                # A half or malformed pin can never route; drop it instead of keeping a lie.
+                llm.pop("provider", None)
+                llm.pop("model", None)
+        kg = llm.get("extract_kg")
+        if isinstance(kg, dict):
+            llm["extract_kg"] = {k: v for k, v in kg.items() if k not in ("provider", "model")}
+        llm["enabled"] = enabled
+        if sources is not None:
+            llm["allowed_sources"] = sources
+        data["llm"] = llm
+        _write_config_data(path, data)
+    return {"ok": True, "llm": _digest_prefs(Config.load())}
+
+def admin_main(argv: list[str]) -> int:
+    _ensure_utf8()
+    action = argv[0] if argv else ""
+    try:
+        if action == "admin-status":
+            payload = admin_status()
+        elif action == "admin-set-llm":
+            raw = sys.stdin.read(1_000_000)
+            payload = admin_set_llm(json.loads(raw))
+        else:
+            payload = {"ok": False, "error": "unknown_action"}
+    except Exception as exc:
+        payload = {"ok": False, "error": type(exc).__name__}
+    print(json.dumps(payload, ensure_ascii=False))
+    return 0
+
+
 def create_server(api: LocalApi | None = None):
     api = api or LocalApi()
     # Digested Outlook evidence is recallable alongside local conversation/document evidence;
@@ -884,8 +1222,52 @@
         except (OSError, RuntimeError) as exc:
             return {"status": "failed", "error_type": type(exc).__name__}
 
+    @server.tool(name="configure_llm")
+    def tool_configure_llm(enabled: bool, allowed_sources: list[str] | None = None,
+                           model: str = "") -> dict:
+        """Turn memory digestion on or off, choose which sources may be sent to the model, and
+        optionally pin the digest model. Call only after the user explicitly chose this in the
+        current conversation; never turn it on by inference.
+        model: "" keeps the current route, "dsh" follows the DSH selection, and
+        "provider/model" pins one route from the DSH catalog (see list_models). Never pass a base
+        URL or key: the harness makes the call and owns the credentials. allowed_sources limits
+        which collected sources may be sent out; recommend ["dsh"] and never add email or generic
+        xlsx. Omit allowed_sources to keep the current list. Promotion is fixed: model facts at or
+        above 0.9 become active at the end of each sync."""
+        _record_mcp_activity()
+        payload = {"enabled": enabled}
+        if allowed_sources is not None:
+            payload["allowed_sources"] = allowed_sources
+        route = (model or "").strip()
+        if route:
+            if route.lower() in ("dsh", "follow", "auto"):
+                payload["model"] = None
+            else:
+                provider, _, name = route.partition("/")
+                if not provider.strip() or not name.strip():
+                    return {"ok": False, "error": "invalid_model",
+                            "reason": 'use "provider/model" or "dsh"'}
+                payload["model"] = {"provider": provider.strip(), "model": name.strip()}
+        try:
+            return admin_set_llm(payload)
+        except (OSError, RuntimeError) as exc:
+            return {"ok": False, "error": type(exc).__name__}
+
+    @server.tool(name="list_models")
+    def tool_list_models() -> dict:
+        """List the provider/model routes the DSH configuration advertises, plus the currently
+        selected route. Read-only: it starts no model call, writes no configuration, and needs no
+        endpoint or key. Use it before configure_llm(model=...) when the user wants to choose a
+        digestion model."""
+        _record_mcp_activity()
+        from aimem.llm import bridge_models
+        try:
+            return bridge_models()
+        except Exception as exc:
+            return {"available": False, "reason": type(exc).__name__}
+
     @server.tool(name="sync_now")
-    def tool_sync(provider: str = "", model: str = "", include_outlook: bool = False) -> dict:
+    def tool_sync(include_outlook: bool = False) -> dict:
         """Run one incremental local sync + decision projection + graph/index refresh. Call only on explicit
         user request, including a user-configured Regular. Outlook is skipped by default, even if mail
         tools are authorized. Set include_outlook=true only if the user explicitly requested Outlook sync
@@ -893,7 +1275,7 @@
         wait briefly and retry once. No task is created or edited."""
         _record_mcp_activity()
         try:
-            return sync_now(provider=provider, model=model, include_outlook=include_outlook)
+            return sync_now(include_outlook=include_outlook)
         except Exception as exc:
             print(f"aimem sync failed: {type(exc).__name__}", file=sys.stderr)
             return {"status": "failed", "error_type": type(exc).__name__}
@@ -932,122 +1314,6 @@
             return {"status": "unavailable"}
 
     return server, api
-
-
-
-ADMIN_LLM_SOURCES = ("dsh",)
-
-
-def admin_status() -> dict:
-    """Read-only panel snapshot. Never starts a sync or touches Outlook."""
-    import sqlite3
-
-    from sync_receipt import read
-    from aimem import preferences
-
-    cfg, prepared = load_local()
-    conn = sqlite3.connect(Path(cfg.db_path).as_uri() + "?mode=ro", uri=True, timeout=5)
-    conn.row_factory = sqlite3.Row
-    try:
-        by_status = {str(r["status"]): int(r["n"]) for r in
-                     conn.execute("SELECT status, COUNT(*) AS n FROM memory GROUP BY status")}
-        evidence = int(conn.execute("SELECT COUNT(*) FROM evidence").fetchone()[0])
-        vectors = int(conn.execute("SELECT COUNT(*) FROM memory_embedding").fetchone()[0])
-        active = by_status.get("active", 0)
-        vectors_text = f"{min(vectors, active)}/{active}" if active else str(vectors)
-        conflicts = int(conn.execute("SELECT COUNT(*) FROM conflict").fetchone()[0]) \
-            if _table_exists(conn, "conflict") else 0
-        last = read(conn) or {}
-    finally:
-        conn.close()
-    maintenance = last if isinstance(last, dict) else {}
-    last_sync = (maintenance.get("last_success_at") or maintenance.get("last_attempt_at") or "")
-    mail = cfg.email or {}
-    folders = int(len(_local_outlook_grant(mail)))
-    enabled = _outlook_access(mail)
-    mode = "backfill" if mail.get("plugin_outlook_history_from") else "recent_only"
-    snap = preferences.load(cfg)
-    llm = cfg.llm or {}
-    return {"ok": True, "result": {
-        "memories": active or sum(by_status.values()),
-        "memories_by_status": by_status,
-        "evidence": evidence,
-        "vectors": vectors_text,
-        "conflicts": conflicts,
-        "last_sync": str(last_sync)[:19].replace("T", " ") if last_sync else "",
-        "emails": (f"{folders}/{folders} · {mode}" if enabled else f"0/{folders}"),
-        "emails_enabled": enabled,
-        "llm": {"enabled": llm.get("enabled") is True,
-                "provider": str(llm.get("provider") or ""),
-                "model": str(llm.get("model") or ""),
-                "allowed_sources": list(llm.get("allowed_sources") or []),
-                "auto_promote_threshold": llm.get("auto_promote_threshold", 0)},
-        "preferences": {"enabled": bool((cfg.preferences or {}).get("enabled", True)),
-                        "injected": bool(snap.get("text"))},
-        "configured": prepared,
-    }}
-
-
-def admin_set_llm(payload) -> dict:
-    """Persist only the llm block after a whitelist check; never writes secrets."""
-    if not isinstance(payload, dict):
-        return {"ok": False, "error": "invalid_request"}
-    enabled = payload.get("enabled")
-    provider = payload.get("provider")
-    model = payload.get("model")
-    sources = payload.get("allowed_sources")
-    threshold = payload.get("auto_promote_threshold", 0)
-    if not isinstance(enabled, bool) or not isinstance(provider, str) or not isinstance(model, str):
-        return {"ok": False, "error": "invalid_request"}
-    if len(provider) > 64 or len(model) > 128 or not (provider + model).isprintable():
-        return {"ok": False, "error": "invalid_request"}
-    if not isinstance(sources, list) or len(sources) > 8 or not all(isinstance(s, str) for s in sources):
-        return {"ok": False, "error": "invalid_request"}
-    if any(s not in ADMIN_LLM_SOURCES for s in sources):
-        return {"ok": False, "error": "unsupported_source"}
-    try:
-        threshold = float(threshold)
-    except (TypeError, ValueError):
-        return {"ok": False, "error": "invalid_request"}
-    if not 0.0 <= threshold <= 1.0:
-        return {"ok": False, "error": "invalid_request"}
-    if enabled and (not provider.strip() or not model.strip()):
-        return {"ok": False, "error": "provider_and_model_required"}
-    home = Config().home
-    with writer_lock(home):
-        cfg = Config.load()
-        current = dict(cfg.llm or {})
-        current.update({"enabled": enabled,
-                        "provider": provider.strip(),
-                        "model": model.strip(),
-                        "allowed_sources": sorted(set(sources)),
-                        "auto_promote_threshold": threshold})
-        cfg.llm = current
-        cfg.save()
-    return {"ok": True, "result": {"llm": {"enabled": enabled, "provider": provider.strip(),
-                                           "model": model.strip(),
-                                           "allowed_sources": sorted(set(sources)),
-                                           "auto_promote_threshold": threshold}}}
-
-
-def admin_main(argv: list[str]) -> int:
-    _ensure_utf8()
-    import json
-
-    if argv == ["admin-status"]:
-        out = admin_status()
-    elif argv == ["admin-set-llm"]:
-        raw = sys.stdin.read()
-        try:
-            payload = json.loads(raw) if raw.strip() else {}
-        except ValueError:
-            payload = None
-        out = admin_set_llm(payload)
-    else:
-        out = {"ok": False, "error": "unknown_admin_command"}
-    sys.stdout.write(json.dumps(out, ensure_ascii=False))
-    sys.stdout.write("\n")
-    return 0
 
 
 def main():
@@ -1078,6 +1344,8 @@
 
         _ensure_utf8()
         raise SystemExit(documents_main(sys.argv[2:]))
+    if sys.argv[1:2] in (["admin-status"], ["admin-set-llm"]):
+        raise SystemExit(admin_main(sys.argv[1:]))
     if sys.argv[1:2] == ["outlook"]:
         from argparse import ArgumentParser
         from aimem.email.local_setup import add_actions, run_command
@@ -1086,8 +1354,6 @@
         parser = ArgumentParser(prog="plugin_runtime.py outlook")
         add_actions(parser)
         raise SystemExit(run_command(parser.parse_args(sys.argv[2:])))
-    if sys.argv[1:2] == ["admin-status"] or sys.argv[1:2] == ["admin-set-llm"]:
-        raise SystemExit(admin_main(sys.argv[1:]))
     if sys.argv[1:]:
         raise SystemExit("Unknown local command. Use outlook --help or documents --help.")
     main()

====================================================================================================
### FILE: sync_receipt.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/sync_receipt.py
+++ b/sync_receipt.py
@@ -24,6 +24,20 @@
         attempt_at = report.get("finished_at") or report.get("started_at")
         success_at = report.get("finished_at") if report.get("status") == "ok" else None
         err = None if report.get("status") == "ok" else (report.get("error_type") or report.get("status"))
+        # 被动同步（outlook=disabled）不得抹掉最近一次真实邮件运行的进度摘要：
+        # 面板依赖 latest.outlook 展示 windows_*/remaining_days/failures。
+        # 仅当新回执没有有效邮件段时，继承旧回执的 outlook 段（其余字段照常更新）。
+        merged = dict(report)
+        new_ol = merged.get("outlook") or {}
+        if not isinstance(new_ol, dict) or new_ol.get("status") in (None, "disabled"):
+            try:
+                row = conn.execute("SELECT latest FROM plugin_sync_receipt WHERE id=1").fetchone()
+                if row and row[0]:
+                    old_ol = (json.loads(row[0]) or {}).get("outlook")
+                    if isinstance(old_ol, dict) and old_ol.get("status") not in (None, "disabled"):
+                        merged["outlook"] = old_ol
+            except Exception:
+                pass
         conn.execute(
             "INSERT INTO plugin_sync_receipt(id, latest, last_success_at, last_attempt_at, last_error)"
             " VALUES(1, ?, ?, ?, ?)"
@@ -31,7 +45,7 @@
             " last_success_at=coalesce(excluded.last_success_at, plugin_sync_receipt.last_success_at),"
             " last_attempt_at=excluded.last_attempt_at,"
             " last_error=excluded.last_error",
-            (json.dumps(report, ensure_ascii=False), success_at, attempt_at, err),
+            (json.dumps(merged, ensure_ascii=False), success_at, attempt_at, err),
         )
 
 

====================================================================================================
### FILE: src/aimem/scheduler.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/scheduler.py
+++ b/src/aimem/scheduler.py
@@ -30,6 +30,9 @@
 # （决策随时间自然共存，不算矛盾）；每组限对数防止 O(n^2) 爆表。
 SINGLE_VALUE_PREDICATES = ("身份",)
 MAX_CONFLICT_PAIRS_PER_GROUP = 10
+# 已废弃：晋升阈值统一由 promote_policy（cfg.quality）决定。保留常量仅为
+# 旧版外部脚本的导入兼容，代码内不再引用。
+LLM_AUTO_PROMOTE = 0.9
 
 
 def decision_projects(cfg):
@@ -152,6 +155,10 @@
     if not isinstance(selected, (list, tuple)) or not 0 < len(selected) <= 20 or not all(map(exact_folder_path, selected)):
         return {"status": "failed", "error_type": "InvalidFolderSelection"}
     folders = tuple(dict.fromkeys(selected))
+    # 有明确历史意图时走批量回填路径（一个预算批次覆盖多个窗口），
+    # 否则沿用原来的"每轮每文件夹一个窗口"路径。
+    if _has_history_intent(ecfg):
+        return _sync_email_backfill(cfg, store, backend_factory, folders)
     counters = ("new", "seen", "errors", "skipped_non_mail", "batches_completed", "folders_pending",
                 "recheck_batches_completed", "recheck_folders_pending", "recheck_errors", "dense_windows",
                 "folders_identity_changed", "folders_binding_invalid")
@@ -169,6 +176,142 @@
     pending = total["folders_failed"] or total["folders_pending"] or total["recheck_folders_pending"]
     total["status"] = "failed" if failed == len(folders) else "partial" if pending else "ok"
     return total
+
+
+def _has_history_intent(ecfg):
+    """是否配置了明确的历史范围（新 schema 或旧兼容键）。"""
+    if isinstance(ecfg.get('history'), dict):
+        return True
+    if isinstance(ecfg.get('folder_plans'), dict) and ecfg['folder_plans']:
+        return True
+    return ('plugin_outlook_history_from' in ecfg
+            or 'plugin_outlook_recent_days' in ecfg)
+
+
+def _sync_email_backfill(cfg, store, backend_factory, folders):
+    """按预算批次回填历史：一个批次覆盖多个窗口，缺口优先。"""
+    from datetime import datetime, timezone
+
+    from .email import backfill
+    from .email.plan_spec import InvalidHistoryPlan, resolve_all
+
+    ecfg = cfg.email or {}
+    now = datetime.now(timezone.utc).replace(second=0, microsecond=0)
+    try:
+        plans = resolve_all(ecfg, folders, now=now,
+                            legacy_days_default=int(ecfg.get('sync_days', 3)))
+    except InvalidHistoryPlan as exc:
+        # 配置自相矛盾时整体失败，绝不猜默认值静默降级。
+        return {'status': 'failed', 'error_type': 'InvalidHistoryPlan',
+                'error_detail': str(exc), 'errors': 1, 'folders': len(folders)}
+
+    budget = backfill.budget_settings(ecfg)
+    if backend_factory is None:
+        from .email.outlook_com import OutlookCOMBackend
+        backend_factory = OutlookCOMBackend
+
+    backend = None
+    identities, identity_errors = {}, 0
+    try:
+        backend = backend_factory()
+        bound = ecfg.get('plugin_outlook_identities') or {}
+        for plan in plans:
+            expected = bound.get(plan.folder) if isinstance(bound, dict) else None
+            try:
+                identity = (tuple(expected) if expected
+                            else backend.folder_identity(plan.folder))
+                if backend.folder_identity(plan.folder) != tuple(identity):
+                    raise RuntimeError('authorized folder identity changed')
+                identities[plan.folder] = tuple(identity)
+            except Exception:
+                identity_errors += 1
+
+        usable = [p for p in plans if p.folder in identities]
+        outcome = backfill.plan_windows(store.conn, usable, identities, now=now,
+                                        budget=budget)
+        store.conn.commit()
+
+        def scan(folder, identity, window):
+            return _scan_email_window(backend, folder, identity, window)
+
+        def ingest(folder, identity, window, hits, counters):
+            part = {'new': 0, 'seen': 0, 'errors': 0}
+            _ingest_mail_hits(cfg, store, backend, folder, hits, part,
+                              scoped=True, window=window, identity=identity)
+            counters['new'] = part['new']
+            counters['seen'] = part['seen']
+            counters['errors'] = part['errors']
+            # 封级失败根因必须透出（R-EMAIL-10）：只报 ingest_errors=N 无从排查。
+            if part.get('first_error'):
+                counters['first_error'] = part['first_error']
+
+        stats = backfill.run_batch(store.conn, outcome, backend, identities,
+                                   scan=scan, ingest=ingest, now=now,
+                                   budget=budget)
+    except Exception as exc:
+        store.conn.rollback()
+        return {'status': 'failed', 'error_type': type(exc).__name__,
+                'errors': 1, 'folders': len(folders)}
+    finally:
+        if backend is not None:
+            try:
+                backend.close()
+            except Exception:
+                pass
+
+    remaining = dict(outcome.remaining_days)
+    for plan in usable:
+        pending = outcome.truncated.get(plan.folder)
+        if pending is not None:
+            remaining[plan.folder] = pending
+    # 估算还需几轮：按本批实际完成量反推。
+    per_folder = max(1, int(budget.get('max_windows_per_folder', 40)))
+    done_days = {}
+    for plan in usable:
+        before = outcome.remaining_days.get(plan.folder, 0.0)
+        after = remaining.get(plan.folder, before)
+        done_days[plan.folder] = max(0.0, before - after)
+    est = 0
+    for folder, left in remaining.items():
+        rate = done_days.get(folder) or 0.0
+        if rate > 0:
+            est = max(est, int(-(-left // rate)))
+
+    result = {
+        'status': 'ok',
+        'folders': len(folders),
+        'folders_failed': identity_errors,
+        'folders_identity_changed': identity_errors,
+        'folders_binding_invalid': identity_errors,
+        # new/seen 用"实际落库量"：ingest 逐封提交，窗口后判失败也不会回滚这些邮件。
+        'new': stats.get('ingested_new', stats['new']),
+        'seen': stats.get('ingested_seen', stats['seen']),
+        'errors': stats['errors'] + identity_errors,
+        'ingest_errors': stats.get('ingest_errors', 0),
+        'skipped_non_mail': 0,
+        'dense_windows': stats.get('dense', 0),
+        'windows_total': stats['windows_total'],
+        'windows_done': stats['windows_done'],
+        'windows_failed': stats['windows_failed'],
+        'deferred': stats['deferred'],
+        'wall_ms': stats['wall_ms'],
+        'batches_completed': stats['windows_done'],
+        'folders_pending': len(outcome.truncated),
+        'caught_up': len(outcome.caught_up),
+        'remaining_days': remaining,
+        'est_rounds_remaining': est,
+        'decisions': _decision_counts(),
+    }
+    if stats.get('aborted'):
+        result['aborted'] = stats['aborted']
+    if stats.get('failures'):
+        # 失败必须能自解释，否则增量卡住时无从排查。
+        result['failures'] = stats['failures']
+    if result['errors'] or result['folders_pending']:
+        result['status'] = 'partial'
+    if result['windows_total'] and not result['windows_done'] and result['errors']:
+        result['status'] = 'failed'
+    return result
 
 
 def _sync_email_folder(cfg, store, backend_factory, folder, *, scoped=False, now=None):
@@ -220,7 +363,11 @@
                     result["skipped_non_mail"] += scan.skipped_non_mail
                     _ingest_mail_hits(cfg, store, backend, folder, scan.hits, result,
                                       scoped=True, window=window, identity=identity)
-                    if result["errors"] == previous_errors:
+                    if scan.truncated:
+                        # 密集是可恢复状态（R-EMAIL-09）：不推进水位、不计硬错误，
+                        # 留待下一轮。旧路径没有 dense_depth 机制，保持窗口原跨度重试。
+                        result["dense_windows"] = result.get("dense_windows", 0) + 1
+                    elif result["errors"] == previous_errors:
                         advanced = (advance(store.conn, progress_key, window, complete=True) if kind == "forward"
                                     else advance_recheck(store.conn, progress_key, window, stop=stop, now=now))
                         if not advanced:
@@ -233,8 +380,6 @@
                 except Exception as exc:
                     store.conn.rollback()
                     result["errors"] += 1
-                    if isinstance(exc, _DenseOutlookWindow):
-                        result["dense_windows"] = result.get("dense_windows", 0) + 1
                 if kind == "recheck":
                     result["recheck_errors"] = result["errors"] - previous_errors
         else:
@@ -269,22 +414,58 @@
     return result
 
 
-class _DenseOutlookWindow(ValueError):
-    pass
-
-
-def _scan_email_window(backend, folder, identity, window):
-    from datetime import timedelta
+def _scan_email_window(backend, folder, identity, window, *, max_items=100):
+    """扫完整个 half-open 窗口；截断时用 last_received 续扫，而不是按索引丢弃尾部。
+
+    旧实现按时间对半切窗，但 scan_window 是按索引截断的，两者语义错配：
+    左半段入库后仍可能 truncated，最终抛 _DenseOutlookWindow 让该窗口永久卡住。
+    这里改为按"已扫到的最后时间戳"向前续扫，保证窗口被完整覆盖。
+
+    密集是可恢复状态而非故障（R-EMAIL-09）：当续扫无法前进——同一分钟邮件数
+    超过单页上限，或窗口尾部最后一分钟仍被截断——返回 truncated=True 的聚合
+    结果，交给批次层减半跨度重试 / 旧路径不推进水位。绝不以异常表达密集，
+    否则会落入硬错误预算（stop_on_errors），一个密集文件夹拖垮整轮。
+    """
+    from datetime import datetime, timedelta, timezone
     from .email.progress import Window
-
+    from .email.backend import RecentEmailScan
+
+    hits, skipped, errors = [], 0, 0
+    truncated = False
+    cursor = window.start
     while True:
-        scan = backend.scan_window(folder, window, expected_identity=identity)
+        if cursor >= window.end:
+            # 续扫游标已抵达窗口末端：窗口已完整覆盖，不需要再发一次空扫描
+            # （scan_window 会以 "Invalid Outlook scan window" 拒绝零长度窗口）。
+            break
+        scan_start = cursor
+        scan = backend.scan_window(folder, Window(cursor, window.end),
+                                   expected_identity=identity, limit=max_items)
+        hits.extend(scan.hits)
+        skipped += scan.skipped_non_mail
+        errors += scan.errors
+        cursor = (datetime.fromisoformat(scan.last_received)
+                  if scan.last_received else window.end)
         if not scan.truncated:
-            return window, scan
-        minutes = (window.end - window.start) // timedelta(minutes=1)
-        if minutes <= 1:
-            raise _DenseOutlookWindow("Outlook batch too dense to advance safely")
-        window = Window(window.start, window.start + timedelta(minutes=minutes // 2))
+            break
+        if cursor >= window.end:
+            # 最后一次扫描仍被截断且游标已到末端：尾部那一分钟没扫全。
+            truncated = True
+            break
+        # scan_window 只接受整分钟窗口：Outlook 返回的 ReceivedTime 带秒，
+        # 直接拿来当下一段起点会被判为非法窗口。向下取整到分钟（含该分钟重扫）
+        # 保证不漏：+1min 会跳过同分钟剩余邮件。边界分钟的重复扫描由入库幂等消化。
+        floored = cursor.astimezone(timezone.utc).replace(second=0, microsecond=0)
+        # 无法前进的两种形态都判密集（R-EMAIL-09）：
+        # 1) 同一分钟邮件数 > limit：floor 后游标回到本段起点，再扫还是同一页；
+        # 2) 尾部最后一分钟仍超限：floor 已到窗口末端前一分钟且无进展。
+        # 旧实现只判 2) 且用 +1min 跳分钟——形态 1) 原地死循环、正常分页丢邮件。
+        if floored <= scan_start:
+            truncated = True
+            break
+        cursor = floored
+    return window, RecentEmailScan(hits=hits, skipped_non_mail=skipped, errors=errors,
+                                   truncated=truncated)
 
 
 def _ingest_mail_hits(cfg, store, backend, folder, hits, result, *, scoped, window=None, identity=None):
@@ -315,21 +496,27 @@
             ingest_email(store, full, note="email-sync", auto=cfg.email_auto_promote,
                          before_commit=project_mail)
             store.conn.commit()
+            # decisions 计数是可选上报面：调用方给精简 counters 时不得让整封入库失败。
+            dec = result.setdefault("decisions", {})
             for key, value in change.items():
-                result["decisions"][key] += value
+                dec[key] = dec.get(key, 0) + value
             result["new"] += 1
         except FolderIdentityChanged:
             raise
-        except Exception:
+        except Exception as exc:
             store.conn.rollback()
             result["errors"] += 1
-
-
-def _run_llm_pool(cfg, tasks: list, *, provider: str = "", model: str = "") -> dict:
-    """并发 LLM 提取：HTTP 在锁外并发，写库段持锁串行（SQLite 写安全）。
+            # 记下首个失败原因：回填批次据此区分「偶发单封失败」与
+            # 「系统性失败（权限/身份/后端不可用）」，前者不应拖垮整轮。
+            if result.get("first_error") is None:
+                result["first_error"] = "%s: %s" % (type(exc).__name__, str(exc)[:200])
+
+
+def _run_llm_pool(cfg, tasks: list) -> dict:
+    """并发模型提取：调用在锁外并发，写库段持锁串行（SQLite 写安全）。
 
     每个任务两条线：用户中心事实（llm_extract）与实体/关系（kg_extract）。
-    provider/model 是本次调用的显式覆盖（“这次换别的模型”），不写回配置。
+    模型由配置的 pin 或 DSH 当前选择决定，这里没有任何 per-call 覆盖。
     kg 失败只记账，不影响事实提取与规则管道。
     """
     import threading
@@ -341,7 +528,6 @@
     init_db(conn)
     store = MemoryStore(conn, journal=backup.journaler(cfg))
     lock = threading.Lock()
-    override = {"provider": provider or None, "model": model or None}
     total = {"status": "ok", "tasks": len(tasks), "drafts": 0, "errors": 0,
              "kg_entities": 0, "kg_relations": 0, "kg_errors": 0, "samples": []}
 
@@ -363,7 +549,7 @@
                         "SELECT 1 FROM llm_extract_state WHERE content_hash=?",
                         (h,)).fetchone()
                 if not cached:
-                    model_tag, out = llm_extract.call(cfg, body, **override)  # HTTP
+                    model_tag, out = llm_extract.call(cfg, body)  # 模型调用
                     with lock:
                         drafts = llm_extract.ingest(                     # 写库
                             cfg, store, body=body, raw_out=out, model_tag=model_tag,
@@ -372,14 +558,13 @@
             try:
                 kg_body = kg_extract.eligible(cfg, text, source)
                 if kg_body:
-                    kh = kg_extract.state_hash(cfg, kg_body, provider=provider,
-                                               model=model)
+                    kh = kg_extract.state_hash(cfg, kg_body)
                     with lock:
                         kg_cached = conn.execute(
                             "SELECT 1 FROM kg_extract_state WHERE content_hash=?",
                             (kh,)).fetchone()
                     if not kg_cached:
-                        kg_tag, kg_out = kg_extract.call(cfg, kg_body, **override)
+                        kg_tag, kg_out = kg_extract.call(cfg, kg_body)
                         with lock:
                             got = kg_extract.ingest(cfg, store, body=kg_body,
                                                     raw_out=kg_out,
@@ -410,8 +595,24 @@
     return dict.fromkeys(("inserted", "blocked", "unchanged", "affected_issues"), 0)
 
 
-def sync(cfg: Config = None, sources=None, full: bool = False, *,
-         provider: str = "", model: str = "") -> dict:
+def promote_llm_candidates(conn, cfg=None, *, now: str | None = None) -> int:
+    """自动裁决：规则/模型/邮件候选统一走 promote_policy（无人工评审）。
+
+    插件路径从不调用 digest()，没有这一步，候选永远不可召回。
+    与 digest() 共用同一裁决器，保证"同一批数据只有一种命运"。
+    返回本次晋级为 active 的条数（兼容旧调用方的整数契约）。
+    """
+    from . import promote_policy
+
+    if cfg is None:
+        cfg = Config.load()
+    stats = promote_policy.decide(conn, cfg, now=now)
+    last = getattr(promote_llm_candidates, "_last", None)
+    promote_llm_candidates._last = stats
+    return int(stats.get("promote", 0))
+
+
+def sync(cfg: Config = None, sources=None, full: bool = False) -> dict:
     cfg = cfg or Config.load()
     conn = connect(cfg.db_path)
     init_db(conn)
@@ -427,11 +628,7 @@
     if (cfg.llm or {}).get("enabled"):
         try:
             from . import llm
-            if provider or model:
-                llm.resolve(cfg.llm, provider=provider or None,
-                            model=model or None)
-            else:
-                llm.resolve(cfg.llm)
+            llm.resolve(cfg.llm)
             llm_ok = True
         except Exception as e:
             summary["llm"] = {"status": "disabled", "error": str(e)[:200]}
@@ -522,11 +719,15 @@
     # 并发 LLM 提取（HTTP 并发，写库串行；失败降级不影响规则管道）
     if llm_ok and llm_tasks:
         try:
-            summary["llm"] = _run_llm_pool(cfg, llm_tasks, provider=provider,
-                                            model=model)
+            summary["llm"] = _run_llm_pool(cfg, llm_tasks)
         except Exception as e:
             summary["llm"] = {"status": "failed", "error": str(e)[:200]}
     conn.commit()
+
+    # 模型事实写入时是 candidate；DSH 插件不跑 digest()，所以在每次 sync
+    # 收尾补一次幂等晋级（也补上升级前卡住的候选）。
+    summary["promoted"] = promote_llm_candidates(conn, cfg)
+    summary["decisions"] = getattr(promote_llm_candidates, "_last", None)
 
     # 邮件增量（失败不影响 sync 结果）
     try:
@@ -607,19 +808,17 @@
     snap = ""
     try:
         snap = backup.snapshot(cfg, "pre-digest")
-    except Exception:
-        pass
+    except Exception as exc:
+        # 破坏性操作前必须有快照（OpenSpec R-LIFE-02）；失败即中止，不得静默。
+        raise RuntimeError("digest aborted: pre-digest snapshot failed (%s)"
+                           % type(exc).__name__) from exc
     conn = connect(cfg.db_path)
     init_db(conn)
     store = MemoryStore(conn, journal=backup.journaler(cfg))
-    now = now_iso()
-    cur = conn.execute(
-        "UPDATE memory SET status='active', valid_from=COALESCE(valid_from, ?),"
-        " updated_at=? WHERE status='candidate'"
-        " AND (source_type NOT LIKE 'llm:%' OR COALESCE(confidence, 0) >= 0.9)",
-        (now, now))
-    promoted = cur.rowcount
-    conn.commit()
+    # 与 sync 收尾共用同一裁决器：同一批数据只有一种命运。
+    from . import promote_policy
+    stats = promote_policy.decide(conn, cfg)
+    promoted = int(stats.get("promote", 0))
 
     merged = 0
     rows = [dict(r) for r in conn.execute(

====================================================================================================
### FILE: src/aimem/email/backend.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/email/backend.py
+++ b/src/aimem/email/backend.py
@@ -22,6 +22,9 @@
     skipped_non_mail: int = 0
     errors: int = 0
     truncated: bool = False
+    # 截断时最后一条已检查邮件的 ReceivedTime（UTC ISO）。水位分页靠它续扫，
+    # 避免"按索引截断"与"按时间切窗"语义错配导致的重复/漏扫。
+    last_received: str = ""
 
 
 class FolderIdentityChanged(ValueError):

====================================================================================================
### FILE: src/aimem/email/outlook_com.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/email/outlook_com.py
+++ b/src/aimem/email/outlook_com.py
@@ -27,6 +27,9 @@
 _RETRYABLE = (0x8001010A, 0x80010105, 0x8001010B)   # busy / rejected call 等
 _OL_MAIL = 43  # OlObjectClass.olMail: not MeetingItem, ReportItem, etc.
 _RECEIVED_PROP = 'http://schemas.microsoft.com/mapi/proptag/0x0E060040'
+# 单次扫描窗口的最大跨度。历史回填需要长跨度，但一次扫描超过约一个月时
+# MAPI Restrict 的固定成本会超过收益，且中断丢掉的进度也更多。
+_MAX_SCAN_HOURS = 792
 
 
 def _received_utc(item):
@@ -304,7 +307,7 @@
         start, end = window.start, window.end
         if (not exact_folder_path(folder) or not 1 <= limit <= 1000
                 or any(t.utcoffset() is None or t.second or t.microsecond for t in (start, end))
-                or not timedelta(0) < end - start <= timedelta(days=1)):
+                or not timedelta(0) < end - start <= timedelta(hours=_MAX_SCAN_HOURS)):
             raise ValueError("Invalid Outlook scan window")
         start, end = (t.astimezone(timezone.utc) for t in (start, end))
         prop = f'"{_RECEIVED_PROP}"'
@@ -328,6 +331,7 @@
                     received = _received_utc(item)
                     if not start <= received < end:
                         raise ValueError("Outlook returned mail outside the authorized window")
+                    result.last_received = received.isoformat()
                     entry = str(item.EntryID or "")
                     if not entry:
                         raise ValueError("Missing Outlook mail identity")

====================================================================================================
### FILE: src/aimem/email/progress.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/email/progress.py
+++ b/src/aimem/email/progress.py
@@ -76,8 +76,14 @@
         return False
     if window.end <= window.start or window.start != _minute(window.start) or window.end != _minute(window.end):
         raise ValueError("Invalid Outlook interval")
+    # CAS 必须按「时刻」比较，不能按字符串比较：存量水位可能是 +08:00 形式，
+    # 而调用方传入的是规范化后的 +00:00，逐字符比对会永远失配。
+    row = conn.execute("SELECT covered_to FROM outlook_progress WHERE scope_key=?",
+                       (key,)).fetchone()
+    if row is None or _minute(datetime.fromisoformat(row[0])) != window.start:
+        return False
     result = conn.execute("UPDATE outlook_progress SET covered_to=? WHERE scope_key=? AND covered_to=?",
-                          (window.end.isoformat(), key, window.start.isoformat()))
+                          (window.end.isoformat(), key, row[0]))
     return result.rowcount == 1
 
 

====================================================================================================
### FILE: src/aimem/mcp_server.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- a/src/aimem/mcp_server.py
+++ b/src/aimem/mcp_server.py
@@ -214,6 +214,13 @@
                "last_sync": dict(last) if last else None,
                "tokenizer": _tk.backend_name(), "mcp_sdk": mcp_ver}
         out.update(info)
+        # 运行时新鲜度（R-EMAIL-10）：磁盘代码与内存代码不一致时提示重启。
+        try:
+            from . import runtime_freshness
+            out.update(runtime_freshness.freshness(self.conn))
+        except Exception as exc:
+            out["stale_runtime"] = None
+            out["freshness_error"] = str(exc)[:120]
         return out
 
 


# PART 2 — NEW FILES, complete content (create as-is; honor EOL metadata)

====================================================================================================
### NEW FILE (complete): src/aimem/promote_policy.py
====================================================================================================
# EOL: LF; final_newline=True; content_lines=188
"""自动裁决（无人工评审）：确定性质量分 -> promote / weak / reject / expire。

设计前提：
- 模型自报 confidence 未经校准、且在 0.85 处堆叠，单独用作阈值没有分辨力；
  因此质量分同时纳入谓词权重、证据锚定、重复复述、来源权重与噪音惩罚。
- 低分记忆不直接删除：删除后同一事实会因确定性 ID 复活，且 llm_extract_state
  已记账导致不可恢复。改为 weak（复用 candidate 状态 + decay_at TTL）与 rejected 墓碑。
- 全部为纯函数 + 单条 UPDATE，可重放、可在同一事务内回滚。
"""
from __future__ import annotations

import json
import re
from datetime import datetime, timedelta, timezone

from .util import now_iso

POLICY_VERSION = "v1"

# 谓词的稳定度权重：身份 > 偏好 > 决策 > 事实 > 事件
PREDICATE_WEIGHT = {
    "身份": 0.90, "偏好": 0.85, "决策": 0.80, "事实": 0.70,
    "事件": 0.50, "文档": 0.45,
}

# 来源权重：用户显式 remember > 会话规则/模型抽取 > 邮件（高敏感、无外发）
SOURCE_WEIGHT = {
    "remember": 1.00, "manual": 1.00, "dsh": 0.80,
    "email_outlook": 0.60, "generic_xlsx": 0.60,
}

# 一次性任务噪音：批次号 / 临时产出文件 / 任务动作 / 具体时间区间 —— 不是稳定事实。
# 注意不要匹配泛化的 ".json/.md"，那会把真实的工具偏好误伤。
_NOISE = re.compile(
    r"(batch[_ -]?\d+|_batch/|_label\d*/|"
    r"\S+\.(json|md|py|xlsx|txt|csv)\b|"
    r"(写入|读取|写到|存放|输出到)\s*\S+|"
    r"pday\s*在|时间范围限定|\d{8}\s*至\s*\d{8})",
    re.I)
# 瞬时情绪/试探性表述
_TRANSIENT = re.compile(r"(觉得|有点|一下|随便|试试|临时|暂时|待定|再看看)")

# 阈值由 dry-run 分布标定：候选落在 0.435–0.735（步长 0.05）。
# 0.68 以上为稳定偏好/决策；0.50–0.68 为可召回但不主导的弱记忆（带 TTL）；
# 0.50 以下是被噪音惩罚压过头的一次性任务细节。
DEFAULT_POLICY = {
    "promote_at": 0.68,
    "weak_at": 0.50,
    "weak_ttl_days": 30,
    "reject_noise": True,
}


def settings(cfg) -> dict:
    """读取 quality 策略；缺失时回落默认值，非法值不污染运行。"""
    raw = (getattr(cfg, "quality", None) or {})
    out = dict(DEFAULT_POLICY)
    for k, default in DEFAULT_POLICY.items():
        v = raw.get(k, default)
        if isinstance(default, bool):
            out[k] = bool(v)
        elif isinstance(default, (int, float)) and isinstance(v, (int, float)):
            out[k] = float(v)
    if not 0.0 <= out["weak_at"] <= out["promote_at"] <= 1.0:
        out.update(DEFAULT_POLICY)
    if not 0 <= out["weak_ttl_days"] <= 3650:
        out["weak_ttl_days"] = DEFAULT_POLICY["weak_ttl_days"]
    return out


def _conf_norm(conf) -> float:
    try:
        v = float(conf)
    except (TypeError, ValueError):
        return 0.5
    return min(1.0, max(0.0, (v - 0.5) / 0.45))


def _source_weight(source_type: str) -> float:
    s = (source_type or "").strip()
    if s.startswith("llm:"):
        return 0.75
    return SOURCE_WEIGHT.get(s, 0.70)


def score(row, *, repeats: int = 0, anchored: bool = False, policy: dict | None = None) -> tuple:
    """返回 (quality, reasons)。row 需含 predicate/value/confidence/source_type。"""
    p = policy or DEFAULT_POLICY
    value = str(row["value"] or "")
    reasons: dict = {}

    q = 0.45 * _conf_norm(row["confidence"])
    q += 0.20 * PREDICATE_WEIGHT.get(str(row["predicate"] or ""), 0.60)
    q += 0.15 * (1.0 if anchored else 0.0)
    q += 0.10 * (1.0 if repeats >= 2 else 0.0)
    q += 0.10 * _source_weight(row["source_type"])

    if policy is None or p.get("reject_noise", True):
        if _NOISE.search(value):
            q -= 0.25
            reasons["noise"] = True
        if _TRANSIENT.search(value) and len(value) < 25:
            q -= 0.15
            reasons["transient"] = True
    if len(value) < 8:
        q = 0.0
        reasons["too_short"] = True
    reasons["repeats"] = repeats
    return round(min(1.0, max(0.0, q)), 4), reasons


def decide(conn, cfg, *, now: str | None = None, dry_run: bool = False) -> dict:
    """对一个候选批次自动裁决。幂等：已裁决且内容未变的候选不会重复处理。"""
    from .redact import contains_secret

    p = settings(cfg)
    now = now or now_iso()
    stats = {"promote": 0, "weak": 0, "reject": 0, "expire": 0, "skipped": 0,
             "policy": POLICY_VERSION}

    # ① TTL 到期：weak 转 retracted（软删，保留证据与审计）
    ttl_sql = ("UPDATE memory SET status='retracted', valid_to=COALESCE(valid_to, ?),"
               " note='ttl-expired', updated_at=? WHERE status='candidate'"
               " AND decay_at IS NOT NULL AND decay_at <= ?")
    if not dry_run:
        stats["expire"] = conn.execute(ttl_sql, (now, now, now)).rowcount
    else:
        stats["expire"] = conn.execute(
            ttl_sql.replace("SET status='retracted',", "SET status=status,"),
            (now, now, now)).rowcount

    rows = conn.execute(
        "SELECT memory_id, predicate, value, scope, confidence, source_type,"
        " quality, decay_at FROM memory WHERE status='candidate'"
        " AND (quality IS NULL OR decay_at IS NULL)").fetchall()
    for r in rows:
        repeats = conn.execute(
            "SELECT COUNT(DISTINCT e.source_id) FROM memory_evidence me"
            " JOIN evidence e ON e.evidence_id=me.evidence_id WHERE me.memory_id=?",
            (r["memory_id"],)).fetchone()[0] or 0
        anchored = conn.execute(
            "SELECT 1 FROM memory_evidence me JOIN evidence e ON e.evidence_id=me.evidence_id"
            " WHERE me.memory_id=? AND LENGTH(TRIM(COALESCE(e.excerpt,''))) >= 8 LIMIT 1",
            (r["memory_id"],)).fetchone() is not None
        q, why = score(r, repeats=repeats, anchored=anchored, policy=p)

        if contains_secret(r["value"] or ""):
            action, why["secret"] = "reject", True
        elif q >= p["promote_at"]:
            action = "promote"
        elif q < p["weak_at"]:
            action = "reject"
        else:
            action = "weak"

        decay = (datetime.now(timezone.utc) + timedelta(days=p["weak_ttl_days"])
                 ).replace(microsecond=0).isoformat() if action == "weak" else ""

        if dry_run:
            stats[action] += 1
            continue
        if action == "promote":
            conn.execute(
                "UPDATE memory SET status='active', valid_from=COALESCE(valid_from, ?),"
                " quality=?, updated_at=?, note='auto:'||? WHERE memory_id=?",
                (now, q, now, POLICY_VERSION, r["memory_id"]))
        elif action == "weak":
            conn.execute(
                "UPDATE memory SET quality=?, decay_at=?, updated_at=?, note='weak:'||?"
                " WHERE memory_id=?", (q, decay, now, POLICY_VERSION, r["memory_id"]))
        else:
            conn.execute(
                "UPDATE memory SET status='rejected', quality=?, updated_at=?, note=?"
                " WHERE memory_id=?",
                (q, now, "auto-reject:secret" if why.get("secret") else
                 "auto-reject:" + POLICY_VERSION, r["memory_id"]))
        conn.execute(
            "INSERT INTO review_decision(memory_id, action, quality, reason,"
            " policy_ver, decided_at) VALUES(?,?,?,?,?,?)"
            " ON CONFLICT(memory_id) DO UPDATE SET action=excluded.action,"
            " quality=excluded.quality, reason=excluded.reason,"
            " policy_ver=excluded.policy_ver, decided_at=excluded.decided_at",
            (r["memory_id"], action, q, json.dumps(why, ensure_ascii=False),
             POLICY_VERSION, now))
        stats[action] += 1
    if not dry_run:
        conn.commit()
    return stats


====================================================================================================
### NEW FILE (complete): src/aimem/redact.py
====================================================================================================
# EOL: LF; final_newline=True; content_lines=55
"""敏感信息脱敏：证据锚定之前统一处理，避免凭据明文进台账。

设计约束：
- 锚定校验（quote in body）必须在**原文**上做，redact 只在写库前调用；
- 保留摘要前缀，仍可判断"同一个 token 出现了两次"，但不可还原；
- 幂等：已脱敏文本再跑一次结果不变（不重复包裹）。
"""
from __future__ import annotations

import hashlib
import re

# 形如 KEY=VALUE / KEY: VALUE 的凭据；值至少 16 位以避免误伤普通短词
_ASSIGN = re.compile(
    r"(?P<key>[A-Za-z_][A-Za-z0-9_]{0,60}"
    r"(?:TOKEN|SECRET|PASSWORD|PASSWD|API_KEY|ACCESS_KEY|PRIVATE_KEY|CLIENT_SECRET)"
    r"[A-Za-z0-9_]{0,20})"
    r"(?P<sep>\s*[=:]\s*)"
    r"(?P<val>[A-Za-z0-9_\-\.\/\+=]{16,})",
    re.I,
)

# 形如 sk-xxxx / ghp_xxxx 的裸密钥
_BARE = re.compile(
    r"(?P<val>\b(?:sk-[A-Za-z0-9_\-]{20,}|ghp_[A-Za-z0-9]{20,}|xox[baprs]-[A-Za-z0-9\-]{10,}))"
)

_PEM = re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----.*?-----END [A-Z ]*PRIVATE KEY-----", re.S)

REDACTED = re.compile(r"<REDACTED:[0-9a-f]{8}>")


def _tag(value: str) -> str:
    return "<REDACTED:%s>" % hashlib.sha256(value.encode("utf-8", "replace")).hexdigest()[:8]


def redact(text) -> str:
    """把凭据替换为不可还原的摘要标签；对已脱敏文本幂等。"""
    if not text:
        return text if text is None else str(text)
    out = _PEM.sub(lambda m: _tag(m.group(0)), str(text))
    out = _ASSIGN.sub(lambda m: m.group("key") + m.group("sep") + _tag(m.group("val")), out)
    out = _BARE.sub(lambda m: _tag(m.group("val")), out)
    return out


def contains_secret(text) -> bool:
    """是否包含未脱敏的凭据（用于自动裁决的硬拦截）。"""
    if not text or not isinstance(text, str):
        return False
    if REDACTED.search(text) and not (
            _ASSIGN.search(_ASSIGN.sub(lambda m: m.group("key"), text))
            or _BARE.search(text) or _PEM.search(text)):
        return False
    return bool(_ASSIGN.search(text) or _BARE.search(text) or _PEM.search(text))


====================================================================================================
### NEW FILE (complete): src/aimem/runtime_freshness.py
====================================================================================================
# EOL: LF; final_newline=True; content_lines=79
"""运行时新鲜度自检（R-EMAIL-10）。

根因背景：长驻 stdio MCP 进程不会热加载已 import 的模块。磁盘代码改对了，
运行中的服务仍可能跑旧代码（mail-history-backfill 归档后 MCP 链路仍走旧调度器、
schema_version 被旧 db 模块写回 '4'，均为同一根因）。

机制：启动时对关键模块算内容 SHA-256（内存指纹），status 时重算磁盘指纹对比。
不一致只报告 stale_runtime=true，不自动重启、不拒绝服务——重启是有损操作，
决定权留给用户/宿主。用内容哈希而非 mtime：OneDrive 同步会改 mtime 造成误报。
"""
from __future__ import annotations

import hashlib
from pathlib import Path

# 关键模块：调度与回填链路 + schema + 运行时入口。改动任何一个都需要重启。
_CRITICAL_RELS = (
    "scheduler.py",
    "db.py",
    "email/backfill.py",
    "email/plan_spec.py",
    "email/migrate.py",
    "email/progress.py",
    "email/outlook_com.py",
)


def _pkg_root() -> Path:
    return Path(__file__).resolve().parent


def disk_fingerprint(root: Path | None = None) -> str:
    """关键模块当前磁盘内容的联合指纹（含 plugin_runtime.py / sync_receipt.py）。"""
    root = root or _pkg_root()
    files = [root / rel for rel in _CRITICAL_RELS]
    files.append(root.parent / "plugin_runtime.py")
    files.append(root.parent / "sync_receipt.py")
    h = hashlib.sha256()
    for fp in sorted(files, key=lambda p: str(p)):
        h.update(str(fp.name).encode("utf-8"))
        h.update(b"\0")
        try:
            h.update(fp.read_bytes())
        except OSError:
            h.update(b"<missing>")
        h.update(b"\0")
    return h.hexdigest()


def memory_fingerprint(root: Path | None = None) -> str:
    """本进程启动时冻结的指纹。首次调用时计算并缓存（进程生命周期内不变）。"""
    global _MEM_FINGERPRINT
    if _MEM_FINGERPRINT is None:
        _MEM_FINGERPRINT = disk_fingerprint(root)
    return _MEM_FINGERPRINT


_MEM_FINGERPRINT: str | None = None


def freshness(conn, root: Path | None = None) -> dict:
    """status 用：对比内存指纹与磁盘指纹，返回 stale_runtime 与建议。"""
    mem = memory_fingerprint(root)
    disk = disk_fingerprint(root)
    stale = mem != disk
    out = {"stale_runtime": stale,
           "code_fingerprint": mem[:8],
           "disk_fingerprint": disk[:8]}
    if stale:
        out["hint"] = ("插件代码在本进程启动后被修改；请重启 aimem 插件运行时"
                       "（面板开关或重启 DSH）使新代码生效。")
    # 持久化内存指纹供事后审计（幂等；失败不影响 status）。
    try:
        conn.execute("INSERT OR REPLACE INTO meta(key, value) VALUES('runtime_code_fingerprint', ?)",
                     (mem,))
        conn.commit()
    except Exception:
        pass
    return out


====================================================================================================
### NEW FILE (complete): src/aimem/email/plan_spec.py
====================================================================================================
# EOL: LF; final_newline=False; content_lines=152
"""邮件历史范围解析：把配置解析成每个文件夹一份确定的 FolderPlan。

设计要点（详见 openspec change `mail-history-backfill`）：
- 只做纯解析：不碰数据库、不碰 COM，因此可以完整单测。
- 四种意图显式表达：recent_days / absolute / interval / all。
- 优先级：folder_plans > email.history > plugin_outlook_history_from
  > plugin_outlook_recent_days。旧键只做兼容映射，不改语义。
- 冲突即拒绝："不猜默认值"——非法组合直接抛 InvalidHistoryPlan，
  绝不静默回退（静默回退正是历史上阈值被绕过、水位从未启用的根因）。
"""
from __future__ import annotations

import hashlib
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone

MODES = ("recent_days", "absolute", "interval", "all")

# 单窗口跨度硬上限：与 outlook_com.scan_window 的 max_span 保持一致
MAX_SPAN_HOURS = 792          # 33 天
MIN_SPAN_MINUTES = 1


class InvalidHistoryPlan(ValueError):
    """配置自相矛盾；调用方必须让整次 Outlook 同步失败，而不是猜一个默认值。"""


@dataclass(frozen=True)
class FolderPlan:
    folder: str
    mode: str
    floor: datetime            # 分钟对齐、UTC、含
    ceiling: datetime          # 分钟对齐、UTC；interval 为静态上界
    fingerprint: str           # floor/静态上界变化即变化，用于检测进度迁移
    source: str                # 该 plan 来自哪一层配置，便于排障

    @property
    def span_days(self):
        return (self.ceiling - self.floor).total_seconds() / 86400.0


def _minute(value, field_name):
    if not isinstance(value, datetime) or value.utcoffset() is None:
        raise InvalidHistoryPlan('%s must be an offset-aware datetime' % field_name)
    return value.astimezone(timezone.utc).replace(second=0, microsecond=0)


def _parse_iso(text, field_name):
    if not isinstance(text, str) or not text.strip():
        raise InvalidHistoryPlan('%s must be an ISO-8601 string with an offset' % field_name)
    try:
        parsed = datetime.fromisoformat(text.strip())
    except ValueError:
        raise InvalidHistoryPlan('%s is not a valid ISO-8601 timestamp' % field_name)
    return _minute(parsed, field_name)


def _fingerprint(mode, floor, ceiling):
    raw = '\0'.join((mode, floor.isoformat(), ceiling.isoformat()))
    return hashlib.sha256(raw.encode('utf-8')).hexdigest()[:16]


def normalize_spec(spec, *, now, source):
    """把一个 {mode,...} 规格解析成 (mode, floor, ceiling)。纯函数，可单测。"""
    if not isinstance(spec, dict):
        raise InvalidHistoryPlan('%s must be an object' % source)
    mode = spec.get('mode')
    if mode not in MODES:
        raise InvalidHistoryPlan('%s.mode must be one of %s' % (source, ', '.join(MODES)))
    now = _minute(now, 'now')

    if mode == "recent_days":
        days = spec.get('days')
        if not isinstance(days, int) or isinstance(days, bool) or days <= 0:
            raise InvalidHistoryPlan('%s.days must be a positive integer' % source)
        if spec.get('from') or spec.get('to'):
            raise InvalidHistoryPlan('%s.days must not be combined with from/to' % source)
        floor = now - timedelta(days=days)
        return mode, _minute(floor, source), now

    if mode == "absolute":
        floor = _parse_iso(spec.get('from'), source + '.from')
        if spec.get('to'):
            raise InvalidHistoryPlan('%s.to is only valid with mode=interval' % source)
        if floor > now:
            raise InvalidHistoryPlan('%s.from must not be in the future' % source)
        return mode, floor, now

    if mode == "interval":
        floor = _parse_iso(spec.get('from'), source + '.from')
        ceiling = _parse_iso(spec.get('to'), source + '.to')
        if floor >= ceiling:
            raise InvalidHistoryPlan('%s requires from < to' % source)
        return mode, floor, ceiling

    # mode == 'all'：不探测最老邮件（代价高且不可靠），由调用方显式给出 floor。
    floor = _parse_iso(spec.get('from'), source + '.from')
    if spec.get('to'):
        raise InvalidHistoryPlan('%s.to is only valid with mode=interval' % source)
    return mode, floor, now


def _legacy_spec(email_cfg, *, now, legacy_days_default):
    """把旧键映射成新规格；优先级与旧代码保持一致。"""
    if 'plugin_outlook_history_from' in email_cfg:
        return ({'mode': 'absolute', 'from': email_cfg['plugin_outlook_history_from']},
                'legacy:plugin_outlook_history_from')
    if 'plugin_outlook_recent_days' in email_cfg:
        return ({'mode': 'recent_days', 'days': email_cfg['plugin_outlook_recent_days']},
                'legacy:plugin_outlook_recent_days')
    return None, None


def resolve_folder(email_cfg, folder, *, now, legacy_days_default=3):
    """按既定优先级解析单个文件夹的历史范围。非法配置抛 InvalidHistoryPlan。"""
    overrides = email_cfg.get('folder_plans') or {}
    if not isinstance(overrides, dict):
        raise InvalidHistoryPlan('email.folder_plans must be an object')
    if folder in overrides:
        mode, floor, ceiling = normalize_spec(overrides[folder], now=now,
                                             source='email.folder_plans[%s]' % folder)
        return FolderPlan(folder, mode, floor, ceiling,
                          _fingerprint(mode, floor, ceiling), 'folder_plans')

    history = email_cfg.get('history')
    if history:
        mode, floor, ceiling = normalize_spec(history, now=now, source='email.history')
        return FolderPlan(folder, mode, floor, ceiling,
                          _fingerprint(mode, floor, ceiling), 'history')

    spec, source = _legacy_spec(email_cfg, now=now, legacy_days_default=legacy_days_default)
    if spec is None:
        # 没有任何历史意图：沿用旧的“只见近期、不建水位”路径。
        spec = {'mode': 'recent_days', 'days': legacy_days_default}
        source = 'default'
    mode, floor, ceiling = normalize_spec(spec, now=now, source=source)
    return FolderPlan(folder, mode, floor, ceiling,
                      _fingerprint(mode, floor, ceiling), source)


def resolve_all(email_cfg, folders, *, now, legacy_days_default=3):
    """解析所有授权文件夹。任一非法即整体失败，不返回部分结果。"""
    if not isinstance(folders, (list, tuple)) or not folders:
        raise InvalidHistoryPlan('no Outlook folder is authorized')
    plans, seen = [], set()
    for folder in folders:
        if folder in seen:
            continue
        seen.add(folder)
        plans.append(resolve_folder(email_cfg, folder, now=now,
                                    legacy_days_default=legacy_days_default))
    return tuple(plans)


====================================================================================================
### NEW FILE (complete): src/aimem/email/migrate.py
====================================================================================================
# EOL: LF; final_newline=False; content_lines=140
"""水位迁移：历史起点被改早时，保住已有进度，并把缺口登记为待补扫区间。

背景：progress._key() = sha256(folder, store_id, folder_id, floor)。
起点变了 scope_key 就变，旧水位不被继承——过去扫过的进度看起来归零。

这里不反算旧 key（那需要穷举 floor，不可靠），而是显式记一张索引表：
每次建立水位时登记 (folder, store_id, folder_id, floor, scope_key)，
迁移时按身份查最接近的历史水位。

迁移规则：
- 新 key 已存在      → 不动。
- 起点变早（本需求） → 继承旧 covered_to；[新floor, 旧floor) 登记为缺口。
- 起点变晚           → 旧进度仍有效，以新 floor 起步。
- 无历史水位          → 从新 floor 起步。
"""
from __future__ import annotations

from datetime import datetime, timezone

PROGRESS = 'outlook_progress'
INDEX = 'outlook_progress_index'
GAP = 'outlook_backfill_gap'


def ensure_tables(conn):
    conn.execute('CREATE TABLE IF NOT EXISTS ' + PROGRESS +
                 ' (scope_key TEXT PRIMARY KEY, covered_to TEXT NOT NULL)')
    conn.execute('CREATE TABLE IF NOT EXISTS ' + INDEX + ' ('
                 ' scope_key TEXT PRIMARY KEY, folder TEXT NOT NULL,'
                 ' store_id TEXT NOT NULL, folder_id TEXT NOT NULL, floor TEXT NOT NULL)')
    conn.execute('CREATE TABLE IF NOT EXISTS ' + GAP + ' ('
                 ' scope_key TEXT NOT NULL, gap_start TEXT NOT NULL, gap_end TEXT NOT NULL,'
                 ' done INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(scope_key, gap_start))')


def _minute(value):
    return value.astimezone(timezone.utc).replace(second=0, microsecond=0)


def register(conn, *, scope_key, folder, store_id, folder_id, floor):
    """登记水位的身份与起点，供后续迁移查找。"""
    ensure_tables(conn)
    conn.execute('INSERT INTO ' + INDEX +
                 ' (scope_key, folder, store_id, folder_id, floor) VALUES(?,?,?,?,?) '
                 'ON CONFLICT(scope_key) DO UPDATE SET floor=excluded.floor',
                 (scope_key, folder, store_id, folder_id, _minute(floor).isoformat()))


def migrate(conn, *, new_key, folder, store_id, folder_id, floor, ceiling):
    """确保 new_key 存在并尽量继承旧进度。返回迁移报告（由调用方写审计）。"""
    ensure_tables(conn)
    floor, ceiling = _minute(floor), _minute(ceiling)

    row = conn.execute('SELECT covered_to FROM ' + PROGRESS +
                       ' WHERE scope_key=?', (new_key,)).fetchone()
    if row is not None:
        register(conn, scope_key=new_key, folder=folder, store_id=store_id,
                 folder_id=folder_id, floor=floor)
        return {'status': 'already_present', 'covered_to': row[0], 'gap_days': 0.0}

    # 必须在使用新起点去查历史之前完成继承，否则会把刚登记的自己当成"历史"。
    prior = _prior_checkpoint(conn, folder, store_id, folder_id, floor, new_key)
    register(conn, scope_key=new_key, folder=folder, store_id=store_id,
             folder_id=folder_id, floor=floor)
    if prior is None:
        conn.execute('INSERT INTO ' + PROGRESS + ' (scope_key, covered_to) VALUES(?,?)',
                     (new_key, floor.isoformat()))
        return {'status': 'fresh', 'covered_to': floor.isoformat(), 'gap_days': 0.0}

    old_floor, old_covered = prior
    # 旧覆盖已伸到新起点之后：直接继承，不需要补扫。
    if old_covered <= floor:
        conn.execute('INSERT INTO ' + PROGRESS + ' (scope_key, covered_to) VALUES(?,?)',
                     (new_key, floor.isoformat()))
        return {'status': 'inherited', 'covered_to': floor.isoformat(), 'gap_days': 0.0}

    # 新起点早于旧起点：旧进度仍然有效，但 [floor, old_floor) 从没扫过，
    # 必须登记为缺口，否则这段历史会永远静默地缺失。
    if old_floor > floor:
        inherit = min(old_covered, ceiling)
        conn.execute('INSERT INTO ' + PROGRESS + ' (scope_key, covered_to) VALUES(?,?)',
                     (new_key, inherit.isoformat()))
        conn.execute('INSERT INTO ' + GAP + ' (scope_key, gap_start, gap_end, done)'
                     ' VALUES(?,?,?,0) ON CONFLICT(scope_key, gap_start) DO NOTHING',
                     (new_key, floor.isoformat(), _minute(old_floor).isoformat()))
        return {'status': 'inherited_with_gap', 'covered_to': inherit.isoformat(),
                'gap_days': round((_minute(old_floor) - floor).total_seconds() / 86400.0, 2),
                'prior_floor': _minute(old_floor).isoformat()}

    # 旧起点不晚于新起点：旧覆盖已经包含新起点之后的全部已扫内容，直接继承。
    conn.execute('INSERT INTO ' + PROGRESS + ' (scope_key, covered_to) VALUES(?,?)',
                 (new_key, min(old_covered, ceiling).isoformat()))
    return {'status': 'inherited', 'covered_to': min(old_covered, ceiling).isoformat(),
            'gap_days': 0.0}



def _prior_checkpoint(conn, folder, store_id, folder_id, floor, exclude_key):
    """同身份、已覆盖范围与新区间有交集的历史水位。

    不能用 SQL 的 `floor < ?` 比较：时间戳是带偏移的 ISO 文本，字典序与时间序
    不一致（"-05:00" / "+08:00" 等偏移会让 ORDER BY 彻底错乱）。这里取回候选后
    在 Python 里用 datetime 比较。

    选取规则：优先「起点 <= 新起点 且 覆盖到新起点之后」的那个（真正重叠），
    其次取覆盖得最远的那个——宁可少继承，也不能把不重叠的进度错认成已扫。
    """
    rows = conn.execute(
        'SELECT i.floor, p.covered_to FROM ' + INDEX + ' i JOIN ' + PROGRESS + ' p'
        ' ON p.scope_key = i.scope_key WHERE i.folder=? AND i.store_id=? AND i.folder_id=?'
        ' AND i.scope_key<>?', (folder, store_id, folder_id, exclude_key)).fetchall()
    overlapping, later = [], []
    for raw_floor, covered in rows:
        try:
            old_floor = _minute(datetime.fromisoformat(raw_floor))
            old_covered = _minute(datetime.fromisoformat(covered))
        except (TypeError, ValueError):
            continue
        if old_floor <= floor and old_covered > floor:
            overlapping.append((old_floor, old_covered))
        elif old_covered > floor:
            later.append((old_floor, old_covered))
    if overlapping:
        return min(overlapping, key=lambda pair: pair[0])
    if later:
        return min(later, key=lambda pair: pair[0])
    return None


def pending_gaps(conn, scope_key):
    """尚未补扫的缺口区间（时间正序）。"""
    ensure_tables(conn)
    return [(datetime.fromisoformat(s), datetime.fromisoformat(e)) for s, e in
            conn.execute('SELECT gap_start, gap_end FROM ' + GAP +
                         ' WHERE scope_key=? AND done=0 ORDER BY gap_start', (scope_key,))]


def close_gap(conn, scope_key, gap_start):
    conn.execute('UPDATE ' + GAP + ' SET done=1 WHERE scope_key=? AND gap_start=?',
                 (scope_key, _minute(gap_start).isoformat()))


====================================================================================================
### NEW FILE (complete): src/aimem/email/backfill.py
====================================================================================================
# EOL: LF; final_newline=True; content_lines=331
"""历史回填调度：把"每轮每文件夹一个窗口"升级为"有预算的窗口批次 + 轮转"。

实测基线（Outlook COM，本机 9 个文件夹，33 天窗口）：
- 单次 scan_window 固定开销 110-150ms，与跨度基本无关；
- 每封邮件约 20ms；
- 两年（709 天）约 22 个窗口/文件夹，总计约 1 分钟。

因此默认每文件夹每轮 40 个窗口（≈3.6 年跨度），一次同步即可覆盖两年。
预算存在是为了防止单个文件夹异常（超密、网络盘）拖垮整轮，不是为了限速。
"""
from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone

from .progress import Window, _minute
from .plan_spec import MAX_SPAN_HOURS

class _DenseWindow(RuntimeError):
    """扫描窗口被截断：本窗口邮件数超过 limit，必须细化后重试。"""


# 细化最多 8 级：33 天 / 2^8 ≈ 3 小时。再密的文件夹应调大 scan limit 而不是无限细分。
DENSE_MAX_DEPTH = 8


DEFAULT_BUDGET = {
    "max_windows_per_folder": 40,   # 每文件夹每轮窗口上限（40 x 33d ≈ 3.6 年）
    "wall_ms": 240000,              # 单轮墙钟预算，防异常文件夹拖垮整轮
    "stop_on_errors": 3,            # 累计错误数超过即收尾
}


@dataclass
class Task:
    folder: str
    scope_key: str
    window: Window
    kind: str          # "forward" | "gap"
    priority: int


@dataclass
class PlanOutcome:
    tasks: list = field(default_factory=list)
    caught_up: list = field(default_factory=list)
    remaining_days: dict = field(default_factory=dict)
    truncated: dict = field(default_factory=dict)
    migrations: dict = field(default_factory=dict)
    dense: dict = field(default_factory=dict)
    ceilings: dict = field(default_factory=dict)


def budget_settings(email_cfg):
    """读取 email.budget，非法值回落默认（预算不是安全边界，宽容即可）。"""
    raw = (email_cfg or {}).get('budget') or {}
    if not isinstance(raw, dict):
        return dict(DEFAULT_BUDGET)
    out = dict(DEFAULT_BUDGET)
    for key, default in DEFAULT_BUDGET.items():
        value = raw.get(key, default)
        if isinstance(value, bool) or not isinstance(value, (int, float)) or value < 0:
            continue
        out[key] = int(value)
    if out['max_windows_per_folder'] < 1:
        out['max_windows_per_folder'] = 1
    return out


def plan_windows(conn, plans, identities, *, now, budget=None, gaps_of=None):
    """为每个文件夹规划本轮窗口。纯决策：只读 DB，不扫描。

    now 必须由调用方统一传入并冻结，否则各文件夹的 ceiling 不一致，
    窗口拼接会出现 1 分钟缝隙或重叠。
    """
    from . import migrate as M

    budget = budget or DEFAULT_BUDGET
    now = _minute(now)
    outcome = PlanOutcome()
    per_folder = max(1, int(budget.get('max_windows_per_folder', 40)))
    span = timedelta(hours=MAX_SPAN_HOURS)

    for plan in plans:
        identity = identities.get(plan.folder)
        if identity is None:
            continue
        key = _scope_key(plan, identity)
        merged = M.migrate(conn, new_key=key, folder=plan.folder,
                           store_id=identity[0], folder_id=identity[1],
                           floor=plan.floor, ceiling=plan.ceiling)

        # 缺口优先：起点改早后遗留的空洞必须先补，否则历史永远缺失。
        # 缺口可能长达数百天，必须按同一跨度上限切片——单个扫描窗口永远不超过
        # MAX_SPAN_HOURS，否则后端会直接拒绝。
        gap_used = 0
        for gap_start, gap_end in M.pending_gaps(conn, key):
            cursor = gap_start
            while cursor < gap_end and gap_used < per_folder:
                end = min(cursor + span, gap_end)
                outcome.tasks.append(Task(plan.folder, key, Window(cursor, end),
                                          "gap", 0))
                cursor = end
                gap_used += 1
            if gap_used >= per_folder:
                break

        cursor = _covered_to(conn, key)
        ceiling = min(plan.ceiling, now)
        remaining = max(0, (ceiling - cursor).total_seconds() / 86400.0)
        outcome.remaining_days[plan.folder] = round(remaining, 1)
        outcome.ceilings[plan.folder] = ceiling

        # 密集退化：上一轮被截断的窗口，本轮把跨度缩小一半再试。
        depth = dense_depth(conn, key)
        folder_span = span / (2 ** depth) if depth else span
        outcome.dense[plan.folder] = depth

        # 前向窗口与缺口共享同一个窗口预算，避免缺口挤爆一轮。
        # 旧实现 count = per_folder - gap_budget：无缺口时 gap_budget=per_folder
        # → count=per_folder → 循环条件恒假，前向窗口一个都不排（真机靠缺口路径
        # 才碰巧跑通）。改为显式累计已用窗口数。
        count = gap_used
        while cursor < ceiling and count < per_folder:
            end = min(cursor + folder_span, ceiling)
            outcome.tasks.append(Task(plan.folder, key, Window(cursor, end),
                                      "forward", 10))
            cursor = end
            count += 1
        if cursor >= ceiling:
            outcome.caught_up.append(plan.folder)
        else:
            outcome.truncated[plan.folder] = round(
                (ceiling - cursor).total_seconds() / 86400.0, 1)
        outcome.migrations[plan.folder] = merged

    # 迁移结果必须落盘：run_batch 中途回滚时不能把水位的建立一起撤掉，
    # 否则下一次规划又会重复建表、重复登记，且进度永远无法累积。
    conn.commit()
    return outcome


def _scope_key(plan, identity):
    from .progress import _key
    return _key(plan.folder, identity[0], identity[1], plan.floor)


DENSE_TABLE = 'outlook_dense_state'


def dense_depth(conn, key):
    """该文件夹当前需要细化的深度（0 = 正常跨度）。"""
    conn.execute('CREATE TABLE IF NOT EXISTS ' + DENSE_TABLE +
                 ' (scope_key TEXT PRIMARY KEY, depth INTEGER NOT NULL DEFAULT 0)')
    row = conn.execute('SELECT depth FROM ' + DENSE_TABLE +
                       ' WHERE scope_key=?', (key,)).fetchone()
    return int(row[0]) if row else 0


def bump_dense(conn, key, *, maximum=None):
    """窗口被截断后加深一级，使下一轮用更细的窗口重试。"""
    depth = dense_depth(conn, key) + 1
    if maximum is not None:
        depth = min(depth, maximum)
    conn.execute('INSERT INTO ' + DENSE_TABLE + ' (scope_key, depth) VALUES(?,?) '
                 'ON CONFLICT(scope_key) DO UPDATE SET depth=excluded.depth',
                 (key, depth))
    return depth


def clear_dense(conn, key):
    """该文件夹恢复正常跨度。"""
    dense_depth(conn, key)          # 确保表存在
    conn.execute('UPDATE ' + DENSE_TABLE + ' SET depth=0 WHERE scope_key=?', (key,))


def _covered_to(conn, key):
    row = conn.execute('SELECT covered_to FROM outlook_progress WHERE scope_key=?',
                       (key,)).fetchone()
    if row is None:
        return None
    return _minute(datetime.fromisoformat(row[0]))


def _ceiling_of(outcome, task, now):
    """该文件夹本轮允许推进到的上界（已统一冻结，不会随时间漂移）。"""
    return min(outcome.ceilings.get(task.folder, now), now)


def run_batch(conn, outcome, backend, identities, *, scan, ingest, now,
              budget=None, on_error=None):
    """按任务顺序执行；每个窗口成功后立刻推进水位并提交。

    scan(folder, identity, window) -> (window, RecentEmailScan)
    ingest(folder, identity, window, hits, counters) -> None（逐封入库并自行提交）

    水位只在窗口被完整扫描且入库无错时推进——这是唯一的不变量。
    """
    from time import monotonic

    from . import migrate as M
    from .progress import advance

    budget = budget or DEFAULT_BUDGET
    started = monotonic()
    stats = {
        "windows_total": len(outcome.tasks), "windows_done": 0,
        "windows_failed": 0, "deferred": 0, "dense": 0,
        "new": 0, "seen": 0, "scanned": 0, "errors": 0, "wall_ms": 0,
        "ingest_errors": 0, "ingested_new": 0, "ingested_seen": 0,
        "failures": [],
    }
    limit_ms = int(budget.get('wall_ms', 240000))
    error_cap = int(budget.get('stop_on_errors', 3))
    dense_bumped = set()

    for index, task in enumerate(outcome.tasks):
        if stats['errors'] >= error_cap:
            stats['deferred'] += len(outcome.tasks) - index
            stats["aborted"] = "error_budget"
            break
        if (monotonic() - started) * 1000 > limit_ms:
            stats['deferred'] += len(outcome.tasks) - index
            stats["aborted"] = "wall_budget"
            break

        if task.scope_key in dense_bumped:
            # 本轮该文件夹已判定为过于密集，剩余窗口留到下一轮用更细跨度处理。
            stats['deferred'] += 1
            continue
        identity = identities.get(task.folder)
        if identity is None:
            stats['windows_failed'] += 1
            stats['errors'] += 1
            continue
        counters = {'new': 0, 'seen': 0, 'errors': 0}
        ingested = {'new': 0, 'seen': 0}
        try:
            window, recent = scan(task.folder, identity, task.window)
            stats['scanned'] += 1
            stats['errors'] += int(getattr(recent, 'errors', 0) or 0)
            if getattr(recent, 'truncated', False):
                # 窗口内邮件数超过 limit，说明这个窗口没扫全。此时绝不能推进
                # 水位——否则被截掉的邮件会被永久跳过。交给下一轮用更细的
                # 窗口重试（dense_depth 由 plan_windows 逐轮细化）。
                stats['dense'] = stats.get('dense', 0) + 1
                raise _DenseWindow(window)
            ingest(task.folder, identity, window, recent.hits, counters)
            # ingest 内部逐封提交：即使后面判定窗口失败，这些邮件也已经落库。
            # 所以 new/seen 必须立刻累加，否则统计会漏报已经生效的入库
            # （真机上出现过 idx +1 而 new=0 的矛盾）。
            ingested['new'] += counters['new']
            ingested['seen'] += counters['seen']
            # 单封邮件入库失败的处理：
            # - 少量离散失败（正文读取超时、单封解析异常）属正常噪声。若整窗回退，
            #   两年历史里只要有几封坏邮件，这个文件夹就永远推不动（旧实现正是
            #   因此让窗口永久卡死）。
            # - 但失败率过高说明是系统性故障（权限/身份/后端不可用），此时必须
            #   回退并不推进水位，否则会静默跳过整段历史。
            failed = int(counters.get('errors') or 0)
            if failed:
                stats['ingest_errors'] = stats.get('ingest_errors', 0) + failed
                # 封级失败根因留痕（R-EMAIL-10）：即使窗口整体推进，也要能排查
                # 是哪一窗、什么原因。只记摘要，不含邮件正文。
                detail = counters.get('first_error')
                if detail and len(stats['failures']) < 20:
                    stats['failures'].append({
                        'folder': task.folder, 'kind': task.kind,
                        'window': [task.window.start.isoformat(), task.window.end.isoformat()],
                        'error': ('ingest(%d): %s' % (failed, detail))[:200]})
                attempted = failed + int(ingested['new']) + int(ingested['seen'])
                if failed * 2 > attempted:
                    raise RuntimeError('ingest failure rate too high (%d/%d)' % (failed, attempted))
            if task.kind == 'gap':
                # 缺口窗口在 covered_to 之下，推进水位会倒退；只用标记表记录完成。
                M.close_gap(conn, task.scope_key, task.window.start)
            else:
                # 前向窗口串行推进：plan_windows 生成的起点链在批次开始时是对的，
                # 但每推进一个窗口，后续窗口的起点就相对水位前移了一段。
                # 执行时以真实水位为起点重锚定，跨度保持不变——这样既维持了
                # CAS 的"只能从当前检查点向前推进"语义，也不会因预排起点失配。
                current = _covered_to(conn, task.scope_key)
                if current is None or current > window.end:
                    raise RuntimeError('Outlook checkpoint changed')
                span_seconds = (window.end - window.start).total_seconds()
                window = Window(current, min(current + timedelta(seconds=span_seconds),
                                            _ceiling_of(outcome, task, now)))
                if window.end <= window.start:
                    raise RuntimeError('Outlook checkpoint changed')
                if not advance(conn, task.scope_key, window, complete=True):
                    raise RuntimeError('Outlook checkpoint changed')
            conn.commit()
            stats['windows_done'] += 1
            if task.kind != 'gap':
                # 前向窗口成功说明该跨度已能扫全，恢复正常跨度。
                clear_dense(conn, task.scope_key)
            conn.commit()
        except _DenseWindow as exc:
            # 密集窗口是可恢复状态，不是硬错误：加深一级后下一轮重试，
            # 且不计入 stop_on_errors，避免一个密集文件夹拖垮整轮。
            conn.rollback()
            stats['windows_failed'] += 1
            # 每轮每个文件夹最多加深一级：同一轮里 22 个窗口都被截断，
            # 说明的是"这个跨度太粗"，而不是"要连降 22 级"。
            if task.scope_key not in dense_bumped:
                dense_bumped.add(task.scope_key)
                bump_dense(conn, task.scope_key, maximum=DENSE_MAX_DEPTH)
                conn.commit()
            if on_error is not None:
                on_error(task, exc)
        except Exception as exc:
            conn.rollback()
            stats['windows_failed'] += 1
            stats['errors'] += 1
            # 失败必须能自解释：只报 errors=1 而不写清哪个文件夹、什么异常，
            # 增量卡住时无从排查（真机上 CAC - SYS 曾失败一次却无任何线索）。
            failures = stats.setdefault('failures', [])
            if len(failures) < 20:
                failures.append({'folder': task.folder, 'kind': task.kind,
                                 'window': [task.window.start.isoformat(),
                                            task.window.end.isoformat()],
                                 'error': '%s: %s' % (type(exc).__name__, str(exc)[:200])})
            if on_error is not None:
                on_error(task, exc)
        # ingest 内部逐封提交，落库量与窗口成败无关：无论走哪条分支，
        # 已入库的邮件都必须计入统计（真机上曾出现 idx +1 而 new=0）。
        stats['ingested_new'] += ingested['new']
        stats['ingested_seen'] += ingested['seen']

    stats['wall_ms'] = int((monotonic() - started) * 1000)
    return statsvv
````

---

## §E 原件四：最后一层（B → C）

来源：`docs/aimem-0.1.26-review/04session.txt`（96512 字节，1916 行，SHA-256 前 16 位 `8926dcac10fd8ec4`）。用途：只评审增量层时只看这个：11 文件 diff + 6 个新模块全文。

````text
# unified diff: shipped local-aimem-memory-0.1.26.tgz -> current working tree
# Scope: fix-backfill-runtime-and-observability + UI/UX layer (last OpenSpec change).

====================================================================================================
### FILE: client.cjs
====================================================================================================
# EOL: old=LF new=LF; old_final_newline=True new_final_newline=True
--- shipped/client.cjs
+++ current/client.cjs
@@ -49,6 +49,58 @@
       return new Promise(resolve => setTimeout(resolve, ms));
     }
 
+    /** 最近一次邮件同步的可观测摘要：进度、剩余工作量、失败根因（R-EMAIL-10）。 */
+    function MailRunSummary(props) {
+      const run = props.run || {};
+      const total = Number(run.windows_total) || 0;
+      const done = Number(run.windows_done) || 0;
+      const failed = Number(run.windows_failed) || 0;
+      const caughtUp = Number(run.caught_up) || 0;
+      const pending = Number(run.folders_pending) || 0;
+      const remaining = run.remaining_days && typeof run.remaining_days === 'object'
+        ? Object.values(run.remaining_days).reduce((a, b) => a + (Number(b) || 0), 0) : 0;
+      const rounds = Number(run.est_rounds_remaining) || 0;
+      const errs = (Number(run.errors) || 0) + (Number(run.ingest_errors) || 0);
+      const ok = run.status === 'ok';
+      const pctText = total ? Math.round((done / total) * 100) + '%' : '—';
+      const failures = Array.isArray(run.failures) ? run.failures : [];
+      const [open, setOpen] = useState(false);
+      return h('div', { style: { marginTop: 10, padding: '10px 12px', background: CARD, borderRadius: 8 } },
+        h('div', { style: { display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' } },
+          h('span', { style: { fontSize: 13, fontWeight: 600, color: TEXT } }, '最近邮件同步'),
+          h('span', { style: { fontSize: 12, color: ok ? ACCENT : DANGER } },
+            ok ? '完成' : String(run.status || '未知')),
+          total ? h('span', { style: { fontSize: 12, color: MUTED } },
+            '窗口 ' + done + '/' + total + '（' + pctText + '）'
+            + (failed ? '，失败 ' + failed : '')
+            + '，追平文件夹 ' + caughtUp
+            + (pending ? '，待续 ' + pending : '')) : null,
+          run.wall_ms != null ? h('span', { style: { fontSize: 12, color: FAINT } },
+            (Number(run.wall_ms) / 1000).toFixed(1) + 's') : null),
+        total ? h('div', {
+          style: { marginTop: 6, height: 4, borderRadius: 2, background: LINE, overflow: 'hidden' },
+          role: 'progressbar', 'aria-valuenow': done, 'aria-valuemin': 0, 'aria-valuemax': total,
+        }, h('div', { style: { width: pctText, height: '100%', background: failed ? DANGER : ACCENT } })) : null,
+        h('div', { style: { marginTop: 6, fontSize: 12, color: MUTED } },
+          '新增 ' + (Number(run.new) || 0) + ' 封'
+          + (remaining > 0 ? '；剩余约 ' + remaining.toFixed(1) + ' 天历史'
+            + (rounds ? '，预计还需 ' + rounds + ' 轮' : '') : '；历史已追平')
+          + (errs ? '；错误 ' + errs : '')
+          + (Number(run.dense_windows) ? '；密集窗口 ' + run.dense_windows + '（下轮自动细化）' : '')),
+        run.error_type ? h('div', { style: { marginTop: 4, fontSize: 12, color: DANGER } },
+          run.error_type + (run.error_detail ? '：' + String(run.error_detail).slice(0, 200) : '')) : null,
+        failures.length ? h('div', { style: { marginTop: 6 } },
+          h('button', {
+            style: { ...S.ghost, fontSize: 12, padding: '2px 8px' },
+            onClick: () => setOpen(!open),
+            'aria-expanded': open,
+          }, (open ? '收起' : '展开') + '失败明细（' + failures.length + '）'),
+          open ? h('ul', { style: { margin: '6px 0 0', paddingLeft: 18, fontSize: 12, color: MUTED } },
+            failures.map((f, i) => h('li', { key: i, style: { marginBottom: 4 } },
+              h('span', { style: { color: TEXT } }, String(f.folder || '?') + ' [' + String(f.kind || '?') + '] '),
+              String(f.error || '').slice(0, 200)))) : null) : null);
+    }
+
     function fmtTime(value) {
       if (!value) return '无';
       const text = String(value);
@@ -65,10 +117,18 @@
       const mail = status.outlook && status.outlook.enabled
         ? status.outlook.folders + ' 个已授权文件夹'
         : '未授权';
+      const run = status.outlook && status.outlook.last_run;
+      const runText = run
+        ? '；最近邮件同步：窗口 ' + (run.windows_done || 0) + '/' + (run.windows_total || 0)
+          + '，追平 ' + (run.caught_up || 0) + ' 个文件夹'
+          + (run.est_rounds_remaining ? '，预计还需 ' + run.est_rounds_remaining + ' 轮' : '，历史已追平')
+        : '';
       return '结论记忆 ' + status.active + ' 条 / 候选 ' + status.candidates
         + ' 条；证据 ' + status.evidence + ' 条；向量覆盖 ' + status.embedded_active + '/' + status.active
         + '（' + pct(status.embedded_active, status.active) + '）；邮件 ' + mail
         + '；上次成功同步 ' + fmtTime(status.last_success_at)
+        + runText
+        + (status.stale_runtime ? '；注意：插件代码已更新但服务仍在跑旧代码，需要重启' : '')
         + (status.llm && status.llm.enabled ? '；LLM 已启用' : '；LLM 未启用') + '。';
     }
 
@@ -91,6 +151,9 @@
         '',
         '1. 调用 sync_now(include_outlook=true)；返回 busy 就按 retry_after_ms 等一次再重试，仍然 busy 就停下说明。',
         '2. 只报告这次真实发生的变化：各来源的新增/跳过/错误数、邮件新增/已见/错误、向量补齐数、图谱变化和耗时。',
+        '   邮件部分还要报进度：windows_done/windows_total、caught_up（追平的文件夹数）、remaining_days 与',
+        '   est_rounds_remaining（还剩多少历史、预计几轮）；有 failures 或 error_detail 就照实摘录原因。',
+        '   status 里 stale_runtime=true 时提醒我重启插件（代码改了但服务还在跑旧代码）。',
         '3. 没有变化就直接说「无变化」。',
         '4. Outlook 还没授权时，include_outlook=true 会返回 not_configured，这是预期结果，照实说一句继续。',
         '5. 不要新建或修改定时任务，也不要修改来源、授权或模型配置，不要删除任何记忆或证据。',
@@ -112,7 +175,9 @@
         '第一步，先问我这三件事，一次问完，我按编号回答；能从上面状态确定的就不用重复问：',
         '1. 这次消化哪些来源：只 DSH 会话，还是再加上 Outlook 邮件？',
         '2. Outlook 从什么时候开始回填：只扫最近几天，还是给我一个开始日期？',
-        '   回填起点只能用本机命令行设置；每个文件夹每次同步只向历史推进一天，历史多的话要跑好几次增量。',
+        '   回填起点在本机配置的 email.history 里声明（absolute/interval/recent_days/all 四种模式）。',
+        '   一次同步按预算批次推进：每文件夹每轮最多 40 个窗口、每窗口最长 33 天，两年历史通常一轮扫完；',
+        '   没扫完会报 remaining_days 和 est_rounds_remaining，再跑增量即可续上，进度不会丢。',
         '3. 要不要建一个每日增量任务？要的话几点跑；不要就跳过。',
         '',
         '第二步，收到回答后按顺序做，并逐项回报：',
@@ -293,7 +358,8 @@
           '启用 LLM 消化（同步时用当前模型抽结论、实体和关系）'),
 
         h('div', { style: { ...S.hint, marginTop: -8, marginBottom: 10 } },
-          '模型抽出的事实置信度 ≥0.9 会在同步收尾自动生效；更低的留在候选。'),
+          '同步收尾按质量分自动裁决（置信度、谓词、锚定、复述、来源五因子加权）：'
+          + '≥0.68 生效，0.50–0.68 为弱记忆（可召回、30 天 TTL），更低否决。阈值可在本机配置 quality 里调。'),
 
         h('label', { style: { ...S.check, margin: '0 0 8px' } },
           h('input', {
@@ -417,6 +483,12 @@
 
           error ? h(ErrorBanner, { text: error }) : null,
           notice ? h('div', { style: S.banner }, notice) : null,
+          status && status.stale_runtime ? h('div', {
+            style: { ...S.banner, borderLeft: '3px solid ' + DANGER, color: DANGER },
+            role: 'alert',
+          }, '插件代码在本进程启动后被修改，当前服务仍在运行旧代码（指纹 '
+            + (status.code_fingerprint || '?') + ' ≠ 磁盘 ' + (status.disk_fingerprint || '?')
+            + '）。请重启 aimem 插件或 DSH 使新代码生效；重启前同步结果可能不符合最新配置。') : null,
 
           h('section', { style: S.section },
             h('div', { style: S.sectionHead },
@@ -444,7 +516,9 @@
               '上次成功同步：' + (status ? fmtTime(status.last_success_at) : '—')
               + (status && status.last_error ? '；最近错误：' + status.last_error : '')
               + '。回填起点：' + (status && status.outlook && status.outlook.history_from
-                ? status.outlook.history_from : '未设置（只扫最近 ' + (status ? status.sync_days : 3) + ' 天）') + '。')),
+                ? status.outlook.history_from : '未设置（只扫最近 ' + (status ? status.sync_days : 3) + ' 天）') + '。'),
+            status && status.outlook && status.outlook.last_run
+              ? h(MailRunSummary, { run: status.outlook.last_run }) : null),
 
           h('section', { style: S.section },
             h('div', { style: S.sectionHead },

====================================================================================================
### FILE: plugin_runtime.py
====================================================================================================
# EOL: old=LF new=LF; old_final_newline=True new_final_newline=True
--- shipped/plugin_runtime.py
+++ current/plugin_runtime.py
@@ -29,6 +29,11 @@
 from aimem.config import Config
 from aimem.mcp_server import Api, _ensure_utf8, build_server
 from aimem.sync_lock import SyncBusy, sync_lock
+
+# 启动即冻结关键模块内容指纹（R-EMAIL-10）：此后磁盘代码再被修改，
+# status 会报 stale_runtime=true 提示重启。必须在任何业务调用之前。
+from aimem import runtime_freshness as _freshness
+_freshness.memory_fingerprint()
 
 def load_local() -> tuple[Config, bool]:
     cfg = Config.load()
@@ -43,6 +48,7 @@
     # The legacy CLI setting is not a plugin sync grant. This override is
     # in-memory only; only an authorized, explicit sync_now call can enable it.
     cfg.email = {**cfg.email, "sync_enabled": False, "scoped_folders": _local_outlook_grant(cfg.email)}
+    _materialize_history_window(cfg)
     # The model follows the harness selection (host ctx.llm bridge); the plugin
     # stores only digest preferences. Never persist the runtime-only overrides
     # below; never expand queries against a remote service.
@@ -50,6 +56,47 @@
     cfg.embedding = {"enabled": True, "provider": "local-bge",
                      "allow_remote_query_expansion": False}
     return cfg, prepared
+
+
+HISTORY_DAYS_KEY = "plugin_outlook_recent_days"
+HISTORY_FROM_KEY = "plugin_outlook_history_from"
+
+
+def _materialize_history_window(cfg) -> None:
+    """把"最近 N 天"一次性物化成绝对 UTC 起点，写回 config.json。
+
+    没有这一步，"N 天"是滑动窗口，水位 covered_to 永远追不上 now，
+    增量同步就退化成每次全量重扫。只写一次，之后水位自己向前推进。
+    """
+    email = cfg.email or {}
+    if HISTORY_FROM_KEY in email:
+        return
+    days = email.get(HISTORY_DAYS_KEY)
+    if not isinstance(days, (int, float)) or isinstance(days, bool):
+        return
+    from datetime import datetime, timedelta, timezone
+
+    floor = (datetime.now(timezone.utc) - timedelta(days=max(1, int(days))))
+    floor = floor.replace(second=0, microsecond=0)
+    try:
+        from aimem.config import Config as _C
+        fresh = _C.load()
+        if HISTORY_FROM_KEY in fresh.email:
+            cfg.email[HISTORY_FROM_KEY] = fresh.email[HISTORY_FROM_KEY]
+            return
+        fresh.email[HISTORY_FROM_KEY] = floor.isoformat()
+        with writer_lock(fresh.home):
+            doc = json.loads((fresh.home / "config.json").read_text(encoding="utf-8"))
+            if HISTORY_FROM_KEY not in (doc.get("email") or {}):
+                doc.setdefault("email", {})[HISTORY_FROM_KEY] = floor.isoformat()
+                (fresh.home / "config.json").write_text(
+                    json.dumps(doc, ensure_ascii=False, indent=2) + chr(10),
+                    encoding="utf-8")
+        cfg.email[HISTORY_FROM_KEY] = floor.isoformat()
+        cfg.email["window_materialized_at"] = floor.isoformat()
+    except Exception as exc:  # 物化失败不能阻断同步，但必须可见
+        print("aimem outlook window materialization skipped: %s" % type(exc).__name__,
+              file=sys.stderr)
 
 
 @contextmanager
@@ -137,11 +184,18 @@
         report["sources"] = {name: {k: val for k, val in result.items()
             if k in ("status", "files", "parsed", "skipped", "errors", "inserted", "decisions")}
             for name, result in s["sources"].items()}
+        # 回填批次的计数与摘要必须完整透传（R-EMAIL-10）：只报 new/seen 时
+        # 用户看不到进度（windows_*）、失败原因（failures/error_detail）与
+        # 剩余工作量（remaining_days/est_rounds_remaining）。白名单仍是隐私边界：
+        # 这些字段全部是计数、区间与截断摘要，不含邮件正文与本机绝对路径。
         report["outlook"] = {k: val for k, val in s.get("email", {}).items()
                              if k in ("status", "new", "seen", "skipped_non_mail", "errors", "error_type",
-                                      "decisions", "folders", "folders_failed", "folders_pending", "batches_completed",
-                                      "recheck_folders_pending", "recheck_batches_completed", "recheck_errors",
-                                      "dense_windows", "folders_identity_changed", "folders_binding_invalid")}
+                                      "error_detail", "decisions", "folders", "folders_failed", "folders_pending",
+                                      "batches_completed", "recheck_folders_pending", "recheck_batches_completed",
+                                      "recheck_errors", "dense_windows", "folders_identity_changed",
+                                      "folders_binding_invalid", "ingest_errors", "windows_total", "windows_done",
+                                      "windows_failed", "deferred", "caught_up", "remaining_days",
+                                      "est_rounds_remaining", "aborted", "wall_ms", "failures")}
         report["dreaming"] = s["dreaming"]
         # Model extraction is opt-in through config; report counters, never text.
         if s.get("llm"):
@@ -632,7 +686,14 @@
         counts = self.store.counts()
         folders = self._outlook_folders()
         snap = preferences.load(self.cfg)
-        return {"counts": counts, "maintenance": read(self.conn), "plugin": {
+        # 运行时新鲜度（R-EMAIL-10）：长驻进程内存指纹 vs 当前磁盘指纹。
+        freshness = {}
+        try:
+            from aimem import runtime_freshness
+            freshness = runtime_freshness.freshness(self.conn)
+        except Exception as exc:
+            freshness = {"stale_runtime": None, "freshness_error": str(exc)[:120]}
+        return {"counts": counts, "maintenance": read(self.conn), **freshness, "plugin": {
                 "configured": prepared, "sources": sorted(self.cfg.sources),
                 "outlook_sync": False, "outlook_sync_mode": "explicit_per_run",
                 "outlook_access": _outlook_access(self.cfg.email),
@@ -959,10 +1020,45 @@
                 conn, "SELECT COUNT(*) FROM conflict WHERE resolved=0")
             if _table_exists(conn, "plugin_sync_receipt"):
                 row = conn.execute(
-                    "SELECT last_success_at, last_attempt_at, last_error"
+                    "SELECT last_success_at, last_attempt_at, last_error, latest"
                     " FROM plugin_sync_receipt WHERE id=1").fetchone()
                 if row:
-                    status["last_success_at"], status["last_attempt_at"], status["last_error"] = row
+                    status["last_success_at"], status["last_attempt_at"], status["last_error"] = row[:3]
+                    # 面板可见的回填进度摘要（R-EMAIL-10）：只取计数与区间，不含正文/路径。
+                    try:
+                        latest = json.loads(row[3]) if row[3] else {}
+                        ol = latest.get("outlook") or {}
+                        if isinstance(ol, dict) and ol.get("status") not in (None, "disabled"):
+                            status["outlook"]["last_run"] = {
+                                k: ol.get(k) for k in (
+                                    "status", "new", "seen", "errors", "ingest_errors",
+                                    "windows_total", "windows_done", "windows_failed",
+                                    "caught_up", "folders_pending", "dense_windows",
+                                    "remaining_days", "est_rounds_remaining", "wall_ms",
+                                    "error_type", "error_detail")
+                                if ol.get(k) is not None}
+                            fails = ol.get("failures")
+                            if isinstance(fails, list) and fails:
+                                status["outlook"]["last_run"]["failures"] = [
+                                    {"folder": f.get("folder"), "kind": f.get("kind"),
+                                     "error": str(f.get("error") or "")[:200]}
+                                    for f in fails[:5] if isinstance(f, dict)]
+                    except Exception:
+                        pass
+            # 运行时新鲜度（R-EMAIL-10）：admin 是独立短命进程，对比「长驻服务启动时
+            # 冻结并落库的指纹」与「当前磁盘指纹」，不一致说明服务跑的是旧代码。
+            try:
+                from aimem import runtime_freshness as _rf
+                disk_fp = _rf.disk_fingerprint()
+                stored = conn.execute(
+                    "SELECT value FROM meta WHERE key='runtime_code_fingerprint'").fetchone() \
+                    if _table_exists(conn, "meta") else None
+                if stored and stored[0]:
+                    status["stale_runtime"] = stored[0] != disk_fp
+                    status["code_fingerprint"] = stored[0][:8]
+                    status["disk_fingerprint"] = disk_fp[:8]
+            except Exception:
+                pass
             status["embedding"]["ready"] = bool(status["embedding_model"])
         finally:
             conn.close()

====================================================================================================
### FILE: src/aimem/config.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/src/aimem/config.py
+++ current/src/aimem/config.py
@@ -86,6 +86,13 @@
         "daily": True,
     })
     decisions: dict = field(default_factory=lambda: {"projects": {}})
+    # 无人工评审：自动裁决策略（质量分阈值 + 弱记忆 TTL）。见 promote_policy.py
+    quality: dict = field(default_factory=lambda: {
+        "promote_at": 0.68,
+        "weak_at": 0.50,
+        "weak_ttl_days": 30,
+        "reject_noise": True,
+    })
     graph_business_relations: bool = True
     retention_days: int = 0          # evidence 保留天数；0 = 不清理（默认只 dry-run 报告）
 
@@ -129,6 +136,7 @@
             "retention_days": self.retention_days,
             "graph_business_relations": self.graph_business_relations,
             "decisions": self.decisions,
+            "quality": self.quality,
         }
         (self.home / "config.json").write_text(
             json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")

====================================================================================================
### FILE: src/aimem/db.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/src/aimem/db.py
+++ current/src/aimem/db.py
@@ -3,13 +3,23 @@
 v2（0.1.1）新增：memory.batch_id / extractor_version（批次纠错）、
 entity_alias（实体归一）、conflict（矛盾挂起）、llm_extract_state（防重）、
 memory_embedding / query_cache（语义召回）。旧库 init_db 时自动迁移。
+v5（0.1.27）新增：memory.quality / quality_at / decay_at（自动裁决与 TTL）、
+review_decision（无人工评审的裁决审计）。全部为 ADD COLUMN / CREATE TABLE，
+不重建 memory 表，不破坏既有 CHECK 与索引。
 """
 from __future__ import annotations
 
 import sqlite3
 from pathlib import Path
 
-SCHEMA_VERSION = "4"
+SCHEMA_VERSION = "5"
+
+# 自动裁决新增列（幂等 ADD COLUMN；旧库在 init_db 时补齐）
+_MEMORY_EXTRA_COLUMNS = (
+    ("quality", "REAL"),
+    ("quality_at", "TEXT"),
+    ("decay_at", "TEXT"),
+)
 
 DDL = """
 CREATE TABLE IF NOT EXISTS meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
@@ -40,6 +50,16 @@
 CREATE UNIQUE INDEX IF NOT EXISTS idx_memory_fact ON memory(subject, predicate, value, scope);
 CREATE INDEX IF NOT EXISTS idx_memory_batch ON memory(batch_id);
 
+CREATE TABLE IF NOT EXISTS review_decision (
+  memory_id  TEXT PRIMARY KEY,
+  action     TEXT NOT NULL CHECK (action IN ('promote','weak','reject','expire')),
+  quality    REAL,
+  reason     TEXT,
+  policy_ver TEXT NOT NULL,
+  decided_at TEXT NOT NULL
+);
+CREATE INDEX IF NOT EXISTS idx_review_decision_action ON review_decision(action, decided_at);
+
 CREATE TABLE IF NOT EXISTS evidence (
   evidence_id  TEXT PRIMARY KEY,
   kind         TEXT NOT NULL,
@@ -189,14 +209,20 @@
 
 
 def _migrate(conn: sqlite3.Connection) -> None:
-    """v1 -> v2：给已存在的 memory 表补列（幂等）。"""
+    """v1 -> v2 / v4 -> v5：给已存在的 memory 表补列（幂等）。"""
     try:
         cols = {r[1] for r in conn.execute("PRAGMA table_info(memory)")}
         for col in ("batch_id", "extractor_version"):
             if col not in cols:
                 conn.execute("ALTER TABLE memory ADD COLUMN %s TEXT" % col)
+        # v5：自动裁决列。ADD COLUMN 不重建表，不触碰既有 CHECK。
+        for col, typ in _MEMORY_EXTRA_COLUMNS:
+            if col not in cols:
+                conn.execute("ALTER TABLE memory ADD COLUMN %s %s" % (col, typ))
     except Exception:
-        pass
+        # 表不存在（全新库）时无-op；其它错误不得静默——交给上层 init_db 暴露。
+        if conn.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='memory'").fetchone():
+            raise
 
 
 def init_db(conn: sqlite3.Connection) -> None:

====================================================================================================
### FILE: src/aimem/email/backend.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/src/aimem/email/backend.py
+++ current/src/aimem/email/backend.py
@@ -22,6 +22,9 @@
     skipped_non_mail: int = 0
     errors: int = 0
     truncated: bool = False
+    # 截断时最后一条已检查邮件的 ReceivedTime（UTC ISO）。水位分页靠它续扫，
+    # 避免"按索引截断"与"按时间切窗"语义错配导致的重复/漏扫。
+    last_received: str = ""
 
 
 class FolderIdentityChanged(ValueError):

====================================================================================================
### FILE: src/aimem/email/outlook_com.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/src/aimem/email/outlook_com.py
+++ current/src/aimem/email/outlook_com.py
@@ -27,6 +27,9 @@
 _RETRYABLE = (0x8001010A, 0x80010105, 0x8001010B)   # busy / rejected call 等
 _OL_MAIL = 43  # OlObjectClass.olMail: not MeetingItem, ReportItem, etc.
 _RECEIVED_PROP = 'http://schemas.microsoft.com/mapi/proptag/0x0E060040'
+# 单次扫描窗口的最大跨度。历史回填需要长跨度，但一次扫描超过约一个月时
+# MAPI Restrict 的固定成本会超过收益，且中断丢掉的进度也更多。
+_MAX_SCAN_HOURS = 792
 
 
 def _received_utc(item):
@@ -304,7 +307,7 @@
         start, end = window.start, window.end
         if (not exact_folder_path(folder) or not 1 <= limit <= 1000
                 or any(t.utcoffset() is None or t.second or t.microsecond for t in (start, end))
-                or not timedelta(0) < end - start <= timedelta(days=1)):
+                or not timedelta(0) < end - start <= timedelta(hours=_MAX_SCAN_HOURS)):
             raise ValueError("Invalid Outlook scan window")
         start, end = (t.astimezone(timezone.utc) for t in (start, end))
         prop = f'"{_RECEIVED_PROP}"'
@@ -328,6 +331,7 @@
                     received = _received_utc(item)
                     if not start <= received < end:
                         raise ValueError("Outlook returned mail outside the authorized window")
+                    result.last_received = received.isoformat()
                     entry = str(item.EntryID or "")
                     if not entry:
                         raise ValueError("Missing Outlook mail identity")

====================================================================================================
### FILE: src/aimem/email/progress.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/src/aimem/email/progress.py
+++ current/src/aimem/email/progress.py
@@ -76,8 +76,14 @@
         return False
     if window.end <= window.start or window.start != _minute(window.start) or window.end != _minute(window.end):
         raise ValueError("Invalid Outlook interval")
+    # CAS 必须按「时刻」比较，不能按字符串比较：存量水位可能是 +08:00 形式，
+    # 而调用方传入的是规范化后的 +00:00，逐字符比对会永远失配。
+    row = conn.execute("SELECT covered_to FROM outlook_progress WHERE scope_key=?",
+                       (key,)).fetchone()
+    if row is None or _minute(datetime.fromisoformat(row[0])) != window.start:
+        return False
     result = conn.execute("UPDATE outlook_progress SET covered_to=? WHERE scope_key=? AND covered_to=?",
-                          (window.end.isoformat(), key, window.start.isoformat()))
+                          (window.end.isoformat(), key, row[0]))
     return result.rowcount == 1
 
 

====================================================================================================
### FILE: src/aimem/ledger.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/src/aimem/ledger.py
+++ current/src/aimem/ledger.py
@@ -12,6 +12,7 @@
 import sqlite3
 
 from .db import fts_delete, fts_insert
+from .redact import redact
 from .util import clip, now_iso, stable_id
 
 _VALID_STATUS = ("candidate", "active", "superseded", "retracted", "rejected")
@@ -33,10 +34,12 @@
     def add_evidence(self, *, kind, source_type, source_id, locator="", speaker="",
                      ts="", excerpt="", content_hash="") -> str:
         eid = stable_id("ev", source_type, source_id, locator, content_hash or clip(excerpt, 64))
+        # 凭据脱敏：证据落库即不可还原。指纹仍用原文 content_hash，保持幂等。
+        excerpt = clip(redact(excerpt), 600)
         cur = self.conn.execute(
             "INSERT OR IGNORE INTO evidence(evidence_id, kind, source_type, source_id, locator,"
             " speaker, ts, excerpt, content_hash, created_at) VALUES(?,?,?,?,?,?,?,?,?,?)",
-            (eid, kind, source_type, source_id, locator, speaker, ts, clip(excerpt, 600),
+            (eid, kind, source_type, source_id, locator, speaker, ts, excerpt,
              content_hash, now_iso()),
         )
         if cur.rowcount and excerpt:   # 证据全文索引（原始归档层可检索）
@@ -58,7 +61,8 @@
                    status="candidate", confidence=0.5, source_type, source_id=None,
                    evidence_id=None, note=None, batch_id=None, extractor_version=None, commit=True):
         """返回 (memory_id, inserted, status)。同事实重复写入幂等；撤回后不复活。"""
-        value = clip(value, 300)
+        # 凭据脱敏在确定性 ID 之前：同一凭据始终落到同一个 <REDACTED:xxxx> 标签。
+        value = clip(redact(value), 300)
         mid = stable_id("mem", subject, predicate, value, scope)
         now = now_iso()
         row = self.conn.execute("SELECT * FROM memory WHERE memory_id=?", (mid,)).fetchone()

====================================================================================================
### FILE: src/aimem/mcp_server.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/src/aimem/mcp_server.py
+++ current/src/aimem/mcp_server.py
@@ -214,6 +214,13 @@
                "last_sync": dict(last) if last else None,
                "tokenizer": _tk.backend_name(), "mcp_sdk": mcp_ver}
         out.update(info)
+        # 运行时新鲜度（R-EMAIL-10）：磁盘代码与内存代码不一致时提示重启。
+        try:
+            from . import runtime_freshness
+            out.update(runtime_freshness.freshness(self.conn))
+        except Exception as exc:
+            out["stale_runtime"] = None
+            out["freshness_error"] = str(exc)[:120]
         return out
 
 

====================================================================================================
### FILE: src/aimem/scheduler.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/src/aimem/scheduler.py
+++ current/src/aimem/scheduler.py
@@ -30,7 +30,8 @@
 # （决策随时间自然共存，不算矛盾）；每组限对数防止 O(n^2) 爆表。
 SINGLE_VALUE_PREDICATES = ("身份",)
 MAX_CONFLICT_PAIRS_PER_GROUP = 10
-# 模型自报置信度达到这条线的事实，由 sync 收尾直接晋级；digest 复用同一常量。
+# 已废弃：晋升阈值统一由 promote_policy（cfg.quality）决定。保留常量仅为
+# 旧版外部脚本的导入兼容，代码内不再引用。
 LLM_AUTO_PROMOTE = 0.9
 
 
@@ -154,6 +155,10 @@
     if not isinstance(selected, (list, tuple)) or not 0 < len(selected) <= 20 or not all(map(exact_folder_path, selected)):
         return {"status": "failed", "error_type": "InvalidFolderSelection"}
     folders = tuple(dict.fromkeys(selected))
+    # 有明确历史意图时走批量回填路径（一个预算批次覆盖多个窗口），
+    # 否则沿用原来的"每轮每文件夹一个窗口"路径。
+    if _has_history_intent(ecfg):
+        return _sync_email_backfill(cfg, store, backend_factory, folders)
     counters = ("new", "seen", "errors", "skipped_non_mail", "batches_completed", "folders_pending",
                 "recheck_batches_completed", "recheck_folders_pending", "recheck_errors", "dense_windows",
                 "folders_identity_changed", "folders_binding_invalid")
@@ -171,6 +176,142 @@
     pending = total["folders_failed"] or total["folders_pending"] or total["recheck_folders_pending"]
     total["status"] = "failed" if failed == len(folders) else "partial" if pending else "ok"
     return total
+
+
+def _has_history_intent(ecfg):
+    """是否配置了明确的历史范围（新 schema 或旧兼容键）。"""
+    if isinstance(ecfg.get('history'), dict):
+        return True
+    if isinstance(ecfg.get('folder_plans'), dict) and ecfg['folder_plans']:
+        return True
+    return ('plugin_outlook_history_from' in ecfg
+            or 'plugin_outlook_recent_days' in ecfg)
+
+
+def _sync_email_backfill(cfg, store, backend_factory, folders):
+    """按预算批次回填历史：一个批次覆盖多个窗口，缺口优先。"""
+    from datetime import datetime, timezone
+
+    from .email import backfill
+    from .email.plan_spec import InvalidHistoryPlan, resolve_all
+
+    ecfg = cfg.email or {}
+    now = datetime.now(timezone.utc).replace(second=0, microsecond=0)
+    try:
+        plans = resolve_all(ecfg, folders, now=now,
+                            legacy_days_default=int(ecfg.get('sync_days', 3)))
+    except InvalidHistoryPlan as exc:
+        # 配置自相矛盾时整体失败，绝不猜默认值静默降级。
+        return {'status': 'failed', 'error_type': 'InvalidHistoryPlan',
+                'error_detail': str(exc), 'errors': 1, 'folders': len(folders)}
+
+    budget = backfill.budget_settings(ecfg)
+    if backend_factory is None:
+        from .email.outlook_com import OutlookCOMBackend
+        backend_factory = OutlookCOMBackend
+
+    backend = None
+    identities, identity_errors = {}, 0
+    try:
+        backend = backend_factory()
+        bound = ecfg.get('plugin_outlook_identities') or {}
+        for plan in plans:
+            expected = bound.get(plan.folder) if isinstance(bound, dict) else None
+            try:
+                identity = (tuple(expected) if expected
+                            else backend.folder_identity(plan.folder))
+                if backend.folder_identity(plan.folder) != tuple(identity):
+                    raise RuntimeError('authorized folder identity changed')
+                identities[plan.folder] = tuple(identity)
+            except Exception:
+                identity_errors += 1
+
+        usable = [p for p in plans if p.folder in identities]
+        outcome = backfill.plan_windows(store.conn, usable, identities, now=now,
+                                        budget=budget)
+        store.conn.commit()
+
+        def scan(folder, identity, window):
+            return _scan_email_window(backend, folder, identity, window)
+
+        def ingest(folder, identity, window, hits, counters):
+            part = {'new': 0, 'seen': 0, 'errors': 0}
+            _ingest_mail_hits(cfg, store, backend, folder, hits, part,
+                              scoped=True, window=window, identity=identity)
+            counters['new'] = part['new']
+            counters['seen'] = part['seen']
+            counters['errors'] = part['errors']
+            # 封级失败根因必须透出（R-EMAIL-10）：只报 ingest_errors=N 无从排查。
+            if part.get('first_error'):
+                counters['first_error'] = part['first_error']
+
+        stats = backfill.run_batch(store.conn, outcome, backend, identities,
+                                   scan=scan, ingest=ingest, now=now,
+                                   budget=budget)
+    except Exception as exc:
+        store.conn.rollback()
+        return {'status': 'failed', 'error_type': type(exc).__name__,
+                'errors': 1, 'folders': len(folders)}
+    finally:
+        if backend is not None:
+            try:
+                backend.close()
+            except Exception:
+                pass
+
+    remaining = dict(outcome.remaining_days)
+    for plan in usable:
+        pending = outcome.truncated.get(plan.folder)
+        if pending is not None:
+            remaining[plan.folder] = pending
+    # 估算还需几轮：按本批实际完成量反推。
+    per_folder = max(1, int(budget.get('max_windows_per_folder', 40)))
+    done_days = {}
+    for plan in usable:
+        before = outcome.remaining_days.get(plan.folder, 0.0)
+        after = remaining.get(plan.folder, before)
+        done_days[plan.folder] = max(0.0, before - after)
+    est = 0
+    for folder, left in remaining.items():
+        rate = done_days.get(folder) or 0.0
+        if rate > 0:
+            est = max(est, int(-(-left // rate)))
+
+    result = {
+        'status': 'ok',
+        'folders': len(folders),
+        'folders_failed': identity_errors,
+        'folders_identity_changed': identity_errors,
+        'folders_binding_invalid': identity_errors,
+        # new/seen 用"实际落库量"：ingest 逐封提交，窗口后判失败也不会回滚这些邮件。
+        'new': stats.get('ingested_new', stats['new']),
+        'seen': stats.get('ingested_seen', stats['seen']),
+        'errors': stats['errors'] + identity_errors,
+        'ingest_errors': stats.get('ingest_errors', 0),
+        'skipped_non_mail': 0,
+        'dense_windows': stats.get('dense', 0),
+        'windows_total': stats['windows_total'],
+        'windows_done': stats['windows_done'],
+        'windows_failed': stats['windows_failed'],
+        'deferred': stats['deferred'],
+        'wall_ms': stats['wall_ms'],
+        'batches_completed': stats['windows_done'],
+        'folders_pending': len(outcome.truncated),
+        'caught_up': len(outcome.caught_up),
+        'remaining_days': remaining,
+        'est_rounds_remaining': est,
+        'decisions': _decision_counts(),
+    }
+    if stats.get('aborted'):
+        result['aborted'] = stats['aborted']
+    if stats.get('failures'):
+        # 失败必须能自解释，否则增量卡住时无从排查。
+        result['failures'] = stats['failures']
+    if result['errors'] or result['folders_pending']:
+        result['status'] = 'partial'
+    if result['windows_total'] and not result['windows_done'] and result['errors']:
+        result['status'] = 'failed'
+    return result
 
 
 def _sync_email_folder(cfg, store, backend_factory, folder, *, scoped=False, now=None):
@@ -222,7 +363,11 @@
                     result["skipped_non_mail"] += scan.skipped_non_mail
                     _ingest_mail_hits(cfg, store, backend, folder, scan.hits, result,
                                       scoped=True, window=window, identity=identity)
-                    if result["errors"] == previous_errors:
+                    if scan.truncated:
+                        # 密集是可恢复状态（R-EMAIL-09）：不推进水位、不计硬错误，
+                        # 留待下一轮。旧路径没有 dense_depth 机制，保持窗口原跨度重试。
+                        result["dense_windows"] = result.get("dense_windows", 0) + 1
+                    elif result["errors"] == previous_errors:
                         advanced = (advance(store.conn, progress_key, window, complete=True) if kind == "forward"
                                     else advance_recheck(store.conn, progress_key, window, stop=stop, now=now))
                         if not advanced:
@@ -235,8 +380,6 @@
                 except Exception as exc:
                     store.conn.rollback()
                     result["errors"] += 1
-                    if isinstance(exc, _DenseOutlookWindow):
-                        result["dense_windows"] = result.get("dense_windows", 0) + 1
                 if kind == "recheck":
                     result["recheck_errors"] = result["errors"] - previous_errors
         else:
@@ -271,22 +414,58 @@
     return result
 
 
-class _DenseOutlookWindow(ValueError):
-    pass
-
-
-def _scan_email_window(backend, folder, identity, window):
-    from datetime import timedelta
+def _scan_email_window(backend, folder, identity, window, *, max_items=100):
+    """扫完整个 half-open 窗口；截断时用 last_received 续扫，而不是按索引丢弃尾部。
+
+    旧实现按时间对半切窗，但 scan_window 是按索引截断的，两者语义错配：
+    左半段入库后仍可能 truncated，最终抛 _DenseOutlookWindow 让该窗口永久卡住。
+    这里改为按"已扫到的最后时间戳"向前续扫，保证窗口被完整覆盖。
+
+    密集是可恢复状态而非故障（R-EMAIL-09）：当续扫无法前进——同一分钟邮件数
+    超过单页上限，或窗口尾部最后一分钟仍被截断——返回 truncated=True 的聚合
+    结果，交给批次层减半跨度重试 / 旧路径不推进水位。绝不以异常表达密集，
+    否则会落入硬错误预算（stop_on_errors），一个密集文件夹拖垮整轮。
+    """
+    from datetime import datetime, timedelta, timezone
     from .email.progress import Window
-
+    from .email.backend import RecentEmailScan
+
+    hits, skipped, errors = [], 0, 0
+    truncated = False
+    cursor = window.start
     while True:
-        scan = backend.scan_window(folder, window, expected_identity=identity)
+        if cursor >= window.end:
+            # 续扫游标已抵达窗口末端：窗口已完整覆盖，不需要再发一次空扫描
+            # （scan_window 会以 "Invalid Outlook scan window" 拒绝零长度窗口）。
+            break
+        scan_start = cursor
+        scan = backend.scan_window(folder, Window(cursor, window.end),
+                                   expected_identity=identity, limit=max_items)
+        hits.extend(scan.hits)
+        skipped += scan.skipped_non_mail
+        errors += scan.errors
+        cursor = (datetime.fromisoformat(scan.last_received)
+                  if scan.last_received else window.end)
         if not scan.truncated:
-            return window, scan
-        minutes = (window.end - window.start) // timedelta(minutes=1)
-        if minutes <= 1:
-            raise _DenseOutlookWindow("Outlook batch too dense to advance safely")
-        window = Window(window.start, window.start + timedelta(minutes=minutes // 2))
+            break
+        if cursor >= window.end:
+            # 最后一次扫描仍被截断且游标已到末端：尾部那一分钟没扫全。
+            truncated = True
+            break
+        # scan_window 只接受整分钟窗口：Outlook 返回的 ReceivedTime 带秒，
+        # 直接拿来当下一段起点会被判为非法窗口。向下取整到分钟（含该分钟重扫）
+        # 保证不漏：+1min 会跳过同分钟剩余邮件。边界分钟的重复扫描由入库幂等消化。
+        floored = cursor.astimezone(timezone.utc).replace(second=0, microsecond=0)
+        # 无法前进的两种形态都判密集（R-EMAIL-09）：
+        # 1) 同一分钟邮件数 > limit：floor 后游标回到本段起点，再扫还是同一页；
+        # 2) 尾部最后一分钟仍超限：floor 已到窗口末端前一分钟且无进展。
+        # 旧实现只判 2) 且用 +1min 跳分钟——形态 1) 原地死循环、正常分页丢邮件。
+        if floored <= scan_start:
+            truncated = True
+            break
+        cursor = floored
+    return window, RecentEmailScan(hits=hits, skipped_non_mail=skipped, errors=errors,
+                                   truncated=truncated)
 
 
 def _ingest_mail_hits(cfg, store, backend, folder, hits, result, *, scoped, window=None, identity=None):
@@ -317,14 +496,20 @@
             ingest_email(store, full, note="email-sync", auto=cfg.email_auto_promote,
                          before_commit=project_mail)
             store.conn.commit()
+            # decisions 计数是可选上报面：调用方给精简 counters 时不得让整封入库失败。
+            dec = result.setdefault("decisions", {})
             for key, value in change.items():
-                result["decisions"][key] += value
+                dec[key] = dec.get(key, 0) + value
             result["new"] += 1
         except FolderIdentityChanged:
             raise
-        except Exception:
+        except Exception as exc:
             store.conn.rollback()
             result["errors"] += 1
+            # 记下首个失败原因：回填批次据此区分「偶发单封失败」与
+            # 「系统性失败（权限/身份/后端不可用）」，前者不应拖垮整轮。
+            if result.get("first_error") is None:
+                result["first_error"] = "%s: %s" % (type(exc).__name__, str(exc)[:200])
 
 
 def _run_llm_pool(cfg, tasks: list) -> dict:
@@ -410,20 +595,21 @@
     return dict.fromkeys(("inserted", "blocked", "unchanged", "affected_issues"), 0)
 
 
-def promote_llm_candidates(conn, *, now: str | None = None) -> int:
-    """把高置信的模型候选晋级为 active；每次 sync 都跑，幂等且可补历史。
-
-    插件路径从不调用 digest()，没有这一步，llm:* 候选会永远不可召回。
-    只动 llm:% 且 >= LLM_AUTO_PROMOTE 的候选，不碰规则/邮件/文档候选。
+def promote_llm_candidates(conn, cfg=None, *, now: str | None = None) -> int:
+    """自动裁决：规则/模型/邮件候选统一走 promote_policy（无人工评审）。
+
+    插件路径从不调用 digest()，没有这一步，候选永远不可召回。
+    与 digest() 共用同一裁决器，保证"同一批数据只有一种命运"。
+    返回本次晋级为 active 的条数（兼容旧调用方的整数契约）。
     """
-    now = now or now_iso()
-    cur = conn.execute(
-        "UPDATE memory SET status='active', valid_from=COALESCE(valid_from, ?),"
-        " updated_at=? WHERE status='candidate' AND source_type LIKE 'llm:%'"
-        " AND COALESCE(confidence, 0) >= ?",
-        (now, now, LLM_AUTO_PROMOTE))
-    conn.commit()
-    return cur.rowcount
+    from . import promote_policy
+
+    if cfg is None:
+        cfg = Config.load()
+    stats = promote_policy.decide(conn, cfg, now=now)
+    last = getattr(promote_llm_candidates, "_last", None)
+    promote_llm_candidates._last = stats
+    return int(stats.get("promote", 0))
 
 
 def sync(cfg: Config = None, sources=None, full: bool = False) -> dict:
@@ -540,7 +726,8 @@
 
     # 模型事实写入时是 candidate；DSH 插件不跑 digest()，所以在每次 sync
     # 收尾补一次幂等晋级（也补上升级前卡住的候选）。
-    summary["promoted"] = promote_llm_candidates(conn)
+    summary["promoted"] = promote_llm_candidates(conn, cfg)
+    summary["decisions"] = getattr(promote_llm_candidates, "_last", None)
 
     # 邮件增量（失败不影响 sync 结果）
     try:
@@ -621,19 +808,17 @@
     snap = ""
     try:
         snap = backup.snapshot(cfg, "pre-digest")
-    except Exception:
-        pass
+    except Exception as exc:
+        # 破坏性操作前必须有快照（OpenSpec R-LIFE-02）；失败即中止，不得静默。
+        raise RuntimeError("digest aborted: pre-digest snapshot failed (%s)"
+                           % type(exc).__name__) from exc
     conn = connect(cfg.db_path)
     init_db(conn)
     store = MemoryStore(conn, journal=backup.journaler(cfg))
-    now = now_iso()
-    cur = conn.execute(
-        "UPDATE memory SET status='active', valid_from=COALESCE(valid_from, ?),"
-        " updated_at=? WHERE status='candidate'"
-        " AND (source_type NOT LIKE 'llm:%' OR COALESCE(confidence, 0) >= ?)",
-        (now, now, LLM_AUTO_PROMOTE))
-    promoted = cur.rowcount
-    conn.commit()
+    # 与 sync 收尾共用同一裁决器：同一批数据只有一种命运。
+    from . import promote_policy
+    stats = promote_policy.decide(conn, cfg)
+    promoted = int(stats.get("promote", 0))
 
     merged = 0
     rows = [dict(r) for r in conn.execute(

====================================================================================================
### FILE: sync_receipt.py
====================================================================================================
# EOL: old=CRLF new=CRLF; old_final_newline=True new_final_newline=True
--- shipped/sync_receipt.py
+++ current/sync_receipt.py
@@ -24,6 +24,20 @@
         attempt_at = report.get("finished_at") or report.get("started_at")
         success_at = report.get("finished_at") if report.get("status") == "ok" else None
         err = None if report.get("status") == "ok" else (report.get("error_type") or report.get("status"))
+        # 被动同步（outlook=disabled）不得抹掉最近一次真实邮件运行的进度摘要：
+        # 面板依赖 latest.outlook 展示 windows_*/remaining_days/failures。
+        # 仅当新回执没有有效邮件段时，继承旧回执的 outlook 段（其余字段照常更新）。
+        merged = dict(report)
+        new_ol = merged.get("outlook") or {}
+        if not isinstance(new_ol, dict) or new_ol.get("status") in (None, "disabled"):
+            try:
+                row = conn.execute("SELECT latest FROM plugin_sync_receipt WHERE id=1").fetchone()
+                if row and row[0]:
+                    old_ol = (json.loads(row[0]) or {}).get("outlook")
+                    if isinstance(old_ol, dict) and old_ol.get("status") not in (None, "disabled"):
+                        merged["outlook"] = old_ol
+            except Exception:
+                pass
         conn.execute(
             "INSERT INTO plugin_sync_receipt(id, latest, last_success_at, last_attempt_at, last_error)"
             " VALUES(1, ?, ?, ?, ?)"
@@ -31,7 +45,7 @@
             " last_success_at=coalesce(excluded.last_success_at, plugin_sync_receipt.last_success_at),"
             " last_attempt_at=excluded.last_attempt_at,"
             " last_error=excluded.last_error",
-            (json.dumps(report, ensure_ascii=False), success_at, attempt_at, err),
+            (json.dumps(merged, ensure_ascii=False), success_at, attempt_at, err),
         )
 
 

====================================================================================================
### NEW FILE vs shipped tgz (complete): src/aimem/runtime_freshness.py
====================================================================================================
# EOL: LF; final_newline=True; content_lines=79
"""运行时新鲜度自检（R-EMAIL-10）。

根因背景：长驻 stdio MCP 进程不会热加载已 import 的模块。磁盘代码改对了，
运行中的服务仍可能跑旧代码（mail-history-backfill 归档后 MCP 链路仍走旧调度器、
schema_version 被旧 db 模块写回 '4'，均为同一根因）。

机制：启动时对关键模块算内容 SHA-256（内存指纹），status 时重算磁盘指纹对比。
不一致只报告 stale_runtime=true，不自动重启、不拒绝服务——重启是有损操作，
决定权留给用户/宿主。用内容哈希而非 mtime：OneDrive 同步会改 mtime 造成误报。
"""
from __future__ import annotations

import hashlib
from pathlib import Path

# 关键模块：调度与回填链路 + schema + 运行时入口。改动任何一个都需要重启。
_CRITICAL_RELS = (
    "scheduler.py",
    "db.py",
    "email/backfill.py",
    "email/plan_spec.py",
    "email/migrate.py",
    "email/progress.py",
    "email/outlook_com.py",
)


def _pkg_root() -> Path:
    return Path(__file__).resolve().parent


def disk_fingerprint(root: Path | None = None) -> str:
    """关键模块当前磁盘内容的联合指纹（含 plugin_runtime.py / sync_receipt.py）。"""
    root = root or _pkg_root()
    files = [root / rel for rel in _CRITICAL_RELS]
    files.append(root.parent / "plugin_runtime.py")
    files.append(root.parent / "sync_receipt.py")
    h = hashlib.sha256()
    for fp in sorted(files, key=lambda p: str(p)):
        h.update(str(fp.name).encode("utf-8"))
        h.update(b"\0")
        try:
            h.update(fp.read_bytes())
        except OSError:
            h.update(b"<missing>")
        h.update(b"\0")
    return h.hexdigest()


def memory_fingerprint(root: Path | None = None) -> str:
    """本进程启动时冻结的指纹。首次调用时计算并缓存（进程生命周期内不变）。"""
    global _MEM_FINGERPRINT
    if _MEM_FINGERPRINT is None:
        _MEM_FINGERPRINT = disk_fingerprint(root)
    return _MEM_FINGERPRINT


_MEM_FINGERPRINT: str | None = None


def freshness(conn, root: Path | None = None) -> dict:
    """status 用：对比内存指纹与磁盘指纹，返回 stale_runtime 与建议。"""
    mem = memory_fingerprint(root)
    disk = disk_fingerprint(root)
    stale = mem != disk
    out = {"stale_runtime": stale,
           "code_fingerprint": mem[:8],
           "disk_fingerprint": disk[:8]}
    if stale:
        out["hint"] = ("插件代码在本进程启动后被修改；请重启 aimem 插件运行时"
                       "（面板开关或重启 DSH）使新代码生效。")
    # 持久化内存指纹供事后审计（幂等；失败不影响 status）。
    try:
        conn.execute("INSERT OR REPLACE INTO meta(key, value) VALUES('runtime_code_fingerprint', ?)",
                     (mem,))
        conn.commit()
    except Exception:
        pass
    return out


====================================================================================================
### NEW FILE vs shipped tgz (complete): src/aimem/promote_policy.py
====================================================================================================
# EOL: LF; final_newline=True; content_lines=188
"""自动裁决（无人工评审）：确定性质量分 -> promote / weak / reject / expire。

设计前提：
- 模型自报 confidence 未经校准、且在 0.85 处堆叠，单独用作阈值没有分辨力；
  因此质量分同时纳入谓词权重、证据锚定、重复复述、来源权重与噪音惩罚。
- 低分记忆不直接删除：删除后同一事实会因确定性 ID 复活，且 llm_extract_state
  已记账导致不可恢复。改为 weak（复用 candidate 状态 + decay_at TTL）与 rejected 墓碑。
- 全部为纯函数 + 单条 UPDATE，可重放、可在同一事务内回滚。
"""
from __future__ import annotations

import json
import re
from datetime import datetime, timedelta, timezone

from .util import now_iso

POLICY_VERSION = "v1"

# 谓词的稳定度权重：身份 > 偏好 > 决策 > 事实 > 事件
PREDICATE_WEIGHT = {
    "身份": 0.90, "偏好": 0.85, "决策": 0.80, "事实": 0.70,
    "事件": 0.50, "文档": 0.45,
}

# 来源权重：用户显式 remember > 会话规则/模型抽取 > 邮件（高敏感、无外发）
SOURCE_WEIGHT = {
    "remember": 1.00, "manual": 1.00, "dsh": 0.80,
    "email_outlook": 0.60, "generic_xlsx": 0.60,
}

# 一次性任务噪音：批次号 / 临时产出文件 / 任务动作 / 具体时间区间 —— 不是稳定事实。
# 注意不要匹配泛化的 ".json/.md"，那会把真实的工具偏好误伤。
_NOISE = re.compile(
    r"(batch[_ -]?\d+|_batch/|_label\d*/|"
    r"\S+\.(json|md|py|xlsx|txt|csv)\b|"
    r"(写入|读取|写到|存放|输出到)\s*\S+|"
    r"pday\s*在|时间范围限定|\d{8}\s*至\s*\d{8})",
    re.I)
# 瞬时情绪/试探性表述
_TRANSIENT = re.compile(r"(觉得|有点|一下|随便|试试|临时|暂时|待定|再看看)")

# 阈值由 dry-run 分布标定：候选落在 0.435–0.735（步长 0.05）。
# 0.68 以上为稳定偏好/决策；0.50–0.68 为可召回但不主导的弱记忆（带 TTL）；
# 0.50 以下是被噪音惩罚压过头的一次性任务细节。
DEFAULT_POLICY = {
    "promote_at": 0.68,
    "weak_at": 0.50,
    "weak_ttl_days": 30,
    "reject_noise": True,
}


def settings(cfg) -> dict:
    """读取 quality 策略；缺失时回落默认值，非法值不污染运行。"""
    raw = (getattr(cfg, "quality", None) or {})
    out = dict(DEFAULT_POLICY)
    for k, default in DEFAULT_POLICY.items():
        v = raw.get(k, default)
        if isinstance(default, bool):
            out[k] = bool(v)
        elif isinstance(default, (int, float)) and isinstance(v, (int, float)):
            out[k] = float(v)
    if not 0.0 <= out["weak_at"] <= out["promote_at"] <= 1.0:
        out.update(DEFAULT_POLICY)
    if not 0 <= out["weak_ttl_days"] <= 3650:
        out["weak_ttl_days"] = DEFAULT_POLICY["weak_ttl_days"]
    return out


def _conf_norm(conf) -> float:
    try:
        v = float(conf)
    except (TypeError, ValueError):
        return 0.5
    return min(1.0, max(0.0, (v - 0.5) / 0.45))


def _source_weight(source_type: str) -> float:
    s = (source_type or "").strip()
    if s.startswith("llm:"):
        return 0.75
    return SOURCE_WEIGHT.get(s, 0.70)


def score(row, *, repeats: int = 0, anchored: bool = False, policy: dict | None = None) -> tuple:
    """返回 (quality, reasons)。row 需含 predicate/value/confidence/source_type。"""
    p = policy or DEFAULT_POLICY
    value = str(row["value"] or "")
    reasons: dict = {}

    q = 0.45 * _conf_norm(row["confidence"])
    q += 0.20 * PREDICATE_WEIGHT.get(str(row["predicate"] or ""), 0.60)
    q += 0.15 * (1.0 if anchored else 0.0)
    q += 0.10 * (1.0 if repeats >= 2 else 0.0)
    q += 0.10 * _source_weight(row["source_type"])

    if policy is None or p.get("reject_noise", True):
        if _NOISE.search(value):
            q -= 0.25
            reasons["noise"] = True
        if _TRANSIENT.search(value) and len(value) < 25:
            q -= 0.15
            reasons["transient"] = True
    if len(value) < 8:
        q = 0.0
        reasons["too_short"] = True
    reasons["repeats"] = repeats
    return round(min(1.0, max(0.0, q)), 4), reasons


def decide(conn, cfg, *, now: str | None = None, dry_run: bool = False) -> dict:
    """对一个候选批次自动裁决。幂等：已裁决且内容未变的候选不会重复处理。"""
    from .redact import contains_secret

    p = settings(cfg)
    now = now or now_iso()
    stats = {"promote": 0, "weak": 0, "reject": 0, "expire": 0, "skipped": 0,
             "policy": POLICY_VERSION}

    # ① TTL 到期：weak 转 retracted（软删，保留证据与审计）
    ttl_sql = ("UPDATE memory SET status='retracted', valid_to=COALESCE(valid_to, ?),"
               " note='ttl-expired', updated_at=? WHERE status='candidate'"
               " AND decay_at IS NOT NULL AND decay_at <= ?")
    if not dry_run:
        stats["expire"] = conn.execute(ttl_sql, (now, now, now)).rowcount
    else:
        stats["expire"] = conn.execute(
            ttl_sql.replace("SET status='retracted',", "SET status=status,"),
            (now, now, now)).rowcount

    rows = conn.execute(
        "SELECT memory_id, predicate, value, scope, confidence, source_type,"
        " quality, decay_at FROM memory WHERE status='candidate'"
        " AND (quality IS NULL OR decay_at IS NULL)").fetchall()
    for r in rows:
        repeats = conn.execute(
            "SELECT COUNT(DISTINCT e.source_id) FROM memory_evidence me"
            " JOIN evidence e ON e.evidence_id=me.evidence_id WHERE me.memory_id=?",
            (r["memory_id"],)).fetchone()[0] or 0
        anchored = conn.execute(
            "SELECT 1 FROM memory_evidence me JOIN evidence e ON e.evidence_id=me.evidence_id"
            " WHERE me.memory_id=? AND LENGTH(TRIM(COALESCE(e.excerpt,''))) >= 8 LIMIT 1",
            (r["memory_id"],)).fetchone() is not None
        q, why = score(r, repeats=repeats, anchored=anchored, policy=p)

        if contains_secret(r["value"] or ""):
            action, why["secret"] = "reject", True
        elif q >= p["promote_at"]:
            action = "promote"
        elif q < p["weak_at"]:
            action = "reject"
        else:
            action = "weak"

        decay = (datetime.now(timezone.utc) + timedelta(days=p["weak_ttl_days"])
                 ).replace(microsecond=0).isoformat() if action == "weak" else ""

        if dry_run:
            stats[action] += 1
            continue
        if action == "promote":
            conn.execute(
                "UPDATE memory SET status='active', valid_from=COALESCE(valid_from, ?),"
                " quality=?, updated_at=?, note='auto:'||? WHERE memory_id=?",
                (now, q, now, POLICY_VERSION, r["memory_id"]))
        elif action == "weak":
            conn.execute(
                "UPDATE memory SET quality=?, decay_at=?, updated_at=?, note='weak:'||?"
                " WHERE memory_id=?", (q, decay, now, POLICY_VERSION, r["memory_id"]))
        else:
            conn.execute(
                "UPDATE memory SET status='rejected', quality=?, updated_at=?, note=?"
                " WHERE memory_id=?",
                (q, now, "auto-reject:secret" if why.get("secret") else
                 "auto-reject:" + POLICY_VERSION, r["memory_id"]))
        conn.execute(
            "INSERT INTO review_decision(memory_id, action, quality, reason,"
            " policy_ver, decided_at) VALUES(?,?,?,?,?,?)"
            " ON CONFLICT(memory_id) DO UPDATE SET action=excluded.action,"
            " quality=excluded.quality, reason=excluded.reason,"
            " policy_ver=excluded.policy_ver, decided_at=excluded.decided_at",
            (r["memory_id"], action, q, json.dumps(why, ensure_ascii=False),
             POLICY_VERSION, now))
        stats[action] += 1
    if not dry_run:
        conn.commit()
    return stats


====================================================================================================
### NEW FILE vs shipped tgz (complete): src/aimem/redact.py
====================================================================================================
# EOL: LF; final_newline=True; content_lines=55
"""敏感信息脱敏：证据锚定之前统一处理，避免凭据明文进台账。

设计约束：
- 锚定校验（quote in body）必须在**原文**上做，redact 只在写库前调用；
- 保留摘要前缀，仍可判断"同一个 token 出现了两次"，但不可还原；
- 幂等：已脱敏文本再跑一次结果不变（不重复包裹）。
"""
from __future__ import annotations

import hashlib
import re

# 形如 KEY=VALUE / KEY: VALUE 的凭据；值至少 16 位以避免误伤普通短词
_ASSIGN = re.compile(
    r"(?P<key>[A-Za-z_][A-Za-z0-9_]{0,60}"
    r"(?:TOKEN|SECRET|PASSWORD|PASSWD|API_KEY|ACCESS_KEY|PRIVATE_KEY|CLIENT_SECRET)"
    r"[A-Za-z0-9_]{0,20})"
    r"(?P<sep>\s*[=:]\s*)"
    r"(?P<val>[A-Za-z0-9_\-\.\/\+=]{16,})",
    re.I,
)

# 形如 sk-xxxx / ghp_xxxx 的裸密钥
_BARE = re.compile(
    r"(?P<val>\b(?:sk-[A-Za-z0-9_\-]{20,}|ghp_[A-Za-z0-9]{20,}|xox[baprs]-[A-Za-z0-9\-]{10,}))"
)

_PEM = re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----.*?-----END [A-Z ]*PRIVATE KEY-----", re.S)

REDACTED = re.compile(r"<REDACTED:[0-9a-f]{8}>")


def _tag(value: str) -> str:
    return "<REDACTED:%s>" % hashlib.sha256(value.encode("utf-8", "replace")).hexdigest()[:8]


def redact(text) -> str:
    """把凭据替换为不可还原的摘要标签；对已脱敏文本幂等。"""
    if not text:
        return text if text is None else str(text)
    out = _PEM.sub(lambda m: _tag(m.group(0)), str(text))
    out = _ASSIGN.sub(lambda m: m.group("key") + m.group("sep") + _tag(m.group("val")), out)
    out = _BARE.sub(lambda m: _tag(m.group("val")), out)
    return out


def contains_secret(text) -> bool:
    """是否包含未脱敏的凭据（用于自动裁决的硬拦截）。"""
    if not text or not isinstance(text, str):
        return False
    if REDACTED.search(text) and not (
            _ASSIGN.search(_ASSIGN.sub(lambda m: m.group("key"), text))
            or _BARE.search(text) or _PEM.search(text)):
        return False
    return bool(_ASSIGN.search(text) or _BARE.search(text) or _PEM.search(text))


====================================================================================================
### NEW FILE vs shipped tgz (complete): src/aimem/email/backfill.py
====================================================================================================
# EOL: LF; final_newline=True; content_lines=331
"""历史回填调度：把"每轮每文件夹一个窗口"升级为"有预算的窗口批次 + 轮转"。

实测基线（Outlook COM，本机 9 个文件夹，33 天窗口）：
- 单次 scan_window 固定开销 110-150ms，与跨度基本无关；
- 每封邮件约 20ms；
- 两年（709 天）约 22 个窗口/文件夹，总计约 1 分钟。

因此默认每文件夹每轮 40 个窗口（≈3.6 年跨度），一次同步即可覆盖两年。
预算存在是为了防止单个文件夹异常（超密、网络盘）拖垮整轮，不是为了限速。
"""
from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone

from .progress import Window, _minute
from .plan_spec import MAX_SPAN_HOURS

class _DenseWindow(RuntimeError):
    """扫描窗口被截断：本窗口邮件数超过 limit，必须细化后重试。"""


# 细化最多 8 级：33 天 / 2^8 ≈ 3 小时。再密的文件夹应调大 scan limit 而不是无限细分。
DENSE_MAX_DEPTH = 8


DEFAULT_BUDGET = {
    "max_windows_per_folder": 40,   # 每文件夹每轮窗口上限（40 x 33d ≈ 3.6 年）
    "wall_ms": 240000,              # 单轮墙钟预算，防异常文件夹拖垮整轮
    "stop_on_errors": 3,            # 累计错误数超过即收尾
}


@dataclass
class Task:
    folder: str
    scope_key: str
    window: Window
    kind: str          # "forward" | "gap"
    priority: int


@dataclass
class PlanOutcome:
    tasks: list = field(default_factory=list)
    caught_up: list = field(default_factory=list)
    remaining_days: dict = field(default_factory=dict)
    truncated: dict = field(default_factory=dict)
    migrations: dict = field(default_factory=dict)
    dense: dict = field(default_factory=dict)
    ceilings: dict = field(default_factory=dict)


def budget_settings(email_cfg):
    """读取 email.budget，非法值回落默认（预算不是安全边界，宽容即可）。"""
    raw = (email_cfg or {}).get('budget') or {}
    if not isinstance(raw, dict):
        return dict(DEFAULT_BUDGET)
    out = dict(DEFAULT_BUDGET)
    for key, default in DEFAULT_BUDGET.items():
        value = raw.get(key, default)
        if isinstance(value, bool) or not isinstance(value, (int, float)) or value < 0:
            continue
        out[key] = int(value)
    if out['max_windows_per_folder'] < 1:
        out['max_windows_per_folder'] = 1
    return out


def plan_windows(conn, plans, identities, *, now, budget=None, gaps_of=None):
    """为每个文件夹规划本轮窗口。纯决策：只读 DB，不扫描。

    now 必须由调用方统一传入并冻结，否则各文件夹的 ceiling 不一致，
    窗口拼接会出现 1 分钟缝隙或重叠。
    """
    from . import migrate as M

    budget = budget or DEFAULT_BUDGET
    now = _minute(now)
    outcome = PlanOutcome()
    per_folder = max(1, int(budget.get('max_windows_per_folder', 40)))
    span = timedelta(hours=MAX_SPAN_HOURS)

    for plan in plans:
        identity = identities.get(plan.folder)
        if identity is None:
            continue
        key = _scope_key(plan, identity)
        merged = M.migrate(conn, new_key=key, folder=plan.folder,
                           store_id=identity[0], folder_id=identity[1],
                           floor=plan.floor, ceiling=plan.ceiling)

        # 缺口优先：起点改早后遗留的空洞必须先补，否则历史永远缺失。
        # 缺口可能长达数百天，必须按同一跨度上限切片——单个扫描窗口永远不超过
        # MAX_SPAN_HOURS，否则后端会直接拒绝。
        gap_used = 0
        for gap_start, gap_end in M.pending_gaps(conn, key):
            cursor = gap_start
            while cursor < gap_end and gap_used < per_folder:
                end = min(cursor + span, gap_end)
                outcome.tasks.append(Task(plan.folder, key, Window(cursor, end),
                                          "gap", 0))
                cursor = end
                gap_used += 1
            if gap_used >= per_folder:
                break

        cursor = _covered_to(conn, key)
        ceiling = min(plan.ceiling, now)
        remaining = max(0, (ceiling - cursor).total_seconds() / 86400.0)
        outcome.remaining_days[plan.folder] = round(remaining, 1)
        outcome.ceilings[plan.folder] = ceiling

        # 密集退化：上一轮被截断的窗口，本轮把跨度缩小一半再试。
        depth = dense_depth(conn, key)
        folder_span = span / (2 ** depth) if depth else span
        outcome.dense[plan.folder] = depth

        # 前向窗口与缺口共享同一个窗口预算，避免缺口挤爆一轮。
        # 旧实现 count = per_folder - gap_budget：无缺口时 gap_budget=per_folder
        # → count=per_folder → 循环条件恒假，前向窗口一个都不排（真机靠缺口路径
        # 才碰巧跑通）。改为显式累计已用窗口数。
        count = gap_used
        while cursor < ceiling and count < per_folder:
            end = min(cursor + folder_span, ceiling)
            outcome.tasks.append(Task(plan.folder, key, Window(cursor, end),
                                      "forward", 10))
            cursor = end
            count += 1
        if cursor >= ceiling:
            outcome.caught_up.append(plan.folder)
        else:
            outcome.truncated[plan.folder] = round(
                (ceiling - cursor).total_seconds() / 86400.0, 1)
        outcome.migrations[plan.folder] = merged

    # 迁移结果必须落盘：run_batch 中途回滚时不能把水位的建立一起撤掉，
    # 否则下一次规划又会重复建表、重复登记，且进度永远无法累积。
    conn.commit()
    return outcome


def _scope_key(plan, identity):
    from .progress import _key
    return _key(plan.folder, identity[0], identity[1], plan.floor)


DENSE_TABLE = 'outlook_dense_state'


def dense_depth(conn, key):
    """该文件夹当前需要细化的深度（0 = 正常跨度）。"""
    conn.execute('CREATE TABLE IF NOT EXISTS ' + DENSE_TABLE +
                 ' (scope_key TEXT PRIMARY KEY, depth INTEGER NOT NULL DEFAULT 0)')
    row = conn.execute('SELECT depth FROM ' + DENSE_TABLE +
                       ' WHERE scope_key=?', (key,)).fetchone()
    return int(row[0]) if row else 0


def bump_dense(conn, key, *, maximum=None):
    """窗口被截断后加深一级，使下一轮用更细的窗口重试。"""
    depth = dense_depth(conn, key) + 1
    if maximum is not None:
        depth = min(depth, maximum)
    conn.execute('INSERT INTO ' + DENSE_TABLE + ' (scope_key, depth) VALUES(?,?) '
                 'ON CONFLICT(scope_key) DO UPDATE SET depth=excluded.depth',
                 (key, depth))
    return depth


def clear_dense(conn, key):
    """该文件夹恢复正常跨度。"""
    dense_depth(conn, key)          # 确保表存在
    conn.execute('UPDATE ' + DENSE_TABLE + ' SET depth=0 WHERE scope_key=?', (key,))


def _covered_to(conn, key):
    row = conn.execute('SELECT covered_to FROM outlook_progress WHERE scope_key=?',
                       (key,)).fetchone()
    if row is None:
        return None
    return _minute(datetime.fromisoformat(row[0]))


def _ceiling_of(outcome, task, now):
    """该文件夹本轮允许推进到的上界（已统一冻结，不会随时间漂移）。"""
    return min(outcome.ceilings.get(task.folder, now), now)


def run_batch(conn, outcome, backend, identities, *, scan, ingest, now,
              budget=None, on_error=None):
    """按任务顺序执行；每个窗口成功后立刻推进水位并提交。

    scan(folder, identity, window) -> (window, RecentEmailScan)
    ingest(folder, identity, window, hits, counters) -> None（逐封入库并自行提交）

    水位只在窗口被完整扫描且入库无错时推进——这是唯一的不变量。
    """
    from time import monotonic

    from . import migrate as M
    from .progress import advance

    budget = budget or DEFAULT_BUDGET
    started = monotonic()
    stats = {
        "windows_total": len(outcome.tasks), "windows_done": 0,
        "windows_failed": 0, "deferred": 0, "dense": 0,
        "new": 0, "seen": 0, "scanned": 0, "errors": 0, "wall_ms": 0,
        "ingest_errors": 0, "ingested_new": 0, "ingested_seen": 0,
        "failures": [],
    }
    limit_ms = int(budget.get('wall_ms', 240000))
    error_cap = int(budget.get('stop_on_errors', 3))
    dense_bumped = set()

    for index, task in enumerate(outcome.tasks):
        if stats['errors'] >= error_cap:
            stats['deferred'] += len(outcome.tasks) - index
            stats["aborted"] = "error_budget"
            break
        if (monotonic() - started) * 1000 > limit_ms:
            stats['deferred'] += len(outcome.tasks) - index
            stats["aborted"] = "wall_budget"
            break

        if task.scope_key in dense_bumped:
            # 本轮该文件夹已判定为过于密集，剩余窗口留到下一轮用更细跨度处理。
            stats['deferred'] += 1
            continue
        identity = identities.get(task.folder)
        if identity is None:
            stats['windows_failed'] += 1
            stats['errors'] += 1
            continue
        counters = {'new': 0, 'seen': 0, 'errors': 0}
        ingested = {'new': 0, 'seen': 0}
        try:
            window, recent = scan(task.folder, identity, task.window)
            stats['scanned'] += 1
            stats['errors'] += int(getattr(recent, 'errors', 0) or 0)
            if getattr(recent, 'truncated', False):
                # 窗口内邮件数超过 limit，说明这个窗口没扫全。此时绝不能推进
                # 水位——否则被截掉的邮件会被永久跳过。交给下一轮用更细的
                # 窗口重试（dense_depth 由 plan_windows 逐轮细化）。
                stats['dense'] = stats.get('dense', 0) + 1
                raise _DenseWindow(window)
            ingest(task.folder, identity, window, recent.hits, counters)
            # ingest 内部逐封提交：即使后面判定窗口失败，这些邮件也已经落库。
            # 所以 new/seen 必须立刻累加，否则统计会漏报已经生效的入库
            # （真机上出现过 idx +1 而 new=0 的矛盾）。
            ingested['new'] += counters['new']
            ingested['seen'] += counters['seen']
            # 单封邮件入库失败的处理：
            # - 少量离散失败（正文读取超时、单封解析异常）属正常噪声。若整窗回退，
            #   两年历史里只要有几封坏邮件，这个文件夹就永远推不动（旧实现正是
            #   因此让窗口永久卡死）。
            # - 但失败率过高说明是系统性故障（权限/身份/后端不可用），此时必须
            #   回退并不推进水位，否则会静默跳过整段历史。
            failed = int(counters.get('errors') or 0)
            if failed:
                stats['ingest_errors'] = stats.get('ingest_errors', 0) + failed
                # 封级失败根因留痕（R-EMAIL-10）：即使窗口整体推进，也要能排查
                # 是哪一窗、什么原因。只记摘要，不含邮件正文。
                detail = counters.get('first_error')
                if detail and len(stats['failures']) < 20:
                    stats['failures'].append({
                        'folder': task.folder, 'kind': task.kind,
                        'window': [task.window.start.isoformat(), task.window.end.isoformat()],
                        'error': ('ingest(%d): %s' % (failed, detail))[:200]})
                attempted = failed + int(ingested['new']) + int(ingested['seen'])
                if failed * 2 > attempted:
                    raise RuntimeError('ingest failure rate too high (%d/%d)' % (failed, attempted))
            if task.kind == 'gap':
                # 缺口窗口在 covered_to 之下，推进水位会倒退；只用标记表记录完成。
                M.close_gap(conn, task.scope_key, task.window.start)
            else:
                # 前向窗口串行推进：plan_windows 生成的起点链在批次开始时是对的，
                # 但每推进一个窗口，后续窗口的起点就相对水位前移了一段。
                # 执行时以真实水位为起点重锚定，跨度保持不变——这样既维持了
                # CAS 的"只能从当前检查点向前推进"语义，也不会因预排起点失配。
                current = _covered_to(conn, task.scope_key)
                if current is None or current > window.end:
                    raise RuntimeError('Outlook checkpoint changed')
                span_seconds = (window.end - window.start).total_seconds()
                window = Window(current, min(current + timedelta(seconds=span_seconds),
                                            _ceiling_of(outcome, task, now)))
                if window.end <= window.start:
                    raise RuntimeError('Outlook checkpoint changed')
                if not advance(conn, task.scope_key, window, complete=True):
                    raise RuntimeError('Outlook checkpoint changed')
            conn.commit()
            stats['windows_done'] += 1
            if task.kind != 'gap':
                # 前向窗口成功说明该跨度已能扫全，恢复正常跨度。
                clear_dense(conn, task.scope_key)
            conn.commit()
        except _DenseWindow as exc:
            # 密集窗口是可恢复状态，不是硬错误：加深一级后下一轮重试，
            # 且不计入 stop_on_errors，避免一个密集文件夹拖垮整轮。
            conn.rollback()
            stats['windows_failed'] += 1
            # 每轮每个文件夹最多加深一级：同一轮里 22 个窗口都被截断，
            # 说明的是"这个跨度太粗"，而不是"要连降 22 级"。
            if task.scope_key not in dense_bumped:
                dense_bumped.add(task.scope_key)
                bump_dense(conn, task.scope_key, maximum=DENSE_MAX_DEPTH)
                conn.commit()
            if on_error is not None:
                on_error(task, exc)
        except Exception as exc:
            conn.rollback()
            stats['windows_failed'] += 1
            stats['errors'] += 1
            # 失败必须能自解释：只报 errors=1 而不写清哪个文件夹、什么异常，
            # 增量卡住时无从排查（真机上 CAC - SYS 曾失败一次却无任何线索）。
            failures = stats.setdefault('failures', [])
            if len(failures) < 20:
                failures.append({'folder': task.folder, 'kind': task.kind,
                                 'window': [task.window.start.isoformat(),
                                            task.window.end.isoformat()],
                                 'error': '%s: %s' % (type(exc).__name__, str(exc)[:200])})
            if on_error is not None:
                on_error(task, exc)
        # ingest 内部逐封提交，落库量与窗口成败无关：无论走哪条分支，
        # 已入库的邮件都必须计入统计（真机上曾出现 idx +1 而 new=0）。
        stats['ingested_new'] += ingested['new']
        stats['ingested_seen'] += ingested['seen']

    stats['wall_ms'] = int((monotonic() - started) * 1000)
    return stats


====================================================================================================
### NEW FILE vs shipped tgz (complete): src/aimem/email/migrate.py
====================================================================================================
# EOL: LF; final_newline=False; content_lines=140
"""水位迁移：历史起点被改早时，保住已有进度，并把缺口登记为待补扫区间。

背景：progress._key() = sha256(folder, store_id, folder_id, floor)。
起点变了 scope_key 就变，旧水位不被继承——过去扫过的进度看起来归零。

这里不反算旧 key（那需要穷举 floor，不可靠），而是显式记一张索引表：
每次建立水位时登记 (folder, store_id, folder_id, floor, scope_key)，
迁移时按身份查最接近的历史水位。

迁移规则：
- 新 key 已存在      → 不动。
- 起点变早（本需求） → 继承旧 covered_to；[新floor, 旧floor) 登记为缺口。
- 起点变晚           → 旧进度仍有效，以新 floor 起步。
- 无历史水位          → 从新 floor 起步。
"""
from __future__ import annotations

from datetime import datetime, timezone

PROGRESS = 'outlook_progress'
INDEX = 'outlook_progress_index'
GAP = 'outlook_backfill_gap'


def ensure_tables(conn):
    conn.execute('CREATE TABLE IF NOT EXISTS ' + PROGRESS +
                 ' (scope_key TEXT PRIMARY KEY, covered_to TEXT NOT NULL)')
    conn.execute('CREATE TABLE IF NOT EXISTS ' + INDEX + ' ('
                 ' scope_key TEXT PRIMARY KEY, folder TEXT NOT NULL,'
                 ' store_id TEXT NOT NULL, folder_id TEXT NOT NULL, floor TEXT NOT NULL)')
    conn.execute('CREATE TABLE IF NOT EXISTS ' + GAP + ' ('
                 ' scope_key TEXT NOT NULL, gap_start TEXT NOT NULL, gap_end TEXT NOT NULL,'
                 ' done INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(scope_key, gap_start))')


def _minute(value):
    return value.astimezone(timezone.utc).replace(second=0, microsecond=0)


def register(conn, *, scope_key, folder, store_id, folder_id, floor):
    """登记水位的身份与起点，供后续迁移查找。"""
    ensure_tables(conn)
    conn.execute('INSERT INTO ' + INDEX +
                 ' (scope_key, folder, store_id, folder_id, floor) VALUES(?,?,?,?,?) '
                 'ON CONFLICT(scope_key) DO UPDATE SET floor=excluded.floor',
                 (scope_key, folder, store_id, folder_id, _minute(floor).isoformat()))


def migrate(conn, *, new_key, folder, store_id, folder_id, floor, ceiling):
    """确保 new_key 存在并尽量继承旧进度。返回迁移报告（由调用方写审计）。"""
    ensure_tables(conn)
    floor, ceiling = _minute(floor), _minute(ceiling)

    row = conn.execute('SELECT covered_to FROM ' + PROGRESS +
                       ' WHERE scope_key=?', (new_key,)).fetchone()
    if row is not None:
        register(conn, scope_key=new_key, folder=folder, store_id=store_id,
                 folder_id=folder_id, floor=floor)
        return {'status': 'already_present', 'covered_to': row[0], 'gap_days': 0.0}

    # 必须在使用新起点去查历史之前完成继承，否则会把刚登记的自己当成"历史"。
    prior = _prior_checkpoint(conn, folder, store_id, folder_id, floor, new_key)
    register(conn, scope_key=new_key, folder=folder, store_id=store_id,
             folder_id=folder_id, floor=floor)
    if prior is None:
        conn.execute('INSERT INTO ' + PROGRESS + ' (scope_key, covered_to) VALUES(?,?)',
                     (new_key, floor.isoformat()))
        return {'status': 'fresh', 'covered_to': floor.isoformat(), 'gap_days': 0.0}

    old_floor, old_covered = prior
    # 旧覆盖已伸到新起点之后：直接继承，不需要补扫。
    if old_covered <= floor:
        conn.execute('INSERT INTO ' + PROGRESS + ' (scope_key, covered_to) VALUES(?,?)',
                     (new_key, floor.isoformat()))
        return {'status': 'inherited', 'covered_to': floor.isoformat(), 'gap_days': 0.0}

    # 新起点早于旧起点：旧进度仍然有效，但 [floor, old_floor) 从没扫过，
    # 必须登记为缺口，否则这段历史会永远静默地缺失。
    if old_floor > floor:
        inherit = min(old_covered, ceiling)
        conn.execute('INSERT INTO ' + PROGRESS + ' (scope_key, covered_to) VALUES(?,?)',
                     (new_key, inherit.isoformat()))
        conn.execute('INSERT INTO ' + GAP + ' (scope_key, gap_start, gap_end, done)'
                     ' VALUES(?,?,?,0) ON CONFLICT(scope_key, gap_start) DO NOTHING',
                     (new_key, floor.isoformat(), _minute(old_floor).isoformat()))
        return {'status': 'inherited_with_gap', 'covered_to': inherit.isoformat(),
                'gap_days': round((_minute(old_floor) - floor).total_seconds() / 86400.0, 2),
                'prior_floor': _minute(old_floor).isoformat()}

    # 旧起点不晚于新起点：旧覆盖已经包含新起点之后的全部已扫内容，直接继承。
    conn.execute('INSERT INTO ' + PROGRESS + ' (scope_key, covered_to) VALUES(?,?)',
                 (new_key, min(old_covered, ceiling).isoformat()))
    return {'status': 'inherited', 'covered_to': min(old_covered, ceiling).isoformat(),
            'gap_days': 0.0}



def _prior_checkpoint(conn, folder, store_id, folder_id, floor, exclude_key):
    """同身份、已覆盖范围与新区间有交集的历史水位。

    不能用 SQL 的 `floor < ?` 比较：时间戳是带偏移的 ISO 文本，字典序与时间序
    不一致（"-05:00" / "+08:00" 等偏移会让 ORDER BY 彻底错乱）。这里取回候选后
    在 Python 里用 datetime 比较。

    选取规则：优先「起点 <= 新起点 且 覆盖到新起点之后」的那个（真正重叠），
    其次取覆盖得最远的那个——宁可少继承，也不能把不重叠的进度错认成已扫。
    """
    rows = conn.execute(
        'SELECT i.floor, p.covered_to FROM ' + INDEX + ' i JOIN ' + PROGRESS + ' p'
        ' ON p.scope_key = i.scope_key WHERE i.folder=? AND i.store_id=? AND i.folder_id=?'
        ' AND i.scope_key<>?', (folder, store_id, folder_id, exclude_key)).fetchall()
    overlapping, later = [], []
    for raw_floor, covered in rows:
        try:
            old_floor = _minute(datetime.fromisoformat(raw_floor))
            old_covered = _minute(datetime.fromisoformat(covered))
        except (TypeError, ValueError):
            continue
        if old_floor <= floor and old_covered > floor:
            overlapping.append((old_floor, old_covered))
        elif old_covered > floor:
            later.append((old_floor, old_covered))
    if overlapping:
        return min(overlapping, key=lambda pair: pair[0])
    if later:
        return min(later, key=lambda pair: pair[0])
    return None


def pending_gaps(conn, scope_key):
    """尚未补扫的缺口区间（时间正序）。"""
    ensure_tables(conn)
    return [(datetime.fromisoformat(s), datetime.fromisoformat(e)) for s, e in
            conn.execute('SELECT gap_start, gap_end FROM ' + GAP +
                         ' WHERE scope_key=? AND done=0 ORDER BY gap_start', (scope_key,))]


def close_gap(conn, scope_key, gap_start):
    conn.execute('UPDATE ' + GAP + ' SET done=1 WHERE scope_key=? AND gap_start=?',
                 (scope_key, _minute(gap_start).isoformat()))


====================================================================================================
### NEW FILE vs shipped tgz (complete): src/aimem/email/plan_spec.py
====================================================================================================
# EOL: LF; final_newline=False; content_lines=152
"""邮件历史范围解析：把配置解析成每个文件夹一份确定的 FolderPlan。

设计要点（详见 openspec change `mail-history-backfill`）：
- 只做纯解析：不碰数据库、不碰 COM，因此可以完整单测。
- 四种意图显式表达：recent_days / absolute / interval / all。
- 优先级：folder_plans > email.history > plugin_outlook_history_from
  > plugin_outlook_recent_days。旧键只做兼容映射，不改语义。
- 冲突即拒绝："不猜默认值"——非法组合直接抛 InvalidHistoryPlan，
  绝不静默回退（静默回退正是历史上阈值被绕过、水位从未启用的根因）。
"""
from __future__ import annotations

import hashlib
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone

MODES = ("recent_days", "absolute", "interval", "all")

# 单窗口跨度硬上限：与 outlook_com.scan_window 的 max_span 保持一致
MAX_SPAN_HOURS = 792          # 33 天
MIN_SPAN_MINUTES = 1


class InvalidHistoryPlan(ValueError):
    """配置自相矛盾；调用方必须让整次 Outlook 同步失败，而不是猜一个默认值。"""


@dataclass(frozen=True)
class FolderPlan:
    folder: str
    mode: str
    floor: datetime            # 分钟对齐、UTC、含
    ceiling: datetime          # 分钟对齐、UTC；interval 为静态上界
    fingerprint: str           # floor/静态上界变化即变化，用于检测进度迁移
    source: str                # 该 plan 来自哪一层配置，便于排障

    @property
    def span_days(self):
        return (self.ceiling - self.floor).total_seconds() / 86400.0


def _minute(value, field_name):
    if not isinstance(value, datetime) or value.utcoffset() is None:
        raise InvalidHistoryPlan('%s must be an offset-aware datetime' % field_name)
    return value.astimezone(timezone.utc).replace(second=0, microsecond=0)


def _parse_iso(text, field_name):
    if not isinstance(text, str) or not text.strip():
        raise InvalidHistoryPlan('%s must be an ISO-8601 string with an offset' % field_name)
    try:
        parsed = datetime.fromisoformat(text.strip())
    except ValueError:
        raise InvalidHistoryPlan('%s is not a valid ISO-8601 timestamp' % field_name)
    return _minute(parsed, field_name)


def _fingerprint(mode, floor, ceiling):
    raw = '\0'.join((mode, floor.isoformat(), ceiling.isoformat()))
    return hashlib.sha256(raw.encode('utf-8')).hexdigest()[:16]


def normalize_spec(spec, *, now, source):
    """把一个 {mode,...} 规格解析成 (mode, floor, ceiling)。纯函数，可单测。"""
    if not isinstance(spec, dict):
        raise InvalidHistoryPlan('%s must be an object' % source)
    mode = spec.get('mode')
    if mode not in MODES:
        raise InvalidHistoryPlan('%s.mode must be one of %s' % (source, ', '.join(MODES)))
    now = _minute(now, 'now')

    if mode == "recent_days":
        days = spec.get('days')
        if not isinstance(days, int) or isinstance(days, bool) or days <= 0:
            raise InvalidHistoryPlan('%s.days must be a positive integer' % source)
        if spec.get('from') or spec.get('to'):
            raise InvalidHistoryPlan('%s.days must not be combined with from/to' % source)
        floor = now - timedelta(days=days)
        return mode, _minute(floor, source), now

    if mode == "absolute":
        floor = _parse_iso(spec.get('from'), source + '.from')
        if spec.get('to'):
            raise InvalidHistoryPlan('%s.to is only valid with mode=interval' % source)
        if floor > now:
            raise InvalidHistoryPlan('%s.from must not be in the future' % source)
        return mode, floor, now

    if mode == "interval":
        floor = _parse_iso(spec.get('from'), source + '.from')
        ceiling = _parse_iso(spec.get('to'), source + '.to')
        if floor >= ceiling:
            raise InvalidHistoryPlan('%s requires from < to' % source)
        return mode, floor, ceiling

    # mode == 'all'：不探测最老邮件（代价高且不可靠），由调用方显式给出 floor。
    floor = _parse_iso(spec.get('from'), source + '.from')
    if spec.get('to'):
        raise InvalidHistoryPlan('%s.to is only valid with mode=interval' % source)
    return mode, floor, now


def _legacy_spec(email_cfg, *, now, legacy_days_default):
    """把旧键映射成新规格；优先级与旧代码保持一致。"""
    if 'plugin_outlook_history_from' in email_cfg:
        return ({'mode': 'absolute', 'from': email_cfg['plugin_outlook_history_from']},
                'legacy:plugin_outlook_history_from')
    if 'plugin_outlook_recent_days' in email_cfg:
        return ({'mode': 'recent_days', 'days': email_cfg['plugin_outlook_recent_days']},
                'legacy:plugin_outlook_recent_days')
    return None, None


def resolve_folder(email_cfg, folder, *, now, legacy_days_default=3):
    """按既定优先级解析单个文件夹的历史范围。非法配置抛 InvalidHistoryPlan。"""
    overrides = email_cfg.get('folder_plans') or {}
    if not isinstance(overrides, dict):
        raise InvalidHistoryPlan('email.folder_plans must be an object')
    if folder in overrides:
        mode, floor, ceiling = normalize_spec(overrides[folder], now=now,
                                             source='email.folder_plans[%s]' % folder)
        return FolderPlan(folder, mode, floor, ceiling,
                          _fingerprint(mode, floor, ceiling), 'folder_plans')

    history = email_cfg.get('history')
    if history:
        mode, floor, ceiling = normalize_spec(history, now=now, source='email.history')
        return FolderPlan(folder, mode, floor, ceiling,
                          _fingerprint(mode, floor, ceiling), 'history')

    spec, source = _legacy_spec(email_cfg, now=now, legacy_days_default=legacy_days_default)
    if spec is None:
        # 没有任何历史意图：沿用旧的“只见近期、不建水位”路径。
        spec = {'mode': 'recent_days', 'days': legacy_days_default}
        source = 'default'
    mode, floor, ceiling = normalize_spec(spec, now=now, source=source)
    return FolderPlan(folder, mode, floor, ceiling,
                      _fingerprint(mode, floor, ceiling), source)


def resolve_all(email_cfg, folders, *, now, legacy_days_default=3):
    """解析所有授权文件夹。任一非法即整体失败，不返回部分结果。"""
    if not isinstance(folders, (list, tuple)) or not folders:
        raise InvalidHistoryPlan('no Outlook folder is authorized')
    plans, seen = [], set()
    for folder in folders:
        if folder in seen:
            continue
        seen.add(folder)
        plans.append(resolve_folder(email_cfg, folder, now=now,
                                    legacy_days_default=legacy_days_default))
    return tuple(plans)
````
