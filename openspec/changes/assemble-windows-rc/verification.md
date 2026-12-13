# 1.1.0-rc.2 验收记录

2026-12-13，在 rc.1 基础上更新 AIMem 和交付文档。旧包已移出 payload。

- AC-01 远端 main 重新核对。四个未变的上游提交与锁文件一致，AIMem 基于远端 533fbd4 加上本地 main 的 177d9a3，版本 0.1.29。已推送并核对远端 main 为 177d9a3。五个插件从 git archive 重建，除 AIMem 外四项 tgz 摘要与 rc.1 一致。见 .tmp/build-rc2.log。
- AC-02 / AC-04 以实际 setup.ps1、PowerShell 7 和本机同版 DSH CLI 在含中文和空格的隔离目录模拟安装 rc.1、升级 rc.2、再装 rc.2。三个阶段均通过，AIMem 0.1.28 替换为 0.1.29，五个依赖、七个 bundles，原会话标记、用户配置和浏览器配置保持不变。Windows 可执行入口由 macOS 脚本代理。见 .tmp/upgrade-rc2.log。
- AC-03 PowerShell ZIP 验证 RESULT PASS。归档 716490182 字节，8278 文件，最长路径 188 字符。另用 Python 检查全量 CRC、SHA-256、单根目录、大小写冲突、五个插件摘要、无旧 ZIP、AIMem 新模块和模型，对照本地源码逐字节核对关键文件。见 .tmp/zip-rc2.log、SHA256SUMS.txt。
- Windows 真实桌面、经典 Outlook、BGE 与全部插件联调仍待实机。已补充 docs/E2E.md。以下为前次验收，按当时版本解读。

## AC-05 回归入口 · 2026-12-13

- 合入 e2e-playbook 5f7a520，保留 1.0.x 实测基线。用固定命令替换脚本文本插值。禁止整层豁免。旧版 e2e_release.py 对建库时机、未授权邮件和工具可用性的假设已过期。L3 独立调用候选 tgz 的真实 MCP，关闭被动和空闲同步，核对忙时回执、邮件跳过和对话入库。
- macOS arm64、PowerShell 7.7.1 执行 scripts/e2e/run-gates.ps1 -Only F0,L1,L4,L5 -Strict，指定本机 Python 3.13 环境和 Node，6 PASS、1 MANUAL。Node 29 通过、1 跳过，Python 核心 231 中 1 跳过（隔离环境缺 xlsxwriter），插件 53 通过。真实 RC2 ZIP 和配套摘要通过。见 .tmp/gates.json。
- scripts/e2e/test-gates.ps1 八个反例通过，覆盖无效选择、空选择、纯人工、错误 tgz、错误 ZIP、冲突版本和无效源码目录。单选 L2,L3 在 Mac 正确退出 1。用 L3 的 v4 合成样本直接运行 AIMem scheduler.sync，显式关闭 Outlook 后首次 2 条、追加 1 条、重放跳过，SQLite 中原文各一份。首次临时实验未关闭邮件，因 macOS 无 pythoncom 中止。
- 当前只更新仓库测试和说明，未改交付 ZIP。Windows 上的 DLL 清理、随包 Python 与 Node、真实 MCP 及 512 维 BGE、桌面交互待任务 2.3。独立手册不代表实机已签收。

# 1.1.0-rc.1 验收记录

2026-12-13，macOS arm64、Python 3.13、PowerShell 7.7.1、DSH CLI 0.3.0-rc.1。打包仓库基线 6ce0a16，最终代码对应本记录所在提交。五个上游版本及完整提交见 sources.json 和 VERSION.json，打包后逐个 git ls-remote origin refs/heads/main 一致。

## AC-01 来源和重建 · 通过

按 docs/BUILD.md 准备缓存，执行 `SEVEN_ZIP=.tmp/tools/node_modules/7zip-bin/mac/arm64/7za python3.13 scripts/assemble.py`。校验官方 SHA-512、基线 SHA-256 后构建成功。7za 提示自解压 EXE 尾部存在数据，解包返回 0，共 8032 个文件。两次构建的五个 tgz 逐字节一致。分析插件内部清单 1096 个文件全部匹配，AIMem 含一个 BGE GGUF、Windows CPU 服务与依赖。构建日志 .tmp/build.log。

## AC-02 安装 · 部分通过

- 使用同版 Mac 桌面 CLI 在临时目录依次执行 `dsh plugin --profile desktop add ./plugins/<文件名> --offline --ignore-scripts`，每个插件重复一次。首次均成功，重复显示 Already up to date，五项依赖、七个 bundles。macOS codesign_util 报 task_name_for_pid，未影响命令退出码。
- 会议原生模块以 win32/x64 参数调用 startDownload 导入本地三文件，重新创建管理器后 isReady 返回真。未执行 Windows 二进制。
- 损坏 Privacy tgz 后执行 `pwsh -NoProfile -File setup.ps1 -NoPause -NoShortcut`，校验失败，退出 1，未生成测试用户目录。

## AC-03 交付 · 通过

执行 `pwsh -NoProfile -File scripts/build-package.ps1 -PayloadDir payload/DSH-Portable`，自动校验 RESULT PASS。ZIP 为 716483785 字节，SHA-256 见 SHA256SUMS.txt。Python ZipFile.testzip 全量 CRC 通过，8278 个文件，忽略大小写无重名，最长相对路径 188 字符。归档内只有五个 tgz，未夹带其他 ZIP 或安装器。将校验器 -SumsFile 指向同名全零摘要，退出 1。见 .tmp/zip.log 与 .tmp/negative.log。

## AC-04 会话延续 · 部分通过

从校验过的官方 EXE 单独提取 app.asar，SHA-256 与 VERSION.json 的 asarSha256 相同，应用名 @deepseek-ai/dsh-desktop。模拟 USERPROFILE 下预置 .dsh/sessions 样本、desktop 配置和自定义 playwrightme.json。清除测试进程 DSH_HOME，在中文空格路径运行上述 PowerShell 安装命令两次。将 Windows dsh.cmd 入口替换为调用同版本 Mac CLI 的本地脚本，保留安装逻辑。两次退出 0，原会话样本、配置标记和浏览器配置均保留，五个插件无重复，九个技能就绪。见 .tmp/upgrade.log。

Windows 桌面历史续聊、真实账号、录音转写、模型和浏览器联调、PowerShell 5.1 仍待 docs/E2E.md 实机验收。OpenSpec 变更保留开放。
