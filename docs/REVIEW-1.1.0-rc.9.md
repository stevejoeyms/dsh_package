# 1.1.0-rc.9 复核包

给做整体复核的模型：这份文件说清**改了什么、测了什么、没测什么、已知还坏在哪**，其余细节都在同目录的别的文档里。数字都是本轮实测值，不是估算。

一句话：候选包 `1.1.0-rc.9`（内置 DSH `0.3.0-rc.1` + 5 个插件），相对 `rc.8` **只改了 `@local/playwrightme-connection` 的 0.1.9 → 0.1.10**；已在 Windows 实机冷装（覆盖 rc.8 实例）并通过。

## 1. 复核范围

```
git diff --stat origin/main..HEAD     # 含发版与验收文档两个提交
 README.md           | 12 +++++++++---
 SHA256SUMS.txt      |  2 +-
 VERSION.json        | 12 ++++++------
 docs/E2E.md         |  4 ++--
 docs/TEST-REPORT.md |  9 +++++++++
 sources.json        |  4 ++--
```

代码层面的差异**只在插件包里**：`lib/policy.js`（owner 判定）、`client.js` 与 `lib/client.js`（同一处改动的手工镜像，运行时取包根那份）、`package.json`（版本号）、新增 `test/guard.cjs`；本仓库改的全是清单与文档。插件源码在另一个仓库 `stevejoeyms/ds_playwright`，pin 在 `sources.json` 的 `887515912f2f645edddd0802d03d3b9b5d6ebf1e`（本地提交，**尚未 push**）。

## 2. 版本与哈希

| 项 | 值 |
| --- | --- |
| `packageVersion` | `1.1.0-rc.9` |
| `dshVersion` | `0.3.0-rc.1` |
| `asarSha256` | `a9d03513bcd6028132cb9e8061715a0ffb42267d027aff42a4a87f4d1b38ced1`（与 rc.8 **逐字相同**） |
| ZIP | `DSH-Portable-1.1.0-rc.9-win-x64.zip`，716,324,851 字节，8,278 项，SHA256 `A11EC6E9B87128DD09075770F34439C307A9BE1E7417D5FE8C80E7D061E1BA18` |
| ZIP 位置 | 仓库根目录，**不在 git 里**（`.gitignore` 忽略 `*.zip`） |

| 插件 | 版本 | tgz SHA256 |
| --- | --- | --- |
| `@local/aimem-memory` | 0.1.30 | `6aa5043971e941e8ad24a6ab3eb4ae9b9f2b17c39594d7138493f2bf1706b078` |
| `dsh-meeting-workspace` | 0.3.0 | `de812a00756c137157e76b0f3dd9c8d3e3d375fa714cf06d1c67a79a8dbf863c` |
| `@local/data-expert` | 0.1.9 | `aa33d988cfe4f8f1799e5dddd8bbab3164b94b564901808aed1a97f8f56c2b46` |
| `@local/ds-privacy` | 0.1.1 | `be1ae211ead428539ea6092b24a70b614736085d9d9d00cefc478470f450f483` |
| `@local/playwrightme-connection` | **0.1.10** | `BD990D0DEFE4BFD1B1A39BA66989130652DF436C0845D3CD2E5771BF4605E9C3` |

## 3. 本版改了什么（唯一的功能改动）

缺陷：用户在「浏览器连接」面板保存有效 Token 后，面板仍显示「测试不可用，请检查插件版本并重启」。两条独立根因叠加，缺一不可：

| 编号 | 层 | 改前 | 改后 |
| --- | --- | --- | --- |
| D-1 | 宿主 `lib/policy.js` | `this.ctx.invocation?.principal?.kind !== 'owner'` | `isOwner(this.ctx.invocation)`，其中 `ownerOf()` 读 `invocation?.peer?.principal || invocation?.principal`（DSH 0.3 把调用方放在 `peer` 下，顶层永远不存在） |
| D-2 | 浏览器端 `client.js` | `results[response.status]` | `response?.value?.status || response?.status`（`rpc.call` 返回信封 `{type, result:{ok, value}}`，状态在 `result.value` 里） |

另加 `test/guard.cjs` 6 条断言（`peer.principal` 放行 / member 拒绝 / 旧字段兼容 / peer 优先 / 缺失 / undefined）。

### 3.1 代码差异（内联，免去 clone 另一个仓库）

```diff
diff --git a/playwrightme-connection/plugin/client.js b/playwrightme-connection/plugin/client.js
index 643ac8b..68d43aa 100644
--- a/playwrightme-connection/plugin/client.js
+++ b/playwrightme-connection/plugin/client.js
@@ -65,7 +65,8 @@ function Card(props){
     let text="测试不可用，请检查插件版本并重启。";
     try{
       const response=await props.check(state.browser,mode);
-      text=results[response.status]||text;
+      const status=(response&&response.value&&response.value.status)||(response&&response.status);
+      text=results[status]||"测试不可用（"+(status||"unknown")+"），请检查插件版本或重启。";
     }catch(e){}finally{
       setMessage((mode==="saved"?"已保存。":"")+text);
       setWorking(false);
@@ -198,6 +199,6 @@ function apply(ctx){
     registerMain();
     registerSidebar();
   }
-  try{globalThis.__playwrightmeConnection={registered:true,version:"0.1.8"};}catch(e){}
+  try{globalThis.__playwrightmeConnection={registered:true,version:"0.1.10"};}catch(e){}
 }
 exports.apply=apply;exports.inject=inject;return module.exports}});
diff --git a/playwrightme-connection/plugin/lib/policy.js b/playwrightme-connection/plugin/lib/policy.js
index 7acd5e8..2579047 100644
--- a/playwrightme-connection/plugin/lib/policy.js
+++ b/playwrightme-connection/plugin/lib/policy.js
@@ -11,6 +11,14 @@ const extension='mcp__playwright_me__browser_run_code_unsafe';
 const deny={kind:'deny',reason:'浏览器操作未获许可或目标已变化。请重新核对，禁止自动重试。'};
 const descriptions={write:'增删改',delete:'删除或清空',send:'发送或发布',script:'执行脚本（可能访问其他站点和本机）',navigation:'可能改变数据的跳转',unknown:'副作用或目标无法确定的操作'};
 
+// DSH exposes the caller as invocation.peer.principal; older hosts put it on invocation.
+function ownerOf(invocation){
+  return invocation?.peer?.principal || invocation?.principal;
+}
+function isOwner(invocation){
+  return ownerOf(invocation)?.kind==='owner';
+}
+
 async function ask(ctx,exec,info,ordinary) {
   const id=randomUUID();
   const intent={kind:'approval',approve:'仅允许本次',reject:'拒绝'};
@@ -104,7 +112,7 @@ async function remote(ctx,handler) {
       for (const init of initializers) init.call(this);
     }
     async check(browser,mode,signal) {
-      if (this.ctx.invocation?.principal?.kind!=='owner' || signal?.aborted ||
+      if (!isOwner(this.ctx.invocation) || signal?.aborted ||
         !['chrome','msedge'].includes(browser) || !['manual','saved','status'].includes(mode)) return {status:'unavailable'};
       return {status:await handler(browser,mode)};
     }
@@ -112,4 +120,4 @@ async function remote(ctx,handler) {
   Remote(ConnectionCheck.prototype.check,{kind:'method',name:'check',static:false,private:false,addInitializer:init=>initializers.push(init)});
   await ctx.plugin(ConnectionCheck).await();
 }
-module.exports={install,remote};
+module.exports={install,remote,ownerOf,isOwner};
diff --git a/playwrightme-connection/plugin/test/guard.cjs b/playwrightme-connection/plugin/test/guard.cjs
new file mode 100644
index 0000000..91bc70f
--- /dev/null
+++ b/playwrightme-connection/plugin/test/guard.cjs
@@ -0,0 +1,15 @@
+'use strict';
+// Regression: DSH reports the caller on invocation.peer.principal (see dsh-typert-protocol principalOf).
+// Reading invocation.principal directly made every check return 'unavailable'.
+const assert=require('node:assert');
+const {isOwner}=require('../lib/policy');
+const cases=[
+  [{peer:{principal:{kind:'owner'}}},true,'peer.principal owner is admitted'],
+  [{principal:{kind:'owner'}},true,'legacy top-level principal still admitted'],
+  [{peer:{principal:{kind:'member'}}},false,'member is rejected'],
+  [{peer:{principal:{kind:'owner'}},principal:{kind:'member'}},true,'peer.principal wins over stale field'],
+  [{},false,'missing invocation denies'],
+  [undefined,false,'undefined invocation denies'],
+];
+for (const [invocation,want,label] of cases) assert.strictEqual(isOwner(invocation),want,label);
+console.log('GUARD PASS ('+cases.length+' checks)');
```


## 4. 测试范围与结果

### 4.1 在 rc.9 实机上现场测过的（本轮）

| 场景 | 做法 | 结果 |
| --- | --- | --- |
| 冷装 | 双击 `restart-and-install-rc9.cmd`：校验 ZIP SHA256 → 停 rc.8 → 解压 → `setup.ps1` → 启动 | `setup exit=0`；五插件版本全对；两处 lock 无 `link:` |
| client 资源 | 从页面 `fetch` 四个 `client.js` | 全 200：26,889 / 1,415 / 10,747 / 232,319 字节 |
| 浏览器连接 | 面板点「测试连接」+ 抓 `POST /api/playwrightme/check` | `200`，面板「连接通过。业务系统登录状态需另行确认。」 |
| MCP 工具 | `browser_tabs` / `browser_navigate(http://127.0.0.1:60350/)` | 均放行（后者 403 来自 GUI 自己的 token 校验，说明请求已抵达） |
| `@` 菜单 | 输入 `@`，dump 弹层 | 65 个候选，「插件」分组 6 条齐全 |
| 本地记忆 | `status` | 16 active / 14 candidate；上次同步 `ok`，11 files / 0 errors |
| 数据专家 | `list-ops` | 8 个算子 |
| 隐私守卫 | `privacy_probe.py`（随包 python） | 手机/身份证/邮箱/银行卡各 2 条，`leaks=[]`、`idempotent=true` |
| 会议助手 | 宿主接口 `list` / `teams_status` / `native_overlay` | 均 200 |

### 4.2 没在 rc.9 重跑，但可判定不受影响

| 场景 | 上一轮结果（rc.8，同一份代码） | 为什么可以沿用 |
| --- | --- | --- |
| 数据专家 G1–G5 + 6 格式渲染 | G1–G4 PASS；G5 `WARN`，17 行（14 supported / 3 limited / 0 issue），无回滚；html/md/xlsx/docx/pptx/drawio 六件成功 | `asarSha256` 逐字相同，`data-expert` 的 tgz 哈希相同 —— 跑的是同一份代码 |
| 会议导入 → 本地 ASR → 纪要 | `status=ready`，转写带时间码，纪要含 `evidence_quote` + `ssot_rule_refs`，原声保留 | 同上，`meeting` 的 tgz 未变 |

### 4.3 过程中测过、但与 rc.9 无关的历史结论

rc.2 → rc.9 共九轮，逐轮关闭的问题见 `docs/TEST-REPORT.md` 与 `docs/PLUGIN-ISSUES.md`；本轮最相关的是「G5 独立复核曾恒失败」（rc.5–rc.7 修完）与「安装把插件装成临时目录 link」（rc.4 修完）。全量过程报告见 `docs/E2E-REPORT-2026-12-13.md`。

## 5. 还没跑 / 没覆盖（按「谁能跑」分类）

### 5.1 必须由用户本人在真环境跑

| 编号 | 项 | 为什么没跑 |
| --- | --- | --- |
| U-1 | 真实内网业务系统的登录态接管（Chrome/Edge 扩展 + 真实站点） | 需要用户的受管浏览器与业务账号；本机只验到「本地探测页搜索并关闭」这一层 |
| U-2 | 真实麦克风 / 系统声音双轨录音 | 只有合成 8.5 s WAV 的导入链路；录音设备与 Teams 进程监听未验 |
| U-3 | Privacy 受保护路由（真实上游 + 专用凭据） | 需要 `DS_PRIVACY_UPSTREAM` 与 API Key；本机只验了脱敏函数本身（`leaks=[]`） |
| U-4 | Outlook 回填 | 本机未授权任何邮件文件夹，工具按设计返回 `outlook_access_disabled` |

### 5.2 环境缺口，不是没测

| 编号 | 项 | 现状 |
| --- | --- | --- |
| U-5 | PDF 渲染 | 随包 Python 无 `reportlab`，`render` 返回 `SKIPPED_MISSING_OPTIONAL_DEP`，其余 6 格式正常 |
| U-6 | 干净机器离线安装 | 本轮日志是 `downloaded 0 / reused 6`，即命中了本机 pnpm store；**没有在无 store 的机器上验过 `--offline` 是否自足** |
| U-7 | 独立测试账号 + 中文/空格路径的第二轮验收（`docs/E2E.md` 要求） | 九轮都用同一个账号、无空格路径 |
| U-8 | 从 1.0.x 正式版升到 1.1.0-rc.9 | 只验了 rc.8 → rc.9 与隔离 home 的初次安装；跨大版本的旧 profile 升级未验 |

### 5.3 本轮主动跳过的

- rc.9 上重跑 G1–G5 与会议 ASR：代码相同（见 4.2），用户同意不重复烧模型额度。

## 6. 已知问题（当前仍存在的）

| 编号 | 严重度 | 状态 | 现象 / 影响 | 建议 |
| --- | --- | --- | --- | --- |
| P1-2 残余 | 中 | 未修 | 内置 `review` 在复核模型给了 `result=issue` 但漏 `stage/kind/impact` 时，两轮重试后仍硬失败为 `REVIEW_PENDING`，用户只看到「独立复核暂不可用」 | 重试提示点明缺哪个字段；`error_code` 细分为 `REVIEW_ANSWER_INCOMPLETE` |
| P3-7 | 低 | 未修 | `render` 一次渲染多格式时，任一输出文件被 Excel 占用会让整批以 `UNHANDLED_EXCEPTION: PermissionError` 结束，且不回传是哪个文件；剩余格式不再渲染（单格式跑都成功） | 逐格式 try/catch，把 `PermissionError` 归到具体文件并继续 |
| P3-6 | 低 | 搁置（用户同意） | Privacy 不识别「客户姓名」「订单号」两列：手机/身份证/邮箱/银行卡四类全 token 化，这两列原样输出 | 加列名规则，或在导出前提示「下列列未识别」 |
| P2-3 | 中 | 未修 | PDF 缺 `reportlab`，交付少一种格式 | 随包补依赖，或在文档写明 PDF 可选 |
| P3-2 | 低 | 部分 | 插件页里 `ds-privacy` / `playwrightme` / `meeting` 无描述文案（aimem 与 data-expert 有） | manifest 补 `dsh.display` 元数据 |
| 采集 | 低 | 未修 | 安装脚本在 CDP 起来后立刻探 client 入口，渲染进程未挂载 → `clientStatus` 落空（本轮为 `null`），装成功与否依赖后续人工复查 | 先跑 `wait-ready.mjs` 再采 |
| `version-sha` | 低 | 未修 | `verify-package.ps1` 的这项长期 `deferred`：`VERSION.json` 没有 `releaseSha256`，所以「ZIP 与清单同源」没有被自动校验 | 构建时把 ZIP 摘要回写 `VERSION.json` 后再校验 |

已关闭（供复核确认「确实关了」）：P1-1 安装 link、P1-3 client 入口 404、P1-4 `engines.dsh` 上界、P2-2 CRLF 断言、P2-4 `sync=partial`、P3-1 导入不留原声、P3-4 引擎 stderr 被吞、P3-5 相对 `--source`、G5 恒失败（P1-2 主体）、D-1/D-2（本版）。

## 7. 建议复核者重点看的 7 个点

1. **`client.js` 的兼容分支** `response?.value?.status || response?.status`：旧宿主若把 `{status:'unavailable'}` 放在顶层，这条会不会把「不可用」当成「可用」——即误报方向反了。
2. **`ownerOf()` 的 `peer.principal || principal` 兜底**：将来协议再挪位置时会不会静默变回「谁都不是 owner」，从而所有 check 都 `unavailable`（这次就是这样挂的）；建议加字段缺失日志。
3. **`permits` / `admitted` 的 token 机制**（`lib/policy.js`）：`admitted` 以 `exec.token` 为键、比对 `JSON.stringify(arguments)`，`tools/result` 里清键。是否存在同一 token 被重放，或异常路径下 `busy` 不释放导致「永久 deny」。
4. **`unknown` 类操作的强制确认**：非 `http(s)` 目标的 `browser_navigate` 被判 `unknown` 并强制弹确认卡；审批被禁用的会话里表现为直接 deny（本轮我误判过一次是回归）。这是设计还是可用性缺陷，请复核给判断。
5. **把「文案」当断言的测试**：`docs/E2E.md` 第 7 条现在要求「测试连接」必须显示「连接通过」。这类断言脆，但正是它挡住了 8 轮 E2E 都没发现的假通过。取舍是否可接受。
6. **安装脚本的启动判据**：`restart-and-install-*.ps1` 用「CDP 端口通了」当作应用起来，本轮证明不够（探针拿到空结果）。判据是否该改成 `__DSH_BOOT__.entries` 就绪。
7. **`SHA256SUMS.txt` 有两份**（仓库根与 `payload\DSH-Portable\` 内）。本轮构建时曾因相对路径被 .NET 解析到别处而写错位置，已修正并在最终路径重跑校验；请确认两份一致且与 ZIP 一致。

## 8. 证据在哪

| 位置 | 内容 |
| --- | --- |
| 仓库内 | `VERSION.json`、`SHA256SUMS.txt`、`docs/TEST-REPORT.md`（逐版本结论）、`docs/E2E.md`（验收清单）、`docs/PLUGIN-ISSUES.md`（上游缺陷清单）、`docs/E2E-REPORT-2026-12-13.md`（全量过程报告） |
| 仓库外 `work/e2e-2026-12-13/`（`.gitignore` 忽略） | 截图（`gui-rc9-playwright-pass.png` 等）、`restart-install-rc9.log` 与 `-result.json`、CDP 驱动脚本、`aimem-single-switch.patch`（暂缓的面板改动存档） |
| 不在任何地方 | 716 MB 的 ZIP 本身（仅本机桌面） |

## 9. 自己复跑一遍

```powershell
# 包校验（ZIP 与仓库同级）
powershell -NoProfile -ExecutionPolicy Bypass -File .\verify-package.ps1 -ZipPath ..\DSH-Portable-1.1.0-rc.9-win-x64.zip -ExpectedVersion 1.1.0-rc.9

# 插件源码差异（另一个仓库）
git -C ..\ds_playwright show 887515912f2f645edddd0802d03d3b9b5d6ebf1e --stat
```

## 10. 一句话结论

本版是**一处定向修复 + 完整冷装验证**，没有夹带其他改动；剩下的问题都写在 §5、§6，且都不在「会议 → 分析 → 记忆 → 浏览器」主链路上。
