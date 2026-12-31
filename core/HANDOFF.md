# MotionViewer 第三轮交接

当前维护源为本仓 Shared/。本仓仅有本地 Git 历史，迁移时请带上 .git 或使用 git bundle。工作区操作见 [总仓库指南](../README.md)，第三轮测试数字仅作历史记录。

## 从哪里改

- 公共源码只改本目录的 Shared。Web/motion-layout.js 生成公共控件，motion-ui.js 处理按钮、菜单、快捷键和性能面板，motion-interactions.js 处理时间轴、音量、平移缩放和结构面板。motion-ui.css 管公共样式。MotionShell 管 WebView2，Viewer.cs 管入口生命周期。
- QuickLook.Plugin.PagViewer、QuickLook.Plugin.SvgaViewer、QuickLook.Plugin.AlphaVideoViewer、QuickLook.Plugin.GalaceanEffectsViewer 在各自 Resources/Web 保留适配器，MotionModule.targets 供独立版和 MotionViewer 同时引用。不要手改四份 MotionCore 快照。总插件的格式接管菜单独立显示，优先级 101，关闭某项后由宿主继续匹配。普通 JSON/ZIP 的确定未命中仅复用一次，损坏 ZIP 允许重查。
- 脚本在 meta 根 scripts。技能源 quicklook-plugin-ship 已同步到六份副本。不要重新用旧脚本覆盖播放器 HTML。

## 已验证，可直接复用

- 最终五包已构建。scripts/test-motion-packages.py 核对包内页面、五份共享资源及唯一插件 DLL。四个独立仓隔离构建通过。
- scratch/r4/accept.log 记录真实 WebView2 截图 30 张、八组交互及 14 项检测回归。已修复 Alpha 暂停后打开性能面板显示零时长，新增断言通过。截图目录在日志首行。
- 两轮真实宿主均 67/67，最终结果在 scratch/host-matrix-ab4b3a0cb59f48f1b084e078c791acc5/results.csv。共存 27、仅合并 20、仅独立 20。完整回归结束后原 QuickLook 已恢复。未测试安装器升级和远程 CI。
- scratch/r4/routing.csv 是识别基准。第二轮与截图并行时一次 SVGA 回退耗时 16.982 秒，其中命中模块识别约 0.49 毫秒，命中到 View 约 10.6 秒。首轮同项 1.096 秒。根因未定，不据此宣称性能无影响。

## 按改动选择最小检查

1. 只讨论方案、改文档或落地页，无需运行插件测试。只查交接和相关文件，避免重复读长日志。
2. 只需确认产物是否一致，运行 python scripts/test-motion-packages.py 和 python scripts/sync-motion-core.py。这两项不启动宿主，包检查只比对 Web 资源和 DLL 名称。
3. 改公共代码后从根目录运行 powershell -ExecutionPolicy Bypass -File scripts/build-motion.ps1 -All。只改交互时优先跑 QuickLook.Plugin.MotionViewer/Scripts/test-menu.ps1，分别使用默认模式和 -Standalone -ModuleRoot .，使用 Windows PowerShell -STA。改检测时优先用 scripts/test-motion-detection.ps1。
4. 跨模块验收或发布前再执行 scripts/test-motion.ps1。仅在宿主行为变化或用户明确要求时另跑 scripts/test-motion-host.ps1 -RestartForTest。重启前确认授权，结束核对原路径。只排查回退可追加 -FallbackOnly。测性能时避免并行跑截图。不要自动推送。

## 最后一次定向复测记录

scratch/host-matrix-85e912c10b3541ff9671434655e81e72/results.csv 共 10/10 通过，原进程已恢复。SVGA 三次回退 1.631、1.043、1.352 秒，未重现 17 秒。PAG 一次回退 7.126 秒，仍有宿主加载耗时波动。除非用户决定专项排查，先不追加测试。
