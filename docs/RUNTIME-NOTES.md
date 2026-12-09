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

**没有。** 当前分发包不包含本地向量运行时。

### 包里有什么

- mcp 1.30.0（MCP v1，代码使用 mcp.server.fastmcp.FastMCP）
- python-docx 1.2.0、openpyxl 3.1.5、lxml 6.1.3、et-xmlfile 2.0.0、pypdf 6.12.2（1.0.1 起随包）
- jieba 0.42.1、pywin32 312、zstandard 0.26.0
- pydantic 2.14.4、starlette、uvicorn、httpx 等 MCP 依赖
- plugin_runtime.py、src/aimem/、locale/、文档面板文件

### 缺什么

上游 build_release.py 要求存在但仓库中未提供的 build-assets：

~~~text
dsh-plugin/build-assets/local-embed/bin/llama-server.exe
dsh-plugin/build-assets/local-embed/models/bge-small-zh-v1.5-q8_0.gguf
dsh-plugin/build-assets/site-packages/
dsh-plugin/build-assets/licenses/
~~~

分发包没有这些文件，所以：

- index.js 的 _can_embed() 为 false
- status 返回 bundled_bge: false
- embedding.status 为 disabled
- vector_index_ready 为 false
- recall 走 SQLite FTS5 + 字面匹配 + 图谱邻域，不走向量

实测 status 片段：

~~~json
{
  "plugin": {
    "bundled_bge": false,
    "recall_tool": "model_decided",
    "memory_graph_tool": "evidence_only"
  },
  "embedding": { "status": "disabled" },
  "vector_index_ready": false
}
~~~

### 影响与边界

- **不受影响**：记忆台账、原文证据、FTS5 检索、图谱、偏好快照、文档面板、Outlook 点名读取。
- **受影响**：语义相似召回（例如“意思相近但字面不同”的查询）会弱一些；memory_graph 和 recall 仍可用。
- 这不是“装坏了”，而是**可选增强未启用**。如果对外宣称“支持本地 BGE”，需要显式说明是可选资产。

### 后续补齐方式

1. 从上游获取 local-embed 资产（llama-server + GGUF），校验 SHA256。
2. 放进插件包：

~~~text
embed/bin/llama-server.exe
embed/bge-small-zh-v1.5-q8_0.gguf
~~~

3. 确保 package.json files 包含 embed。
4. 用 Harness Python 启动 llama-server.exe 做 /health 冒烟，再跑一次 status，应看到 bundled_bge: true 且 embedding.status 不再是 disabled。
5. 在 README 中写清模型许可、体积和最低内存。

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
