## Impact Categories
- `packaging-contract`、`cross-repo`、`recovery-concurrency`

## Implementation & Verification Matrix
- [x] 1. 上游 `dsh_email` 补齐 `package/locale/{zh,en}.json` 与导出，版本升至 `0.2.4` 并通过全部单测推送至 `main`（`992598c`）。
- [x] 2. AC-01 更新 `sources.json`、`scripts/assemble.py`、`scripts/build-package.ps1`、`scripts/verify-package.ps1`、`THIRD-PARTY.md`、`README.md`、`docs/BUILD.md`、`docs/E2E.md` 支持 6 插件与 Web 回退资产。
- [x] 3. AC-03 实现 `portable/scripts/unpack-asar.py`、`portable/scripts/web-cli.mjs`、`portable/setup-web.cmd`、`portable/start-dsh-web.cmd`，升级 `portable/setup.ps1` 与 `install.ps1`（`dsh.cmd` 探活、EDR 静默退出自动回退、`-Web` 显式模式、`.asar-sha256` 原子标记、Junction 失败复制降级）。
- [x] 4. AC-01 备份旧 `payload` 至 `.tmp/previous-1.1.0`，从干净暂存区构建 `DSH-Portable-1.2.0-rc.1-win-x64.zip`，同步外部 `VERSION.json` 与 `SHA256SUMS.txt` 并通过 `verify-package.ps1`、L4 与 `openspec validate --all --strict`。
- [x] 5. AC-01/AC-02/AC-03 执行自动化测试矩阵（`ds_plugin`、`dsh_email`、`ds_aimem` F0/L1、`test-gates.ps1`、`test-mcp-vendor.py`、`mac-upgrade.py`、`test-web-fallback.py`）。
- [ ] 6. AC-04 提交推送打包提交，创建并核对 GitHub Pre-release `v1.2.0-rc.1` 资产摘要与 `releases/latest` 仍为 `v1.1.0`，回填 `verification.md`。
- [ ] 7. AC-02/AC-03 Windows 实机验收（含企业受管终端 Web 回退、6 插件实测）。
