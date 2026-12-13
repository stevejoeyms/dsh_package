# 验收测试计划 · DSH Portable 1.1.0-rc.5

rc.5 只改数据专家插件：把 Python 引擎的 stderr 带回 `detail`，并把 `gate --stage G5` 的空载荷/坏 JSON 变成结构化结果；版本 0.1.5 → 0.1.6，保证 setup 会替换旧副本。其它插件与 rc.4 相同。

## 0. 一条命令（需要你执行）

```
C:\Users\24029\Desktop\dsh_package\work\e2e-2026-12-13\restart-and-install-rc5.cmd
```

它会依次：停掉 DeepSeek Harness → 解包 rc.5 到 `C:\Users\24029\Desktop\DSH-Portable-1.1.0-rc.5` → 跑 `setup.ps1` → **先**用 node 直接调用装好的插件验引擎修复 → 再启动带 CDP 9333 的应用 → 等渲染就绪 → 探四份 client.js → 打开 `@` 菜单截图。

任一步失败就停在失败处、不再启动应用（错误留在窗口里）。结果写进 `restart-install-rc5-result.json` 与 `restart-install-rc5.log`。

注意：rc.4 安装目录 `DSH-Portable-1.1.0-rc.4` 不会被删除，可回退；确认稳定后可手动删。

## 1. 已经跑完的（助手本机，rc.5 产物）

| 编号 | 项目 | 方法 | 结果 |
| --- | --- | --- | --- |
| A1 | 包完整性 | `verify-package.ps1 -ExpectedVersion 1.1.0-rc.5` | PASS（8278 项，仅 `version-sha` 为既有 deferred） |
| A2 | 冷装（隔离 DSH_HOME） | `test-rc5-fresh.ps1` | PASS：解包 9.1 s、setup 15.2 s exit=0、五版本正确、锁 0 个 `link:`、4 份 client.js 存在 |
| A3 | 插件产物一致性 | 与 rc.4 的 tgz 逐文件比对 | 1097 文件全部一致，只有 `index.js`、`engine/ba_da_engine/cli.py`、`package-integrity.json` 变化 |
| A4 | 引擎错误可见性（P3-4） | 用装好的插件调 `gate` 不带 `--stage` | 返回 `HOST_EXEC_FAILED` + `cause:2` + `detail` 带 `the following arguments are required: --stage` |
| A5 | G5 空载荷 | 用装好的插件调 `gate --stage G5` | `BLOCK` / `G5_MISSING_PAYLOAD`（不再是 `UNHANDLED_EXCEPTION`） |
| A6 | G1 基线 | `gate --stage G1`（空 run 目录） | `BLOCK` / `G1_MISSING_PROFILE`，与 `review` 风格一致 |
| A7 | 算子清单 | `list-ops` | 8 个算子 |

## 2. 装好之后复跑的结果（2026-12-13 19:2x，全部实测）

| 编号 | 项目 | 判定 | 证据 |
| --- | --- | --- | --- |
| B1 | 真实 profile 升级安装 | **PASS** | exit=0；data-expert 0.1.6；两处 lock 的 `link:` 均为 0；4 份 client.js 在位 |
| B2 | 装后引擎探针 | **PASS** | `engineProbe.pass=true`（含 P3-4 的 stderr 回带、G5 空载荷、G1 基线） |
| B3 | 应用启动 | **PASS** | GUI 58379 + CDP 9333；`__DSH_BOOT__` 100 entries / 3 batches |
| B4 | client 资源加载 | **PASS** | aimem 200/26,889、privacy 200/1,415、playwrightme 200/10,615、meeting 200/232,319 |
| B5 | `@` 菜单插件分组 | **PASS** | 53 个候选项，「插件」分组 6 条；截图 `gui-rc5-at-plugins.png` |
| B6 | AIMem 记忆库 | **PASS** | 13 active / 9 candidate；真实 `sync_now` 4 s、`status=ok`、`kg_errors=0`；`recall` 返回 3 条带出处决策 |
| B7 | 技能目录 | **PASS** | 9 个技能 |
| B8 | 数据专家 G1–G5 + 渲染 | **PASS** | 新 run：G1–G4 PASS，`gate --stage G5 --answer-file` **PASS**（独立子代理 16 行全 supported），渲染 6 件（pdf 缺 reportlab） |
| B9 | 会议导入 → ASR → 纪要 | **PASS** | 19:30 新会议 `status=ready`，转写 1 行，摘要/行动项/未决问题齐全，场景自动判「项目同步」 |
| B10 | 隐私列级脱敏 | **PASS（有限）** | 手机/身份证/邮箱/银行卡全部 token 化，`leaks=0`、幂等；姓名列未识别 |

## 3. 必须你本人或真实环境才能做

| 编号 | 项目 | 本轮状态 | 你要做什么 |
| --- | --- | --- | --- |
| C1 | 会议录音 → 本地转写 → 纪要 | 文件导入链路已 PASS（合成 8.5 s wav） | 用真实会议音频或麦克风走一次 `@会议`，选本地 ASR |
| C2 | `@会议` 全链路 | 仅覆盖自动判定「项目同步」 | 周会 / 需求评审 / 技术评审 / 客户访谈各跑一次 |
| C3 | Privacy 脱敏 | 列级脱敏已 PASS；姓名列未覆盖 | 拿真实含个人信息的文档/表格导出，人判脱敏质量 |
| C4 | Playwright 连真实站点 | MCP 未配对（设计内） | 用已登录的 Edge/内网系统取一次数 |
| C5 | 数据专家真实数据全绿 | 引擎链路已全绿 | 给真实业务数据 + 报告口径，跑到 G5 复核 |
| C6 | 真实 LLM 生成质量 | 纪要/G5 复核均由真实模型产出 | 长报告/纪要/分析，人评可用性 |
| C7 | 长会话与资源占用 | 未覆盖 | 连续使用、多开会话、长文档 |

## 4. 已知不在本轮范围

- **P1-2 已定位根因**：`data-expert/index.js:122` 的 `JSON.parse('')`——模型正常结束但没产出 text block 时抛 SyntaxError，被折成 `REVIEW_PENDING`。修法见 `work/e2e-2026-12-13/REPORT.md` §12.7，需要再出一次包。
- **P3-5（新）**：`ingest --source <相对路径>` 报 `PATH_TRAVERSAL_BLOCKED`，只有绝对路径可用；错误信息有误导。
- **P3-6（新）**：隐私脱敏不识别姓名列。
- **P2-3（沿用）**：PDF 渲染缺 `reportlab`，随包 Python 未含该可选依赖。
- `TMP_DSH` 里会议助手桌面钉住等 9 个文件的改动不在任何包内，属下一轮特性。
- rc.2/rc.3 遗留：`version-sha` 自检项保持 deferred（需要发布后回填）。

## 5. 结论

rc.5 在真实安装上可启动、插件全加载、`@` 菜单恢复；数据专家 G1–G5（含首次真实使用 `--answer-file`）、会议导入→ASR→纪要、AIMem 同步、隐私脱敏全部跑通。P3-4 与 G5 载荷守卫修复在实机生效。剩余：P1-2 按 §12.7 修一版、两条新低危观察、以及 C1–C7 的真实环境部分。
