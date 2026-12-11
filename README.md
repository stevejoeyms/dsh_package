# DSH Portable · 开箱即用的 DeepSeek Harness 分发包

把 **DeepSeek Harness Desktop 0.2.2-rc.5** 和 4 个常用插件打成一个**免安装、可离线部署**的 Windows x64 包：解压 → 双击一次 `setup.cmd` → 双击 `start-dsh.cmd` 就能用。

- 不写系统目录、不需要管理员权限、不安装服务。
- 自带 DSH、Python 3.12、Node、pnpm、Playwright MCP 运行时。
- 不含任何个人 Token / 账号 / 会话 / 会议 / 记忆数据。
- 与机器上已安装的 DSH 可以共存，互不抢单实例。

## 快速开始

### 方式 A：命令行一键安装（联网）

在 PowerShell 中执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/stevejoeyms/dsh_package/main/install.ps1 | iex"
```

默认安装到 `%LOCALAPPDATA%\\DSH-Portable`，自动下载最新 Release、校验 SHA256、解压、安装插件并启动。

可指定目录或跳过启动：

```powershell
$script = irm https://raw.githubusercontent.com/stevejoeyms/dsh_package/main/install.ps1
& ([scriptblock]::Create($script)) -Destination 'D:\DSH-Portable' -NoLaunch
```

### 方式 B：离线包（推荐内网/弱网）

1. 打开 [Releases](https://github.com/stevejoeyms/dsh_package/releases/latest)，下载 `DSH-Portable-1.0.6-win-x64.zip` 与 `SHA256SUMS.txt`。
2. 校验：
   ```powershell
   Get-FileHash .\DSH-Portable-1.0.6-win-x64.zip -Algorithm SHA256
   ```
3. 全部解压到一个可写目录（可以有空格/中文）。若资源管理器提示路径过长，改用：
   ```powershell
   tar -xf .\DSH-Portable-1.0.6-win-x64.zip -C 'D:\DSH-Portable'
   ```
   （在线安装器内部已使用 `tar`，不受此影响。）
4. 双击 `setup.cmd`，等它离线装完 4 个插件。
5. 双击 `start-dsh.cmd`（或开始菜单 **DSH Portable**）。

首次启动按向导登录/配置 DeepSeek 账号与模型即可。

## 包含什么

| 组件 | 版本 | 说明 |
| --- | --- | --- |
| DeepSeek Harness Desktop | 0.2.2-rc.5 | 便携化补丁；自带 Python/Node/pnpm |
| dsh-meeting-workspace | 0.2.8 | 会议助手：录音、转写、纪要、待办、悬浮胶囊 |
| @local/data-expert | 0.1.2 | BA/DA 确定性分析：ingest / calc / gate / render |
| @local/aimem-memory | 0.1.26 | 本地记忆：模型列表来自 DSH 模型目录（可选跟随或固定）、一键初始化/增量消化；模型事实 ≥0.9 在同步收尾自动生效；SQLite 台账、原文证据、图谱、本地 BGE 语义召回、可选 Outlook |
| @local/playwrightme-connection | 0.1.6 | Edge/Chrome 扩展模式 MCP + 侧栏「浏览器连接」 |

另含 9 个技能：`meeting-*` × 6、`ba-da-*` × 2、`team-browser-workflow` × 1。

> 1.0.6 起 aimem 为 0.1.26：移除「自动晋级阈值」，模型抽出的事实置信度 ≥0.9 在每次同步收尾自动生效；此前模型事实永远停在候选、`recall` 查不到。

## 目录与数据

```
DSH-Portable\
  app\                  程序（app.asar 做了便携补丁）
  home\                 你的 DSH 数据：账号、会话、技能、插件状态、AIMEM 台账
  userdata\             Electron 本地状态：窗口、缓存、更新标记
  plugins\              随包插件 tgz
  skills\               随包技能
  runtime\playwright\   固定版本 Node + Playwright MCP
  setup.cmd / setup.ps1 一次性安装
  start-dsh.cmd         启动入口
  VERSION.json          版本清单
```

删除整个目录即卸载。开始菜单快捷方式在 `%APPDATA%\Microsoft\Windows\Start Menu\Programs\DSH Portable.lnk`，可手动删除。

## 便携化做了什么

只改 `resources/app.asar` 两处，不碰模型、遥测、权限或网络逻辑：

1. 应用标识 `@deepseek-ai/dsh-desktop` → `@deepseek-ai/dshportable`，避免与已安装版 DSH 的单实例冲突。
2. `lib/main.js` 在加载早期读取 `DSH_DESKTOP_USER_DATA`，把 Electron `userData` 指到包内。

启动器同时设置：

```bat
DSH_HOME=<包>\home
DSH_DESKTOP_USER_DATA=<包>\userdata
DSH_PROFILE=desktop
AIMEM_HOME=<包>\home\aimem
```

## 插件兼容性修复

为了让 4 个插件在干净机器上真正可用，分发包对插件包做了最小修复（详见 [docs/TEST-REPORT.md](docs/TEST-REPORT.md)）：

- `@local/data-expert`：`cordis.patch.yml` 改为 DSH 0.2.2-rc.5 要求的顶层数组；工具注册改用 `execute` + `output { schema, render }`；引擎与 Python 依赖随包，自动使用 Harness 自带 Python。
- `@local/aimem-memory`：0.1.23 移除 `/aimem-documents` 文档面板与 3 个相关文件，改为左侧「本地记忆」面板 + `aimem-admin.js`；MCP 固定为 `mcp<2` 兼容 v1 API；1.0.2 起随包 llama.cpp CPU 服务、512 维 BGE GGUF 与 VC++ 运行库，语义召回不再降级。
- `dsh-meeting-workspace`：使用仓库提供的 staging 脚本生成 bundle（含 contracts）。
- `@local/playwrightme-connection`：随包写出 `home\playwrightme.json`，指向内置 Node + Playwright MCP。

## 验证摘要

在 Windows x64 上已实际验证：

- 复制安装目录 + 独立 `DSH_HOME`/`userData` 启动，主窗口和 `dsh web` 正常；与已安装版同时运行无冲突。
- 全新目录解压 ZIP → `setup.cmd` 离线安装 4 个插件 → 启动；插件页无「异常」。
- 会议助手侧栏与悬浮胶囊加载；AIMEM MCP `initialize`/`tools/list` 返回工具；data-expert 引擎 `list-ops` 返回 8 个算子；Playwright 内置运行时 `--help` 正常。
- 含空格与中文的安装路径验证通过。
- 1.0.1 覆盖补充：AIMEM 文档面板的 python-docx/openpyxl/lxml/pypdf 已随包（Word/Excel 预览实测）；data-expert 的 pywin32 已随包。
- 1.0.2 覆盖补充：AIMEM 本地 BGE 已随包（llama.cpp CPU `llama-server` + 512 维 `bge-small-zh-v1.5-q8_0.gguf`）；干净安装后 `status.bundled_bge=true`、`sync_now().embedding.status=ok`、`vector_index_ready=true`，`recall` 实测命中 `match=semantic`。
- 1.0.3 覆盖补充：AIMEM 0.1.23 左侧「本地记忆」面板实测可见；「初始化消化」填入四组访谈问题，「增量消化」填入 `sync_now(include_outlook=true)` 指令，均不自动发送；`/aimem` 不再出现文档面板，`@aimem` 正常。

未覆盖：真实模型对话、会议真机录音、Playwright 扩展 Token 连接真实浏览器、无 VC++ 运行库的全新 Windows 镜像、data-expert 的可选 pyarrow/matplotlib。

运行时细节（data-expert 的 Python/module 解析、AIMEM BGE 来源与验证）见 [docs/RUNTIME-NOTES.md](docs/RUNTIME-NOTES.md)。

## 维护者文档

- [docs/PLAYBOOK.md](docs/PLAYBOOK.md)：分发包的决策记录、踩坑清单、测试矩阵、发布流程。
- [docs/PACKAGING-METHOD.md](docs/PACKAGING-METHOD.md)：整体打包方法论——工件链、六条不变量、8 步流水线与判据、失败模式、发布检查单。
- [docs/PLUGIN-ISSUES.md](docs/PLUGIN-ISSUES.md)：四个插件的上游问题汇总，可直接转给各插件维护者。
  - [ds_plugin](docs/plugin-issues/ds_plugin.md)
  - [ds_analysis](docs/plugin-issues/ds_analysis.md)
  - [ds_aimem](docs/plugin-issues/ds_aimem.md)
  - [ds_playwright](docs/plugin-issues/ds_playwright.md)
- [docs/RUNTIME-NOTES.md](docs/RUNTIME-NOTES.md)：Python/module 来源、AIMEM BGE 状态、Playwright 运行时。
- [docs/aimem-0.1.26-review/README.md](docs/aimem-0.1.26-review/README.md)：0.1.26 之后那层未入库改动（质量分裁决、脱敏、邮件回填、运行时新鲜度）的差异总账与评审底稿。

## 安全与隐私

- 仓库和 ZIP 不含任何个人凭据；首次启动才生成设备标识和账号数据。
- 会议录音、AIMEM 台账、文档摘录默认只在本机；是否发送给模型由各插件配置决定。
- Playwright 扩展 Token 存本机 DSH 凭据，不随包分发，不要提交或分享。
- 插件是本机可执行代码；生产环境请先审计插件源码与许可证。

## 从源码构建

见 [docs/BUILD.md](docs/BUILD.md)。需要 Windows x64、已安装 DSH 0.2.2-rc.5、Node 24、Python 3.12 和网络（仅构建期）。

## 许可证

打包脚本与文档：MIT。DeepSeek Harness、Electron/Chromium、插件及 Python/Node 依赖遵循各自许可证，见 [THIRD-PARTY.md](THIRD-PARTY.md)。

## 链接

- 插件源码：[ds_plugin](https://github.com/stevejoeyms/ds_plugin) · [ds_analysis](https://github.com/stevejoeyms/ds_analysis) · [ds_aimem](https://github.com/stevejoeyms/ds_aimem) · [ds_playwright](https://github.com/stevejoeyms/ds_playwright)
- 发行包：https://github.com/stevejoeyms/dsh_package/releases