# DSH 分发包实践手册

记录时间：2026-12-09。适用：Windows x64、DSH Desktop 0.2.2-rc.5、四个插件（meeting / data-expert / aimem / playwright）。

这不是 API 文档，而是一份**下次再做同类分发包时可以照着走**的决策记录 + 踩坑清单 + 验收清单。

## 1. 目标与边界

目标：

- 接收方拿到 ZIP，解压后一次 setup，就能启动带插件的 DSH。
- 免安装、不需要管理员权限、不写系统目录。
- 能离线安装插件；在线安装器可一键完成。
- 不带出原作者的个人 Token、账号、会话、会议、记忆。

非目标：

- 不替代官方安装器，不接管官方自动更新。
- 不修改 DSH 的模型、遥测、权限、网络逻辑。
- 不保证插件在真实会议硬件/企业 SSO 下通过验收。

## 2. 关键决策

### 2.1 直接复制已安装目录，而不是重新打包 Electron

- 官方安装目录约 1.1 GB，包含 Electron、Python 3.12、Node、pnpm、原生模块。
- 重新打包 Electron 风险高、收益低；直接复制 + 两处 asar 补丁最稳。
- 启动时用包内 DSH_HOME/userData，避免污染用户目录。

### 2.2 两处 asar 补丁

1. 应用标识：@deepseek-ai/dsh-desktop → @deepseek-ai/dshportable（等长替换）。
   - 目的：避免与已安装版抢单实例；也避免默认 userData 混用。
2. lib/main.js 顶部注入：DSH_DESKTOP_USER_DATA → app.setPath("userData", ...)。
   - 目的：Electron 状态落在包内 userdata。
   - 用等长替换一个 JSDoc 注释块，避免重排 asar 偏移/破坏 unpacked 标记。

注意：补丁偏移绑定 0.2.2-rc.5（app.asar 209,083,007 字节）。DSH 升级必须重新定位并重建；scripts/patch-portable-asar.mjs 会主动报错，不会静默错补。

### 2.3 不做全量 asar 重打包

我们试过 asar extract + pack，得到的 asar 从 209 MB 涨到 475 MB，且会丢失 unpacked 标记（原生 .node/.dll 必须留在 app.asar.unpacked）。正确做法是**原位等长修改**，不要重打包。

### 2.4 用 DSH 自己的插件管理器，不手改 node_modules

安装命令：

~~~powershell
dsh plugin --profile desktop add <tgz> --offline --ignore-scripts
~~~

DSH 会做兼容性校验、pnpm 安装、bundle patch 加载、dsh.profile.bundles 自动登记。不要自己写 package.json 的 bundles（容易漏、也不会做兼容性检查）。

### 2.5 desktop profile 的启动限制

CLI 直接 boot/dump desktop profile 会被拒：

~~~text
error: profile "desktop" is managed exclusively by the Electron application
~~~

但 desktop-host 的 CLI（安装目录 resources/runtime/cli/bin/dsh.cmd）带 manageDesktopProfile=true，plugin 子命令可用。setup 只需预建一个干净的 profile（package.json + 空 patch + pnpm-workspace），再调用 dsh plugin add。

## 3. 包结构

~~~text
DSH-Portable\
  app\                  程序（app.asar 已打补丁）
  plugins\              4 个插件 tgz
  skills\               9 个技能
  runtime\playwright\   固定 Node + Playwright MCP
  template\profile\     干净 profile 初始文件
  home\                 首次运行生成：账号、会话、技能、插件 node_modules
  userdata\             Electron 状态
  setup.cmd / setup.ps1 一次性安装
  start-dsh.cmd         启动入口
  VERSION.json
~~~

home 和 userdata **绝不能进 ZIP**；setup 在目标机创建。

## 4. 构建 SOP

> 可复用的方法论、判据与检查单见 [PACKAGING-METHOD.md](PACKAGING-METHOD.md)；本节只列动作。

1. 构建插件 tgz（细节见 docs/BUILD.md）：
   - meeting：运行 stage-meeting-bundle.mjs 后 npm pack。
   - data-expert：改 patch 数组、execute+output、vendor Python、engine 随包。
   - aimem：补 3 个面板文件、vendor mcp<2、打包 BGE（llama.cpp CPU + GGUF + VC++ 运行库 + licenses）。
   - playwright：下载固定 Node/Playwright MCP、build.py、解压到 runtime/playwright。
2. 复制已安装 DSH 到 payload/app。
3. 运行 scripts/patch-portable-asar.mjs，删除 Uninstall.exe 和 app-update.yml。
4. 组装 plugins/skills/runtime/template/setup/start/README/VERSION。
5. 运行 setup 冒烟（空目录）。
6. tar 压缩，生成 SHA256SUMS。
7. 上传 Release，测试在线安装器。

## 5. 踩坑清单（按痛感排序）

| 症状 | 根因 | 解决 |
| --- | --- | --- |
| 便携副本启动即退，exit 9 / 0x80000003 | 继承 ELECTRON_RUN_AS_NODE；或与已安装版单实例冲突 | 启动器清空 ELECTRON_RUN_AS_NODE；改应用标识 + 独立 userData |
| 双击 setup 后插件没装上 | 直接复制源码目录，package.json 不完整 | 用 staging/build 脚本生成 tgz，再 dsh plugin add |
| 插件页显示“异常” | 工具缺 output，或 patch 不是顶层数组 | 按 rc.5 API 修 execute+output / patch 数组 |
| aimem 显示未运行 | npm files 漏 document-panel-host.js / client.document-panel.js | 补文件 + prepack |
| 中文/空格路径安装后路径乱码 | PowerShell 5.1 对原生参数转码 | setup 在包根目录用 ASCII 相对路径调用 CLI |
| 安装器 Copy-Item 报“找不到路径” | 路径超过 260，LibreOffice 目录很深 | 用 tar 直接解压；不要用 Copy-Item 复制整棵树 |
| 在线安装器解压到一半失败 | Expand-Archive/Explorer 长路径限制 | installer 用 tar --strip-components=1 |
| 启动时自动检查更新/可能自更新 | 保留 app-update.yml | 删除 app-update.yml |
| 插件装了但没技能 | 技能在仓库 .dsh/skills，不在 npm 包 | setup 单独复制到 DSH_HOME/skills |
| data-expert 报 No module named ba_da_engine | workspaceRoot 默认 process.cwd() | 自定位插件目录 + PYTHONPATH |
| 干净 Windows 没 Python | 默认 pythonBin="python" | 解析 Harness 自带 python.exe |
| AIMEM 报 FastMCP 不存在 | vendor 装了 mcp 2.x | 固定 mcp<2（实测 1.30.0） |
| Playwright 面板空白 | 没有 playwrightme.json / 运行时 | setup 写 descriptor；随包 Node+MCP |
| 打包带了个人数据 | 把 home/userdata 一起压缩 | ZIP 只含程序与模板；列黑名单检查 |

## 6. 测试矩阵

最低限度：

- [ ] 解压到短路径，setup 成功，4 插件 + 9 技能。
- [ ] 解压到含空格/中文路径，setup + 启动成功。
- [ ] 插件页 4 个插件均无“异常”。
- [ ] 主界面 __DSH_BOOT__ 含 meeting/aimem/playwright 客户端。
- [ ] AIMEM MCP initialize + tools/list + status；`bundled_bge=true`，remember/recall 命中 `match=semantic`，sync_now 的 `vector_index_ready=true`。
- [ ] data-expert list-ops 返回 8 算子。
- [ ] Playwright cli.js --help。
- [ ] 会议侧栏/悬浮胶囊出现。
- [ ] 与已安装 DSH 同时运行不冲突。
- [ ] 在线安装器：latest 下载 + SHA256 + setup。
- [ ] 空 pnpm store 下离线安装本地 tgz。

无法在本机覆盖的：真实模型对话、真实会议硬件、真实 Edge 扩展/SSO、无 VC++ 运行库的全新 Windows 镜像。

## 7. 隐私/安全清单

发布前逐项确认：

- [ ] ZIP 中没有 home/、userdata/、setup.log、.credentials.yaml。
- [ ] 没有个人路径（C:\Users\<name>）、Token（gho_/sk-/PAT）、Cookie。
- [ ] 插件 vendor 中不含个人数据库、会话、邮件。
- [ ] README 说明数据位置、卸载方式、Token 不随包。
- [ ] THIRD-PARTY 列清 DSH/Electron/插件/Python/Node 许可证。
- [ ] UNLICENSED 插件在对外分发前取得授权。

## 8. 发布流程

1. git tag vX.Y.Z；Release 附件放 ZIP + SHA256SUMS.txt。
2. 资产上限 2 GB/文件；1.0.2 ZIP 约 519 MiB（543,708,660 字节），正常。
3. 上传用 curl --data-binary，流式，避免 Invoke-RestMethod 把 500 MB 读进内存。
4. Release body 写 SHA256、DSH/插件版本、已知限制。
5. 上传后必须跑一次在线安装器（latest），不要只测本地 -ZipPath。

## 9. 升级/维护

- DSH 升级：app.asar 偏移/长度可能变；重建补丁表，重新验证 unpacked 标记。
- 插件升级：改 VERSION、重打 tgz、setup 重跑；home 保留。
- 便携包移动：已安装插件仍可用；playwrightme.json 需重写（重跑 setup）。
- 建议未来：GitHub Actions 自动构建 + 校验 + Release；代码签名；插件 pack/install 冒烟 CI。

## 10. 常用命令

~~~powershell
# 打补丁
node scripts\patch-portable-asar.mjs <app.asar>

# 离线安装插件
dsh plugin --profile desktop add .\plugins\<pkg>.tgz --offline --ignore-scripts

# 空 store 测试
dsh plugin --profile test add <tgz> --offline --config.store-dir=C:\emptystore

# 压缩 + 哈希
tar.exe -a -cf DSH-Portable-1.0.2-win-x64.zip DSH-Portable
Get-FileHash .\DSH-Portable-1.0.2-win-x64.zip -Algorithm SHA256
~~~

## 11. 1.0.2 冒烟经验（2026-12-09）

- **隔离 profile 比反复解压 543 MB ZIP 快**：用已组装 app 的 `dsh.cmd` + 独立 `DSH_HOME`，把 4 个 tgz 逐个 `plugin add --offline`；GUI/真实账号另测。测试目录与发布包分离。
- **meeting**：用随包 Node 直接跑 `native/recorder-*.test.js`、`teams-monitor.test.js`（22 个用例，无外部依赖）；`host-engine` 的 `readWave` 用 16 kHz/16-bit/单声道 WAV 验证正反例；fake ctx 调 `apply` 可确认 19 条路由，不需要启动 Electron。
- **data-expert**：小样本 CSV（含 period/region/revenue/quantity/stage 列）可一次覆盖 M01–M08；G1/G2/calc/G3/G4 串起来跑。G3 对“未完整月”给 WARN 是设计内行为，不要误判为失败。`M07` 需要 `right_dataset` 和左右 key/amount 四个列名。
- **aimem**：直接 `LocalApi` 覆盖 remember/recall/graph/email/sync 比走 UI 快；MCP 用 stdio JSON lines 发 `initialize` + `tools/list` 即可确认 10 个工具。图谱是 sync/投影后的派生索引，sync 前为空不算故障；未授权 Outlook 返回 `disabled` 也是预期。
- **playwright**：`cli.js --extension --browser <msedge|chrome>` 启动后发 MCP `initialize`/`tools/list`，无 Token 也能拿到 25 个工具；真实的浏览器连接/SSO 仍需扩展和 Token，不能只看 tools/list 就宣称“浏览器可用”。
- **预期内现象**：meeting ASR `unprepared`（模型未下载）、data-expert G3 的 matched-days WARN、aimem 图谱 sync 前为空、未授权邮件工具 `disabled`、playwright 无扩展 Token。把这些写进报告，避免下一轮重复“排障”。
- 结论：1.0.2 隔离冒烟未发现新增阻断问题；真实录音、真实模型对话、真实 Edge/Chrome 扩展与 SSO 仍需目标环境验收。

## 12. 1.0.3 / aimem 0.1.23 侧栏面板经验（2026-12-10）

- **客户端插件只能 require 种子表**：`react`、`react/jsx-runtime`、`@deepseek-ai/cordis`、`zod`、`@deepseek-ai/dsh-client-store`、slots、primitives、dockkit 等。`htm` 不在表里，`require('htm')` 会让 `apply()` 直接抛错，两个 slot 都不注册，界面表现为“插件没装上”。面板一律用 `React.createElement`。
- **验证方法要模拟真实 require**：用 `vm.runInNewContext` 加载 `client.cjs`，注入一个只认 `react`、其余一律抛错的 `require`，再断言 `apply()` 注册了 `sidebar.panellist` + `main`。自己把依赖造齐的桩会掩盖漂移。
- **slot 形状照抄官方**：`sidebar.panellist` 用 `{name,id,order,locale,label}`，`main` 用 `{name,key,locale,inject}`；`inject` 返回面板要用的 API。官方 `dsh-client-ui-schedule` 是最接近的参照。
- **RPC 服务沿用被删的 documentService 写法**：`TypertRemoteService` + `namespace:'aimem'` + `Remote(proto.admin,{kind:'method',name:'admin'})`，客户端端点就是 `aimem/admin`；`reply.value` 是 `{ok,result}`。
- **别在 `startSession()` 后同步读 mainReference**：它返回 void，内部 `openWorkspace(...).catch()` 是异步的。0.1.23 选择只预填草稿、不自动发送，既避开时序，也让用户在发送前审阅。
- **真实 UI 可以不用手工点**：用 `--remote-debugging-port=9333` 启动便携副本，Playwright `connectOverCDP`，点侧栏「本地记忆」，读 `[contenteditable=true]` 的 `innerText` 断言 prompt 已填入；再键入 `/aimem` 断言没有 `aimem-documents`。截图可能因动画/字体超时，DOM 文本已足够作为证据。
- **OpenSpec 闭环**：`openspec new change` → proposal/design/tasks + `specs/dsh-plugin/spec.md` → `validate --strict` → 实现与测试 → 把验证记录写进 tasks.md → 归档。归档后 `openspec validate --all --strict` 再跑一遍。
- **循环依赖的版本字段**：ZIP 里的 `VERSION.json` 不能可靠记录 ZIP 自身的 SHA256（写入即改变哈希）。发布以外部 `SHA256SUMS.txt` 和 GitHub API digest 为准。

## 13. 1.0.4 / aimem 0.1.24 模型绑定经验（2026-12-10）

- **先看宿主有没有这个能力，再决定要不要配凭据**：DSH 默认 provider `deepseek-account` 是 OAuth 账号态（`x-dsh-auth-token`、动态模型目录、`ACCOUNT_QUOTA_EXCEEDED`），任何“让用户填 Base URL + Key”的设计在这里都是死路。宿主已有 `ctx.llm` + `ctx.get('agentDefaultModel').currentSelection()`，转调它比复制一套鉴权简单得多。
- **插件→子进程的模型调用可以用回环桥**：MCP 的 stdio 已被协议占用，另起管道要改 `dsh-mcp-client`；127.0.0.1 随机端口 + 每进程 32 字节随机 token 是成本最低、又能审计的方案。token 只经 spawn env 传给子进程，不落盘、不进 status。
- **桥服务要按“不可信输入”对待**：只接受回环来源、bearer token、固定路径、body 上限、并发上限、请求超时，错误一律返回结构化 code 而不是抛栈；`ctx.get()` 缺失走 `no_llm_service`/`no_model_selected`，让上游降级。
- **复用官方辅助函数比自己拼消息稳**：`createUserMessage` + `BlockAssembler` 来自 `@deepseek-ai/dsh-llm`，与 `dsh-session-title-llm` 的用法一致；`prepareCall` 的 `stream(options)` 会校验 `callConfigEquals`，所以 `options` 必须 `{...call.config, messages, system, signal}`。
- **版本号在三个地方对齐**：`src/aimem/__init__.py` 的 `__version__`、`dsh-plugin/package.json` 的 `version`、以及打包目录名 `pack-aimem-<ver>`；`build_release.py` 会断言前两者相等，但分发包是用 `pack` 目录重组出来的，别只跑 `npm pack`。
- **打包树 e2e 比单测更能定位集成问题**：`e2e_llm_bridge.py` 用假桥 + MCP stdio 跑完整 `sync_now`，一眼看出提示词两次调用、模型标签、重放零调用；比在 UI 里点一遍快，也不花钱。
- **背景副作用会偷走测试数据**：MCP 启动时的 passive/idle 同步会先消费 fixture，导致 `sync_now` 返回 `busy` 或 `no_change` 却没有 llm 段。测试里用 `AIMEM_PASSIVE_SYNC_INTERVAL_HOURS=0`、`AIMEM_IDLE_SYNC_SECONDS=0` 关掉，再显式调用。

## 14. 1.0.5 / aimem 0.1.25 模型目录与通用提示词（2026-12-10）

- **“跟随全局默认”不是“可配置”**：0.1.24 把模型绑到 DSH 当前选择，用户换消化模型就得改 DSH 全局设置，面板也说不清实际用哪个。宿主的目录本来就是公开服务：`ctx.llm.listProviders()` + `listModels(provider)`，把它列出来、让用户选，才是“可配置但不用配凭据”。
- **目录要单独动作 + 缓存 + 单 provider 降级**：账号态 provider 的 `listModels` 可能走网络，不能挂在 status 上；60 s TTL、5 s 单 provider 超时、失败标 `error` 保留其余 provider，面板首屏不被目录阻塞。
- **pin 只存路由名**：`llm.provider` + `llm.model` 两个字符串，请求时随 `/chat` body 下发；格式非法回 `invalid_model`，不要静默回落——否则“以为换了模型其实没换”。不校验目录成员（核心路由本来就接受未列出的 id）。
- **跟随模式的标签要用“最近一次响应”**：进程启动时的 env 默认值会过期（DSH 中途换模型），所以 `_LIVE` 记录响应里的实际 route；只有 pin 才随请求下发，跟随模式让宿主每次实时解析。
- **面板下拉的兜底**：pin 不在当前目录时仍要显示并可选（标“不在当前列表”），否则用户改配置会被静默丢弃；`select` 的 value 用 `provider|model`，保存时拆成结构化 pin。
- **提示词别写业务现场**：客户名、上线日期、写死 09:00、`$python ... outlook select` 这种不存在的命令，换个人就全错。通用写法只保留工具真有的参数和真实约束（回填起点只能本机设置、每次推进一天）。
- **e2e 要覆盖 pin 与跟随两条路**：同一个假桥先后收到 `model:null`（跟随，宿主默认）和 `model:{provider,model}`（pin），证据标签分别落成两条；只测一条会漏掉 `resolve()` 的缓存和随请求下发逻辑。
- **盲评审抓到的三个真问题**（都已修）：① 目录缓存 `refresh` 时若已有 in-flight 请求，会返回并续命旧快照——加 generation；② 目录里能点选的 id 必须能通过保存与 `/chat` 的同一套形状校验，否则“看着能选、保存却失败”；③ pin 的响应不能写进跟随模式的 `_LIVE`，否则清除 pin 后第一批仍按旧路由算哈希。
## 15. aimem 0.1.26 阈值移除与同步收尾晋级（2026-12-11）

- **阈值只有在闭环里才有意义**：面板曾暴露「自动晋级阈值」（默认 0），但插件路径从不跑 `digest()`，也没有复核 UI。调高它唯一的实际效果是把规则事实留成永久候选——用户既看不到、也不会去改。默认 0 的旋钮直接删掉，值留在配置文件给 CLI 用。
- **写候选必须有晋级路径**：`llm_extract` 一直写 `candidate`，`recall` 只读 active，而插件不调 `digest()`——结果模型抽出的事实从未可用。晋级要放在每次 `sync()` 的收尾，而不是指望某个很少被调用的维护命令。
- **晋级更新要写死边界**：只动 `source_type LIKE 'llm:%'`、`status='candidate'`、`confidence >= 0.9`；不复活 `rejected`/`retracted`，不动规则/邮件/文档候选。幂等（重复跑 0 行）、补历史、`valid_from` 为 NULL 时补当前时间。
- **同一轮里新插入的事实也要覆盖**：先跑 LLM 池、commit，再统一晋级，这样本轮新候选也能生效；测试里在 sync 进行中插一条 0.95 候选来锁住顺序。
- **删字段要三层一起删**：面板、`aimem/admin` 白名单、MCP schema。FastMCP 对未知 kwargs 是静默丢弃，所以「传了会被拒」不成立——规格里要写「schema 无该参数、不写配置键」，并加 schema 断言。
- **Windows 上换插件包会遇文件锁**：运行中的 MCP Python 子进程锁住 `vendor`，`pnpm add` 会 EPERM 并留下半装目录。先停子进程（宿主会自动拉起新版本），再删残留 `aimem-memory_tmp_*` 后重装。

