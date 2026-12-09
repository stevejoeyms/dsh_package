# ds_plugin / dsh-meeting-workspace 0.2.8

验证环境：Windows x64、DSH Desktop 0.2.2-rc.5、Node 24。

## 结论

插件本身能在 DSH 中加载，侧栏「会议助手」和悬浮胶囊正常出现；问题集中在**打包完整性**与**技能分发**，属于 P1。直接用 npm pack 从 plugins/meeting-workspace 打包，不能复现仓库脚本产出的最终 bundle。

## 问题 1：package.json 声明了 contracts，但插件目录里没有

**现象**

plugins/meeting-workspace/package.json 的 files 包含 contracts：

~~~json
"files": [
  "index.js",
  "host-engine.js",
  "...",
  "native",
  "cordis.patch.yml",
  "contracts"
]
~~~

但 plugins/meeting-workspace/contracts 不存在；contracts/meeting-rules.json、meeting-artifact.schema.json、glossary.txt 在仓库根目录。

**复现**

~~~powershell
cd ds_plugin\plugins\meeting-workspace
npm pack
tar -tf .\dsh-meeting-workspace-0.2.8.tgz | Select-String contracts
~~~

**根因**

仓库用 scripts/stage-meeting-bundle.mjs 在打包前把根目录 contracts 复制进 staging；插件目录本身不是自包含的。package.json 没有 prepack，也没有在 README 中把 staging 标成必需步骤。

**建议修复**

- 方案 A（推荐）：把 contracts 移进 plugins/meeting-workspace/contracts，删除根目录副本或建立单一来源。
- 方案 B：加 prepack 脚本，自动执行 staging，并断言 contracts 三个文件存在。
- CI 增加：pack 后解包检查 contracts/*、client.js 是否存在。

**验收**

~~~powershell
cd plugins\meeting-workspace
npm pack
tar -tf .\dsh-meeting-workspace-0.2.8.tgz | Select-String 'contracts/(meeting-rules|meeting-artifact|glossary)'
~~~

三个文件都应在 tgz 中。

## 问题 2：client.js 依赖 staging 拼接，直接打包可能缺 handoff helper

**现象**

scripts/stage-meeting-bundle.mjs 会把 handoff.js 拼到 client.js 前面，生成最终 client.js：

~~~js
await writeFile(join(out,'client.js'), (await readFile(join(source,'handoff.js'),'utf8'))+'\n'+(await readFile(join(source,'client.js'),'utf8')));
~~~

也就是说，仓库里的 plugins/meeting-workspace/client.js 不是最终客户端入口。

**根因**

构建步骤没有被 package.json 表达，属于“隐式构建”。使用者/CI 直接 npm pack 会得到不同的客户端代码。

**建议修复**

- 把最终 client.js 生成放进 prepack。
- 或者在 package.json 中把 client 指向一个显式的 build 入口，运行时再组合。
- 在 README 的“安装/打包”章节写清楚：不能直接 npm pack 插件目录。

**验收**

在干净 DSH profile 中安装 tgz 后，插件客户端无 import 错误，会议侧栏可打开；CI 对最终 client.js 做一次语法/导入检查。

## 问题 3：skills 不在 npm 包内，dsh plugin add 不会安装

**现象**

meeting-* 六个技能位于仓库 .dsh/skills/，不在 plugins/meeting-workspace 的 files 中。通过 dsh plugin add 安装插件后，技能目录为空；需要额外复制到 DSH_HOME/skills。

**根因**

插件包只覆盖 host/client 代码，技能是仓库级资产；安装器没有统一的 skill 安装协议。

**建议修复**

- 在包内增加 skills/，并在 README 给出安装命令（或提供 install-skills.ps1，复制前先征得同意）。
- 或推动 DSH 插件规范支持 dsh.skills 字段，由插件管理器安装。
- 增加技能版本清单（name/version/hash），便于升级与冲突检测。

**验收**

全新 DSH_HOME 中只执行 dsh plugin add + 一次技能安装，DSH_HOME/skills 下出现六个 meeting-* 目录，会话技能目录可见。

## 问题 4：许可证缺失

仓库根目录没有 LICENSE。对外分发（尤其企业内分发）需要明确许可证。建议补 MIT/Apache-2.0 或与组织法务确认。

## 问题 5：录音运行时前置条件未声明

包内有 native/WindowsRecorder.cs、recorder.ps1 等，但 npm 包/README 没有声明：

- 需要 Windows 麦克风权限；
- 是否需要 .NET/C# 编译能力；
- 是否需要特定的 Windows 音频会话/设备；
- 失败时的结构化错误码与排查路径。

建议在 README 增加“环境前置条件/故障排查”，并在插件启动时做一次 preflight（麦克风、磁盘空间、编译能力），把结果放到诊断面板。

## 分发包当前 workaround

1. 运行 scripts/stage-meeting-bundle.mjs，对 staging 目录 npm pack，确保 contracts 与最终 client.js 正确。
2. setup.ps1 把 skills/meeting-* 复制到 DSH_HOME/skills（仅当目标不存在时）。
3. 未修改插件运行时代码；真实录音/设备热切换未在本包验收。

## 给维护者的最小 PR 清单

- [ ] contracts 移入插件目录，或加 prepack + 断言
- [ ] prepack 生成最终 client.js
- [ ] 包内增加 skills/ 或提供安装脚本
- [ ] 补 LICENSE
- [ ] README 增加录音前置条件与排错
- [ ] CI 增加 pack → install → 启动冒烟

## 1.0.2 冒烟补充（2026-12-09）

在隔离 profile 安装 0.2.8 后：

- 4 个 native 测试文件共 22 个用例全过：`recorder-health` 3、`recorder-protocol` 6、`recorder-recovery` 5、`teams-monitor` 8。
- `readWave` 接受 1 秒 16 kHz/16-bit/单声道 WAV（32,000 字节 PCM），拒绝 8 kHz 和非 WAV 输入。
- 用 fake ctx 调 `apply`，注册 19 条 `/api/meeting-workspace/*` 路由（含 status/prepare/record/import/media）。
- 本机 ASR 状态为 `unprepared`（模型未下载）；没有做真实录音、设备热切换和长会测试。
- 未发现新增阻断问题；上述问题 1–5 仍是上游待办。
