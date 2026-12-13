# Windows x64 候选包验收

使用独立 Windows 测试账号和全新的可写目录（第二轮包含中文和空格），仅用合成客户资料、测试账号与可回滚的业务沙箱。记录 Windows 版本、ZIP SHA-256、VERSION.json、各步骤结果与脱敏后的报错。

1. 将 ZIP 和 SHA256SUMS.txt 放在同一目录，先核对 Get-FileHash。用 tar.exe -xf 解压。进入 DSH-Portable，运行下方命令。错误摘要应导致非零退出。
2. 断网执行 `setup.cmd -NoPause -NoShortcut`，确认退出码为 0、%USERPROFILE%/.dsh/profiles/desktop/package.json 登记五个插件。再次执行，检查无重复项、原配置和模型保留。缺失或损坏 tgz 应停止安装。
3. 运行 `start-dsh.cmd`，核对版本 0.3.0-rc.1、插件页、九个技能。再用已安装原版的测试账号，先建一条带唯一标记的对话并退出托盘，安装候选包后启动，打开这条对话并继续一轮。检查历史、账号、原有插件和自定义设置，确认没有新建包内 home。原版仍在运行时 setup 应停止。
4. 会议助手检查悬浮窗、双轨录音、暂停恢复和离线转写。首次启动检查模型已就绪。允许发送合成转写后测试纪要与证据。覆盖热插拔、异常恢复，详见 [上游实机清单](https://github.com/stevejoeyms/ds_plugin/blob/6fa114ff115fcca7e37c8715a195a5d1fd1456ce/docs/review/2026-12-13-windows-verification.md)。
5. AIMem 在隔离用户下初始化，检查本地 BGE 512 维语义召回和原文定位。受控模型接收端检查跟随、固定两种模式下事实总结和关系抽取请求，确认八类合成隐私原值均未送达且金额保留。
   - 点击「设置记忆」并取消，确认未自动发送、改授权或建日程。默认 DSH，可选其他已安装助手。面板手动选模型并授权，使用不同测试账户分别覆盖历史与新增总结四种组合。先建索引再设置，同一对话追加 NEW，核对只发获准批次。撤权、重启、断桥后不补发旧内容。
   - 「立即同步」默认跳过邮件。选择经典 Outlook 后限定两个已授权文件夹中的一个、近 90 天，放入 Jira 状态、Confluence 订阅、人工回复和自定义排除样本。检查回执和检索结果，确认邮件均未进入后台总结。
6. Analysis 使用两行金额 12、30 的 CSV，验证汇总 42、证据和 G5。故意写成 43 应被指出，证据不足时应标记未知。
7. Playwright 连接测试浏览器，在「浏览器连接」面板点「测试连接」，应显示「连接通过。业务系统登录状态需另行确认。」——出现「测试不可用」即视为失败（1.1.0-rc.9 修过这一处）。只读查询、拒绝写入、按站点授权、换域名及新会话重新确认均验证。取消后检查业务数据。
8. Privacy 通过 @Privacy 导出 CSV 和 XLSX，验证原件未改。设置测试上游、专用凭据后重启，选择 Privacy 模型，检查用户输入与工具结果。关闭网关时请求应失败。订单接口只测模拟服务和取消路径。
9. 保存日志前清理 Token、路径中的个人信息和客户数据。记录每个未测项。候选包通过实机验收后再决定发布。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\verify-package.ps1 -ZipPath ..\DSH-Portable-1.1.0-rc.9-win-x64.zip -ExpectedVersion 1.1.0-rc.9
```
