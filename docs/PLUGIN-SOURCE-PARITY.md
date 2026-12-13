# 装车版本与源码仓库的一致性核对

本机（`C:\Users\24029\.dsh`）里跑着的插件，和它们在 git 仓库里的源码，可能并不是同一份。
这篇记录的是 rc.10 交付时踩到的一个假象，以及以后怎么在五分钟内判定清楚。

## 1. 为什么会把「落后」误判成「丢了」

2026-12-13 排查录音设备测试误报时得到一个错误结论：「`~/.dsh` 里的插件比仓库新，那部分代码没进版本控制」。
三个现象叠在一起，看起来很像代码丢了：

1. `Desktop\meeting\workspace` 这个克隆**没有配 remote**（`git remote -v` 输出为空）；
2. 因此 `git status` 是干净的，`git log` 停在 `391eef1`，没有 stash、没有其它分支、没有第二个 worktree；
3. 装车目录里的文件比本地仓库新（仓库最后一次提交 10:46，`~/.dsh` 里的文件 16:46）。

真相是：这 19 个文件、+1223/−292 行早就在 `github.com/stevejoeyms/ds_plugin` 的 `main` 上（`468d18a`、`779931f`、`ce49a5a`），
只是本地克隆从没配过远端，也从没 fetch 过。**同名的 `git status` 干净，在有远端和没远端时含义完全不同。**

## 2. 核对顺序：先看远端，再看本地

```powershell
# 1) 这个仓库到底有没有远端、远端有哪些分支
git -C <repo> remote -v
git -C <repo> ls-remote --heads origin

# 2) 本次发布钉的是哪个 commit（构建清单，权威）
Get-Content C:\Users\24029\Desktop\dsh_package\sources.json

# 3) 比对的必须是某个 commit 的树，不是本地工作区
git -C <repo> fetch origin --prune
git -C <repo> worktree add --detach <tmp> origin/main
git diff --no-index --numstat <tmp>\package C:\Users\24029\.dsh\profiles\desktop\node_modules\<plugin>
```

比对时只保留插件实际发布的文件：仓库里的 `docs/`、`openspec/`、`scripts/`、`tests/` 本来就不进包，不能算差异。

## 3. rc.10 实测结果

| 插件 | 装车版本 | 来源 | 钉定 commit（sources.json） | 本地克隆 | 比对结论 |
| --- | --- | --- | --- | --- | --- |
| dsh-meeting-workspace | 0.3.1 | `plugins\dsh-meeting-workspace-0.3.1.tgz` | ds_plugin `ce49a5a` | `Desktop\meeting\workspace`，原在 `391eef1`（落后 4） | 对齐后逐文件一致，仅多出本次修复 |
| @local/ds-privacy | 0.1.3 | `plugins\local-ds-privacy-0.1.3.tgz` | ds_privacy `be71958` | `Desktop\meeting\ds_privacy`，原在 `047c68e`（落后 6） | 一致 |
| @local/aimem-memory | 0.1.31 | `plugins\aimem-memory-0.1.31-win-x64.tgz` | ds_aimem `e6c535b` | 本机无克隆 | 未比对（无本地副本可丢） |
| @local/data-expert | 0.1.11 | `plugins\local-data-expert-0.1.11.tgz` | ds_analysis `f43e060` | 本机无克隆 | 未比对 |
| @local/playwrightme-connection | 0.1.12 | `plugins\local-playwrightme-connection-0.1.12.tgz` | ds_playwright `8bc27cd` | 本机无克隆 | 未比对 |
| dsh-plugin-subscriptions | 0.9.17 | npm `^0.9.17` | 上游仓库 | — | 不适用 |

结论：**没有一处源码丢失**。两个有本地克隆的仓库都只是落后于远端，且都是 fast-forward（0 个本地独有提交）。

## 4. 这条经验反过来说也成立

装车目录被就地改过的时候（比如这次给 `recorder.js` 打的峰值判定修复），
**要么把改动回到仓库并重新打包，要么下次从 tgz 重装时它会被静默回退**。
两者的差别只在「有没有一个提交」——而这一次，证明「有没有」的唯一办法是看远端，不是看文件时间。

## 5. 相关提交

- `ds_plugin@f279195` fix(recorder): judge the device test on the loudest window, not the final one
  - 现象：系统声音测试听到提示音，界面仍报「未检测到声音」
  - 原因：探针只取最后一格 300 ms 遥测，提示音 1.8 s 早已响完
  - 验证：`run-tests.mjs` 49/49 通过；实测 `sysRms` 由 0 变为 0.1446（−16.8 dBFS）

