# DSH Portable 1.0.4

发布日期：2026-12-10。基线：DSH Desktop 0.2.2-rc.5（Windows x64）。

## 变更

- AIMEM 升级到 `@local/aimem-memory 0.1.24`：**消化用的模型改为跟随 DSH 当前选择，不再单独配置。**
  - 面板「LLM 消化」区删掉 provider、模型、Base URL、API Key 四个输入，改成只读一行「模型（跟随 DSH，不单独配置）：`provider / model`」；保留启用开关、自动晋级阈值、只允许 DSH 会话外发。
  - 所有模型调用改由宿主完成：插件在 127.0.0.1 起一个带随机 token 的桥，Python 侧 `llm.chat` 把消息转给宿主的 `ctx.llm`，由 DSH 负责路由、鉴权、重试与配额。每次调用实时读 `agentDefaultModel.currentSelection()`，换模型只改 DSH 设置。
  - 由此修掉原方案在默认 `deepseek-account`（OAuth 账号态，`x-dsh-auth-token` + 动态模型目录）上根本走不通的问题：aimem 不再需要 provider、端点或密钥。
  - `config.json` 不再保存 `llm.provider/model/base_url/api_key`；保存偏好时会清除历史字段。`aimem/admin` 只接受 `enabled`/`allowed_sources`/`threshold`，带模型字段一律 `invalid_request`。
  - MCP `configure_llm` 取消 provider/model 参数；`sync_now` 取消 per-call 覆盖参数。结论证据按 `provider/model` 记账，换模型即新批次。
- 桥不可用（老宿主或缺 `ctx.llm`）时如实降级：`llm.status=disabled` 并带机器码，规则管道与本地向量照常，不伪造结论。

## 验证

- Node：`client.test.cjs` + `aimem-admin.test.cjs` + `aimem-llm-bridge.test.cjs` + `index.test.mjs` 共 18 项通过；打包树 admin runner 4/4。
- Python：`test_plugin_runtime.py` 30 项、`src/aimem/tests` 208 项通过（3 跳过）。
- 打包树端到端 `e2e_llm_bridge.py`：打包运行时 → 假桥（`/status` + `/chat`，bearer token）→ 台账；两类提示词各一次调用，证据模型标签 `llm:deepseek-account/deepseek-flash`，二次同步 0 次模型调用，`config.json` 只剩消化偏好。
- OpenSpec 变更 `aimem-dsh-model-binding` 通过 `validate --all --strict` 并归档，主规格新增「DSH Model Binding」「Owner-Only Digest Preferences」。

## 产物

- `DSH-Portable-1.0.4-win-x64.zip`（545,137,863 字节，8,913 个文件）
- SHA256 `BC013379FCDA223457106E713AF7CDF2DDD6539F2CBC175E5E2DD5113D18787A`
- 插件：meeting 0.2.8、data-expert 0.1.2、aimem 0.1.24、playwright 0.1.6。

## 升级

用 1.0.4 覆盖解压后重新运行 `setup.cmd`；已有 `home` 数据保留。只升级 AIMEM 时，退出 DSH 后：

```powershell
dsh plugin --profile desktop remove @local/aimem-memory
dsh plugin --profile desktop add '<包>\plugins\local-aimem-memory-0.1.24.tgz'
```

升级后旧 `config.json` 里的 `llm.provider/model/base_url/api_key` 会在第一次保存消化偏好时被清除；不需要手工迁移。

## 未覆盖

真实 Outlook 回填、真实账号会话下的模型调用费用、无 VC++ 运行库的纯净 Windows 镜像、Playwright 扩展 Token。
