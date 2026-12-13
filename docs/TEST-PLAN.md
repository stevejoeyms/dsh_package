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

## 2. 你跑完第 0 节命令后，由助手自动判定（你不需要额外操作）

| 编号 | 项目 | 助手会看什么 | 期望 |
| --- | --- | --- | --- |
| B1 | 真实 profile 升级安装 | result.json 的 `setupExit`、`plugins`、`clientFiles` | exit=0；`@local/data-expert`=0.1.6；四份 client.js 全 true |
| B2 | 装后引擎探针 | `engineProbe.pass` | true |
| B3 | 应用启动 | `started` + CDP 应答 | true |
| B4 | client 资源加载 | `clientStatus`（逐个 fetch） | 四个全 200 |
| B5 | `@` 菜单 | `at-menu-rc5.png` + `atMenu` | 出现「插件」分组 6 条 |
| B6 | AIMem 记忆库 | `memory status` / `recall` | 13 active / 8 candidate 级别正常 |
| B7 | 技能目录 | `~/.dsh/skills` | 9 个技能 |

## 3. 必须你本人或真实环境才能做（助手做不了）

| 编号 | 项目 | 你要做什么 | 期望 | 为什么必须是它 |
| --- | --- | --- | --- | --- |
| C1 | 会议录音 → 本地转写 → 纪要 | 用真实会议音频（或麦克风）在应用里走 `@会议`，选本地 ASR | 转写文本合理，生成纪要含摘要/决策/待办 | 需要真实音频与音频设备，无法脚本合成 |
| C2 | `@会议` 全链路 | 在输入框输入 `@会议`，按场景（周会/需求评审/技术评审/客户访谈）各跑一次 | 路由到对应技能，输出结构符合技能定义 | 依赖应用内交互与你的判断 |
| C3 | Privacy 脱敏 | 拿一份真实含个人信息的文档/表格，走 Privacy 导出 | 姓名/手机/身份证等被替换，原文可追溯 | 需要真实敏感样本，且脱敏质量要人判 |
| C4 | Playwright 连真实站点 | 用已登录的 Edge/内网系统，让 Playwright 取一次数 | 能取到页面内容并落盘 | 需要你的登录态与内网可达 |
| C5 | 数据专家 G1–G5 全绿 | 给一份真实业务数据 + 报告口径，跑到 `report_bundle.json` 与 G5 复核 | G1–G4 PASS，G5 由 LLM 复核返回 supported/limited | 需要真实数据、真实结论口径；G5 还要 LLM 配额 |
| C6 | 真实 LLM 生成类功能 | 任意长报告/纪要/分析 | 输出可用 | 消耗你的账号额度，且质量要人评 |
| C7 | 长会话与资源占用 | 连续用一段时间，多开会话、长文档 | 不卡死、内存/磁盘可控 | 需要真实使用节奏 |

## 4. 已知不在本轮范围

- P1-2（G5 `review` 吞异常）尚未在完整 run 上复现，等 C5 有真实数据后再看。
- `TMP_DSH` 里会议助手桌面钉住等 9 个文件的改动不在任何包内，属下一轮特性。
- rc.2/rc.3 遗留：`version-sha` 自检项保持 deferred（需要发布后回填）。
