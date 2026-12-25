## Decisions
### PPT 从锁定的 git 提交组装
`dsh-ppt` 的插件目录不含引擎。`scripts/assemble.py` 的 `stage_ppt` 在暂存区把引擎、预设、模板、主题、`third_party`、脚本复制进插件目录后 `npm pack`，排除离线启动脚本。PPT 技能复制到 `payload/skills`，因为插件本身不注册技能。

### 构建平台
本次在 Windows 上构建。`git archive` 需 `core.autocrlf=false`，否则 PPT 模板哈希校验失败。

## Impact Categories
- `packaging-contract`、`cross-repo`
