# Proposal

## Why
团队要在全新 Windows 上复测同一份集成包。原版固定四个旧插件和旧宿主偏移，容易混入旧逻辑。

## What Changes
从五个 main 固定构建快照，集成官方 Windows 宿主、离线组件、可验证清单和实机交接说明。本次交付候选 ZIP，稳定版发布和 Windows 实测另行安排。

## Capabilities
### New Capabilities
- `windows-portable` 便携部署与验证
### Modified Capabilities
无。

## Impact
涉及构建脚本、安装模板、README 和测试文档。保留现有稳定版下载入口。

沿用同事已在使用的官方默认身份和会话目录。旧独立测试版的数据迁移不在范围内。

将 e2e-playbook 的 Windows 经验整理为可复用的源码、插件与整包验收入口。保留旧版基线，自动结果不代替实机签收。

## rc.11
纳入会议助手录音与纪要修复，纠正 Windows 隔离验收导入失败。保持五插件、官方用户目录及原有依赖不变。AIMem 的记忆分类和召回策略另行评估。

## rc.12
跟进会议语义交由模型判断的变更，更新候选包与模板验收说明，保留 rc.11 的可复核记录。

## AC-08 离线浏览器连接
随包提供获准后可手动加载的 Chrome / Edge 扩展，保留用户现有配置。
