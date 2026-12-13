# Windows E2E 测试手册

适用 1.1.0-rc.11、DSH Desktop 0.3.0-rc.1、五个插件。准备交付看 [构建说明](BUILD.md)，实机逐项操作看 [验收清单](E2E.md)。本页末尾单独保留 1.0.x 的实测记录。

## 在 Windows 测试机上运行

使用独立 Windows x64 测试账号、合成数据和可信的仓库检出。下列命令在 dsh_package 根目录执行，建议用 PowerShell 7。把 ZIP 和对应 SHA256SUMS.txt 放入 payload。只检查 ZIP 无需安装 DSH、Python 或 AIMem 源码。

```powershell
$run = '.\scripts\e2e\run-gates.ps1'
$zip = '.\payload\DSH-Portable-1.1.0-rc.11-win-x64.zip'
& $run -Only L4 -Strict -Zip $zip -Receipt .\payload\zip-check.json
if ($LASTEXITCODE -ne 0) { throw 'ZIP verification failed' }
```

确认 payload 下没有旧的 DSH-Portable 目录，解压到空目录。用同级目录下干净的 ds_aimem 仓库，提交必须与 VERSION.json 的 sources.ds_aimem 相同。可用 git worktree add --detach 准备独立副本。完整运行需要 Git，默认使用解压出的 Python 3.12 x64 和 Node。

```powershell
tar.exe -xf $zip -C .\payload
if ($LASTEXITCODE -ne 0) { throw 'Extraction failed' }
& $run -List
& $run -IncludeOptIn -Strict -AimemRepo ..\ds_aimem -Receipt .\payload\gates.json
if ($LASTEXITCODE -ne 0) { throw 'Automated checks failed' }
```

目录在别处时可传 `-Payload 'C:\lab\DSH-Portable'`、`-Zip`、`-PackageTgz`。相对路径均从调用目录解析。传 `-Python`、`-Node` 时使用可执行文件路径。PowerShell 若受组织策略限制，请走获准的脚本执行流程。

L2/L3 请用未旁装 pywin32 的随包 Python，保持 -I -S 隔离。rc.11 的测试客户端从 AIMem 归档加载 win32 扩展，不能用开发机的 site-packages 代替。

## 每层证明什么

| 层 | 验证内容 | 通过的边界 |
| --- | --- | --- |
| F0 | AIMem 检出干净、HEAD 等于锁定提交，Python 与插件版本和清单一致 | 仅覆盖 AIMem 源码 |
| L1 | Node 面板、权限、模型桥，Python 核心和插件测试 | 关注回执内的 skipped 子项 |
| L2 | 校验 tgz 后从临时目录运行 MCP 初始化、工具列表、status | 必需工具含 memory_options 和 setup_memory，BGE 文件存在，默认无邮件授权 |
| L3 | 在新临时目录对同一 tgz 执行 mcp-smoke.py --sync | DSH v4、锁冲突、追加与重放、引用、512 维 BGE、SQLite 完整性 |
| L4 | 对照仓库摘要，再调用 verify-package.ps1 | 外部摘要、完整 RC 版本、单根、五插件、ASAR、ASR 和启动配置。尚未安装 |
| L5 | 人工执行 [Windows 实机清单](E2E.md) | 对话续接、五插件交互、真实设备和外部服务需要独立证据 |

默认执行 F0、L1。用 `-Only L2,L3` 显式执行指定层，或用 `-IncludeOptIn` 加入所有可选测试。`-Skip` 排除的项不会出现在回执中。完整验收请勿过滤。未知名称和空选择退出 2，执行失败退出 1。严格模式有 SKIP 或没有自动通过项也退出 1。MANUAL 始终单列，自动检查退出 0 仍需补齐实机记录。已知问题照常报错，故障需按本次实际输出定位。

[测试目录](../scripts/e2e/gates.json) 列出范围与目的，命令集中在 [执行脚本](../scripts/e2e/run-gates.ps1)。修改后运行 `pwsh -NoProfile -File scripts/e2e/test-gates.ps1` 验证失败路径。每次用新的回执文件名，检查时间、候选版本、所选项、耗时和实际结果。expected 字段记录预期值，须结合对应层 PASS 解读。分享前清理错误中的路径、客户信息与凭据。

## 历次实测留下的排查方法

- 先查产物。源码、tgz、解压目录、ZIP 逐级核对。换插件后重新构建和计算摘要。启动会写入运行记录。锁冲突时核对同步回执不变，未授权 Outlook 时核对邮件被跳过且会话正常导入。旧版按文件名猜版本会丢失 rc 后缀。对外部工具做必需子集检查，上游精确工具列表变化仍需复核授权边界。
- 先验证进程和协议，再看窗口。用真实 tgz、SQLite、BGE，模型可接回环测试服务。检查调用次数、模型标识、重放零调用及落账。模拟服务无法证明真实账号可用。
- Windows 下系统 Node 曾出现版本可查、输出即崩溃，先用随包 Node 执行输出测试。Python 隔离模式忽略 PYTHONPATH，L1 插件测试从校验过的 tgz 提取 zstandard，子进程退出后清理 DLL。MCP 测试使用独立 AIMEM_HOME 和 DSH_HOME，并关闭被动和空闲同步。
- 文件锁或 pnpm EPERM 时先退出测试实例和对应 MCP 进程。使用短路径和 tar.exe，另测中文空格路径。安装前退出托盘实例。当前包沿用官方身份，单改 DSH_HOME 无法隔离 Electron 设置与单实例锁。
- GUI 只在隔离的测试账号下取证。先执行 setup.cmd。可在一次性虚拟机用 `start-dsh.cmd --remote-debugging-port=9333`，仅限本机连接，限时轮询回环地址的 /json/version，再通过 CDP 查找桌面页面。结束后退出调试实例。使用 DOM 验证「设置记忆」「立即同步」均只填草稿，无自动发送。截图只作补充。独立 web profile 可做面板预检，桌面单实例、托盘、旧对话仍需在桌面端测。

## 会议悬浮窗如何取证

| 类型 | 例子 | 手段 | 能证明 | 不能证明 |
| --- | --- | --- | --- | --- |
| A. 应用内悬浮层 | 会议微球/长条、`.mw-toast` | CDP + DOM：`getBoundingClientRect`、`z-index`、`position:fixed`、`visibility`，`Input.dispatchMouseEvent` 拖拽 | 布局、层级、显隐、点击命中 | 桌面合成后的观感 |
| B. 宿主置顶小窗 / Document PiP | 胶囊脱离窗口常驻 | 验降级路径：宿主无此能力时必须提示并保持应用内悬浮 | 降级正确、不丢会议 ID | 未实现的能力 |
| C. 独立原生窗口 | WPF 胶囊 helper | 窗口**自报** HWND/PID/几何/DPI（JSON 帧）+ PID 范围 UI Automation | 置顶、不抢焦点、PerMonitorV2、锚点持久化、关闭后 HWND 消失 | DWM 阴影/圆角/毛玻璃 |

原生窗口按测试进程 PID 限定范围，优先读取句柄、样式位和几何。逻辑高度按像素高度乘 96 再除以 DPI。拖拽和焦点测试仅在可丢弃的交互桌面执行。另记多屏和多 DPI 的实际覆盖范围。

## 1.0.x 历史基线（2026-12-13 实测，aimem 0.1.26 / 分发包 1.0.6）

| Gate | 命令 | 结果 | 说明 |
| --- | --- | --- | --- |
| F1 | `check-version.py <aimem_repo>` | PASS | `0.1.26` 两处一致 |
| L1 | `node --test dsh-plugin/{client,aimem-admin,aimem-llm-bridge}.test.cjs dsh-plugin/index.test.mjs` | PASS 27 / skip 1 | 使用当时随包的 Node |
| L1' | `python -I -B -m unittest discover -s src\aimem\tests -t src -q` | PASS 210 / skip 3 | 是 `unittest` 不是 pytest |
| L2 | `mcp-smoke.py <package>` | PASS 12 工具 | 契约：必需子集 + `status` 可答 |
| L3 | `e2e_release.py <tgz>` | **KNOWN-RED** | 旧断言写死 7 工具，当时运行时有 12 个 |
| L3 | `e2e_llm_bridge.py <package>` | PASS（历史） | 4 次桥调用、2 次带 pin、重放 0 次 |
| L4 | `verify-package.ps1 -ZipPath <zip> -ExpectedVersion 1.0.6` | PASS | `entries=8913 zipBytes=546996201` |
| L5 | CDP 点面板 | 1.0.4 通过；1.0.5/1.0.6 未重跑 | 截图 `work/artifacts/aimem-panel4.png` |

以上为分支提供的历史观测。旧版独立 home、四插件和旧工具数不适用于本次候选包。当前进度见 [OpenSpec 验证记录](../openspec/changes/assemble-windows-rc/verification.md)。
