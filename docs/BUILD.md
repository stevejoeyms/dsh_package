# 构建说明

本发行包由“已安装的 DSH Desktop + 插件源码 + 固定运行时”拼装而成。以下命令在 Windows x64、PowerShell 5.1+、Node 24、Python 3.12 下验证。

> 补丁脚本针对 **DSH Desktop 0.2.2-rc.5**（app.asar 固定偏移与文件长度）。升级 DSH 后必须重新核对偏移，不能直接复用。
>
> 本文只讲“怎么做”；为什么这样做、每步的判据、发布前检查单见 [PACKAGING-METHOD.md](PACKAGING-METHOD.md)。

## 0. 目录约定

```text
work/
  ds_plugin/  ds_analysis/  ds_aimem/  ds_playwright/
  artifacts/                 # 生成的插件 tgz
payload/
  DSH-Portable/              # 最终载荷
```

## 1. 会议插件

```powershell
cd work\ds_plugin
node scripts/stage-meeting-bundle.mjs
$staged = (Get-ChildItem .gate -Directory -Filter 'meeting-bundle-*' | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
cd $staged
npm pack --pack-destination ..\..\artifacts
```

产物：`dsh-meeting-workspace-0.2.8.tgz`（含 `contracts` 与 `native`）。

## 2. data-expert

1. 复制 `ds_analysis\plugins\data-expert`，并把 `ba_da_engine`、`contracts`、`domain_packs`、`.dsh\skills` 一起放进包。
2. 修正 `cordis.patch.yml`（DSH 0.2.2-rc.5 要求顶层数组）：

```yaml
- insert:
    - id: data-expert
      name: '@local/data-expert'
      config: {}
```

3. 修正 `index.js`：
   - 默认工作目录改为插件自身目录；
   - 默认 Python 改为 Harness 自带 `resources\runtime\primary-runtime\dependencies\python\python.exe`；
   - 工具注册由旧 `handler` 改为 `execute`，并新增：

```js
output: {
  schema: { type: "object" },
  render: (_args, value) => [{ type: "text", text: JSON.stringify(value, null, 2) }]
}
```

   - 子进程环境加 `PYTHONPATH=<plugin>\vendor;<plugin>`。

4. 安装 Python 依赖到 `vendor`：

```powershell
$py = 'C:\Program Files\...\resources\runtime\primary-runtime\dependencies\python\python.exe'
& $py -m pip install --target .\vendor PyYAML chardet docxtpl pywin32
```

5. 版本改为 `0.1.2`，`files` 增加 `ba_da_engine`、`contracts`、`domain_packs`、`vendor`、`skills`，然后 `npm pack`。

## 3. aimem

1. 复制 `ds_aimem\dsh-plugin` 的包文件、`docs` 不需要、`src\aimem` 需要。
2. 0.1.23 起不再有文档面板：不要生成 `client.document-panel.js`，也不要带 `document-panel-host.js` / `document-panel.cjs`。0.1.24 起必须带 `aimem-llm-bridge.js`（宿主模型桥），漏了它面板的模型下拉会显示“没有可读的模型目录”。0.1.25 起该文件还负责 `GET /models`（目录来自 `ctx.llm`）与 `/chat` 的 `model` pin。
3. `package.json` 的 `files` 必须含 `aimem-admin.js`（面板 RPC），并移除上面三个旧文件。`build_release.py` 的 allowlist 同步改为：

```text
package.json index.js client.cjs aimem-admin.js aimem-llm-bridge.js plugin_runtime.py sync_receipt.py embedding_runtime.py cordis.patch.yml icon.svg README.md
```

4. 安装 Python 依赖（必须 `mcp<2`，v2 已把 FastMCP 改名）：

```powershell
& $py -m pip install --target .\vendor "mcp<2" jieba pywin32 zstandard pypdf python-docx==1.2.0 openpyxl==3.1.5 lxml==6.1.3 et-xmlfile==2.0.0 pypdf==6.12.2
```

5. 加入本地 BGE 资产（1.0.2 起）：

```powershell
# llama.cpp CPU 构建（b13099，25,644,791 字节）
curl.exe -L --fail -o llama-b13099-bin-win-cpu-x64.zip `
  https://github.com/ggml-org/llama.cpp/releases/download/b13099/llama-b13099-bin-win-cpu-x64.zip
# SHA256 E660D64F19C5F6A4F777CE311823524A99AC642BD4C34C181C805DDEE9DD7C4E

# BGE GGUF（26,472,640 字节）
curl.exe -L --fail -o bge-small-zh-v1.5-q8_0.gguf `
  "https://huggingface.co/CompendiumLabs/bge-small-zh-v1.5-gguf/resolve/main/bge-small-zh-v1.5-q8_0.gguf?download=true"
# SHA256 5A88D266870FBD27C6F329DF60DE80E2D4CF3BBD5E6F080BD5C1B2E5ABB12039

New-Item -ItemType Directory -Force embed/bin | Out-Null
# 最小可运行集（b13099 是启动器 + impl DLL 结构，缺一不可）
Copy-Item llama-server.exe,llama-server-impl.dll,llama-common.dll,llama.dll, `
  ggml.dll,ggml-base.dll,ggml-cpu-x64.dll,mtmd.dll,libomp.dll embed/bin
# VC++ 运行库（从已装 Redistributable 的机器 System32 取；或从 vc_redist.x64.exe 提取）
Copy-Item C:/Windows/System32/msvcp140.dll,C:/Windows/System32/vcruntime140.dll, `
  C:/Windows/System32/vcruntime140_1.dll embed/bin
Copy-Item bge-small-zh-v1.5-q8_0.gguf embed/
```

   把 `licenses/PROVENANCE.md`、`LICENSE-LLAMA.CPP.txt`、`LICENSE-BGE.txt`、`LICENSE-MSVC-RUNTIME.txt`、`LLVM-OpenMP-LICENSE.txt` 一并放入；`package.json` 的 `files` 必须含 `embed` 和 `licenses`。

6. 版本改为 `0.1.26`（同时改 `src/aimem/__init__.py` 的 `__version__`），`npm pack` 后用 Harness Python 冒烟：

```powershell
# status.bundled_bge 应为 true；sync_now 的 vector_index_ready 应为 true
& $py -I -S -B plugin_runtime.py status
# 另测 /health 200 和 /v1/embeddings 返回 512 维
```

## 4. Playwright

```powershell
cd work\ds_playwright\intranet-browser
# 按 sources.json 下载并校验：
#   node-v24.23.0-win-x64.zip
#   playwright-mcp-offline-win-x64.zip
New-Item -ItemType Directory -Force .inputs | Out-Null
Copy-Item <node.zip> .inputs\node.zip
Copy-Item <playwright.zip> .inputs\upstream.zip
python build.py
```

产物 `dist\intranet-browser-win-x64-v1.0.0.zip` 解压到 `payload\DSH-Portable\runtime\playwright`。

## 5. 便携化 app.asar

```powershell
robocopy '<DSH install>' payload\DSH-Portable\app /E
node scripts\patch-portable-asar.mjs payload\DSH-Portable\app\resources\app.asar
Remove-Item 'payload\DSH-Portable\app\Uninstall DeepSeek Harness.exe' -Force
Remove-Item 'payload\DSH-Portable\app\resources\app-update.yml' -Force
```

补丁做两件事：

1. 应用标识 `@deepseek-ai/dsh-desktop` → `@deepseek-ai/dshportable`（等长字节替换）。
2. 在 `lib/main.js` 顶层注入 `DSH_DESKTOP_USER_DATA` → `app.setPath('userData', ...)`（等长替换一个 JSDoc 注释块）。

## 6. 组装与打包

复制 `plugins`、`skills`、`runtime\playwright`、`template\profile`、`setup.ps1`、`setup.cmd`、`start-dsh.cmd`、README/VERSION/THIRD-PARTY。然后：

```powershell
cd payload
tar.exe -a -cf ..\DSH-Portable-1.0.2-win-x64.zip DSH-Portable
Get-FileHash ..\DSH-Portable-1.0.2-win-x64.zip -Algorithm SHA256
```

## 7. 验证

```powershell
# 解压到干净目录（建议带空格/中文），运行：
.\setup.cmd -NoPause -NoShortcut
# 检查安装结果
Get-Content .\home\profiles\desktop\package.json
# 启动
.\start-dsh.cmd
```

也可运行 `scripts\verify-package.ps1`。