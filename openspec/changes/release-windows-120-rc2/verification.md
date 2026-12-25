## 1.2.0-rc.2 验证记录（Windows）

产物 `DSH-Portable-1.2.0-rc.2-win-x64.zip`，769120396 字节，SHA-256 `baae1d42da037d8e0985f44f888ce23f1ecc1b984e92f87678e5ff3f22ecbb32`。

| 项目 | 结果 |
| --- | --- |
| AC-01 `verify-package.ps1`、`test-gates.ps1`、L4、`openspec validate` | PASS |
| AC-02 全新 Web 安装；带 1.1.0 插件的 Web 配置原地升级并重装 | PASS：8 个插件版本一致，会话与凭据不变 |
| AC-02 Web 启动：8 个插件启用且 active，中英文插件页、Jira 页、邮件页 | PASS |
| AC-03 PPT 不装离线包 | PASS：返回 `HOST_EXEC_FAILED` |
| PPT 装离线包（仅本次会话环境变量） | `render-preview` PASS；`preflight` FAIL（路径长度与渲染器查找限制） |
| 把旧目录的 `web-home` 复制到新目录后安装 | FAIL：pnpm 拒绝旧的虚拟仓库路径；旧配置还引用已删除的 tgz |
| 桌面模式 | 未验证（本机 `DeepSeek Harness.exe` 静默退出） |
| `test-web-fallback.py` | 未运行（本机无符号链接权限） |

未验证：模型驱动的工具调用、真实 Jira、Outlook、会议录音、浏览器连接、无安全软件的干净机器。
