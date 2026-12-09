# 构建说明

本发行包由“已安装的 DSH Desktop + 插件源码 + 固定运行时”拼装而成。以下命令在 Windows x64、PowerShell 5.1+、Node 24、Python 3.12 下验证。

> 补丁脚本针对 **DSH Desktop 0.2.2-rc.5**（app.asar 固定偏移与文件长度）。升级 DSH 后必须重新核对偏移，不能直接复用。

## 0. 目录约定

\`\`\`text
work/
  ds_plugin/  ds_analysis/  ds_aimem/  ds_playwright/
  artifacts/                 # 生成的插件 tgz
payload/
  DSH-Portable/              # 最终载荷
\`\`\`

## 1. 会议插件

\`\`\`powershell
cd work\ds_plugin
node scripts/stage-meeting-bundle.mjs
$staged = (Get-ChildItem .gate -Directory -Filter 'meeting-bundle-*' | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
cd $staged
npm pack --pack-destination ..\..\artifacts
\`\`\`

产物：\`dsh-meeting-workspace-0.2.8.tgz\`（含 \`contracts\` 与 \`native\`）。

## 2. data-expert

1. 复制 \`ds_analysis\plugins\data-expert\`，并把 \`ba_da_engine\`、\`contracts\`、\`domain_packs\`、\`.dsh\skills\` 一起放进包。
2. 修正 \`cordis.patch.yml\`（DSH 0.2.2-rc.5 要求顶层数组）：

\`\`\`yaml
- insert:
    - id: data-expert
      name: '@local/data-expert'
      config: {}
\`\`\`

3. 修正 \`index.js\`：
   - 默认工作目录改为插件自身目录；
   - 默认 Python 改为 Harness 自带 \`resources\runtime\primary-runtime\dependencies\python\python.exe\`；
   - 工具注册由旧 \`handler\` 改为 \`execute\`，并新增：

\`\`\`js
output: {
  schema: { type: "object" },
  render: (_args, value) => [{ type: "text", text: JSON.stringify(value, null, 2) }]
}
\`\`\`

   - 子进程环境加 \`PYTHONPATH=<plugin>\vendor;<plugin>\`。

4. 安装 Python 依赖到 \`vendor\`：

\`\`\`powershell
$py = 'C:\Program Files\...\resources\runtime\primary-runtime\dependencies\python\python.exe'
& $py -m pip install --target .\vendor PyYAML chardet docxtpl
\`\`\`

5. 版本改为 \`0.1.1\`，\`files\` 增加 \`ba_da_engine\`、\`contracts\`、\`domain_packs\`、\`vendor\`、\`skills\`，然后 \`npm pack\`。

## 3. aimem

1. 复制 \`ds_aimem\dsh-plugin\` 的包文件、\`docs\` 不需要、\`src\aimem\` 需要。
2. 生成 \`client.document-panel.js\`（就是 \`document-panel.cjs\` 的副本；上游 \`build_release.py\` 也是这么做的）。
3. \`package.json\` 的 \`files\` 增加：

\`\`\`text
document-panel-host.js
document-panel.cjs
client.document-panel.js
\`\`\`

4. 安装 Python 依赖（必须 \`mcp<2\`，v2 已把 FastMCP 改名）：

\`\`\`powershell
& $py -m pip install --target .\vendor "mcp<2" jieba pywin32 zstandard pypdf
\`\`\`

5. 版本改为 \`0.1.20\`，\`npm pack\`。

## 4. Playwright

\`\`\`powershell
cd work\ds_playwright\intranet-browser
# 按 sources.json 下载并校验：
#   node-v24.23.0-win-x64.zip
#   playwright-mcp-offline-win-x64.zip
New-Item -ItemType Directory -Force .inputs | Out-Null
Copy-Item <node.zip> .inputs\node.zip
Copy-Item <playwright.zip> .inputs\upstream.zip
python build.py
\`\`\`

产物 \`dist\intranet-browser-win-x64-v1.0.0.zip\` 解压到 \`payload\DSH-Portable\runtime\playwright\`。

## 5. 便携化 app.asar

\`\`\`powershell
robocopy '<DSH install>' payload\DSH-Portable\app /E
node scripts\patch-portable-asar.mjs payload\DSH-Portable\app\resources\app.asar
Remove-Item 'payload\DSH-Portable\app\Uninstall DeepSeek Harness.exe' -Force
Remove-Item 'payload\DSH-Portable\app\resources\app-update.yml' -Force
\`\`\`

补丁做两件事：

1. 应用标识 \`@deepseek-ai/dsh-desktop\` → \`@deepseek-ai/dshportable\`（等长字节替换）。
2. 在 \`lib/main.js\` 顶层注入 \`DSH_DESKTOP_USER_DATA\` → \`app.setPath('userData', ...)\`（等长替换一个 JSDoc 注释块）。

## 6. 组装与打包

复制 \`plugins\`、\`skills\`、\`runtime\playwright\`、\`template\profile\`、\`setup.ps1\`、\`setup.cmd\`、\`start-dsh.cmd\`、README/VERSION/THIRD-PARTY。然后：

\`\`\`powershell
cd payload
tar.exe -a -cf ..\DSH-Portable-1.0.0-win-x64.zip DSH-Portable
Get-FileHash ..\DSH-Portable-1.0.0-win-x64.zip -Algorithm SHA256
\`\`\`

## 7. 验证

\`\`\`powershell
# 解压到干净目录（建议带空格/中文），运行：
.\setup.cmd -NoPause -NoShortcut
# 检查安装结果
Get-Content .\home\profiles\desktop\package.json
# 启动
.\start-dsh.cmd
\`\`\`

也可运行 \`scripts\verify-package.ps1\`。
