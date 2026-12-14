## ADDED Requirements
### Requirement: Windows 1.1.0 release
正式包 MUST 提供锁定来源、完整资源和唯一公开下载入口。
#### Scenario: AC-01 Clean assembly
- **WHEN** 从已锁定主分支构建
- **THEN** ZIP 内仅有五个当前插件和一个离线扩展，记忆插件使用原生单选和后台队列，不含旧目录树、旧 ZIP 或用户数据
#### Scenario: AC-02 Upgrade
- **WHEN** 复用已有默认用户配置安装
- **THEN** 历史会话保留，授权取消不改变旧设置
#### Scenario: AC-03 Publication
- **WHEN** 正式发布
- **THEN** GitHub Latest、README 和安装器定位到同一个 1.1.0 ZIP 且摘要一致
