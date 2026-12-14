# Spec Delta

## Purpose
为在隔离桌面环境工作的团队交付可追溯的 Windows 便携包，让测试人员能复用同一份运行时、插件和本地模型，并明确候选包验证边界。

## ADDED Requirements

### Requirement: 来源可追溯
构建器 SHALL 按固定提交从五个仓库生成插件并校验宿主与运行资产。
#### Scenario: AC-01 输入校验
- **WHEN** 输入齐备且摘要一致
- **THEN** 生成五个独立插件并记录各自版本和提交，摘要不符时中止

### Requirement: 便携安装
候选包 SHALL 提供官方默认数据目录与启动器、离线安装和本地模型。
#### Scenario: AC-02 离线部署
- **WHEN** 从干净目录执行安装并启动
- **THEN** 桌面配置可加载五个插件，凭据和运行数据归属本地，会议及记忆可使用随包模型

### Requirement: 验收交接
维护者 SHALL 提供独立可校验的压缩包、清单和验证说明。
#### Scenario: AC-03 工件校验
- **WHEN** 检查交付 ZIP
- **THEN** 单根目录、插件、版本和外部摘要匹配，错误摘要导致校验失败，文档标出实机待测项

### Requirement: 延续默认桌面对话
安装和启动 SHALL 共用官方默认应用标识、用户数据根目录和 desktop 配置。
#### Scenario: AC-04 已使用官方桌面的同事
- **WHEN** 原用户退出桌面端并在同一账号安装新包
- **THEN** 使用现有 .dsh 或显式 DSH_HOME，保留已有会话与用户配置，重复安装不会生成第二套会话目录

### Requirement: 可复核的 Windows 回归
测试入口 SHALL 区分实际通过、失败、未执行和人工检查，并绑定候选版本。
#### Scenario: AC-05 回归结果可信
- **WHEN** 选择源码、插件或整包检查并要求严格执行
- **THEN** 未知选择、缺失输入、版本或摘要不符、命令失败均非零退出，回执将人工项和跳过项与通过项分列，候选版本后缀保持完整

### Requirement: 安装页与实际使用一致
五个插件 SHALL 提供可随包读取的中英文名称和用途，README 写明首个场景、操作与使用边界。
#### Scenario: AC-06 更新候选包
- **WHEN** 从五个 main 固定提交重新构建
- **THEN** 逐包检查安装说明、客户端和实际版本，缺失说明时中止，旧版本可升级，实机报告和本轮验证分开记录

### Requirement: 隔离的 Windows MCP 验收
验收进程 SHALL 仅使用归档自带的 Windows 扩展。
#### Scenario: AC-07 无系统级 pywin32
- **WHEN** 在 Windows x64 通过随包 Python 3.12 运行 L2/L3
- **THEN** 隔离进程从归档解析 win32、pywintypes 及 DLL，缺失时明确失败，保留 -I -S 和现有同步断言

### Requirement: 离线浏览器扩展
便携包 SHALL 提供可手动加载的 Playwright Extension。
#### Scenario: AC-08 离线加载
- **WHEN** 组装 Windows ZIP
- **THEN** 扩展摘要不符时构建失败，成功时 extensions/playwright 直接包含清单、脚本和许可，不包含用户配置或嵌套 ZIP
