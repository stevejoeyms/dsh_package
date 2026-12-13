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
