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