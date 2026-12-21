## AC-01
- 核对六个远端 `main` 并锁定 `sources.json`：`ds_plugin` 更新至 `f875e3888ad5a44d490478a2c87db1c3b87887e9`（`dsh-meeting-workspace` `0.4.0`），新增 `dsh_email` `992598c7744d40359694fc92a45064cbc5c68cf0`（`dsh-email-copilot` `0.2.4`，已在上游补齐 `locale/{zh,en}.json` 与 `./locale/*.json` 导出）；其余四包 `ds_aimem`（`2af9990` / `0.1.34`）、`ds_analysis`（`f43e060` / `0.1.11`）、`ds_playwright`（`f4e275a` / `0.1.12` + 扩展 `0.5.0`）、`ds_privacy`（`be71958` / `0.1.3`）与 1.1.0 摘要完全一致。
- 备份 1.1.0 产物至 `.tmp/previous-1.1.0`，从干净暂存区使用 `scripts/assemble.py` 与 `scripts/build-package.ps1` 生成 `DSH-Portable-1.2.0-rc.1-win-x64.zip`：共 `716817196` 字节、`8299` 个文件（9326 条唯一 ZIP 项，全量 CRC 校验通过），SHA-256 为 `B51EFF8029B32162DC7B390D268DA9D8D1008BB5530CDF0340C9E875B76FE942`。
- `verify-package.ps1` 返回 `RESULT PASS`：单根 `DSH-Portable/`、六个插件摘要与中英 locale、未改动官方 `app.asar`（`A9D03513...CED1`）、Web 回退脚本（`setup-web.cmd`、`start-dsh-web.cmd`、`scripts/unpack-asar.py`、`scripts/web-cli.mjs`）、九个技能、离线扩展与 ASR 资产齐备，零本地目录或 `app-unpacked/` 残留。
- 上游与门禁实测：
  - `ds_plugin` 0.4.0（`f875e38`）：`node --test` 75 通过、0 失败、1 跳过（Windows 音频端点）。
  - `dsh_email` 0.2.4（`992598c`）：`npm run methods:check` 通过，`npm test` 36 通过、0 失败。
  - `run-gates.ps1 -Only F0,L1,L4,L5 -Strict`（macOS 独立测试 venv + `TMPDIR=/private/tmp`）：6 通过、1 人工（L5）、0 失败（AIMem 核心 232 测 231 通过 1 跳过，插件 Python 66 通过，Node 32 通过 1 跳过）。
  - `test-gates.ps1` 8 个反例全部通过；`test-mcp-vendor.py` 通过路径与缺 DLL 拒绝检查（未加载 Windows 原生 DLL）；`openspec validate --all --strict --no-interactive` 3/3 通过。

## AC-02
- `scripts/e2e/mac-upgrade.py .tmp/previous-1.1.0/DSH-Portable` 在隔离 macOS DSH CLI 下完成四轮验证（1.1.0 五插件安装 → 升级至 1.2.0-rc.1 六插件 → 幂等重装 → 外部开发软链修复且保留外部源目录），会话标记、自定义 patch 与 `playwrightme.json` 均保留。

## AC-03
- `scripts/e2e/test-web-fallback.py` 在 macOS 上针对包内真实官方 `app.asar` 验证通过：
  - `unpack-asar.py` 反例（错误预期 SHA-256、损坏归档）均非零退出且不写 `.asar-sha256`、不残留 staging 目录；
  - 真实 `app.asar` 解包（21,414 文件，含 >170 字符 devtools 路径）与二次幂等跳过通过；
  - `node --expose-internals scripts/web-cli.mjs --version` 在无 `app-unpacked/runtime` 联接下直接返回 `0.3.0-rc.1`；
  - 模拟企业 EDR 静默退出（`dsh.cmd` 返回 `ExitCode=0` 且无输出）时，`setup.ps1` 自动输出诊断并切换纯 Node Web 回退模式，在隔离 `web-home/profiles/web` 离线安装全部 6 个插件并配置 `dsh-runtimes/dsh-primary-runtime`、`local-asr`、`skills` 与 `playwrightme.json`，同时原 `~/.dsh` 保持未改动；显式 `-Web` 幂等复跑通过。

## AC-04 & Windows 待测项
- GitHub Pre-release `v1.2.0-rc.1`（https://github.com/stevejoeyms/dsh_package/releases/tag/v1.2.0-rc.1）已发布，标签解析到 `a41fd7784710b0024e3f003adbace9f538352c01`，`draft=false`、`prerelease=true`。
- 远端资产核对通过（均为 `uploaded` 且字节数与 SHA-256 摘要与本地实物一致，直链 HTTP 200 可达）：
  - `DSH-Portable-1.2.0-rc.1-win-x64.zip`：`716817196` 字节，`sha256:b51eff8029b32162dc7b390d268da9d8d1008bb5530cdf0340c9e875b76fe942`
  - `SHA256SUMS.txt`：`102` 字节，`sha256:04b88ece055e977c7cb8aa60a920674e619116bab7b66710a82f259372d6c551`
- 发布后核对 `repos/stevejoeyms/dsh_package/releases/latest` 仍返回 `v1.1.0`（`draft=false`、`prerelease=false`），未影响同事默认在线安装。
- **Windows 未测项（需实机按 `docs/E2E.md` 复验）**：Windows 原生桌面安装/升级、企业受管终端（SkyGuard/Bitdefender）纯 `node.exe` Web 启动后浏览器实测（含 6 插件、AIMem `/api/aimem/admin`、Privacy Guard、会议录音与 `.m4a/.webm` 转码、邮件助手、BGE 512 维、Outlook 连续选择、Playwright 离线扩展与 Windows 在线安装器）。
