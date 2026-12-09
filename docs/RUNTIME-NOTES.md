# 运行时与模块说明

本文回答两个最容易在二次分发时被问到的问题：

1. data-expert 用的是不是 DSH 自带 Python？第三方 module 怎么解决？
2. AIMEM 的本地向量化（BGE）有没有打进包？

## 1. data-expert：Python 与 module 解析

### Python 解释器

使用 DSH 自带的 **CPython 3.12.14**，不要求目标机安装 Python。

解析顺序（plugins/data-expert/index.js 的 defaultPythonBin）：

1. 插件配置里的 pythonBin
2. 环境变量 DSH_DATA_EXPERT_PYTHON
3. DSH_NODE_EXECUTABLE 或 process.execPath 所在目录下的
   resources/runtime/primary-runtime/dependencies/python/python.exe
4. 最后才回退到 PATH 里的 python / python3

在便携包中，第 3 步命中：

~~~text
<包>\app\resources\runtime\primary-runtime\dependencies\python\python.exe
~~~

### module 来源与解析

插件把 Python 工作目录和 **PYTHONPATH** 都指向插件自身目录：

~~~text
cwd = <包>\home\profiles\desktop\node_modules\@local\data-expert
PYTHONPATH = <plugin>\vendor;<plugin>;<原有 PYTHONPATH>
~~~

执行的是：

~~~text
python -m ba_da_engine.cli <command> ...
~~~

因此：

| module | 来源 | 版本（实测） |
| --- | --- | --- |
| ba_da_engine | 插件包内 ba_da_engine/ | 随 ds_analysis |
| pandas | DSH 自带 Python 的 site-packages | 3.0.1 |
| numpy | DSH 自带 Python | 2.3.5 |
| openpyxl | DSH 自带 Python | 3.1.5 |
| python-pptx / Pillow | DSH 自带 Python | 随 DSH |
| PyYAML | 插件 vendor/ | 6.0.4 |
| chardet | 插件 vendor/ | 7.7.0 |
| docxtpl | 插件 vendor/ | 0.20.2 |
| Jinja2 / MarkupSafe | 插件 vendor/ | 3.1.6 / 3.0.4 |
| python-docx | 插件 vendor/（覆盖 Harness 版本） | 1.2.0 |
| lxml | 插件 vendor/（覆盖 Harness 版本） | 6.2.1 |
| typing_extensions | 插件 vendor/ | 4.16.0 |
| pywin32 | 插件 vendor/ | 312 |

验证命令（已执行）：

~~~powershell
$py = '<包>\app\resources\runtime\primary-runtime\dependencies\python\python.exe'
$plugin = '<包>\home\profiles\desktop\node_modules\@local\data-expert'
$env:PYTHONPATH = "$plugin\vendor;$plugin"
& $py -m ba_da_engine.cli list-ops
~~~

输出 ok: true 和 8 个算子（M01–M08）。

### 兼容性结论

- 所有 vendor wheel 都是 **cp312 / win_amd64**，与 Harness Python 3.12 匹配。
- 运行时不需要 pip、不需要联网、不需要系统 Python。
- vendor 在 PYTHONPATH 中排在 Harness site-packages 前面，所以 lxml、python-docx 使用 vendor 版本；两者都是 3.12 兼容版本。
- 若未来 Harness Python 升级到 3.13，需要重新下载 cp313 wheel 并重打插件包。

### 没打包的可选 module

1.0.1 起 pywin32 已随包；以下仍未打包，engine 有回退：

| module | 用途 | 当前行为 |
| --- | --- | --- |
| pyarrow | Parquet 中间层 | 不打包；回退 CSV + meta |
| matplotlib | 原生静态图 | 不打包；回退零依赖离线 SVG |

需要“全量 parity”时，用 Harness Python 执行：

~~~powershell
& $py -m pip install --target .\vendor pyarrow matplotlib
~~~

然后重新 npm pack。注意 pywin32 的 DLL 布局需要额外验证；1.0.1 已单独加入 pywin32，pyarrow/matplotlib 仍未打包。

## 2. AIMEM：本地 BGE 向量有没有打包？

**1.0.2 起已打包。** 插件包内含 CPU 版 `llama-server`、DLL、512 维 BGE GGUF 模型和许可/来源文件，因此干净安装后语义召回默认可用，不需要用户另外下载模型或安装 Python 包。

### 包内资产

~~~text
embed/bin/llama-server.exe          10 KB 启动器
embed/bin/llama-server-impl.dll     10.2 MB 服务实现
embed/bin/llama-common.dll          8.9 MB
embed/bin/llama.dll                 4.3 MB
embed/bin/ggml.dll、ggml-base.dll、ggml-cpu-x64.dll
embed/bin/mtmd.dll、libomp.dll
embed/bin/msvcp140.dll、vcruntime140.dll、vcruntime140_1.dll
embed/bge-small-zh-v1.5-q8_0.gguf   26,472,640 字节
licenses/PROVENANCE.md 及 MIT/LLVM/Microsoft 许可文本
~~~

- llama.cpp：b13099（commit 666841044），官方 Windows x64 CPU 构建；压缩包 SHA256 `E660D64F19C5F6A4F777CE311823524A99AC642BD4C34C181C805DDEE9DD7C4E`，MIT。
- 模型：`BAAI/bge-small-zh-v1.5` 的 GGUF 转换（CompendiumLabs，revision `5bf683e6a1bd454bbb60ba051088c50731d63fcb`），BERT 架构，512 维 CLS pooling，MIT；文件 SHA256 `5A88D266870FBD27C6F329DF60DE80E2D4CF3BBD5E6F080BD5C1B2E5ABB12039`。
- Microsoft VC++ 2015-2022 x64 运行库 14.50.35719.0，按 Microsoft 可再分发条款随包，避免目标机未装 VC++ Redistributable 时启动失败。
- 以上文件的逐项 SHA256 与来源 URL 在插件 `licenses/PROVENANCE.md`。

### 运行时行为

- `_can_embed()` 为 true；`status.plugin.bundled_bge` 为 `true`。
- 向量化时由 `embedding_runtime.py` 启动仅绑定 `127.0.0.1` 的临时 `llama-server`，使用随机端口，结束后终止；模型查询走 `/v1/embeddings`，不经过系统代理。
- `sync_now()` 回执的 `embedding.status` 为 `ok`，`vector_index_ready` 为 `true`。
- `recall` 的融合排序包含向量一路；实测证据 `match` 为 `semantic`（不再只靠 FTS/字面/图谱）。

### 1.0.2 实测记录

在干净解压目录运行 `setup.ps1` 离线安装后：

- `status` 返回 `bundled_bge: true`；
- `remember` 后 `memory_embedding` 写入 1 行 512 维向量；
- `recall("客户C合同评审是什么时候？")` 命中 `match: semantic`，score 约 0.70；
- `sync_now()` 返回 `embedding.status: ok`、`vector_index_ready: true`；
- 退出后无残留 `llama-server.exe`。

### 体积与边界

- 插件 tgz 从约 49 MB 增至约 77 MB，最终 ZIP 约 544 MB；解压后 `embed` 约 56 MB。
- 只验证了 Windows x64 + Harness Python 3.12；未在无 VC++ 运行库的全新 Windows 镜像上实测（已随包运行库，理论上不依赖系统安装）。
- GGUF 为 q8_0 量化，CPU 推理；极低内存机器上首次向量化可能比 FTS 慢，失败时仍按原设计静默回退 FTS/图谱。

## 3. Playwright 运行时

- Node 24.23.0 与 Playwright MCP 0.0.85 放在 runtime/playwright/。
- setup.ps1 写入 home/playwrightme.json：

~~~json
{
  "node": "<包>\\runtime\\playwright\\node\\node.exe",
  "cli": "<包>\\runtime\\playwright\\vendor\\node_modules\\@playwright\\mcp\\cli.js"
}
~~~

- 插件只读取这个 descriptor；没有它时只打一条 warn 并保持空闲。
- 扩展 Token 不随包分发；用户在「浏览器连接」里本机填写。
