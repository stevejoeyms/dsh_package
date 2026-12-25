# Windows x64 发布包验收

使用独立 Windows 测试账号和全新的可写目录（第二轮包含中文和空格），仅用合成客户资料、测试账号与可回滚的业务沙箱。记录 Windows 版本、ZIP SHA-256、VERSION.json、各步骤结果与脱敏后的报错。

1. 将 ZIP 和 SHA256SUMS.txt 放在同一目录，先核对 Get-FileHash。用 tar.exe -xf 解压。进入 DSH-Portable，运行下方命令。错误摘要应导致非零退出。
2. 断网执行 `setup.cmd -NoPause -NoShortcut`，确认退出码为 0、%USERPROFILE%/.dsh/profiles/desktop/package.json 登记八个插件。再次执行，检查无重复项、原配置和模型保留。缺失或损坏 tgz 应停止安装。
3. 运行 `start-dsh.cmd`，核对版本 0.3.0-rc.1、插件页八个名称和用途、十个技能。再用已安装原版的测试账号，先建一条带唯一标记的对话并退出托盘，安装发布包后启动，打开这条对话并继续一轮。检查历史、账号、原有插件和自定义设置，确认没有新建包内 home。原版仍在运行时 setup 应停止。
4. 会议助手检查悬浮窗、双轨录音、暂停恢复、.m4a/.webm 导入转码和离线转写。首次启动检查模型已就绪。允许发送合成转写后测试纪要与证据。覆盖热插拔、异常恢复，详见 [上游实机清单](https://github.com/stevejoeyms/ds_plugin/blob/24ab4f9f7555afb33bd2ca9bffa5c44b7b6029f1/docs/review/2026-12-13-windows-verification.md)。
   - 确认实际安装 0.4.0。系统提示音结束后仍应显示测试通过。录制超过 25 秒后，指定无声端点连续安静 10 秒显示提示，恢复播放后清除，短暂停顿和暂停录音不应触发。
   - 检查 ASR 语言提示、统一术语表、4+2 纪要结构与零检出交接体验。用虚构门店会议验证「上海两店试点，全国暂缓，日期未定」。自我认领和明确相对截止时间应保留。复制纯文本及富文本都应排除待核候选、错误码、录音时间和逐字稿，原文仍可回看。
   - 默认自动识别场景。切换「项目同步」和自定义「门店影响」提示，检查内容重点与实际模板名称。切回自动，无需重转写。未授权时不得调用模型。
5. 邮件助手（`dsh-email-copilot` 0.2.5）在侧栏打开「邮件助手」，使用内置虚构示例验证理解/撰写、审核、发送前自查与定稿锁定；核对插件页显示中文标题「邮件助手」与说明；检查数据保存在当前 profile 的 `email-copilot/mail.sqlite` 且重启后保留。
6. AIMem 在隔离用户下初始化，检查本地 BGE 512 维语义召回和原文定位。受控模型接收端检查跟随、固定两种模式下事实总结和关系抽取请求，确认八类合成隐私原值均未送达且金额保留。
   - 点击「设置记忆」并取消，确认未自动发送、改授权或建日程。默认 DSH，可选其他已安装助手。面板选模型并保存，确认外发范围不变。另开对话明确指定授权来源，使用不同测试账户分别覆盖历史与新增总结四种组合。先建索引再设置，同一对话追加 NEW，核对只发获准批次。撤权、重启、断桥后不补发旧内容。
   - 在经典 Outlook 新授权时选 3，第二次取消后原授权不变。再选 5，逐个选择不同文件夹，核对一次汇总授权和后台跨轮续跑。测试自定义 2、暂停、退出重启和取消。
   - 「立即同步」默认跳过邮件。选择经典 Outlook 后限定两个已授权文件夹中的一个、近 90 天，放入 Jira 状态、Confluence 订阅、人工回复和自定义排除样本。检查回执和检索结果，确认邮件均未进入后台总结。
7. Analysis 使用两行金额 12、30 的 CSV，验证汇总 42、证据和 G5。故意写成 43 应被指出，证据不足时应标记未知。复核缺字段应说明原因。打开并锁定目标 Excel 后同时导出多种格式，确认其余仍成功。PDF 需另装 reportlab。
8. Playwright 连接测试浏览器，在「浏览器连接」面板点「测试连接」，应显示「连接通过。业务系统登录状态需另行确认。」——出现「测试不可用」即视为失败（1.1.0-rc.9 修过这一处）。只读查询、拒绝写入、按站点授权、换域名及新会话重新确认均验证。取消后检查业务数据，立即重试只读查询，确认没有持续拒绝。
9. Privacy 通过 @Privacy 导出 CSV 和 XLSX，验证原件未改。设置测试上游、专用凭据后重启，选择 Privacy 模型，检查用户输入与工具结果。关闭网关时请求应失败。订单接口只测模拟服务和取消路径。
10. 纯 `node.exe` Web 回退验证：在受管桌面受限或隔离目录执行 `setup-web.cmd -NoPause -NoShortcut`，确认按需生成 `app\resources\app-unpacked\.asar-sha256`、`web-home\profiles\web` 下八个插件、`web-home\dsh-runtimes\dsh-primary-runtime` 与 `web-home\meeting-workspace-v2\web\local-asr`，且未改动 `%USERPROFILE%\.dsh` 与 `app.asar`。运行 `start-dsh-web.cmd` 后浏览器打开 `http://127.0.0.1:18801`，确认八个插件均加载正常（AIMem `/api/aimem/admin` 非 404、Privacy Guard 无 Problem、会议助手不提示重复下载模型、邮件助手与数据分析可用）。
11. Jira 助手（`dsh-jira-assistant` 0.1.0-preview.21）：侧栏出现「Jira 助手」，账号页与规则页可打开；仅用测试实例和测试账号验证账号校验、预览和审批，拒绝审批时不写入。
12. PPT 专家（`@local/ppt-expert` 0.1.0，无侧栏页面）：插件页显示「PPT 专家」。未装离线包时 `preflight` 返回 `HOST_EXEC_FAILED` 且 DSH 不报错退出；按 README 装离线包并重启后，对一个含幻灯片的 `.pptx` 执行 `render-preview --required` 返回 `RENDERED`。`preflight` 在渲染器不在 `PATH` 或路径过长时仍会失败（见 README 已知限制）。
13. 保存日志前清理 Token、路径中的个人信息和客户数据。记录每个未测项。Windows 实机结果与自动化结果分开记录。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\verify-package.ps1 -ZipPath ..\DSH-Portable-1.2.0-rc.2-win-x64.zip -ExpectedVersion 1.2.0-rc.2
```

## 离线扩展
在获准的干净 Chrome 和 Edge 配置分别加载 extensions/playwright，核对 0.5.0，复制各自 Token 到浏览器连接，执行只读连接测试。重启后确认仍可连接。
