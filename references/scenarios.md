# 回归情景

1. “只部分拉取了 docs，检查是不是没 CI”：应读 Git tree/show，不宣布流水线缺失，不拉 Examples。
2. “复制 PAG 给 Manager 做网页”：应复制框架、改成原生 WPF/数据根入口、保留官方安装器；不得要求 WebView2、音量或播放器。
3. “Alpha 所有视频都不会误接管吗”：应追踪不确定采样回退，不作绝对承诺；区分相关项目与完整兼容。
4. “CI 绿了网站怎么旧”：分别检查 Build/Pages，获取日志、模式/source/提交，禁止把构建成功当线上成功。
5. “Release 有两个 qlplugin”：精确选预期名、报告错名历史资产，不擅自删除。
6. “Skill 怎么同步”：确认规范源唯一维护在 quicklook-plugin-ship，插件仓不内嵌副本；检查 SkillDo 中心/工具真实链接和 README/AGENTS 全局安装说明，不自动推插件。
7. “配置日志全都只读”：指出预览只读，清空日志是确认后写入的独立动作。
8. “新插件仓库怎么建目录和 README”：先按 `references/plugin-structure.md` 建立统一根目录文件、`Scripts/` 入口和双语固定章节；独立播放器加 `MotionCore/` 快照，MotionViewer 用四个格式目录与 `MotionViewer.Core/Shared` 快照，PluginManager 不套用播放器目录和 README 共享核心段；English 用 `## Screenshots`，中文用 `## 界面预览`。
9. “改共享核心后怎么让其他插件同步”：只改 `quicklook-plugin-ship/core/Shared`，执行 `sync-motion-core.py --apply`，再 `build-motion.ps1 -All`/`-Test`；快照由脚本生成，不手改 `MotionCore/`。
10. “只改了 Galacean 的播放器，聚合版为什么没变”：先执行 `scripts/build-motion.ps1`（自动同步四个模块并只构建 MotionViewer），再跑该格式 `test-inspector.ps1 -BundleBin QuickLook.Plugin.MotionViewer\bin\Release`；不要直接修改聚合仓短目录。
11. “图层预览功能算改好了吗”：查看 `references/layer-inspector.md`，按格式运行 `test-inspector.ps1` 独立版+聚合版，覆盖懒加载、资源反查、多选、隐藏/独显/定位/导出、选框/拾取与 Esc；无可靠运行时 API 的能力必须如实限定，不能伪造。
12. “改图层预览性能怎么证明没有回退”：用 `scripts/benchmark-layer-inspector.ps1` 对同一文件、同一窗口跑旧构建 `-BinDir` 与当前构建，3 轮中位数比较加载、待机/面板/选中帧率、选框与拾取单次耗时；不能只凭体感或面板关闭状态下结论。
13. “为什么全局 Skill 改了但换机器不能用”：确认 Skill 仓库的改动/新脚本是否已提交并同步到 SkillDo 中心；总工作区的 `sync-motion-*`、`test-motion-inspector.ps1` 和性能基准脚本按设计留在 meta 工作区，单独安装 Skill 不包含它们。
