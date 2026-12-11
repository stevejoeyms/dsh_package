# DSH Portable 1.0.6

发布日期：2026-12-11。基线：DSH Desktop 0.2.2-rc.5（Windows x64）。

## 变更

- AIMEM 升级到 `@local/aimem-memory 0.1.26`：删除「自动晋级阈值」，模型抽出的事实改在同步收尾自动生效。
  - 面板、`aimem/admin`、MCP 都不再暴露阈值：`saveLlm` 只接受 `enabled`/`allowed_sources`/`model`，带 `threshold` 回 `invalid_request`；`configure_llm` 的 schema 去掉 `auto_promote_threshold`，不写配置键。
  - `Config.auto_promote_threshold` 保留默认 `0`，仅核心/CLI 使用；面板保存不覆盖配置文件里已有的值。
  - `sync()` 收尾新增 `promote_llm_candidates()`：把 `llm:*` 且 `confidence >= 0.9` 的候选置为 active；幂等、可补历史、不复活 `rejected`/`retracted`、不动规则/邮件/文档候选。`digest()` 复用同一常量 `LLM_AUTO_PROMOTE = 0.9`。
  - 行为差异：此前模型抽出的事实永远停在 `candidate`，而 `recall` 只读 active——等于“记了但查不到”；现在每次同步后 ≥0.9 的事实直接可召回。阈值调高会让规则事实永久候选的坑同时消失。
- 其余插件版本不变：meeting 0.2.8、data-expert 0.1.2、playwright 0.1.6。

## 验证

- 隔离安装：payload 内 `setup.ps1` 离线安装 4 个插件全部成功，aimem 版本 0.1.26；安装目录含 `aimem-llm-bridge.js` / `aimem-admin.js`，`plugin_runtime.py` 无 `auto_promote_threshold` 参数，`scheduler.py` 含 `promote_llm_candidates`。
- 插件测试：Node 27 项通过（+1 条件跳过）、`test_plugin_runtime` 37 项、`src/aimem/tests` 210 项通过（3 跳过）；OpenSpec 变更 `aimem-promote-llm-facts` 通过 `validate --all --strict` 并归档。
- 真模型：`deepseek-account/deepseek-flash` 抽出 3 条（0.95 / 0.95 / 0.9），一次 `sync` 后全部 active，`store.search(status="active")` 命中；0.89 / 0.5 留候选，rejected/retracted 不复活。
- ZIP：8,913 个文件；`plugins/` 内为 `local-aimem-memory-0.1.26.tgz`；`VERSION.json` 为 1.0.6；`setup.ps1` 引用 0.1.26 tgz。

## 产物

- `DSH-Portable-1.0.6-win-x64.zip`（546,996,201 字节，8,913 个文件）
- SHA256 `714EDE6C39303FD8774B51DD82202EA0D218F053AA42B14D6B3167717E4A8DA1`
- 插件：meeting 0.2.8、data-expert 0.1.2、aimem 0.1.26、playwright 0.1.6

## 升级

用 1.0.6 覆盖解压后重新运行 `setup.cmd`；已有 `home` 数据保留。只升级 AIMEM 时，退出 DSH 后：

```powershell
dsh plugin --profile desktop remove @local/aimem-memory
dsh plugin --profile desktop add '<包>\plugins\local-aimem-memory-0.1.26.tgz'
```

升级后第一次同步会把历史 `llm:*` 候选里 ≥0.9 的一并置为 active；更低的仍留候选。

## 未覆盖

1.0.6 便携包实机 UI 截图（app 与 1.0.5 相同，本轮未重复启动 GUI 冒烟）；真实 Outlook 回填；真实签名账号下的模型目录与配额/版本门控异常路径（本轮只用真实 `deepseek-account/deepseek-flash` 路由做了单次抽取）。
