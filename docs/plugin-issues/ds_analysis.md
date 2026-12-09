# ds_analysis / @local/data-expert 0.1.0

验证环境：Windows x64、DSH Desktop 0.2.2-rc.5、Harness Python 3.12.14。

## 结论

P0。插件在 DSH 0.2.2-rc.5 上**安装即被拒**，修好安装后**工具注册又失败**；即使装上，默认的 Python/engine 定位在 tgz 安装场景下也不成立。分发包做了四处修改才可用。

## 问题 1：cordis.patch.yml 是映射，不是顶层数组

**现象**

安装直接失败：

~~~text
dsh: installation rejected: Cannot validate installed package @local/data-expert:
Error: dsh: overlay ...\cordis.patch.yml must be a top-level YAML array of loader patch entries
~~~

**当前文件**

~~~yaml
insert:
  '@local/data-expert': {}
~~~

**DSH 0.2.2-rc.5 要求**

~~~yaml
- insert:
    - id: data-expert
      name: '@local/data-expert'
      config: {}
~~~

**根因**

旧版 patch 格式；DSH 现在要求顶层是数组，insert 的值也要是 loader entry 数组。

**验收**

dsh plugin --profile desktop add <tgz> 退出码 0，profile 的 dsh.profile.bundles 出现 @local/data-expert，插件页无“异常”。

## 问题 2：工具注册使用旧 handler，且缺少必填 output

**现象**

安装后插件页显示“异常”：

~~~text
原因: tool "data_expert_exec" must declare output { schema, render, presentationMeta? }
~~~

**当前代码**

~~~js
ctx.tools.register({
  name: "data_expert_exec",
  parameters: { ... },
  handler: async ({ command, args = [] }) => runEngineCli(...)
});
~~~

**DSH 0.2.2-rc.5 要求**

~~~js
ctx.tools.register({
  name: "data_expert_exec",
  parameters: { ... },
  output: {
    schema: { type: "object" },
    render: (_args, value) => [{ type: "text", text: JSON.stringify(value, null, 2) }]
  },
  execute: async ({ command, args = [] }) => runEngineCli(...)
});
~~~

**根因**

工具 API 已从 handler 迁移到 execute，并要求声明 canonical output schema + render。

**验收**

插件页无异常；在会话中调用 data_expert_exec list-ops 返回 8 个算子。

## 问题 3：workspaceRoot 默认 process.cwd()，tgz 安装后找不到 ba_da_engine

**现象**

插件安装到 node_modules/@local/data-expert 后，Python 执行 -m ba_da_engine.cli 时，若宿主 cwd 不是 ds_analysis 仓库根目录，就会：

~~~text
No module named ba_da_engine
~~~

**当前代码**

~~~js
const workspaceRoot = config.workspaceRoot || process.cwd();
~~~

**建议修复**

默认指向插件自身目录，并允许 config 覆盖：

~~~js
import { fileURLToPath } from 'node:url';
import path from 'node:path';
const here = path.dirname(fileURLToPath(import.meta.url));
const workspaceRoot = config.workspaceRoot || here;
~~~

包内同时携带 ba_da_engine/，或显式把 engine 路径加入 PYTHONPATH。

**验收**

在任意 cwd 下安装 tgz，data_expert_exec list-ops 都能返回 8 个算子。

## 问题 4：pythonBin 默认 "python"，干净 Windows 没有

**当前代码**

~~~js
const pythonBin = config.pythonBin || (process.platform === "win32" ? "python" : "python3");
~~~

**建议修复**

优先解析 Harness 自带 Python：

~~~js
const exe = process.env.DSH_NODE_EXECUTABLE || process.execPath;
const candidate = path.join(path.dirname(exe),
  "resources", "runtime", "primary-runtime", "dependencies", "python", "python.exe");
const pythonBin = config.pythonBin
  || (existsSync(candidate) ? candidate : (process.platform === "win32" ? "python" : "python3"));
~~~

**验收**

未安装系统 Python 的干净 Windows 上，工具仍可执行。

## 问题 5：Python 依赖未声明、未随包

**现象**

engine 需要 PyYAML、chardet、docxtpl（Word 渲染）、pywin32（Excel COM）、pyarrow/matplotlib（可选）。Harness Python 自带 pandas/numpy/openpyxl/python-docx/python-pptx，但**不带** PyYAML/chardet/docxtpl。

**建议修复**

- 在 README/package.json 明确最小依赖与可选依赖。
- 提供 release 构建脚本：用 Harness Python 执行 pip install --target vendor，并把 vendor 打进 tgz。
- 或提供 requirements + 安装器，但不要依赖系统 Python/pip。

**分发包当前做法**

vendor 中打包：PyYAML 6.0.4、chardet 7.7.0、docxtpl 0.20.2、Jinja2 3.1.6、MarkupSafe 3.0.4、python-docx 1.2.0、lxml 6.2.1、typing_extensions 4.16.0。pywin32/pyarrow/matplotlib 未打包，engine 走回退。

## 问题 6：skills 不在插件包内

.dsh/skills/ba-da-delivery、ba-da-orchestrator 不在 plugins/data-expert 的 files 中；dsh plugin add 不会安装技能。建议随包携带 skills/ 或提供安装脚本，并做版本清单。

## 问题 7：package.json 引用不存在的 README.md，且没有 engines.dsh

- files 中有 README.md，但仓库 plugins/data-expert 下没有该文件；npm pack 会静默缺失。
- 建议增加：

~~~json
"engines": { "dsh": ">=0.2.2-rc.5 <0.3.0" }
~~~

## 分发包当前 workaround

1. patch 改为数组。
2. 工具改为 execute + output。
3. index.js 自定位 workspaceRoot，默认使用 Harness Python。
4. vendor 依赖 + PYTHONPATH；engine/contracts/domain_packs 随包。
5. setup 单独复制 ba-da-* 技能。

1.0.1 起分发包已把 pywin32 加入 vendor，并在 PYTHONPATH/PATH 中补齐 win32、win32/lib、Pythonwin、pywin32_system32；pyarrow/matplotlib 仍未打包，engine 有回退。

## 给维护者的最小 PR 清单

- [ ] 修 cordis.patch.yml 为顶层数组
- [ ] 工具 API：execute + output
- [ ] workspaceRoot / pythonBin 自定位
- [ ] 发布脚本：vendor + engine + skills 打进 tgz
- [ ] 增加 engines.dsh、README、LICENSE
- [ ] CI：pack → 干净 profile 安装 → 插件页无异常 → list-ops 冒烟

## 1.0.2 冒烟补充（2026-12-09）

在隔离 profile 安装 0.1.2 后，用 CSV/XLSX 小样本跑完整链路：

- `list-ops` 返回 8 个算子；`M01`–`M08` 全部执行成功，`M07` 控制平衡通过。
- `G1`/`G2` PASS；`calc` 产出 8 个 evidence id；`G3` 仅因测试数据“12 月不完整”给出 1 条 WARN（无 blocker）；`G4` PASS。
- `render` 生成 html、md、xlsx、docx 四种交付物。
- CSV 12 行、XLSX 2 行均可 ingest；`data_expert_exec` 的 `execute`/`output` 注册正常；包内 `win32com.client` 可导入。
- 未发现新增阻断问题；`pyarrow`/`matplotlib` 仍未打包，真实 Excel COM 仍未回归。
