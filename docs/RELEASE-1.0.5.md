# DSH Portable 1.0.5

发布日期：2026-12-10。基线：DSH Desktop 0.2.2-rc.5（Windows x64）。

## 变更

- AIMEM 升级到 `@local/aimem-memory 0.1.25`：**消化模型可以在面板里选，选项直接来自 DSH 的模型目录；不再需要填 Base URL / API Key。**
  - 「LLM 消化」区的只读模型行换成下拉：首项「跟随 DSH 当前模型（provider / model）」，其余按 provider 分组列出 `ctx.llm.listProviders()` + `listModels()` 返回的模型，另有「刷新列表」。选中具体模型会把 `llm.provider` + `llm.model` 写进本机 `config.json`；选「跟随」保存时清除这两个键。
  - 宿主桥新增只读 `aimem/admin` 动作 `models`：60 s 缓存、5 s 单 provider 超时，某个 provider 目录读不到只降级该项，不阻塞面板；不启动 Python、不写配置。
  - `POST /chat` 接受可选 `model:{provider, model}` pin；格式非法回 `invalid_model`，不静默回落。跟随模式仍由宿主每次实时解析，DSH 换模型下一次消化就生效。
  - MCP 新增只读 `list_models`；`configure_llm(model="provider/model" | "dsh")` 可固定或清除 pin。`aimem/admin` 的 `saveLlm` 接受结构化 `model` 或 `null`，顶层 `provider/model/base_url/api_key` 仍是 `invalid_request`。
  - 结论证据按实际 `provider/model` 记账：换 pin 即新批次，旧批次并存；pin 指向不存在的模型时按既有 LLMError 降级，不伪造结论。
- 「初始化消化」「增量消化」提示词改为通用版本：
  - 初始化只问三件事（这次消化哪些来源、Outlook 从哪开始回填、要不要建每日任务），收到编号回答后才执行 `configure_sources` → `sync_now` → 需要时 `configure_llm` / `schedule_create`。
  - 增量直接 `sync_now(include_outlook=true)`，`busy` 重试一次，只报统计。
  - 删除客户名与上线日期、写死的回填日期、写死的 09:00、`$python -I -S -B $pluginRuntime outlook select` 这类本地并不存在的命令，以及 A/B/C 选项式问答。

## 验证

- Node：`client.test.cjs` 9 项、`aimem-llm-bridge.test.cjs` 12 项、`aimem-admin.test.cjs` 5 项（+1 条件跳过）、`index.test.mjs`，共 27 项通过；打包树 admin runner 6/6（含 pin 保存与清除）。
- Python：`test_plugin_runtime.py` 36 项、`src/aimem/tests` 208 项通过（3 跳过）。
- 打包树端到端 `e2e_llm_bridge.py`：4 次桥调用（2 次带 pin），证据标签 `llm:deepseek-account/deepseek-flash` 与 `llm:zai-coding-cn/glm-5.3` 并存，无变化重放 0 次模型调用，`config.json` 的 `llm` 键为 `allowed_sources/enabled/model/provider/timeout_s`。
- OpenSpec 变更 `aimem-model-picker-and-generic-digest-prompts` 通过 `validate --all --strict` 并归档；主规格更新「DSH Model Binding」「Owner-Only Digest Preferences」「One-Click Digest Entries」，「Guided LLM Tool」替换为「Guided LLM Tools」。

## 产物

- `DSH-Portable-1.0.5-win-x64.zip`（546,093,943 字节，8,913 个文件）
- SHA256 `094767BF911892AE1DD2A400D17DAF3DD185286CED2CB7A60827994D52B36C8B`
- 插件：meeting 0.2.8、data-expert 0.1.2、aimem 0.1.25、playwright 0.1.6。

## 升级

用 1.0.5 覆盖解压后重新运行 `setup.cmd`；已有 `home` 数据保留。只升级 AIMEM 时，退出 DSH 后：

```powershell
dsh plugin --profile desktop remove @local/aimem-memory
dsh plugin --profile desktop add '<包>\plugins\local-aimem-memory-0.1.25.tgz'
```

升级后旧的 `llm.base_url` / `llm.api_key` 会在第一次保存消化偏好时清除；若旧配置里有 `llm.provider/model`，面板会把它们显示成已选中的 pin，切回「跟随 DSH 当前模型」并保存即可清除。

## 未覆盖

真实签名账号下的模型目录与模型调用（本轮用假宿主目录与假桥验证协议和落账）、真实 Outlook 回填、无 VC++ 运行库的纯净 Windows 镜像、Playwright 扩展 Token、1.0.5 便携包实机 UI 截图。
