## AC-01
- 核对五个远端 main，锁定 AIMem 2af9990。其余四包与 rc.13 摘要完全一致。AIMem 0.1.34 含后台任务与原生 pick_count 选择，运行时和客户端与源码一致，无 outlook-tree.ps1。
- 使用 scripts/assemble.py 和 scripts/build-package.ps1 生成 DSH-Portable-1.1.0-win-x64.zip。共 716644241 字节、8294 个文件。SHA-256 为 1B59E4CD1E3F9A2FD60A796B7A1699E4DC5130169EC795BD4258F5E608BD73F5。
- 全量 CRC、重复路径、内嵌旧包、用户目录、五个插件摘要、九个技能、扩展 16 个文件及版本清单通过。外部版本清单另含 ZIP 大小与摘要。test-mcp-vendor.py 通过路径与缺 DLL 反例，未加载 Windows DLL。
- run-gates.ps1 严格执行 F0、L1、L4、L5，6 通过、1 人工、0 失败。AIMem 核心 231 通过、1 跳过，插件 Python 66 通过，Node 32 通过、1 跳过。test-gates.ps1 的 8 个反例均通过。OpenSpec 2 项严格校验通过。
## AC-02
- mac-upgrade.py 使用隔离 macOS DSH CLI，rc.13 安装、升级、重装和外部开发链接检查四轮通过，保留合成会话与配置。Electron 输出 task_name_for_pid 警告但退出码为 0。
- Outlook 使用模拟 COM 验证连续选择、拒绝、取消及自动续跑。未完成 Windows 原生 Outlook、桌面面板、实际 BGE、录音和浏览器实机验证。操作见 docs/E2E.md。
## AC-03
GitHub v1.1.0 指向 3fe2c52427d0886ddece983e5def0d37fcfdb0bc。正式发布前逐一核对 ZIP 和 SHA256SUMS.txt 远端摘要。发布后默认安装器使用的 releases/latest 返回 v1.1.0，draft 和 prerelease 均为 false，两个资产为 uploaded，下载地址与 README 一致。未实际运行 Windows 在线安装器。
