# ds_playwright / @local/playwrightme-connection 0.1.6

验证环境：Windows x64、DSH Desktop 0.2.2-rc.5、内置 Node 24.23.0 + Playwright MCP 0.0.85。

## 结论

P1。插件本身很小、能加载；问题是**它不携带运行时**，只依赖一个外部 descriptor；没有运行时只打 warn 并保持空闲，用户看到“浏览器连接”面板却不知道为什么不能用。另一个风险是许可证为 UNLICENSED。

## 问题 1：插件不携带 Node/Playwright MCP，只读 playwrightme.json

**现象**

插件 lib/index.js 的 readRuntime() 只认以下位置：

~~~text
%PLAYWRIGHTME_RUNTIME%
$DSH_HOME/playwrightme.json
%USERPROFILE%/.dsh/playwrightme.json
~~~

descriptor 必须包含真实存在的 node 与 cli 绝对路径：

~~~json
{ "node": "<path>\\node.exe", "cli": "<path>\\node_modules\\@playwright\\mcp\\cli.js" }
~~~

没有 descriptor 时：

~~~js
ctx.logger?.warn?.('playwrightme: runtime not found; run the intranet kit Setup or set PLAYWRIGHTME_RUNTIME.');
return;
~~~

插件不注册 MCP，但侧栏入口仍在，用户只会看到空面板。

**根因**

插件与运行时被拆成两个制品；插件包没有声明运行时依赖、版本或安装方式，也没有把“未配置”状态暴露到 UI。

**建议修复**

- 插件包附带运行时，或提供带哈希/版本的安装器（可参考 team-edition/Install-Team.ps1）。
- 在侧栏/设置页显示“运行时未安装/版本不匹配”，并提供一键安装或明确路径。
- 在 README 把 descriptor 作为安装必需步骤，而不是可选提示。

**分发包当前做法**

随包携带 runtime/playwright（Node + MCP），setup.ps1 写入 descriptor；已实测 cli.js --help 正常，侧栏入口出现。

## 问题 2：playwrightme.json 使用绝对路径，移动目录即失效

**现象**

descriptor 里的 node/cli 是绝对路径。用户把便携包移动到另一个目录后，路径失效，插件回到“runtime not found”。

**建议修复**

- 每次启动时重新解析：优先相对插件/包根目录，或从环境变量读取；
- descriptor 只存版本/标记，路径由插件在运行时计算；
- 或在启动器里检测并重写 descriptor。

**分发包当前 workaround**

setup 在安装时写入绝对路径；移动后需要重跑 setup（已在 README 说明）。这是可接受的临时方案，但不如运行时解析稳。

## 问题 3：运行时版本没有清单/校验

**现象**

插件不检查 node/Playwright MCP 版本，也不校验 cli.js 哈希；不同 team-edition 包可能带不同版本，行为漂移。

**建议修复**

- 运行时 zip 带 manifest（nodeVersion、playwrightMcpVersion、sha256）。
- 插件启动时读取 manifest，不匹配则报明确错误。
- 在设置页显示当前运行时版本。

## 问题 4：Token/扩展没有预检，失败发生在工具调用时

**现象**

扩展模式需要 Microsoft Playwright 扩展 Token。插件注册 MCP 时只校验 runtime，不校验 Token/扩展是否存在；用户保存空 Token 也能“连接”，直到调用工具才失败。

**建议修复**

- 保存/切换浏览器时做一次预检：Token 非空、格式合法、扩展可连。
- 提供“测试连接”按钮，把结果写入面板状态。
- 错误信息区分：未装扩展、Token 无效、Edge 未启动、SSO 阻断。

## 问题 5：许可证 UNLICENSED

package.json 写的是：

~~~json
"license": "UNLICENSED"
~~~

对外分发（包括公开 GitHub Release）需要补许可证或取得作者书面授权。否则建议只在组织内部使用，并在 THIRD-PARTY 中明确风险。

## 问题 6：缺少 engines.dsh

建议增加：

~~~json
"engines": { "dsh": ">=0.2.2-rc.5 <0.3.0" }
~~~

## 分发包当前 workaround

1. 随包提供 runtime/playwright（Node 24.23.0 + Playwright MCP 0.0.85）。
2. setup 写 home/playwrightme.json。
3. 未内置 Token；用户本机填写。
4. 真实 Edge/Chrome 扩展连接与内网 SSO 未验收。

## 给维护者的最小 PR 清单

- [ ] 运行时随包，或提供带版本/哈希的安装器
- [ ] descriptor 改为可重定位解析
- [ ] 运行时 manifest + 版本校验
- [ ] Token/扩展预检 + 测试连接按钮
- [ ] 补 LICENSE 或明确内部使用
- [ ] 增加 engines.dsh
- [ ] CI：启动插件 → MCP server 注册 → 工具列表冒烟

## 1.0.2 冒烟补充（2026-12-09）

在隔离 profile 安装 0.1.6 后：

- `readRuntime` 能解析 setup 写入的 `playwrightme.json`。
- Edge/Chrome 两种浏览器分别生成正确的 `--extension --browser` 参数和各自的 credential 引用。
- 实际启动 `cli.js` 后 MCP `initialize`/`tools/list` 返回 25 个 `browser_*` 工具；`--help` 正常。
- 没有真实扩展 Token，因此未做浏览器连接、页面操作和内网 SSO；Token/扩展预检问题仍在。
- 未发现新增阻断问题。
