# 共用播放器与回归流程

## 架构与仓库边界

- **共享核心**：Skill 仓库内的 `quicklook-plugin-ship/core/Shared` 是唯一维护源，负责 WPF 外壳、WebView2 生命周期、消息桥接、导出、界面语言、公共按钮与背景交互、性能采样和通用 Web 布局/交互（`motion-layout.js`、`motion-ui.js`、`motion-interactions.js`、`motion-ui.css`、`perf-profiler.js`）。
- **独立格式插件**：`QuickLook.Plugin.PagViewer`、`QuickLook.Plugin.SvgaViewer`、`QuickLook.Plugin.AlphaVideoViewer`、`QuickLook.Plugin.GalaceanEffectsViewer` 各自维护 `Plugin.cs` 中的 `Format.SupportsPath` / `CanHandle` 与独立版 `Priority`（PAG 0、SVGA 10、Galacean 20、Alpha 100）、面板适配器、`Resources/Web` 格式脚本与引擎运行库。`MotionModule.targets` 声明模块 C# 文件，独立版和聚合版同时引用。
- **共享快照**：四个独立仓的 `MotionCore/` 是 `scripts/sync-motion-core.py` 从 `quicklook-plugin-ship/core/Shared` 生成的快照，附 `manifest.json` 哈希校验。禁止手改 `MotionCore/`；先改共享核心，再同步并验证独立版与聚合版。
- **聚合预览插件 MotionViewer**：`Plugin.cs` 只负责 Priority 101、四格式路由和逐项接管菜单/`MotionViewer.formats`，复用共享核心和四个格式模块，不重复格式判定或播放实现。总工作区构建时，`scripts/build-motion.ps1` 先执行 `sync-motion-core.py --apply` 同步快照，再执行 `sync-motion-modules.py --apply` 将四个模块和共享核心同步到唯一的 `QuickLook.Plugin.MotionViewer/` 并构建。总工作区入口转发给 Skill 的 `scripts/build-motion.ps1 -Workspace <总工作区>`。单仓克隆直接运行仓内 `Scripts/build.ps1 -SkipVersion`，无需安装联编环境；共享核心修复或格式模块业务更新会在总预览插件下一次构建时自动进入聚合版。`-All` 同时构建四个独立插件和聚合版，每个安装包仍由各自 `Scripts/build.ps1` 生成。
- **发布边界**：公开聚合版仓库 `QuickLook.Plugin.MotionViewer` 内的 `MotionViewer.Core/Shared` 与四个格式目录是从总工作区同步的发布快照，独立插件仍各自保留 Priority、安装包和 Release；公开发布走各仓自己的版本与 CI 流程，不把本地构建当成远端自动更新。
- **README 说明要求**：五个播放器仓的中英文 README 都要说明上述业务边界、`MotionCore` 快照不可手改、聚合版复用与下一次构建自动更新、独立版 Priority/发布边界，并在项目结构后给出对等的“共用核心与维护方式 / Shared core and maintenance”段落。

## 框架定位、优点与代价

共享核心把四个播放器的公共宿主集成面收敛到一个 Skill 内的源码目录，而不是维护第五个独立 Git 仓库：

- 权威源只有 `quicklook-plugin-ship/core/Shared`。四个独立播放器各自保留 `MotionCore/` 同步快照；聚合插件 `QuickLook.Plugin.MotionViewer` 保留 `MotionViewer.Core/Shared` 和四个格式模块快照，并由 Priority 101 的接管菜单统一路由。
- 公共层负责 WPF/WebView2 壳层、消息桥接、导出、界面语言、公共控件与交互、背景、性能采样、通用 Web 布局和图层预览公共层；格式识别、播放适配、专属 UI 和引擎运行库仍在各独立插件。

优点：

- **单一维护源**：公共外壳和交互修复一次，四个独立版和聚合版通过同步脚本获得同一份实现，减少多仓漂移和重复修 Bug。
- **格式模块仍可独立演进**：独立插件保留自己的检测、Priority、安装包和发布节奏；不依赖总工作区和 Skill 也可使用已同步的 `MotionCore/` 构建。
- **聚合版不重复实现**：MotionViewer 只维护路由和接管开关，直接复用四个格式模块及共享核心快照。
- **同步可审计**：独立快照带 `manifest.json` 哈希，手改会被同步脚本拒绝覆盖；聚合版同步另有变更清单。
- **文档和工具同仓**：核心源码在 Skill 内，构建、测试、README 规范和版本记录可随 Skill 一起迁移；不再需要单独同步一个本地 Core 仓库。
- **自动化入口集中**：`build-motion.ps1` 默认先同步再构建聚合版，`-All`/`-Test` 覆盖五个包，支持 `-SyncOnly` 和 `-Watch`。

代价与限制：

- **Skill 体积和职责增大**：Skill 不只是一份规范，也携带共享核心源码；核心变更需要按 Skill 变更一起评审和分发。公开 Skill 仓库会包含这份公共源码（它本来也会以 `MotionCore/` 快照形式进入公开插件仓库）。
- **仍存在快照副本**：四个独立插件和聚合插件里的核心文件是生成快照，不是实时链接；改完公共核心必须同步并分别提交到相关仓库，不能只改 Skill 期望插件自动变化。
- **不能手改快照**：`MotionCore/` 和聚合版 `MotionViewer.Core/Shared` 的本地修改会被同步脚本拦截或覆盖，格式专属逻辑必须放到对应格式模块。
- **联编工具仍依赖总工作区**：当前最小迁移方案只把核心源码放入 Skill，`scripts/sync-motion-core.py`、`sync-motion-modules.py`、`Common.ps1` 和测试入口仍在总工作区 `scripts/`；单独安装全局 Skill 不能凭空完成跨仓同步，必须配合总工作区或把这些脚本一并迁移。
- **公共改动回归面较大**：共享层变更要验证独立版、聚合版、包内容、宿主、图层预览和性能相关基线，验证成本高于单插件改动。

## 使用方法

1. 修改公共层：只编辑 `quicklook-plugin-ship/core/Shared`，不改各仓 `MotionCore/` 或聚合版 `MotionViewer.Core/Shared`。
2. 检查与同步：在总工作区运行 `python scripts\sync-motion-core.py`；确认后用 `--apply` 更新四个独立快照。构建脚本也会自动执行同步；有本地手改冲突会停止。
3. 构建：`powershell -ExecutionPolicy Bypass -File scripts\build-motion.ps1` 同步核心和四个格式模块后构建 MotionViewer；加 `-All` 构建四个独立版和聚合版；加 `-Test` 再跑 Full 回归；`-SyncOnly` 只同步；`-Watch` 监听源码。
4. 单插件开发：修改格式模块后可直接在插件仓运行 `Scripts\build.ps1 -SkipVersion`；涉及公共层时先同步核心，再构建并验证该独立版与聚合版。图层预览用 `Scripts\test-inspector.ps1`，聚合版测试传 `-BundleBin QuickLook.Plugin.MotionViewer\bin\Release`。
5. 统一验收：`quicklook-plugin-ship\scripts\test-motion.ps1 -Workspace <工作区> -Suite Check|Full|Inspector|Offline|Landing|Performance|Host`；Host 仅在确认可重启 QuickLook 时附加 `-RestartForTest`。
6. 发布前按 `SKILL.md` 与 `checklist.md` 确认；本地开发和测试不打 tag、不升版本、不推送，提交前需要用户确认。

## 共用层内容

Skill 仓库的 `quicklook-plugin-ship/core/Shared` 维护 WPF、WebView2 生命周期、消息、导出、语言、基础按钮、背景交互、性能采样和图层预览公共层。具体格式的文件识别、播放引擎、参数、资源访问和特有界面留在四个独立仓。新增 C# 文件写入对应 MotionModule.targets，独立版和合并版同时引用。新增外部依赖还需核对两个 csproj。MOTION_BUNDLE 条件下禁用独立版入口。

图层预览的公共实现（`Web/motion-inspector.js`、`Web/motion-inspector.css` 与 `MotionShell.xaml.cs` 的 `saveAsset`）由共享核心统一维护；各格式只在自身 `Resources/Web` 适配结构树行、资源解析、动作能力、选框和画布拾取。验收、能力矩阵、GE 选框/拾取约束、各格式 `test-inspector.ps1` 与性能基准见 [layer-inspector.md](layer-inspector.md)。

## 播放器接入

四个 Resources/Web 播放页先声明 topBar、controls、volumeLayer、perfOverlay 等容器，再依次同步加载 motion-layout.js、motion-ui.js、motion-interactions.js，最后执行格式脚本。禁止异步加载导致控件尚未挂载。data-features 选择标记、原生拖动条、双图标、初始静音、紧凑头部等能力，data-metrics 指定性能行。专属按钮放入相应容器。各适配器负责翻译、播放引擎和数据更新。

通过 bindTimeline 提交帧或时间，通过 bindAudio 读写引擎音量。固定画布使用 bindViewport，动态重建的 Galacean 画布使用自己的生命周期。结构面板用 bindStructure，性能面板用 bindPerfPanel。bindShortcuts 在输入框和接管菜单中让出按键。公共控件改动后运行 scripts/audit_alignment.py --workspace 工作区路径，检查 motionCore 各项的 sharedPlayerOrder、sharedBindings 和 staleFiles。旧 UI 对齐脚本不得重新注入已抽离的 HTML 或监听器。

## 本地开发

在 meta 根目录使用 Windows PowerShell 5.1。脚本保存 UTF-8 BOM。各插件在预期分支构建，避免 tag 和版本变化。

```powershell
python scripts/sync-motion-core.py
powershell -ExecutionPolicy Bypass -File scripts/build-motion.ps1 -Test
powershell -ExecutionPolicy Bypass -File scripts/test-motion-offline.ps1
powershell -ExecutionPolicy Bypass -File scripts/test-motion-inspector.ps1
```

第一条只检查，快照过期时在确认源改动后执行同步脚本加 --apply。构建也会自动同步，有手改冲突时停止。开发期间加 -Watch 可监听源文件并重建 MotionViewer。每个安装包仍由自己的 Scripts/build.ps1 生成。单独克隆时在插件根运行 Scripts/build.ps1 -SkipVersion，快照及其 manifest.json 必须一起纳入版本控制。

只改一个格式插件时：先运行该仓 `Scripts/test-inspector.ps1`，再运行 `scripts/build-motion.ps1`（默认同步并只构建 MotionViewer），最后用 `-BundleBin QuickLook.Plugin.MotionViewer/bin/Release` 复测；改共享核心时先 `sync-motion-core.py --apply`，再 `-All` 或 `-Test` 验证独立版与聚合版。`build-motion.ps1 -Test` / `-Suite Full` 末尾也会运行总工作区的 `scripts/test-motion-inspector.ps1`。修改图层预览或性能相关行为后按 `references/layer-inspector.md` 补跑专项断言和 `scripts/benchmark-layer-inspector.ps1`。

## 分层验证

共存性能检查用 powershell -STA -ExecutionPolicy Bypass -File scripts/measure-motion.ps1 -BothFirst -Output scratch/routing.csv。该脚本只测 CanHandle 链路。首次耗时与预热后的中位数分开记录，改变首测顺序需重新启动测试进程。合并版优先级 101，先按扩展名选模块，再查缓存开关。菜单内修改即时更新，外部修改最多缓存五秒。匹配失败时宿主继续遍历，普通 JSON、ZIP 的确定未命中结果允许独立版复用一次。同线程、路径、长度和 UTC 修改时间一致且间隔小于一秒才有效。检测规则改变时更新 GalaceanSceneDetector.MissSlot 的版本。损坏 ZIP、读取异常及命中结果不得复用。Alpha 只跨程序集复用同线程、同文件、短时间内明确判定的 NotAlpha，改变像素规则要更新 FrameProbe.NegativeSlot 版本。不可缓存 Unknown。

- -Test 构建五包，再调用 scripts/test-motion.ps1。已有安装包可单独执行后者。完整测试先用 scripts/test-motion-packages.py 比对五个实际压缩包中的共享脚本、样式、各格式页面和唯一插件 DLL 名称。源码更新后需先重建五包。各仓 capture-screenshots.ps1 用真实面板并提供 -BundleBin，截图输出到 scratch，-Check 单独检查 README 的已有素材。不要在测试里代替插件发送 ready 或 loadFile。
- QuickLook.Plugin.MotionViewer/Scripts/test-menu.ps1 由测试入口启动独立 STA 进程，使用临时设置。合并版检查唯一入口和四种接管开关，-Standalone -ModuleRoot . 从四个 bin/Release 加载独立入口，检查没有接管菜单。两组都检查 Alpha 暂停后打开面板的时长、背景长按和右键、面板拖动和缩放、时间轴、音量、输入框快捷键隔离及适用的画布缩放。完整 test-motion.ps1 还执行 test-motion-detection.ps1，覆盖普通 JSON/ZIP 复用和文件更新。-BundleOnly 跳过独立版和跨程序集检测。隔离构建测试复制源码至临时目录，使用空包源和已有 NuGet 缓存。
- 获得重启授权后在 meta 根执行 powershell -STA -ExecutionPolicy Bypass -File scripts/test-motion-host.ps1 -RestartForTest。要求有一个运行中的 QuickLook。脚本使用隔离便携副本，依次测共存、仅合并、仅独立，核对窗口标题、实际入口、加载事件、普通文件扫描次数和关闭接管后的回退。最后核对 Restored 及原进程路径。QL_MOTION_TRACE_DIR 只用于诊断。宿主窗口出现和加载耗时分别记录，不能当作首帧或 CanHandle 耗时。排查回退延迟时单独加 -FallbackOnly，只运行共存切换并重复检查 SVGA 回退。results.csv 中 matchMs 是命中模块内部的 CanHandle 耗时，未含扩展名和开关筛选，hitToViewMs 是命中后到进入 View 标记的间隔。
- 真实宿主验收使用已装待测包的 QuickLook，执行 QuickLook.Plugin.MotionViewer/Scripts/test-host.ps1 -ScreenshotDir 指定目录。需确认窗口标题及画面。共存时关闭一项再开同一文件，确认独立版接手。宿主测试会切换预览窗口，重启正在使用的实例前先取得授权，隔离便携副本退出后恢复原进程。
- 图层预览专项测试：SVGA、PAG、Galacean、AlphaVideo 各有 `Scripts/test-inspector.ps1`，均支持 `-BundleBin` 与 `-OutDir`；总工作区 `scripts/test-motion-inspector.ps1` 统一跑四个格式的独立版与聚合版，Skill 可用 `scripts/test-motion.ps1 -Workspace . -Suite Inspector`。断言应覆盖懒加载/关闭回收、资源去重与反查、多选、隐藏/独显/定位/导出、选框与拾取（Galacean 已接画布 `hitTest`），以及 Esc；能力边界和已知限制按 `references/layer-inspector.md` 如实声明，不能伪造单层渲染或原始素材导出。
- 性能基准：`scripts/benchmark-layer-inspector.ps1` 在离屏 WPF + WebView2 中测量加载、待机/面板打开/选中选框帧率、冷缓存选框计算与画布拾取；改动前基线通过 `-BinDir` 传旧构建目录，各跑 3 轮取中位数，原始 JSON 保存到 scratch。测试结果和数字只写实测值，不抄历史结论。
- Alpha 的 Scripts/test-cli.ps1 可独立运行，-VerifyFeatures 涉及导出与剪贴板。发布时分别记录源码、构建、面板、宿主及安装器结果。监听构建只在本地生效，不能推断远端 CI 状态。

