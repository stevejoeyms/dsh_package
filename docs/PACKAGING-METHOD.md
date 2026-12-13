# 整体打包方法论：从源码到可分发 ZIP

> 本文仅供 1.0.x 回溯。当前版本请看 [构建说明](BUILD.md) 和 [Windows 回归手册](E2E-PLAYBOOK.md)。

记录时间：2026-12-11。适用：Windows x64 上的 DSH-Portable 整包发布（DSH Desktop 0.2.2-rc.5 + 四个插件）。

这份文档不复述逐插件步骤（那是 [BUILD.md](BUILD.md)），也不复述历史决策（那是 [PLAYBOOK.md](PLAYBOOK.md)）。它只回答一个问题：**每次要把「最新代码」变成「用户能下载的 ZIP」时，哪些动作是必须的、哪些顺序不能错、怎么证明做对了。**

## 1. 一条链，五个工件

```text
源码仓库           插件 tgz             payload 树           发布 ZIP             GitHub Release
ds_aimem  ──build──▶ xxx.tgz  ──复制──▶ DSH-Portable-1.0.x ──tar──▶ DSH-Portable-1.0.x.zip ──上传──▶ 资产 + SHA256SUMS
```

| 工件 | 由谁产生 | 谁消费 | 能不能手改 |
| --- | --- | --- | --- |
| 源码树 | 人/模型提交 | 构建脚本 | 可以，但版本号必须与包一致 |
| 插件 tgz | `build_release.py` / `npm pack` | payload 的 `plugins/` | **不能**。tgz 里是 vendor 与固定运行时，手改必然破坏哈希 |
| payload 树 | 复制已安装 DSH + 打补丁 + 放 tgz | 打包脚本、冒烟安装 | **只能整体替换**，不能只改其中某一个插件文件 |
| 发布 ZIP | `build-package.ps1`（`tar -a -cf`） | 用户、安装器 | **不能**。改一个字节哈希就变，`SHA256SUMS.txt` 立即失效 |
| Release 资产 | GitHub API 上传 | 下载者、在线安装器 | 只能整份替换，不能增量补 |

**核心规则**：下游只能由上游**重新生成**，不允许手工搬运。payload 里换了 tgz，必须重新打 ZIP；ZIP 里想改一个文件，也只能回到 payload 改完重打。这条规则一旦破，后面所有哈希核对都失去意义。

## 2. 六条不变量

| 编号 | 不变量 | 违反后的症状 |
| --- | --- | --- |
| I1 | **版本号单向流动**：源码 `__version__` → tgz 文件名 → `setup.ps1` 引用 → payload `VERSION.json` → zip 文件名 → 文档 | 「同号不同码」：面板缓存旧面板、MCP 子进程跑旧代码、文档与实物对不上 |
| I2 | **一个 payload 只放一个版本**：换版本必须删旧 tgz | 安装时按文件名挑到旧包；`required` 列表与实际不符 |
| I3 | **打包前必检清单**：`build-package.ps1` 的 `$required` + 版本号必须同批更新 | 打出缺文件或缺插件的包，直到用户装失败才发现 |
| I4 | **数字只从实测来**：字节数、文件数、SHA256 一律复制命令输出 | 文档三处数字互不一致，用户校验失败 |
| I5 | **验证分级，至少到 L2**：L0 内容清单 / L1 哈希 / L2 隔离安装 / L3 功能冒烟 | 打出一个「能解压但不能用」的包 |
| I6 | **发布物是五件套**：zip + `SHA256SUMS.txt` + `VERSION.json` + `RELEASE-x.y.z.md` + README 下载名 | 用户不知道下哪个、校验不了、升级无据 |

## 3. 构建流水线（8 步 + 判据）

| 步 | 动作 | 命令 / 位置 | 通过判据 |
| --- | --- | --- | --- |
| 0 | 冻结源码 | 干净检出；`build_release.py` 会 `assert` `__init__.py` 与 `package.json` 版本一致 | 无未提交改动；版本号两处相等 |
| 1 | 出插件 tgz | aimem：`python dsh-plugin/build_release.py --out-dir dist`；meeting：`node scripts/stage-meeting-bundle.mjs` + `npm pack`；data-expert / playwright：见 BUILD.md | 每个 tgz 有确定字节数；aimem 的 tgz 内 `src/aimem` 无 `tests/`、无 `.pyc` |
| 2 | 更新 payload | 复制 tgz 到 `plugins/`（删旧版）；改 `setup.ps1` 引用；改 `VERSION.json` | `plugins/` 下每个插件恰好一个 tgz，版本与源码一致 |
| 3 | 预检 | `build-package.ps1` 的 `$required` 自动跑 | 缺任何一项直接 throw，不生成 zip |
| 4 | 打 ZIP | `pwsh -File scripts/build-package.ps1 -PayloadDir <payload> -Version 1.0.x` | zip 出现在 payload 同级目录，名字含版本号 |
| 5 | 生成并核对哈希 | 脚本自动写 `SHA256SUMS.txt` | `Get-FileHash` 与 `SHA256SUMS.txt` 一致 |
| 5.5 | 构建后自检 | `pwsh scripts/verify-package.ps1 -ZipPath <zip> -ExpectedVersion 1.0.x` | 输出 `RESULT PASS`；有 FAIL 时进程退出码 1 |
| 6 | 隔离安装冒烟 | 解压 zip 到新目录 → `setup.cmd -NoPause -NoShortcut` | 4 个插件全部装上、版本正确、`status` 可用；装完删 `home/`、`setup.log` |
| 7 | 文档与发布 | `RELEASE-1.0.x.md`、README 下载名、TEST-REPORT、PLUGIN-ISSUES、PLAYBOOK、tag、Release | 五处数字一致；`/releases/latest` 指向新版本 |

## 4. 失败模式 → 检测手段

这些都是实际踩过的，按「症状 → 怎么在发布前发现」写：

| 症状 | 根因 | 发布前检测 |
| --- | --- | --- |
| 面板还是旧 UI、MCP 还是旧逻辑 | 同号不同码：tgz 版本没升，但代码变了 | 比对 tgz 内 `package.json`/`__init__.py` 的版本与源码；比对 payload 内文件 SHA-256 与源码 |
| 安装时装了旧插件 | payload 里新旧 tgz 共存 | `Get-ChildItem plugins/*.tgz` 每个插件只允许一个 |
| `Missing payload file: plugins\...0.1.25.tgz` | `$required` 没跟着版本改 | 步骤 3 会直接拦住（这是它存在的意义） |
| zip 解压后多一层目录 | `tar -a -cf` 在 payload 的**父目录**执行，条目带 payload 目录名 | 解压后检查顶层目录名与 `setup.cmd` 位置 |
| 文档字节数/哈希对不上 | 手抄或复制了上一次的值 | 五处交叉核对（VERSION.json / SHA256SUMS / README / TEST-REPORT / RELEASE） |
| 打包时 EPERM / 文件被占用 | 运行中的 MCP 或 DSH 进程锁住 `vendor` | 打包前停掉插件子进程；或整目录复制到临时位置再打 |
| PowerShell 5.1 发 JSON 变乱码 | 5.1 把字符串体按 ISO-8859-1 发送 | 用 `[Text.Encoding]::UTF8.GetBytes($json)` + `charset=utf-8` |
| `.ps1` 无法执行 | 执行策略限制 | `[scriptblock]::Create((Get-Content -Raw xxx.ps1))` 调用 |
| 路径过长解压失败 | Windows MAX_PATH | 用 `tar -xf` 解压，别用资源管理器 |

## 5. 可复现性：能保证什么、不能保证什么

- **能保证**：给定同一 payload 树，`build-package.ps1` 产出的 zip 内容集合一致（条目名、文件字节）。插件 tgz 由 `build_release.py` 确定性生成（固定排序、固定 mtime），可重复出同一字节。
- **不能保证**：zip 本身的字节完全一致——`tar -a` 会写入文件时间戳，payload 里文件的 mtime 每次复制都可能变。所以**发布后不要指望重建出同一个 SHA256**，必须保留产物本身。
- **因此**：每次发布都要把「环境 + 实测数字」写进 `VERSION.json` 与 `RELEASE-x.y.z.md`：DSH 版本、Node/Python 版本、zip 字节数、条目（文件）数、SHA256。1.0.6 的例子：546,996,201 B / 8,913 文件 / `714EDE6C…`。
- **VERSION.json 的自指问题**：zip 里的 `VERSION.json` 不能写自己的 SHA256（写完重打哈希就变）。现行做法是 payload 内写 `releaseSha256: "see SHA256SUMS.txt"`，只保证 `packageVersion` / `plugins` / `releaseAsset`（以及存在时的 `releaseSize`）与实物一致；仓库根的 `VERSION.json` 才记实测哈希。`verify-package.ps1` 对 64 位十六进制才做比对，看到占位符就只提示。

## 6. 现状缺口（下次可以补的）

| 编号 | 缺口 | 影响 | 最小改法 |
| --- | --- | --- | --- |
| G1 | 版本号要手改 6 处（`__init__.py`、`package.json`、`build-package.ps1` 默认值、`$required` 里的 tgz 名、payload `VERSION.json`、`setup.ps1`） | 漏一处就同号不同码 | 一个 `bump-version.ps1`：改完再做一致性断言 |
| G2 | ~~没有构建后校验脚本~~ | — | **已补**：`scripts/verify-package.ps1`（见下） |
| G3 | 文档里的数字手工同步 | 五处不一致 | 部分缓解：`verify-package.ps1` 直接打印 `entries=` / `zipBytes=` / `sha256=`，抄这三行即可 |
| G4 | Release 用 curl 手工传 | 易漏资产、易 400 | 脚本化 + 幂等（先查再传） |
| G5 | 1.0.3–1.0.5 从未上传 Release | 历史版本无法从 GitHub 下载 | 补传，或在 README 标注「仅 1.0.0–1.0.2、1.0.6+ 有 Release」 |
| G6 | 包内没有自测入口 | 用户侧无法自证 | 至少保留 `status` 冒烟说明；理想是随包含最小健康检查 |

## 7. 发布前一页检查单

1. [ ] 源码干净，两处版本号相等（`__init__.py` / `package.json`）
2. [ ] 每个插件 tgz 字节数已记录，aimem 内无 `tests/`、无 `.pyc`
3. [ ] payload `plugins/` 每个插件恰好一个 tgz，且是**新**版本
4. [ ] `setup.ps1` 引用与 payload 实物一致
5. [ ] payload `VERSION.json` 的 `version` 与 `aimem` 字段都更新
6. [ ] `build-package.ps1` 的 `$Version` 默认值与 `$required` 已改
7. [ ] 预检通过（无 `Missing payload file`）
8. [ ] zip 已生成，名字含版本号
9. [ ] `SHA256SUMS.txt` 与实测哈希一致，`verify-package.ps1` 输出 `RESULT PASS`
10. [ ] 隔离安装冒烟通过（4 插件、版本正确、`status` 正常）
11. [ ] 五处数字一致（`VERSION.json` / `SHA256SUMS.txt` / README / TEST-REPORT / RELEASE）
12. [ ] tag 与 Release 已发，`/releases/latest` 指向新版本

## 8. 构建后自检脚本

```powershell
pwsh -File scripts/verify-package.ps1 -ZipPath 'C:\dshpkg\DSH-Portable-1.0.6-win-x64.zip' -ExpectedVersion '1.0.6'
```

检查项（全部 PASS 才算过）：单一根目录、`setup.ps1` / `VERSION.json` / `app.asar` 存在、`plugins/` 恰好 4 个 tgz 且四家齐全、`packageVersion` 与期望一致、`plugins["@local/aimem-memory"]` 与 aimem tgz 文件名声一致、`releaseAsset` 与 zip 文件名一致、`setup.ps1` 引用全部 4 个 tgz、`SHA256SUMS.txt` 与实测哈希一致。附带输出 `entries` / `zipBytes` / `sha256` 三个实测值，可直接抄进文档。

> 注 1：脚本内部用 `exit 1` 表示失败，单独运行没问题；被其他脚本调用时注意它会结束当前 pwsh 进程。
>
> 注 2：若环境执行策略拦截 `.ps1`，改用 `$sb = [scriptblock]::Create((Get-Content -Raw scripts/verify-package.ps1)); & $sb -ZipPath <zip> -ExpectedVersion 1.0.x`。`build-package.ps1` 同理。

## 9. 关联文档

- [BUILD.md](BUILD.md)：逐插件的构建细节（allowlist、依赖、BGE 资产、asar 补丁）。
- [PLAYBOOK.md](PLAYBOOK.md)：决策记录、历史踩坑、测试矩阵、各版本经验。
- [TEST-REPORT.md](TEST-REPORT.md)：每次发布的实测结果与未覆盖项。
- [E2E-PLAYBOOK.md](E2E-PLAYBOOK.md)：验证分层、可执行 gate 契约（`scripts/e2e/`）、GUI 与悬浮窗做法、环境坑，以及候选包验收步骤。
- [aimem-0.1.26-review/REVIEW-BRIEF.md](aimem-0.1.26-review/REVIEW-BRIEF.md)§11：以 aimem 为例的完整落地路径（0.1.27 → 1.0.7）。
