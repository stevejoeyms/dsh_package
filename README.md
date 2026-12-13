# DSH Portable · Windows x64

让团队从一次会议继续做分析、查业务系统、回溯决策，并在向外分享资料前处理个人信息。**使用原版 DSH 的同事可沿用原有对话。** 一个 ZIP 带齐 DeepSeek Harness Desktop、五个插件、九个技能和两套本地模型。

**1.1.0-rc.9 是 Windows 验收候选包**，内置 DSH 0.3.0-rc.1。使用候选 ZIP 和配套 SHA256SUMS.txt 测试。GitHub [Latest](https://github.com/stevejoeyms/dsh_package/releases/latest) 和默认在线安装器指向已发布版本。

要复核这个候选包，直接看 [docs/REVIEW-1.1.0-rc.9.md](docs/REVIEW-1.1.0-rc.9.md)：改了什么、测了什么、没测什么、还剩哪些问题。

## 1.1.0-rc.9 修复

- 浏览器连接（0.1.10）的「测试连接」不再误报不可用：宿主自检改读 `invocation.peer.principal`（DSH 0.3 把调用方放在这里），浏览器端改从 RPC 信封的 `result.value.status` 取状态。以前 Token 明明有效，面板仍显示「测试不可用，请检查插件版本并重启」——两条缺陷叠在一起，只修一条都看不到「连接通过」。
- 浏览器连接版本 0.1.9 → **0.1.10**，owner 判定收敛为 `isOwner()`，并补 6 条单测（`peer.principal` 放行、member 拒绝、旧字段兼容、peer 优先）防止回退。
- 已在 Windows 实机冷装验证：升级安装后「测试连接」返回「连接通过」，MCP 侧浏览器工具可正常调用。

## 1.1.0-rc.8 修复

- 数据专家（0.1.9）的 `ingest --source` 现在接受相对 `--landing-root` 的路径：`--source sales.csv` 直接可用，越界仍返回 `PATH_TRAVERSAL_BLOCKED`，提示写明相对路径按 landing-root 解析。以前相对路径按进程 cwd 解析，再与 landing-root 比对，必然误报越界。
- 数据专家版本 0.1.8 → **0.1.9**，保证 setup 会替换已安装的旧副本。

## 1.1.0-rc.7 修复

- 数据专家（0.1.8）的独立复核把每组的**必需 id 列表**直接写进提示词，并在本地按引擎规则校验行内容；不合格就用拒绝原因重试一次，仍不合格时报出具体是哪条规则、缺哪些 id。以前任何不合格都只得到「独立复核缺失、不完整或已过期」，看不出差在哪。
- 数据专家版本 0.1.7 → **0.1.8**，保证 setup 会替换已安装的旧副本。

## 1.1.0-rc.6 修复

- 数据专家（0.1.7）的独立复核 `review` 在模型只产出推理、没有正文时返回 `EMPTY_REVIEW_ANSWER`，JSON 不合法返回 `BAD_REVIEW_ANSWER`，两次调用各自重试一次后仍失败才报错。以前是 `JSON.parse('')` 抛 SyntaxError、被折叠成「独立复核暂不可用」（P1-2）。
- 复核调用的输出预算 8192 → 16384 token，避免推理阶段吃满预算、正文为空。
- 数据专家版本 0.1.6 → **0.1.7**，保证 setup 会替换已安装的旧副本。

## 1.1.0-rc.5 修复

- 数据专家（0.1.6）调用 Python 引擎失败时，把 stderr 尾部放进 `detail`。以前缺参数只得到 `HOST_EXEC_FAILED` + `cause: 2`，看不出真正原因（例如 `the following arguments are required: --stage`）。
- 数据专家 `gate --stage G5` 缺复核载荷时返回结构化 `G5_MISSING_PAYLOAD`，可用新增的 `--answer-file` 传答案；JSON 不合法返回 `G5_BAD_PAYLOAD`，不再折叠成 `UNHANDLED_EXCEPTION`。
- 数据专家版本 0.1.5 → **0.1.6**，保证 setup 会替换已安装的旧副本（同号重打包不会被替换）。

## 1.1.0-rc.4 修复

- 从 rc.2 这类「插件曾以本地目录链接装过」的配置升级时，`setup.ps1` 现在会把两处 pnpm 锁（`pnpm-lock.yaml` 和 `node_modules/.pnpm/lock.yaml`）一起清掉。rc.3 只删了第一处，pnpm 会从第二处把 `link:` 原样还原，会议助手停在 0.2.8，安装最后以「插件版本不符」失败。

## 1.1.0-rc.3 修复

- 三个插件的浏览器端入口改到包根 `client.js`（原来分别在 `client.cjs` / `lib/client.js`，运行时取不到，导致 `@` 菜单里看不到 Privacy 与 AIMem 的指令）。
- `setup.ps1` 安装前会识别残留的 `link:` 安装并清理，装完再核对五个插件版本。
- `engines.dsh` 去掉 `<0.3.0` 的上界；数据专家的独立复核失败时会回传失败原因。

## 第一次使用

1. 从系统托盘退出 DeepSeek Harness。将 ZIP 与 SHA256SUMS.txt 放在同一目录。在 PowerShell 执行下方命令，核对摘要后解压到可写的短路径。
2. 把解压目录放到长期使用的位置。打开 DSH-Portable，双击 `setup.cmd`，等待插件离线安装完成。
3. 双击 `start-dsh.cmd`。需要模型时，按桌面端提示登录或配置服务。首次测试见 [Windows E2E](docs/E2E.md)。

```powershell
Get-FileHash .\DSH-Portable-1.1.0-rc.9-win-x64.zip -Algorithm SHA256
tar.exe -xf .\DSH-Portable-1.1.0-rc.9-win-x64.zip
```

## 五个工作场景

| 插件 | 版本 | 使用场景 |
| --- | --- | --- |
| [会议助手](https://github.com/stevejoeyms/ds_plugin) | 0.3.0 | 采集麦克风与系统声音，本机转写访谈，经授权整理纪要和待办 |
| [AIMem](https://github.com/stevejoeyms/ds_aimem) | 0.1.30 | 记住偏好，从过去的对话找回决策、原因和原文出处 |
| [Analysis](https://github.com/stevejoeyms/ds_analysis) | 0.1.9 | 核对报表、分析异常，交付前复核原题、计算证据和结论 |
| [Playwright](https://github.com/stevejoeyms/ds_playwright) | 0.1.9 | 连接已登录的 Edge 或 Chrome，查询网页数据库、核验业务流程、测试表单 |
| [Privacy](https://github.com/stevejoeyms/ds_privacy) | 0.1.1 | 用 @Privacy 导出脱敏副本，或通过受保护模型路由替换请求里的个人信息 |

浏览器连接需要在对应浏览器配置扩展并保存 Token。操作会作用于真实业务系统，写入时核对站点和授权范围。会议录制会采集系统播放的声音。

Privacy 已配置随包 Python。使用模型前脱敏时，在启动进程的环境中注入 `DS_PRIVACY_UPSTREAM` 和 `DS_PRIVACY_API_KEY`，再选择 **Privacy · DeepSeek（文本脱敏）**。保护范围限于该路由的文本。AIMem 总结另有本地脱敏。分享文件前复核姓名、地址、图片和自由文本。

## 文件与数据

```text
DSH-Portable/
  app/          桌面程序、Python、Node 和 pnpm
  plugins/      每个插件一个 tgz
  skills/       会议、分析和浏览器技能
  runtime/      Playwright MCP 及专用 Node
  template/     初始化配置与 SenseVoice 离线资产
  docs/         Windows 验收步骤
  VERSION.json  五个源码提交、插件版本与摘要
```

使用同一 Windows 账号时，程序沿用官方应用标识、桌面设置和 `%USERPROFILE%\.dsh` 下的会话与 desktop 配置。已显式设置 `DSH_HOME` 的机器沿用该目录。安装会在这份配置中添加或更新五个插件，请先备份。插件引用解压目录中的文件，安装后请保留该目录。

同一时间运行一个桌面实例。日常通过 `start-dsh.cmd` 启动，以加载随包的 Privacy Python 和浏览器运行时。个人测试版 1.0.x 在包内 `home` 下的独立对话需保留原目录查看。

## Windows 回归测试

RC2 压缩包约 683 MiB，其中约 159 MiB 是离线语音转写模型、程序和词表。测试脚本随源码提供。把 ZIP 与 SHA256SUMS.txt 放到仓库的 `payload/`，在仓库根目录运行以下命令，可在解压前核验版本、摘要、五个插件和离线资产。

```powershell
pwsh -NoProfile -File scripts/e2e/run-gates.ps1 -Only L4 -Strict -Receipt payload/zip-check.json
```

[Windows 回归手册](https://github.com/stevejoeyms/dsh_package/blob/main/docs/E2E-PLAYBOOK.md) 说明如何跑 AIMem 源码、MCP 和本地向量模型测试。自动检查通过后，仍需按 [实机清单](docs/E2E.md) 验证旧对话续接、会议录音、Outlook、浏览器授权和隐私保护。

## 维护与验收

仓库内 `sources.json` 锁定输入，`portable/` 保存启动和安装模板，`scripts/` 负责组装与校验，`openspec/` 记录需求和验证。构建缓存放在 `.tmp/`，交付文件位于 `payload/`。

[构建说明](https://github.com/stevejoeyms/dsh_package/blob/main/docs/BUILD.md) · [历史经验](https://github.com/stevejoeyms/dsh_package/blob/main/docs/PLAYBOOK.md) · [第三方组件](THIRD-PARTY.md) · [许可证](LICENSE)
