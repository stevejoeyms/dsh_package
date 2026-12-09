# 验证记录

日期：2026-12-09。环境：Windows 11 x64，DSH Desktop 0.2.2-rc.5。

## 最终产物

- `DSH-Portable-1.0.1-win-x64.zip`（515,674,134 字节）
- SHA256：`294D6081CACFEBA609D07DB3C1B26F0A54A7F2DA31332620589A0002A0555E22`

## 端到端结果

| 场景 | 方法 | 结果 |
| --- | --- | --- |
| 便携启动 | 复制安装目录，改应用标识 + `DSH_DESKTOP_USER_DATA`，独立 `DSH_HOME` | 通过；主窗口、`dsh web` 正常 |
| 与已安装版共存 | 已安装版保持运行，启动便携副本 | 通过；无单实例冲突 |
| 离线安装 | 空目录解压最终 ZIP，运行 `setup.cmd` | 通过；4 插件、9 技能、Playwright 配置 |
| 中文/空格路径 | `C:\DSH 测试 安装\DSH-Portable` 解压 + 安装 + 启动 | 通过；profile 内绝对路径正确 |
| 插件加载 | 主界面 `__DSH_BOOT__` / 插件页 | meeting、aimem、playwright 客户端均加载；data-expert 安装且无异常 |
| 会议助手 | 侧栏「会议助手」、悬浮胶囊 | 通过；UI 按钮出现 |
| AIMEM | `python -I -S -B plugin_runtime.py` + MCP `initialize`/`tools/list` | 通过；返回 memory/recall/graph/email/status 等工具 |
| data-expert | 自带 Python `-m ba_da_engine.cli list-ops` | 通过；返回 8 个算子 |
| Playwright | 内置 `node.exe ...\@playwright\mcp\cli.js --help` | 通过；运行时可用 |

| AIMEM 文档 | 安装后 documents file 预览 docx/xlsx | 通过（1.0.1 起随包 python-docx/openpyxl/lxml/pypdf） |
| data-expert Python | 安装后 import win32com.client + list-ops | 通过（1.0.1 起随包 pywin32） |

## 修复记录

1. data-expert `cordis.patch.yml` 映射 → 顶层数组，否则 DSH 拒绝安装。
2. data-expert 工具注册缺少 `output`，且旧 `handler` 不生效 → `execute` + `output`。
3. aimem 的 npm 包缺少 `document-panel-host.js` / `client.document-panel.js`，导致 bundle import 失败；补齐后 AIMEM 激活。
4. aimem vendor 使用 `mcp 2.x` 时 FastMCP 不存在；固定 `mcp<2`（实测 1.30.0）。
5. PowerShell 5.1 传非 ASCII 原生参数会转码；setup 改为在包根目录下用 ASCII 相对路径调用 CLI，中文路径安装验证通过。

## 未覆盖

- 真实模型对话全链路（最终包 `home` 无账号配置）。
- 会议真机双轨录音、蓝牙热切换、长会恢复。
- Playwright 扩展 Token 连接真实 Edge/Chrome、内网 SSO。
- AIMEM 本地 BGE 向量（未打包 llama-server 与模型，回退字面/FTS）。
- data-expert Excel COM（未打包 pywin32；仍可用 OpenPyXL 路径）。

运行时模块来源见 [RUNTIME-NOTES.md](RUNTIME-NOTES.md)；四个插件的上游缺陷清单见 [PLUGIN-ISSUES.md](PLUGIN-ISSUES.md)。
