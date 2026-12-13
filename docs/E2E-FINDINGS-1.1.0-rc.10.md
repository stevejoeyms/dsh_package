# 1.1.0-rc.10 深度 e2e：结论与问题清单

> 环境：Windows 10 本机，DSH `0.3.0-rc.1`，rc.10 便携包（`DSH-Portable-1.1.0-rc.10`），`DSH_HOME=%USERPROFILE%\.dsh`，审批被禁用。执行时间 2026-12-13 晚。
> 完整记录见 [rc.10 Windows 实测 §11](E2E-REPORT-2026-12-13-rc10.md)；本文只留结论、问题与复现命令。

## 1. 结论

| 场景 | 结论 | 一句话依据 |
| --- | --- | --- |
| 本地记忆 LLM 消化 | 通过 | 一次增量同步出 8 条草稿、0 错误；每条都带用户原话；2 条 0.9 置信度自动升 active |
| 本地记忆召回 | 部分通过 | 4 条探针 2 中 2 漂；候选记忆不参与召回 |
| 浏览器助手检索 | 部分通过 | 导航式检索命中 15 处；真输入/真点击被策略拒绝（审批禁用），没测到 |
| 数据分析全链路 | 通过 | 公开 2,823 行数据 G1→G5 全走完，G5 PASS，六种格式产出 |
| 分析导出降级 | 通过 | Excel 被占用时其余四种照常写出，xlsx 单独 `FAILED_IO`，旧文件不损坏 |
| 会议录音 → 转写 → 纪要 | 通过 | 180 秒录音，19 段转写 35 秒 + 纪要 45 秒，决策/待办/未决齐全 |
| 会议纪要证据核对 | 偏严 | 3 条关键项全部落「待核」，其中 2 条因引文差一个字 |

## 2. 问题清单

### E-1（P1，测试门，未修）`run-gates.ps1 -Only L2,L3` 在 Windows 报 `pywintypes`

- 现象：`ModuleNotFoundError: No module named 'pywintypes'`，L2/L3 直接失败，看着像产品不可用。
- 根因：`mcp-smoke.py` 用 `-I -S` 重执行自己（隔离模式屏蔽 site-packages），而随包 Python 3.12.14 不带 pywin32；L2/L3 需要它。
- 反证：旁装 pywin32 后 `MCP-SMOKE OK tools=14 required=7`、`MCP-SYNC OK` 全过 → 包本身合规，失败在门脚本。
- 影响：Windows 上跑门的人会误判成产品缺陷；macOS 不受影响。
- 修法（三选一，建议 A）：A. 去掉 `-I -S`，并在门里显式准备依赖；B. 把 pywin32 打进载荷（约 +7 MB，且绑定平台）；C. 标注为 macOS-only，Windows 跳过并说明。

### F-2（P2，会议纪要）关键项全部落「待核」

- 现象：`已审核 0 / 3`；2 条报 `ERR_MISSING_EVIDENCE`，1 条因原文含建议性表述转入待核。
- 根因：`workflow.js` 的 `evidenceFor()` 要求模型引文是转写原文的逐字子串。模型写「测试脚本补丁」，转写是「测试脚本的补丁」，差一个「的」就被拒。
- 影响：方向正确（不接受改写、不放过错内容），但关键项 3/3 都挂，人工得逐条勾选。
- 建议：对「同义虚词差异」做一次归一化（如去 `的/了/吧` 后再比），或把 `ERR_MISSING_EVIDENCE` 的项排在列表最前并给出可点选的候选原文。

### F-3（P2，会议 ASR）中英混说专名错误率高

- 实测错例：`macOS→micOS`、`pywin32→拍win type / pyin32 / py位32`、`载荷→载赫`、`合掉→核调`、`真机→真记`、`工具数十四→工具数十4`、`独立复核→独立复合`、`rc.10→RC十`。
- 纯中文句子几乎无错；错误集中在中英混排与数字。
- 建议：发布说明里提示技术会议先填 `glossaryText` 术语表；插件侧可在导入页给出「术语表」入口示例。

### F-4（P3，记忆召回）抽象查询漂移；candidate 不参与召回

- 现象：`rc.10 发布 校验` 命中准确且带 2 条证据；`旧的产物删掉 rc.9`、`五个插件版本` 返回不相关的 active 记忆。
- 根因：新决策多数停在 `candidate`（需人工审），召回只查 active；剩余候选之外的 active 记忆靠向量相似度，抽象问法容易撞到别的决策。
- 影响：刚聊完的决定当天可能「问不出来」。
- 建议：召回结果里显式分两栏（已生效 / 待审），或在候选里也做一次低权召回。

### F-1（P3，LLM 消化）任务型指令被记为「决策」

- 现象：8 条草稿里 3 条是任务指派（「把 X 修一下」），predicate 记为「决策」，停在 candidate。
- 影响：待审队列有噪声，人工筛的成本上升。
- 建议：消化提示词里区分「决定」与「指派」，后者归 `todo` 或降低置信度。

## 3. 未覆盖

- 浏览器助手的真输入/真点击、授权中断后继续操作（需临时开审批）。
- 会议录音的真实设备采集（本轮用 edge-tts 合成三段音色代替）、悬浮窗、Teams 联动。
- 记忆的 Outlook 邮件回填。
- 真实业务系统登录态、独立 Windows 中文路径安装、断网无缓存安装、`setup.ps1` 幂等重跑与 pnpm 链接漂移规则。

## 4. 复现命令（可复用）

```powershell
# 通用
$py = '<install>\app\resources\runtime\primary-runtime\dependencies\python\python.exe'
$eng = "$env:USERPROFILE\.dsh\profiles\desktop\node_modules\@local\data-expert\engine"
$env:PYTHONPATH = $eng; $env:PYTHONUTF8 = '1'

# 分析：初始化 → 接入 → G1..G5 → 导出
& $py -m ba_da_engine.cli init-run  --run-dir $run --brief-file brief.json
& $py -m ba_da_engine.cli ingest    --run-dir $run --landing-root <csv目录> --source <文件.csv> --dataset-id sales
& $py -m ba_da_engine.cli gate      --run-dir $run --stage G1
& $py -m ba_da_engine.cli gate      --run-dir $run --stage G2 --domain-packs-root "$eng\domain_packs"
& $py -m ba_da_engine.cli calc      --run-dir $run
& $py -m ba_da_engine.cli gate      --run-dir $run --stage G3
# 写 report_bundle.json 后：
& $py -m ba_da_engine.cli gate      --run-dir $run --stage G4
& $py -m ba_da_engine.cli review-packet --run-dir $run > packet.json   # 取 fingerprint 与 claims
& $py -m ba_da_engine.cli gate      --run-dir $run --stage G5 --answer-file g5-answer.json
& $py -m ba_da_engine.cli render    --run-dir $run --formats html,md,xlsx,docx,pptx,drawio --out-dir delivery
```

`g5-answer.json` 三组结构（`assessment` 对 goals、`checks` 对 report 的 16 个字段、`coverage` 对 goals），每行 `{id, result, basis, evidence[]}`，`fingerprint` 必须与 `packet.json` 一致。

```powershell
# 会议：合成录音（edge-tts + ffmpeg），再在 GUI「会议助手 → 导入」选 WAV
& $py -m pip install --target .\tts edge-tts
ffmpeg -y -f concat -safe 0 -i list.txt -ar 16000 -ac 1 -c:a pcm_s16le meeting.wav
```

## 5. 证据索引

均在 `work/e2e-2026-12-13/`（不入库）：

| 文件 | 内容 |
| --- | --- |
| `rc10-l4.json`、`restart-install-rc10.log` | L4 与就地升级 |
| `analysis-public/run3/`、`analysis-public/delivery/` | 分析运行目录与六种格式产物 |
| `analysis-public/delivery-locked/` | Excel 锁定时降级输出 |
| `analysis-public/g5-answer.json`、`packet.json` | G5 复核答案与指纹 |
| `meeting-audio/meeting-sync.wav`、`meeting-rc10-*.png`、`meeting-rc10-page.txt` | 会议音频、导入/纪要截图、页面文本 |
| `baidu-meiguo-huayi.png` | 浏览器检索结果页 |
| `aimem-schema.py`、`aimem-drafts.py` | 记忆库只读导出脚本 |
