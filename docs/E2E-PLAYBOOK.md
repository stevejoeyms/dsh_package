# E2E 测试手册：从工件链到可执行断言

版本 v1 · 2026-12-13 · 适用 Windows x64 + DSH Desktop 0.2.2-rc.5 的四插件分发包

关联文档：[PACKAGING-METHOD.md](PACKAGING-METHOD.md)（怎么打包）、[BUILD.md](BUILD.md)（怎么构建）、[TEST-REPORT.md](TEST-REPORT.md)（每次实测）、[PLAYBOOK.md](PLAYBOOK.md)（决策与踩坑）。

本文不复述步骤，它是一套**判断规则**：每层验证只回答一个能判真假的问题；不能判真假的层删掉；能判的层必须给出失败即可定位的证据。附带的 `scripts/e2e/` 是这套规则的参考实现，可直接跑，也可被替换实现。

## 0. 三个结论（先看这个）

1. **E2E 的价值不来自“跑起来”，来自“断言与产物的对应关系”**。跑通但没有判据的测试，只会增加维护成本；判据来自契约（schema、文件名、版本、窗口样式位），不来自手抄的期望值。
2. **越靠进程边界的验证越值钱，越靠像素的验证越脆**。同一个 bug，在 MCP stdio 层用 40 行断言能定位到函数，在截图里只能得出“面板不对”。
3. **替身只允许出现在外部依赖上，不允许出现在被测物上**。模型、邮件、账号可以假；tgz、协议、SQLite、BGE、窗口样式不能假。

## 1. 十条原则（每条都有本仓库的实证）

| # | 原则 | 违反后的症状 | 实证 / 处置 |
| --- | --- | --- | --- |
| P1 | 一层一问：每层只回答一个能判真假的问题 | 层与层职责重叠，失败时无法归因 | L1 只问“组件行为对不对”，L4 只问“包能不能装”，互不越界 |
| P2 | 边界优先：进程/协议边界 > DOM > 像素 | 用截图代替协议断言，问题定位慢十倍 | `e2e_llm_bridge.py` 一次抓到“4 次调用、2 次带 pin、重放 0 次”；截图只能说“面板在” |
| P3 | 替身只在外部依赖 | 被测物被 mock 后，测试与发布物脱钩 | 被测的是发布的那颗 tgz；被替的只有模型（回环假桥）、Outlook（未授权）、账号 |
| P4 | 断言从契约推导，不手抄期望 | 期望值随版本漂移，测试变成假红/假绿 | 2026-12-13：`e2e_release.py` 写死 7 个工具，运行时实际 12 个，E2E 直接红，但代码是好的 |
| P5 | 数字只从实测来 | 字节数/哈希三处互相矛盾，用户校验失败 | 1.0.6 = 546,996,201 B / 8,913 条目 / `714EDE6C…`，均由命令输出抄入 |
| P6 | 失败即原因：断言要打印“实测 vs 期望” | 红了以后要人工复跑才能定位 | `run-gates.ps1` 在 FAIL 行里直接给 `exit=` 与缺失的 `contains` 子串 |
| P7 | 成本预算：常用路径 < 5 分钟，重层 opt-in | 没人愿意在提交前跑，最终被绕过 | L1+L1'+L2 ≈ 40 s；L3（BGE 加载）与 L4（546 MB zip）默认不跑 |
| P8 | 时序用轮询/事件，不用 sleep | CI 抖动，本地偶发失败 | CDP 必须轮询 `/json/version`；aimem 的 passive/idle 同步要显式关掉（`AIMEM_PASSIVE_SYNC_INTERVAL_HOURS=0`） |
| P9 | 负空间必须显式列出 | 报告越界，把“没测”说成“通过” | 每份 TEST-REPORT 都有“未覆盖”一节；本文 §9 是同一职责 |
| P10 | 每次留 receipt，才能做回归归因 | 出问题只能猜“上次好这次坏” | `run-gates.ps1 -Receipt` 落 JSON：gate、耗时、退出码、判据 |

**杠杆点**（改一处收益最大）：

1. **契约化断言**：工具集、插件清单、版本、目录树从产物推导，消灭 P4 类漂移。
2. **单入口 runner**：一条命令给出 PASS/FAIL/KNOWNRED，退出码可进 CI。
3. **隔离 HOME**：换插件不重解 546 MB zip（`DSH_HOME` 指到 lab）。
4. **web 路线做 GUI 回归**：无窗口、可 headless、不撞单实例。
5. **版本六点一次改完**：漏一处就是“同号不同码”。

## 2. 五层模型

| 层 | 唯一问题 | 被测物 | 替身 | 判据形态 | 耗时 |
| --- | --- | --- | --- | --- | --- |
| F0 冻结 | 我测的是哪个提交？ | 工作树 + 两处版本号 | 无 | 脏树为空、`__version__` == `package.json` | <2 s |
| L1 组件/单元 | 面板、RPC、桥、偏好注入的行为对不对？ | `client.cjs`、`aimem-admin.js`、`aimem-llm-bridge.js`、`index.js` | `vm` 沙箱 + 种子表 + 假 ctx | 断言渲染文本、注册的 slot、保存载荷、token 拒绝 | ~1 s |
| L1' 核心 | 台账/抽取/图谱逻辑对不对？ | `src/aimem` | 临时 `AIMEM_HOME` | `unittest` 全绿 | ~30 s |
| L2 协议 | 打包运行时能不能按契约说话？ | 解出来的 `package/` | 无（真 MCP stdio） | `tools/list` ⊇ 必需集、`status` 可答 | ~3 s |
| L3 打包树 E2E | 发布物在真实流程里端到端成立吗？ | 发布 tgz | 假宿主桥、合成 DSH 会话 | 证据标签、调用次数、重放零调用、BGE 512 维 | 1–5 min |
| L4 分发包 | 用户拿到 zip 能不能装、装的是不是这版？ | zip + payload | 干净 `DSH_HOME` | 4 插件齐全、版本一致、`RESULT PASS` | 2–5 min |
| L5 GUI | 窗口里真有这个面板、按钮真填了草稿？ | Electron / `dsh web` | 无 | DOM 文本 + 截图 | 1–2 min |

层的选择规则：**能在 L2/L3 证明的，不要上升 L5**；只有在“这个 bug 只可能表现为界面不对”时才用 L5（例如面板没注册 slot、按钮回调没接上）。

## 3. 基线（2026-12-13 实测，aimem 0.1.26 / 分发包 1.0.6）

| Gate | 命令 | 结果 | 说明 |
| --- | --- | --- | --- |
| F1 | `check-version.py <aimem_repo>` | PASS | `0.1.26` 两处一致 |
| L1 | `node --test dsh-plugin/{client,aimem-admin,aimem-llm-bridge}.test.cjs dsh-plugin/index.test.mjs` | PASS 27 / skip 1 | 必须用 DSH 自带 node（见 §6） |
| L1' | `python -I -B -m unittest discover -s src\aimem\tests -t src -q` | PASS 210 / skip 3 | 是 `unittest` 不是 pytest |
| L2 | `mcp-smoke.py <package>` | PASS 12 工具 | 契约：必需子集 + `status` 可答 |
| L3 | `e2e_release.py <tgz>` | **KNOWN-RED** | 脚本写死 7 工具（P4 漂移），修法见 §7.4 |
| L3 | `e2e_llm_bridge.py <package>` | PASS（历史） | 4 次桥调用、2 次带 pin、重放 0 次 |
| L4 | `verify-package.ps1 -ZipPath <zip> -ExpectedVersion 1.0.6` | PASS | `entries=8913 zipBytes=546996201` |
| L5 | CDP 点面板 | 1.0.4 通过；1.0.5/1.0.6 未重跑 | 截图 `work/artifacts/aimem-panel4.png` |

> 基线只记录“判据是否成立”，不记录数字本身作为期望值。数字变化不是回归，判据变化才是。

## 4. 打包与分包：因果链

```text
源码 ──build──▶ 插件 tgz ──组装──▶ payload 树 ──tar -a──▶ zip ──上传──▶ Release
```

**单向性**：下游只能由上游重新生成。payload 里换了 tgz 必须重打 zip；zip 想改一个文件只能回 payload 改完重打。破坏这条，所有哈希核对都失去意义。

| 入口 | 用途 | 产物 | 坑 |
| --- | --- | --- | --- |
| `dsh-plugin/build_release.py` | 确定性 tgz（固定 mtime、排序、白名单） | `aimem-memory-<ver>-win-x64.tgz` | 名字带 `aimem-memory-`，与 payload 需要的 `local-aimem-memory-` 不同 |
| `work/_build_aimem_0NNN.py` | 实际发版分包：继承上版 `vendor/embed/licenses` | `local-aimem-memory-<ver>.tgz` | 版本号要同批改，否则拷进去的是旧代码 |
| `scripts/build-package.ps1` | 打 zip（`tar.exe -a -cf` 在 payload 父目录执行） | `DSH-Portable-<ver>-win-x64.zip` + `SHA256SUMS.txt` | 在 payload 目录内执行会多一层目录 |

**版本六点**：`src/aimem/__init__.py`、`dsh-plugin/package.json`、`build-package.ps1` 的 `$Version` 默认值、其 `$required` 里的 tgz 名、payload `VERSION.json`、`setup.ps1` 引用。F1 gate 只覆盖前两点，其余靠 `verify-package.ps1` 兜底。

**不可复现的部分**：`tar -a` 写入 mtime，同一 payload 重打 zip 的字节会变，SHA256 也就变。所以发布必须留产物本身；`VERSION.json` 不能记录自己的哈希（写完即变），仓库根的 `VERSION.json` 才记实测值。

## 5. GUI 与悬浮窗

### 5.1 两条路线

| | A. Electron + CDP | B. `dsh web` + 浏览器 |
| --- | --- | --- |
| 启动 | `start-dsh.cmd --remote-debugging-port=9333` | `dsh web --host 127.0.0.1 --port 7737 --no-open` |
| 页面 | `dsh-app://` 协议 | `http://127.0.0.1:7737` |
| 前置 | payload 必须先 `setup` 出 `home/`（或把 `DSH_HOME` 指到已装 lab） | 插件装进独立的 `web` profile |
| 适合 | 发布前取证（截图、真实窗口） | 日常回归、可 CI |
| 硬限制 | 必须有交互式桌面会话 | 无 |

两者验的是同一份 `client.cjs`（`dsh.client.platform: web`），Electron 只是内嵌 web UI。所以**回归用 B，取证用 A**。

### 5.2 CDP 四步（A 路线）

```powershell
# 1. 启动（独立 DSH_HOME/userData，清 ELECTRON_RUN_AS_NODE）
C:\dshpkg\DSH-Portable-1.0.6\start-dsh.cmd --remote-debugging-port=9333
# 2. 轮询 http://127.0.0.1:9333/json/version 直到 200（不要 sleep）
# 3. connectOverCDP，在 contexts 里找 url 以 dsh-app:// 开头的 page
# 4. getByText('本地记忆').click() → body.innerText() → 正则断言 → screenshot
```

playwright-core 直接 require 包内 `runtime/playwright/vendor/node_modules/playwright-core`，不需要下载浏览器。

### 5.3 悬浮窗三级法

| 类型 | 例子 | 手段 | 能证明 | 不能证明 |
| --- | --- | --- | --- | --- |
| A. 应用内悬浮层 | 会议微球/长条、`.mw-toast` | CDP + DOM：`getBoundingClientRect`、`z-index`、`position:fixed`、`visibility`，`Input.dispatchMouseEvent` 拖拽 | 布局、层级、显隐、点击命中 | 桌面合成后的观感 |
| B. 宿主置顶小窗 / Document PiP | 胶囊脱离窗口常驻 | 只能验**降级路径**：宿主无此能力时必须提示并保持应用内悬浮 | 降级正确、不丢会议 ID | 未实现的能力 |
| C. 独立原生窗口 | WPF 胶囊 helper | 窗口**自报** HWND/PID/几何/DPI（JSON 帧）+ PID 范围 UI Automation | 置顶、不抢焦点、PerMonitorV2、锚点持久化、关闭后 HWND 消失 | DWM 阴影/圆角/毛玻璃 |

C 类的参考实现：`work/ds_plugin/scripts/windows-capsule-smoke.mjs`。它的三条设计值得复用：默认只读（不加 `--run` 连编译都不做）、`--run` 只读窗口属性、`--uia-disposable-vm` 才交互且要求一次性空闲 VM。断言的是样式位与几何换算（`(b.bottom-b.top)*96/dpi`），不是像素比对。

**反模式**：截屏后在全屏里找按钮坐标。分辨率、DPI、主题、字体任一变化就失效，且失败时无法区分“没渲染”和“渲染在别处”。

## 6. 环境适配层（本机实测）

| 症状 | 根因 | 处置 |
| --- | --- | --- |
| `node -e` 无输出、退出码 `-1073741674`（0xC0000374） | 系统 node 24.14 写 stdout 即堆损坏；`node -v` 反而正常 | 一律用 DSH 自带 node 24.22.3（`resources\runtime\primary-runtime\dependencies\node\bin\node.exe`） |
| `ModuleNotFoundError: zstandard` | 该依赖只随插件 tgz 的 `vendor/` 发布 | 把 `<package>\vendor` 加到 `PYTHONPATH`，不要 pip 装 |
| `No module named pytest` | 核心测试是 `unittest` | 用 `-m unittest discover -t src` |
| `.ps1 无法运行` | 执行策略 | `$sb=[scriptblock]::Create((Get-Content -Raw x.ps1)); & $sb -Param ...`（注意 `$PSScriptRoot` 为空，需先 cd 到仓库根） |
| 中文/emoji 输出乱码 | 控制台代码页 | 断言用 ASCII 子串；需要全文时写文件再用 read 读 |
| `pnpm add` 报 EPERM / 留半装目录 | 运行中的 Python MCP 子进程锁住 `vendor` | 先结束子进程，再删残留 `aimem-memory_tmp_*` 重装 |
| 解压失败/路径过长 | MAX_PATH | 一律 `tar -xf`，不要资源管理器或 `Copy-Item` 整树 |
| 便携副本启动即退 | `ELECTRON_RUN_AS_NODE` 残留 / 单实例冲突 | 启动器清该变量；应用标识与 userData 已由 asar 补丁隔离 |

## 7. 可复用骨架

### 7.1 文件

| 文件 | 作用 |
| --- | --- |
| `scripts/e2e/gates.json` | 机器可读的 gate 契约（id/layer/why/ps/expect/cost/optIn/requires/knownRed/manual） |
| `scripts/e2e/run-gates.ps1` | 参考 runner：token 替换、env 注入、判据求值、receipt、退出码 |
| `scripts/e2e/mcp-smoke.py` | L2 契约断言：`tools/list` 必须包含必需集，`status` 必须可答 |
| `scripts/e2e/check-version.py` | F1：`__version__` 与 `package.json` 一致，可选 `--expect` |

### 7.2 gate 契约

```json
{
  "id": "L1-node-tests",
  "layer": "L1",
  "why": "面板/RPC/桥/偏好注入的行为",
  "cwd": "{aimem_repo}",
  "env": { "PYTHONPATH": "src" },
  "ps": "& '{node}' --test 'dsh-plugin/client.test.cjs'",
  "expect": { "exit": 0, "contains": ["fail 0"], "notContains": ["not ok"] },
  "cost": "fast",
  "optIn": false,
  "requires": [],
  "knownRed": { "until": "2026-12-31", "reason": "..." },
  "manual": false
}
```

规则：`expect.contains` 必须是**稳定子串**（`OK`、`fail 0`、`RESULT PASS`、`MCP-SMOKE OK`），不要写字数、字节数或工具总数——那正是 P4 的漂移源。数字进 receipt，不进判据。

### 7.3 runner 约定

```powershell
$sb = [scriptblock]::Create((Get-Content -Raw scripts\e2e\run-gates.ps1))
& $sb -Only L1,L1p -PackageDir <解出的 package 目录> -Receipt out.json
```

| 退出码 | 含义 |
| --- | --- |
| 0 | 无 FAIL（可含 SKIP / KNOWNRED / MANUAL） |
| 1 | 有 FAIL（含 known-red 已过期） |
| 2 | manifest 或参数错误 |

`-Only`/`-Skip` 接受逗号分隔的 gate id 或层号（`-Only L1` 会带上 `L1p`）；`-List` 列出全部 gate 与判据；`-IncludeOptIn` 才跑重层；`-Strict` 让“缺参数”从 SKIP 变 FAIL（适合发布前跑）。

### 7.4 已知红项与修法

`L3-packaged-e2e` 当前红：`e2e_release.py` 第 170 行写死 7 个工具名。修法（二选一）：

1. 把等号改成子集断言，并从 `mcp-smoke.py` 复用必需集；
2. 断言“工具集 == runtime 注册表”，即从 `plugin_runtime.py` 或 MCP schema 生成期望。

修好后把 `knownRed` 删掉，并把 `until` 之外的信息写进 TEST-REPORT。**known-red 必须带到期日**，否则它会变成永久豁免——这是 P4 的第二次违反。

### 7.5 接手约束（给下一个模型）

- 只加 gate、不改判据语义；改判据必须在 commit message 里写“为什么旧判据不成立”。
- 新增 gate 必须有 `why` 与 `expect`；没有判据的 gate 等同于注释。
- 任何红项要么修，要么标 `knownRed` 带到期日；不允许沉默跳过。
- 不引入新依赖：runner 只用 PowerShell + 仓库内 Python（harness 自带）。

## 8. 新包落地路线

| 步 | 动作 | 判据 | 失败回退 |
| --- | --- | --- | --- |
| T0 冻结 | 干净检出、两处版本号一致 | F0 + F1 PASS | 先提交或 stash，不要带脏树打版 |
| T1 四门 | L1 + L1' + L2 + `verify-package.ps1` | 全 PASS | 红在 L1 → 改代码；红在 L2 → 改包（漏文件/版本）；红在 verify → 改 payload/版本六点 |
| T2 打包树 E2E | L3（`e2e_llm_bridge.py`，必要时 `e2e_release.py`） | 证据标签、调用次数、零重放 | 红在断言 → 先确认真机行为，再判“代码错”还是“断言漂移” |
| T3 安装 + GUI | L4 隔离安装；L5（web 优先，desktop 取证） | 4 插件、版本对、`status` 可答、面板可见 | 装不上 → 看 `setup.log` 与 `$required`；面板不可见 → 先查 bundle patch 与 `files` 漏项 |
| T4 记录 | 五处数字一致 + receipt 落盘 | `RESULT PASS` 与 receipt 的时间戳对得上 | 数字不一致 → 重抄，不要“差不多” |

## 9. 负空间（明确不覆盖）

| 不覆盖 | 为什么 | 替代手段 |
| --- | --- | --- |
| 真实签名账号的模型目录与调用 | 需要真实账号与配额，不可离线复现 | 假桥 + 假目录（已覆盖协议与落账） |
| 真实 Outlook 回填 | 需要本机 Outlook、已授权文件夹 | 未授权路径（`disabled` / `not_configured`）已覆盖 |
| 企业 SSO / 浏览器扩展 | 依赖外部客户端与网络 | 只验 MCP `tools/list` |
| DWM 视觉（阴影、圆角、毛玻璃） | 无法断言“好看” | 人眼看截图，仅作取证 |
| 多 DPI / 多屏 / HDR | 需改本机显示设置 | 单测覆盖 DIP 换算，其余留给目标机 |
| UAC 安全桌面、锁屏之上 | 系统级隔离 | 不做 |
| CI 无桌面会话下的 Electron | 硬限制 | 用 `dsh web` 路线 |

## 10. 缺口与优先级

| 缺口 | 影响 | 成本 | 优先级 |
| --- | --- | --- | --- |
| L3 断言契约化（工具集从 schema 推导） | 每次升级必红，假红消耗信任 | 低 | P0 |
| `bump-version.ps1`（六点一次改 + 断言） | 同号不同码 | 低 | P0 |
| receipt 常态化（每次发版落盘） | 无法做回归归因 | 低 | P1 |
| web 路线固化为 `e2e_web.py` | GUI 回归仍靠人工 | 中 | P1 |
| 1.0.6 实机 UI 截图 | 发布证据缺口 | 低 | P1 |
| 原生悬浮窗 UIA 依赖预置 | 每次临时装依赖 | 中 | P2 |
| CI（GitHub Actions）跑 L1/L1'/L2/verify | 回归靠人记 | 高 | P2 |

## 11. 附录

### 11.1 命令速查

```powershell
# 冻结检查
& $py -I -B scripts\e2e\check-version.py <aimem_repo>

# 四门
& $node --test dsh-plugin\client.test.cjs dsh-plugin\aimem-admin.test.cjs dsh-plugin\aimem-llm-bridge.test.cjs dsh-plugin\index.test.mjs
$env:PYTHONPATH='src'; & $py -I -B -m unittest discover -s src\aimem\tests -t src -q
& $py -I -B scripts\e2e\mcp-smoke.py <package>
$sb=[scriptblock]::Create((Get-Content -Raw scripts\verify-package.ps1)); & $sb -ZipPath <zip> -ExpectedVersion 1.0.6

# 打包树 E2E
& $py -I -B <aimem_repo>\dsh-plugin\e2e_release.py <tgz>
& $py -I -B <aimem_repo>\dsh-plugin\e2e_llm_bridge.py <package>

# 一键（本次改动）
cd <dsh_package>; $sb=[scriptblock]::Create((Get-Content -Raw scripts\e2e\run-gates.ps1)); & $sb -Only F0,F1,L1,L1p -Receipt receipt.json
```

### 11.2 文件索引

| 你是谁 | 先读 |
| --- | --- |
| 要出新包 | 本文 §4 §8，然后 PACKAGING-METHOD §3 |
| 要修 E2E | 本文 §2 §7，然后 `scripts/e2e/gates.json` |
| 要排查 GUI | 本文 §5，然后 `work/uitest/cdp-*.cjs` |
| 要写发布说明 | 本文 §3 §10，然后 TEST-REPORT 的最新一节 |

### 11.3 术语

- **gate**：一条可判真假的检查，有 id、判据与失败含义。
- **known-red**：已知失败且已诊断，必须带到期日和修法。
- **负空间**：明确声明不覆盖的范围，等价于“未覆盖清单”。
- **替身**：为确定性而替换的外部依赖（模型、邮件、账号）。
