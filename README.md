# DSH Portable · Windows x64

让团队从一次会议继续做分析、查业务系统、撰写审核商务邮件、回溯决策，并在向外分享资料前处理个人信息。**使用原版 DSH 的同事可沿用原有对话。** 针对无法打开 Electron 桌面端的企业受管终端，1.2.0-rc.1 起另提供纯 `node.exe` Web 回退启动入口。

**[下载正式版 Windows x64 · 1.1.0](https://github.com/stevejoeyms/dsh_package/releases/download/v1.1.0/DSH-Portable-1.1.0-win-x64.zip)** · [1.1.0 发布说明](https://github.com/stevejoeyms/dsh_package/releases/tag/v1.1.0) · [1.1.0 校验文件](https://github.com/stevejoeyms/dsh_package/releases/download/v1.1.0/SHA256SUMS.txt)

**候选测试版（Pre-release · 1.2.0-rc.2）**：[下载 1.2.0-rc.2 ZIP](https://github.com/stevejoeyms/dsh_package/releases/download/v1.2.0-rc.2/DSH-Portable-1.2.0-rc.2-win-x64.zip) · [1.2.0-rc.2 发布说明](https://github.com/stevejoeyms/dsh_package/releases/tag/v1.2.0-rc.2) · [1.2.0-rc.2 校验文件](https://github.com/stevejoeyms/dsh_package/releases/download/v1.2.0-rc.2/SHA256SUMS.txt)。新增「Jira 助手」和「PPT 专家」两个插件，邮件助手升级至 0.2.5，Playwright 升级至 0.1.13。PPT 流程还需[另行下载的离线包](#ppt-专家的离线包)。GitHub 的 Latest 和默认在线安装器仍保留 1.1.0 正式版，待 Windows 实机复验后转正。

1.2.0-rc.2 内置 DSH 0.3.0-rc.1、八个插件、十个技能、Playwright 浏览器扩展 0.5.0 和两套本地模型。原版 DSH 用户请先备份会话和设置。

会议助手由模型判断会议内容，自动选择通用纪要、需求评审、客户访谈、项目同步或技术方案。点模板名可以换成自己的提示词重新生成，无需重新转写。复制纪要时只保留会议要点、决策、行动项和未决问题。原文和待核项留在应用内。技术会议建议先在设置里填术语表。

1.1.0 的 Outlook 连续选择及整包 Windows 实机复验待完成。[本轮模拟会议](https://github.com/stevejoeyms/ds_plugin/blob/24ab4f9f7555afb33bd2ca9bffa5c44b7b6029f1/openspec/changes/model-led-minutes/verification.md) · [rc.10 Windows 实测](https://github.com/stevejoeyms/dsh_package/blob/main/docs/E2E-REPORT-2026-12-13-rc10.md)

## 第一次使用

1. 从系统托盘退出 DeepSeek Harness。将 ZIP 与 SHA256SUMS.txt 放在同一目录。在 PowerShell 执行下方命令，核对摘要后解压到可写的短路径。
2. 把解压目录放到长期使用的位置。打开 DSH-Portable，双击 `setup.cmd`，等待插件离线安装完成。
3. 双击 `start-dsh.cmd`。需要模型时，按桌面端提示登录或配置服务。首次测试见 [Windows E2E](docs/E2E.md)。

**如果电脑无法打开桌面端（纯 Web 模式）**：部分受管 Windows 电脑的安全软件会导致 `DeepSeek Harness.exe` 静默退出。运行 `setup.cmd` 时会自动探活并在异常时切入 Web 模式；也可以直接双击 `setup-web.cmd` 初始化，之后双击 `start-dsh-web.cmd` 用随包 `node.exe` 启动浏览器版（默认端口 `18801`，数据隔离在包内 `web-home/`，不改动 `%USERPROFILE%\.dsh`）。

```powershell
Get-FileHash .\DSH-Portable-1.2.0-rc.2-win-x64.zip -Algorithm SHA256
tar.exe -xf .\DSH-Portable-1.2.0-rc.2-win-x64.zip
```

## 八个工作场景

| 插件 | 版本 | 使用场景 |
| --- | --- | --- |
| [会议助手](https://github.com/stevejoeyms/ds_plugin) | 0.4.0 | 采集麦克风与系统声音或导入音视频，本机转写，经授权按 4+2 结构整理纪要和待办 |
| [邮件助手](https://github.com/stevejoeyms/dsh_email) | 0.2.5 | 撰写、审核与改写商务邮件，支持发送前自查与个人写作风格管理 |
| [AIMem](https://github.com/stevejoeyms/ds_aimem) | 0.1.34 | 记住偏好，从过去的对话找回决策、原因和原文出处 |
| [Analysis](https://github.com/stevejoeyms/ds_analysis) | 0.1.11 | 核对报表、分析异常，交付前复核原题、计算证据和结论 |
| [Playwright](https://github.com/stevejoeyms/ds_playwright) | 0.1.13 | 连接已登录的 Edge 或 Chrome，查询网页数据库、核验业务流程、测试表单 |
| [Privacy](https://github.com/stevejoeyms/ds_privacy) | 0.1.3 | 用 @Privacy 导出脱敏副本，或通过受保护模型路由替换请求里的个人信息 |
| [Jira 助手](https://github.com/stevejoeyms/dsh-jira) | 0.1.0-preview.21 | 左侧栏配置 Jira 账号；查询、预览并经本人审批写入工时，保留回执与对账 |
| [PPT 专家](https://github.com/stevejoeyms/dsh-ppt) | 0.1.0 | 生成原生可编辑 PPT、蒸馏公司模板、QA 门禁。完整流程需另装[离线包](#ppt-专家的离线包) |

**首次连接浏览器**　已有可用扩展可跳过加载。按组织政策打开 `chrome://extensions` 或 `edge://extensions`，开启开发者模式，选择「加载已解压的扩展程序」，选中便携包内的 `extensions/playwright`，之后保留该目录。在扩展中复制本机 Token，到 DSH「浏览器连接」选择对应浏览器并保存。

操作会作用于真实业务系统，写入时核对站点和授权范围。会议录制会采集系统播放的声音。

Privacy 已配置随包 Python。使用模型前脱敏时，在启动进程的环境中注入 `DS_PRIVACY_UPSTREAM` 和 `DS_PRIVACY_API_KEY`，再选择 **Privacy · DeepSeek（文本脱敏）**。保护范围限于该路由的文本。AIMem 总结另有本地脱敏。分享文件前复核姓名、地址、订单号和自由文本。

在「本地记忆 → 设置记忆」选择范围。使用经典 Outlook 时，先选文件夹数量（1、3、5 或自定义 1–20 个），再逐个选择，最后统一确认。邮件会按选定范围自动分批导入，可暂停或取消，完成后不会定期收信。只检索原话无需启用模型。需要总结时先选模型，再单独告诉助手允许发送哪些来源，保存模型不会自动授权。

## PPT 专家的离线包

整包 ZIP 只含 PPT 插件本身。下面两个文件因体积大单独放在 v1.2.0-rc.2 Release：

- [local-ppt-expert-win-offline-0.1.0.tgz](https://github.com/stevejoeyms/dsh_package/releases/download/v1.2.0-rc.2/local-ppt-expert-win-offline-0.1.0.tgz)（约 493 MB，Python 依赖 wheels、LibreOffice、Poppler）
- [use_ppt_expert.cmd](https://github.com/stevejoeyms/dsh_package/releases/download/v1.2.0-rc.2/use_ppt_expert.cmd)
- 校验文件 [SHA256SUMS-extras.txt](https://github.com/stevejoeyms/dsh_package/releases/download/v1.2.0-rc.2/SHA256SUMS-extras.txt)

**不装这两个文件，PPT 流程不完整**：随包 Python 缺少 `defusedxml` 和 `PyYAML`，整包也不带 LibreOffice / Poppler 渲染器，插件能加载，但引擎命令会返回 `HOST_EXEC_FAILED`。

1. 把两个文件放进同一个长期保留的目录（路径尽量短），退出 DSH。
2. 在该目录打开「命令提示符」(cmd)，用随包 Python 运行脚本，把 `<整包目录>` 换成解压出的 `DSH-Portable` 路径。不要从 PowerShell 7 里运行，脚本内的 Windows PowerShell 会加载错模块，Poppler 解压失败：

   ```powershell
   use_ppt_expert.cmd -TargetDir C:\ppt -PythonExe "<整包目录>\app\resources\runtime\primary-runtime\dependencies\python\python.exe"
   ```

3. 脚本把离线包解到 `C:\ppt`，依赖装进其中的 `.deps`，解出渲染器，并写入用户级环境变量 `PPT_EXPERT_ENGINE_ROOT`、`PPT_EXPERT_PYTHON`、`PPT_EXPERT_SOFFICE`、`PPT_EXPERT_PDFTOPPM`，同时把 `.deps` 追加到用户级 `PYTHONPATH`（会影响本账号下的其他 Python 程序，不用时请删除）。加 `-SessionOnly` 则不写入，重启 DSH 后不生效。
4. 注销重新登录或从新开的终端启动 DSH，让环境变量生效。

已知限制（来自 PPT 插件本身）：未开启 Windows 长路径时，`preflight` 要求数据目录和工作区路径很短（约 40 个字符以内），所以上面用 `C:\ppt`；`preflight` 只在 `PATH` 里查找渲染器，可能报 `RENDERER_UNAVAILABLE`，而 `render-preview` 仍能通过环境变量找到它们。

<details><summary>目录和数据位置</summary>


```text
DSH-Portable/
  app/          桌面程序、Python、Node 和 pnpm（Web 模式按需生成 app-unpacked/）
  plugins/      每个插件一个 tgz（八个插件）
  scripts/      Web 模式解包与无联接 CLI 引导脚本
  skills/       会议、分析、浏览器和 PPT 技能
  extensions/   Chrome 和 Edge 可加载的离线扩展
  runtime/      Playwright MCP 及专用 Node
  template/     初始化配置与 SenseVoice 离线资产
  docs/         Windows 验收步骤
  VERSION.json  八个源码提交、插件版本与摘要
```

使用同一 Windows 账号时，桌面模式沿用官方应用标识、桌面设置和 `%USERPROFILE%\.dsh` 下的会话与 desktop 配置；Web 模式默认使用包内 `web-home/`（profile 为 `web`）以隔离旧配置。已显式设置 `DSH_HOME` 的机器沿用该目录。安装会在这份配置中添加或更新八个插件，请先备份。插件引用解压目录中的文件，安装后请保留该目录。

同一时间运行一个桌面实例。桌面模式日常通过 `start-dsh.cmd` 启动，Web 模式通过 `start-dsh-web.cmd` 启动（默认端口 `18801`，可通过 `DSH_WEB_PORT` 调整），均自动加载随包的 Privacy Python 和浏览器运行时。个人测试版 1.0.x 在包内 `home` 下的独立对话需保留原目录查看。

</details>

<details><summary>维护者与 Windows 回归测试</summary>


压缩包约 734 MiB，其中约 159 MiB 是离线语音转写模型、程序和词表。测试脚本随源码提供。把 ZIP 与 SHA256SUMS.txt 放到仓库的 `payload/`，在仓库根目录运行以下命令，可在解压前核验版本、摘要、八个插件和离线资产。

```powershell
pwsh -NoProfile -File scripts/e2e/run-gates.ps1 -Only L4 -Strict -Receipt payload/zip-check.json
```

[Windows 回归手册](https://github.com/stevejoeyms/dsh_package/blob/main/docs/E2E-PLAYBOOK.md) 说明如何跑 AIMem 源码、MCP 和本地向量模型测试。自动检查通过后，仍需按 [实机清单](docs/E2E.md) 验证旧对话续接、会议录音、Outlook、浏览器授权和隐私保护。

## 维护与验收

仓库内 `sources.json` 锁定输入，`portable/` 保存启动和安装模板，`scripts/` 负责组装与校验，`openspec/` 记录需求和验证。构建缓存放在 `.tmp/`，交付文件位于 `payload/`。

[打包与发布交接](docs/PACKAGING-METHOD.md) · [构建命令](docs/BUILD.md) · [历史经验](docs/PLAYBOOK.md) · [第三方组件](THIRD-PARTY.md) · [许可证](LICENSE)

</details>
