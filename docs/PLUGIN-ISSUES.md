# 四个插件的上游问题清单

记录时间：2026-12-09。验证环境：Windows x64、DSH Desktop 0.2.2-rc.5。

这份清单不是“抱怨”，而是**可直接转给各插件维护者的缺陷报告**。每一条都包含现象、复现、根因、建议修复和验收标准；分发包里的 workaround 也一并写明，便于对比“临时绕过”和“上游修复”。

| 插件 | 最高级别 | 核心问题 | 分发包 workaround | 详情 |
| --- | --- | --- | --- | --- |
| ds_plugin | P1 | npm 包缺少 contracts；client 依赖 staging 拼接；skills 不在包内 | 运行 stage-meeting-bundle.mjs 后打包；setup 单独复制 skills | [ds_plugin](plugin-issues/ds_plugin.md) |
| ds_analysis | P0 | cordis patch 格式错误；工具 API 过期；Python/engine 不自定位 | 改 patch 数组、execute+output、vendor+自定位 Python | [ds_analysis](plugin-issues/ds_analysis.md) |
| ds_aimem | P1 | 0.1.23 起文档面板移除、侧栏面板可加载；仍缺 engines.dsh、mcp 2.x 未约束、BGE/build-assets 不在上游仓库 | 0.1.23 移除 3 个面板文件并加 aimem-admin.js；固定 mcp<2；1.0.2 起随包 BGE | [ds_aimem](plugin-issues/ds_aimem.md) |
| ds_playwright | P1 | 插件不携带运行时；playwrightme.json 绝对路径；UNLICENSED | 随包 Node+Playwright MCP；setup 写 descriptor | [ds_playwright](plugin-issues/ds_playwright.md) |

> **1.0.2 隔离冒烟（2026-12-09）**：4 个 tgz 在独立 profile 安装成功；meeting 22 个 native 测试、data-expert 8/8 算子、aimem 10 个 MCP 工具、playwright 25 个浏览器工具。未发现新增阻断问题；已知 WARN/降级见各插件页与 [TEST-REPORT](../TEST-REPORT.md)。
>
> **1.0.3 / aimem 0.1.23（2026-12-10）**：/aimem-documents 移除，左侧「本地记忆」面板实测可见；初始化/增量两个入口均正确填入新对话草稿且不自动发送；aimem/admin 与 configure_llm 通过 Node+Python 校验。Node 11 通过 + 1 条件跳过，Python 24 项通过。ds_aimem 从 P0 降为 P1。
>
> **1.0.4 / aimem 0.1.24（2026-12-10）**：消化改用 DSH 当前模型，面板不再有 provider / 模型 / Base URL / API Key 输入，改用宿主 `ctx.llm`（本地回环桥 + 每进程 token）。Node 18 项、Python 30+208 项、打包树 e2e（`e2e_llm_bridge.py`）通过；这类“第二份模型配置”问题建议作为跨插件检查项。
>
> **1.0.5 / aimem 0.1.25（2026-12-10）**：0.1.24 的“完全跟随 DSH”被判为不灵活——改为面板模型下拉，选项直接来自 DSH 的 `listProviders/listModels`，可跟随也可固定 `provider/model` pin；不再有 Base URL/Key。初始化/增量提示词去掉客户名、写死日期/时间、假命令和选项式问答。Node 27 项、Python 36+208 项、打包树 e2e（4 次桥调用、2 次带 pin）通过。同类插件若要“选模型”，把目录读宿主、只存路由名即可。
>
> **aimem 0.1.26 / 1.0.6（2026-12-11）**：删除面板 / `aimem/admin` / MCP 的「自动晋级阈值」——默认值一直是 0，调高只会把规则事实留成永久候选，而插件从不跑 `digest()`、没有复核入口。模型事实改为 `sync()` 收尾把 `llm:*` 且 `confidence>=0.9` 的候选置 active；此前插件路径从不晋级，模型抽出的事实永远停在候选，`recall` 读不到。Node 27 项（+1 跳过）、Python 37+210 项通过。分发包 1.0.6 已带 0.1.26。
>
> **待评审（2026-12-11）**：0.1.26 之后还有一层未入库的改动（五因子质量分裁决、落库前脱敏、邮件历史回填、运行时新鲜度与面板文案），共 11 个改写文件 + 6 个新模块（955 行）。它不在 git、不在任何 tgz、也没随 1.0.6 发出。差异总账与评审底稿见 [aimem-0.1.26-review/README.md](aimem-0.1.26-review/README.md)。

## 跨插件共性问题

1. **缺少 engines.dsh**：除 meeting-workspace 外，其余三个包没有声明 DSH 兼容范围。建议统一为：
   ~~~json
   "engines": { "dsh": ">=0.2.2-rc.5 <0.3.0" }
   ~~~
2. **skills 与插件包分离**：meeting、data-expert、playwright 的技能都在仓库 .dsh/skills，不在 npm 包内；dsh plugin add 不会安装技能。建议随包或由安装器显式复制，并做版本清单。
3. **npm pack 不可复现**：aimem、meeting、data-expert 都依赖仓库里的额外 build/staging 脚本，但 package.json 没有 prepack。建议加 prepack，并在 CI 中执行“pack → 装到干净 profile → 启动插件”的冒烟。
4. **许可证**：ds_plugin、ds_analysis、ds_playwright 未见明确 LICENSE；ds_playwright 插件包写的是 UNLICENSED。对外分发前必须补齐或取得书面授权。
5. **错误可见性**：插件加载失败时，UI 往往只显示“未运行/异常”或空白面板；建议在插件详情/侧栏暴露结构化诊断（错误码、缺失文件、运行时路径）。

## 优先级建议

- 先修 **P0**：ds_analysis 的 patch/工具 API（ds_aimem 的缺文件已在 0.1.23 通过移除文档面板闭环；mcp 版本仍建议上游固定）。
- 再修 **P1**：ds_plugin 的 contracts/skills、ds_playwright 的运行时供给与许可证。
- 最后做 **P2**：engines.dsh、README 准确性、错误可见性、版本清单。
