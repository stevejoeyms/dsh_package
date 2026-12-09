# DSH Portable 1.0.2

Windows x64 免安装包：DeepSeek Harness Desktop 0.2.2-rc.5 + 4 个插件，解压后运行一次 `setup.cmd` 即可。

## 1.0.2 新增

- **AIMEM 本地 BGE 已随包**：llama.cpp b13099 CPU `llama-server` + `bge-small-zh-v1.5-q8_0.gguf`（512 维，CLS pooling）+ 所需 DLL/VC++ 运行库 + 许可证与来源记录。
- AIMEM 升级到 `0.1.22`。干净安装后 `status.bundled_bge=true`，`sync_now().embedding.status=ok`，`vector_index_ready=true`；`recall` 实测命中 `match=semantic`。
- 语义向量服务只绑定 `127.0.0.1`，临时启动、用完退出；不需要联网下载模型或额外安装 Python 包。

## 版本

- DSH Desktop：0.2.2-rc.5
- dsh-meeting-workspace：0.2.8
- @local/data-expert：0.1.2
- @local/aimem-memory：0.1.22
- @local/playwrightme-connection：0.1.6

## 文件

- `DSH-Portable-1.0.2-win-x64.zip`
- 大小：543,708,660 字节
- SHA256：`4287E9FCC6A2713CDFC64978E47ED1B9E3703E4D30C54B030F8E88F5D7E19AA6`
- 校验文件：`SHA256SUMS.txt`

## 安装

1. 下载 ZIP 与 `SHA256SUMS.txt`，核对 SHA256。
2. 解压到可写目录（可含空格/中文）。
3. 双击 `setup.cmd`，离线安装 4 个插件、技能和 Playwright 配置。
4. 双击 `start-dsh.cmd`，按向导配置账号/模型。

## 已知限制

- 未在无 VC++ 运行库的全新 Windows 镜像上回归（包内已带运行库）。
- 未覆盖真实模型对话全链路、会议真机录音、Playwright 扩展 Token 连接真实浏览器/内网 SSO。
- data-expert 的可选 `pyarrow`/`matplotlib` 未打包，engine 有回退。
- 插件为第三方代码，对外分发前请自行复核许可证；`ds_playwright` 上游声明 UNLICENSED。

## 验证

在 Windows 11 x64 上完成：干净解压 → `setup.ps1 -NoPause -NoShortcut` → 4 插件安装成功；AIMEM BGE 的 `/health`、512 维 `/v1/embeddings`、`remember`、`recall(match=semantic)`、`sync_now(vector_index_ready=true)` 均通过。详见仓库 `docs/TEST-REPORT.md` 与 `docs/RUNTIME-NOTES.md`。
