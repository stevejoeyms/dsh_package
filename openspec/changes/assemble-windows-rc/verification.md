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

## 1.1.0-rc.10 · 2026-12-13

基于 4b273b6，五仓提交及插件版本见根目录 VERSION.json。macOS arm64，DSH 0.3.0-rc.1，合成数据，模拟上游。各仓执行 openspec validate --all --strict --no-interactive 共 27 项通过。Windows 桌面验收仍开放。

### AC-01 / AC-06

按 docs/BUILD.md 组装，五个 tgz 都有 zh/en 标题和说明，中文与 manifest 一致。六个 README 本地链接均存在。以下检查在各插件仓执行，日志保存在构建机 .tmp/ 下。

- AIMem e6c535b，python -m unittest discover -s src/aimem/tests 与 -s dsh-plugin 分别 231 和 54 通过，node --test dsh-plugin/*.test.* 31 通过、1 个 Windows runner 跳过。python integration/summary_host.py 两种路由、四次模型请求，八类合成个人信息未直发。见 aimem10.log。
- Analysis f43e060，python3.13 scripts/run_gate.py 七场景、28 个单测和安装包验证通过，node --test plugins/data-expert/review.test.mjs 六项通过。见 analysis10.log。
- Privacy be71958，python3.13 -m unittest discover -s tests 26 项、npm test 九项通过。python3.13 -m tests.dsh_probe --both 两条链路的用户输入与工具回传通过。见 privacy10.log。
- Meeting ce49a5a，node run-tests.mjs 初跑三项平台假设不成立。模拟下载明确指定 Windows x64，绝对路径测试使用当前平台语法。重跑 48 通过，真实录音一项跳过。见 meeting10b.log 的 TAP 统计。
- Playwright 8bc27cd，插件目录 node test/guard.cjs 和 node test/smoke.cjs 各 16 项。node --test test/controls.cjs 新增用例修复前复现拒绝后卡住，修复后 11 项通过。npm pack 后 python3.13 team-edition/test_build_skill.py 四项通过，最终归档与上游 lock 摘要一致。见上游 verification.md。

### AC-02 / AC-04 / AC-06

python3.13 scripts/e2e/mac-upgrade.py .tmp/previous-rc2/DSH-Portable --pwsh .tmp/pwsh/pwsh 四轮通过，含中文空格路径、rc.2 升级、重装、模拟外部开发链接修复。逐项核验已安装版本、语言文件、会话标记、自定义配置、开发目录保留。真实 Mac CLI，模拟桌面入口。见 .tmp/mac-upgrade10.log。未验证 Windows GUI 展示、NTFS junction 或真实旧会话续聊。

### AC-03 / AC-05

- scripts/build-package.ps1 与 ZIP CRC 校验通过，8278 文件，716485336 字节，SHA256 05C80C5721838ECE9A1928971938D1C83DAB5625080839715D1228CBB6FADDDA。单根，无第二版 ZIP、大小写冲突或用户目录。外部清单篡改来源后 verify-package.ps1 -ReleaseManifest 返回 1。见 .tmp/zip10b.log、.tmp/bad10.log。
- pwsh -NoProfile -File scripts/e2e/run-gates.ps1 -Only F0,L1,L4,L5 -Python /private/tmp/aimem-env/bin/python -Node /opt/homebrew/bin/node -AimemRepo .tmp/ds_aimem -Strict -Receipt .tmp/gates10.json 返回 6 PASS、1 MANUAL。隔离环境核心套件跳过一个可选依赖用例，已在完整环境通过。scripts/e2e/test-gates.ps1 八个反例通过。
- L2/L3 和 L5、上轮实机遗留见 docs/TEST-REPORT.md，不将 rc.9 实测沿用为本轮通过。

## rc.11

- AC-06 会议助手 9e031e9 的测试 tgz 与装入候选包的 tgz SHA256 均为 94f20745c83701ce8116797373a7dcc6945b8f6f6f5c29cebd14ff5d534e2a51。解包运行 node --test package/native/*.test.js 57 通过、1 项 Windows 设备跳过。三次真实模型响应在打包代码上回放，两种复制格式均正确。实测方式和限制见 docs/TEST-REPORT.md。
- AC-07 python3.13 -I -S -B scripts/e2e/test-mcp-vendor.py 对本版 AIMem tgz 通过。Mac 用替身检查 DLL 注册参数，验证真实归档路径解析和缺 DLL 拒绝，不代表已在 Windows 加载。
- AC-04 python3.13 scripts/e2e/mac-upgrade.py .tmp/previous-rc10/DSH-Portable --pwsh .tmp/pwsh/pwsh 四轮通过，含中文空格路径、原配置保留、同版本重装与外部链接修复。
- AC-03 / AC-05 ZIP 共 8278 文件、716492775 字节，SHA256 859B23D762B327622C230E30E25473F0DEEF8FBE654073A2DB20273D5A9D0004。完整 CRC、目录唯一性、五包摘要、外部版本清单和 L4 通过。test-gates.ps1 八个反例通过。
- run-gates.ps1 -Only F0,L1,L4,L5 -Strict 首轮本地模拟端口被沙箱拒绝，允许回环后同命令重跑 6 PASS、0 FAIL、1 MANUAL。Node 31 通过 1 跳过、核心 231 项含 1 跳过、插件 54 通过。Windows GUI、双轨录音、原生 L2/L3 尚未实测，本轮不归档。

## rc.12
AC-03/04/06：会议助手 24ab4f9，tgz 与模型端到端测试输入逐字节相同（facd06e2257fd35a619d1c475657ba4304011469f8430bf941a00ebd5036eede）。两版结果见 docs/TEST-REPORT.md。另四个归档与 rc.11 相同。mac-upgrade.py 从 rc.11 开始四步通过，test-mcp-vendor.py 正反例通过。L4 严格校验和完整 ZIP CRC 通过，8278 文件，716492198 字节，SHA256 FC409512C8E6246B3D39CE8BBA07F4378A79C3D2A70155A4EE64BB8F4D2403A3。Windows 验收仍见 2.3。

## AC-08 · 1.1.0-rc.13
- ds_playwright extension-v0.5.0 资产 uploaded，GitHub SHA-256 与 sources.json 一致。来自本机 Chrome 导出，公钥派生 ID mmlmfjhmonkocbjadbfplnigmagldckm。未验证旧版商店签名。
- 本地将内存中的扩展 SHA-256 设为全零调用 stage_extension，抛出 checksum mismatch，目标目录为空。扩展 JS 的 node --check 通过。
- build-package.ps1 和 run-gates.ps1 -Only L4 -Strict 通过。Python zipfile.testzip 通过，共 8294 文件，无嵌套 ZIP。对比独立 ZIP 去掉顶层目录后的路径和字节，16/16 一致。五个 tgz 摘要与 rc.12 相同。
- Windows Chrome / Edge 加载、Token 连接及重启仍待手动验证，见 docs/E2E.md。
