# DSH Portable 打包与发布交接

从本仓库 `main` 开始。在 [构建说明](BUILD.md) 准备环境和输入，在本页确定发布范围、验收和交付方式。[1.1.0 的 OpenSpec 验证记录](../openspec/changes/release-windows-110/verification.md) 可用作证据模板。

```text
远端源码与固定资产 → sources.json → 干净 payload → ZIP + 校验文件
                                     → 自动验收 + Windows 实测
                                     → GitHub 草稿核对 → 发布 → 下载核对
```

## 1. 确定本次发布范围

- 确认目标是整包还是单个插件，以及是候选版、正式版还是仅交付文件。仅当明确要求覆盖默认分发时才设为 Latest。默认 `install.ps1` 使用 GitHub `releases/latest`，正式设为 Latest 会影响同事的下一次在线安装。
- 走现有 OpenSpec 流程。写清输入版本、数据续接、包内清单和测试范围。交付时在本次变更的 `verification.md` 逐项记录证据、失败和未测项。
- 需要修插件时先在原始仓库修复、测试、提交。新版本使用新标签与文件名。已发布的 ZIP 和摘要作为回退工件保留。

## 2. 锁定输入，构建全新产物

| 输入 | 以什么为准 |
| --- | --- |
| 桌面端 | 官方 Windows x64 发布源，安装器的 SHA-512 与解出的 runtime 版本、架构匹配 |
| 八个插件 | `ds_plugin`（会议）、`ds_aimem`、`ds_analysis`、`ds_playwright`、`ds_privacy`、`dsh_email`、`dsh-jira`、`dsh-ppt` 的远端 `main` 提交。明确指定其他来源时记录理由 |
| Chrome / Edge 扩展 | `ds_playwright` 的独立扩展 Release ZIP，锁版本与 SHA-256，和 DSH 连接插件分别核对 |
| 离线依赖 | 已锁定的 1.0.6 基线所提供的 Windows 依赖与部分技能，SenseVoice 独立模型资产，以及 AIMem 源码中的 BGE 权重。升级依赖时重新核对匹配关系与许可证 |

1. 在 [构建说明](BUILD.md) 的各仓库路径执行 `git -C .tmp/<repo> fetch origin main`，用 `git -C .tmp/<repo> rev-parse FETCH_HEAD` 核对完整 SHA，把同一批输入记入 [sources.json](../sources.json)。已有缓存时先核对远端地址。软件的版本号从锁定源码和打出的 tgz 读取。
2. 把上一轮产物移到单独目录，保留原 ZIP 和测试证据。在干净暂存区运行 [组装与压缩命令](BUILD.md#组装和验收)。组装脚本通过 `git archive` 取锁定提交。安装目录里的临时补丁应先回到上游，随后重建。
3. 核对 ZIP 仅有一个 `DSH-Portable/` 根目录。包含八个 tgz，每个插件一个版本，还有独立浏览器扩展、当前清单要求的技能和离线模型。排查缓存、旧版本 tgz、旧 ZIP、安装器和个人数据。查摘要也查包内关键文件与上游来源，尤其是安装页改了但插件版本看起来相同的情况。
4. 将 `payload/VERSION.json` 与 `payload/SHA256SUMS.txt` 同步到仓库根目录。ZIP 内的清单记录输入提交和插件摘要，ZIP 自身的摘要与大小由压缩后生成的外部文件记录。压缩时间戳可能变化，验证、发布及回退都使用同一份已验过的 ZIP。

## 3. 验收并留下证据

| 范围 | 执行和判据 |
| --- | --- |
| 规范与 ZIP | `openspec validate --all --strict --no-interactive`，构建后校验脚本输出 `RESULT PASS`，再运行 L4 交叉验证仓库清单、ZIP 和摘要文件 |
| 源码和工具 | 运行本次有变更的插件的上游测试。AIMem 运行 F0/L1，使用检出到锁定提交的干净测试仓库。运行 gate 的反例测试，检查坏包、错版本等能导致失败 |
| 升级与重装 | 在 Mac 可用 `scripts/e2e/mac-upgrade.py` 验证真实 Mac CLI 下的隔离升级、重装和会话配置保留。使用可信的上一版解压目录 |
| Windows 实机 | 在隔离账号按 [验收清单](E2E.md) 跑干净离线安装、重装、原版用户历史续接、Outlook、实际 BGE、录音、浏览器和隐私路径。AIMem 的 Windows L2/L3 检查包内 MCP 与 BGE。默认安装入口另测下载、校验和安装 |

```sh
pwsh -NoProfile -File scripts/e2e/test-gates.ps1
pwsh -NoProfile -File scripts/e2e/run-gates.ps1 -Only L4 -Strict -Receipt payload/zip-check.json
```

在配置好源码测试依赖的 Mac 上，F0/L1 通过 `-Python` 和 `-Node` 指定本机解释器。Windows 包内解释器路径是 runner 的默认值。完整命令及 Windows 实机分层见 [E2E 手册](E2E-PLAYBOOK.md)。Windows 上运行 [实机清单](E2E.md) 时，优先用显式标签测试候选安装器（`-Version v<版本>`），用隔离账号和新目录。正式发布后再用默认参数核对 Latest 的在线路径。

回执中的 MANUAL、SKIP 和未执行项都应写明。记录发布 ZIP 的大小、文件数、SHA-256，注明具体测试环境及所用输入。Mac CLI 结果和模拟 COM、设备等验证单独记录。Windows 实机证据缺失且计划发布正式版时，明确说明缺口并取得发布确认。结构检查、来源或摘要不符时先修复再重跑。

## 4. 上传、核对和分发

1. 打包前更新包内也会复制的 README 和 Windows 验收清单中的版本与链接。最终复核 GitHub README 下载入口、仓库 `VERSION.json` / `SHA256SUMS.txt`、ZIP 资产名和发布说明一致。候选版保留默认正式版下载入口；发布说明列出候选测试地址和未测项。
2. 提交并推送要打标签的打包提交，核对该提交与实物一致。准备发布说明，包含改动、安装及旧对话续接、Windows 验证状态、下载与摘要。确认标签尚未发出，再以该提交创建草稿。
3. 在草稿核对两件资产均为 `uploaded`，名称、字节数和 SHA-256 分别与本地实物一致。若 API 未给摘要，重新下载草稿资产并实测比对。独立扩展已在整包内，完整套件只上传一个 Windows ZIP 和对应的校验文件。
4. 按确认的发布方式选择一条。候选版用 `--draft=false --prerelease --latest=false`。明确批准成为默认版时用 `--draft=false --prerelease=false --latest`。发布后确认标签解析到打包提交，README 的直链和校验文件可下载，`releases/latest` 返回预期正式版本。若有异常，记录影响并按授权处理分发指向。

以下命令在仓库根目录使用，先设置本次实际标签、已推送的完整 SHA、发布说明文件路径。

```sh
repo=stevejoeyms/dsh_package
# release_tag、release_commit、release_notes 由本次发布确认
: "${release_tag:?填写标签}" "${release_commit:?填写提交}" "${release_notes:?填写发布说明路径}"
zip="payload/DSH-Portable-${release_tag#v}-win-x64.zip"
gh release create "$release_tag" "$zip" payload/SHA256SUMS.txt \
  -R "$repo" --draft --target "$release_commit" --title "DSH Portable ${release_tag#v}" \
  --notes-file "$release_notes"
release_id=$(gh release view "$release_tag" -R "$repo" --json databaseId --jq .databaseId)
gh api "repos/$repo/releases/$release_id" --jq '{draft,prerelease,assets:[.assets[]|{name,size,state,digest}]}'
shasum -a 256 "$zip" payload/SHA256SUMS.txt
# 发布后执行
gh api "repos/$repo/releases/latest" --jq '{tag_name,draft,prerelease}'
```

最后把发布地址、已核对的资产和测试缺口写回本次 OpenSpec 验证记录。给交付方提供 ZIP 和校验文件的直达链接。

## 5. 快速排查

| 症状 | 优先检查 |
| --- | --- |
| 代码已合并，安装后界面还是旧的 | 对比远端提交、`sources.json`、tgz 内的版本和客户端文件、实际安装路径。检查同号不同码、浏览器扩展版本、错误的开发链接或仍在运行的桌面实例。参考 [源码一致性案例](PLUGIN-SOURCE-PARITY.md) |
| 一份包里有多个版本 | 从空的暂存区全量重建，核对清单与八个归档。避免复用上次安装或解压后的目录 |
| 升级后找不到旧对话 | 检查官方应用身份、同一 Windows 账号、`DSH_HOME` 和默认 `%USERPROFILE%\.dsh`。1.0.x 独立测试包内的 `home` 需要保留原目录查看 |
| 模型文件在包里，但本机功能失败 | 分开验证文件完整性和真实加载。在 Windows 验证 Python 架构、DLL 路径及加载，确认 BGE 请求与 SenseVoice 离线转写成功 |
| 镜像或本机依赖看似可用，构建仍报摘要错 | 检查文件名、版本、来源及实际摘要。依赖升级要显式更新锁定输入和对应兼容性证据 |
| 官方桌面版本升级后插件面板消失 | 核对包里的 `client.js`、客户端导出和中英文本，再验证真实桌面宿主。安装页描述应说明使用场景 |
| ZIP 解压失败或路径太长 | 用 `tar.exe -xf` 解压到可写的短路径，另测中文与空格路径 |
| README 能下载，在线安装器却拿旧版 | 检查 README 的固定链接与 API 的 Latest 分别指向什么版本，确认该正式版上传了 ZIP 与 SHA256SUMS.txt |

旧版构建过程与取舍见 [1.0 构建记录](BUILD-1.0.md) 和 [历史经验](PLAYBOOK.md)。
