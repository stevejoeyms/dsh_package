# 构建 Windows x64 发布包

在仓库根目录执行。发布流程、验收判据和回退经验见 [打包与发布交接](PACKAGING-METHOD.md)。当前组合使用 macOS、Python 3.13、Node/npm、7-Zip、PowerShell 7、BSD tar 和 GitHub CLI。Windows 上需要支持 ZIP 的 tar.exe。安装目标仅需 Windows x64。旧版过程见 [1.0 构建记录](BUILD-1.0.md) 和 [历史踩坑](PLAYBOOK.md)。

## 输入

`sources.json` 保存打包版本、官方安装器 SHA-512、依赖基线 SHA-256 和八个源码提交。升级时先核对远端 main 与 [Windows 发布源](https://download.deepseek.com/dsh-desk/feeds/win-x64/stable.yml)，再更新锁定值，并验证桌面端与插件的兼容性。下列输入是当前锁定版本的示例，在 macOS 终端准备空的 `.tmp`。升级时按 `sources.json` 调整下载目标。

```sh
mkdir -p .tmp
gh release download extension-v0.5.0 -R stevejoeyms/ds_playwright -p 'playwright-extension-0.5.0.zip' -D .tmp
for repo in ds_plugin ds_aimem ds_analysis ds_playwright ds_privacy dsh_email dsh-jira dsh-ppt
do
  git clone --branch main "https://github.com/stevejoeyms/$repo.git" ".tmp/$repo"
done
curl -fL https://download.deepseek.com/dsh-desk/bin/win-x64/stable/deepseek-harness-0.3.0-rc.1-win-x64.exe -o .tmp/dsh.exe
gh release download v1.0.6 -R stevejoeyms/dsh_package -p '*.zip' -D .tmp
gh release download asr-sensevoice-int8-v1 -R stevejoeyms/dsh_package -D .tmp/asr
```

Windows 上构建时，先在当前 PowerShell 设置下面的环境变量，使 `git archive` 保持 LF（PPT 模板按 LF 内容校验哈希），并让 Python 用 UTF-8 读写。`tar` 用 `C:\Windows\System32\tar.exe`，`NPM_CLI` 指向 `npm-cli.js`。

```powershell
$env:GIT_CONFIG_COUNT='1'; $env:GIT_CONFIG_KEY_0='core.autocrlf'; $env:GIT_CONFIG_VALUE_0='false'; $env:PYTHONUTF8='1'
$env:NODE_EXE=(Get-Command node).Source
$env:NPM_CLI=Join-Path (Split-Path $env:NODE_EXE) 'node_modules\npm\bin\npm-cli.js'
```

## 组装和验收

```sh
python3.13 scripts/assemble.py
pwsh -NoProfile -File scripts/build-package.ps1 -PayloadDir payload/DSH-Portable
openspec validate --all --strict --no-interactive
```

设置 SEVEN_ZIP 可指定 7za 的路径。重复构建前移走上一次的 payload 目录。新目录从 git archive 创建，构建中断时清理暂存区。最终交接 payload 下的单个 ZIP 与 SHA256SUMS.txt，按 [实机清单](E2E.md) 验收。

- 桌面端从已核验的官方安装器解出。保留官方 ASAR，记录其 SHA-256。旧版 patch-portable-asar.mjs 仅供 1.0.x 回溯。
- 会议、邮件、浏览器、隐私、Jira、PPT 使用 npm pack。PPT 打包前由 `assemble.py` 把仓库根目录的引擎、预设、模板和 `third_party` 复制进插件目录，离线启动脚本不进包。分析走上游脚本校验 Windows wheels。记忆用上游构建器和仓库中的 BGE 权重，Windows Python 依赖、llama.cpp 与许可证来自已锁定的 1.0.6。
- Playwright 运行时清单必须匹配上游。六个会议技能继承自 1.0.6，附本次会议源码的 contracts。分析和浏览器技能来自本次源码。会议本地资产通过原插件导入并二次打开验证。
- 插件名和版本从 tgz 内部读取，安装按清单逐个校验。最终 ZIP 的摘要单独保存。宿主安装程序、上一版 ZIP、个人数据和源码缓存均在打包目录外。
- 旧版 [验证记录](TEST-REPORT.md) 对应既往发行包。当前发布包验收状态见 [OpenSpec 记录](../openspec/changes/release-windows-110/verification.md)。

## rc.10 起的交接检查

构建成功后，ZIP 同级的 VERSION.json 包含最终摘要和大小。将这个文件与 SHA256SUMS.txt 一起同步到仓库根目录后运行 L4。不要改写 ZIP 中的 VERSION.json，否则 ZIP 自身摘要也会改变。

```powershell
Copy-Item payload/VERSION.json,payload/SHA256SUMS.txt -Destination .
pwsh -NoProfile -File scripts/e2e/run-gates.ps1 -Only L4 -Strict
```

在装有 DSH 和 PowerShell 的 Mac 上，可用 `python3.13 scripts/e2e/mac-upgrade.py .tmp/previous-rc2/DSH-Portable` 模拟升级。参数为可信的上一版解压目录，当前包默认取 payload/DSH-Portable。脚本使用临时用户目录、真实 Mac CLI 和模拟的桌面程序入口，不运行 Windows 可执行文件。
