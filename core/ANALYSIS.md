# 四个预览插件的源码对照与改造边界

## 结构选择

QuickLook/QuickLook/PluginManager.cs 会按优先级尝试 CanHandle，并为实际预览再创建实例。因此不能用入口字段保存上一次识别结果。插件基类负责 Prepare、View、Cleanup，四个 Format 分别实现识别与面板创建。合并版仅导出一个具体 IViewer。优先级 101，开启时先于这四个独立版。禁用后 Candidate 跳过相应模块，后续由宿主匹配。配置写入 SettingHelper.LocalDataPath 下的 MotionViewer.formats，按行记录禁用项。默认全开，至少保留一项，避免失去重新进入菜单的入口。

先由 SupportsPath 按扩展名筛选，只有候选格式才查接管开关并执行 CanHandle。已命中时 View 只选择适配器。菜单写入即时更新进程缓存，外部改动在下次匹配且缓存过期（5 秒）后读取。Alpha 的容器与帧探测缓存沿用 60 秒有效期。合并版明确判为普通视频时，当前线程的独立版可在 1 秒内按路径、长度、修改时间及尺寸复用一次结论。更改像素识别规则时同步更新 NegativeSlot 版本。Unknown 不共享。

四个项目都面向 net462、QuickLook.Common 4.5.0 和 WebView2 1.0.2739.15。前三份 XAML 去掉类名后布局一致，Galacean 原先的加载文案和宽度不同。现在共享 MotionShell.xaml、加载、环境、拖窗、DPI、翻译、主题基础值、消息处理、PNG 与剪贴板、释放。Galacean 保留单独的主题变量与场景错误页。PAG 与 SVGA 的二进制传输曾使用 System.Text.Json，现在与另外两款复用框架内置序列化器。JS 侧共用 motion-ui.js、motion-ui.css 和性能采样器。独立版仅在缺少上级 Shared 时编译 MotionCore 快照。

## 格式边界

| 模块 | 识别和优先级 | 播放适配与保留能力 |
|---|---|---|
| PAG | 0，扩展名和 PAG 文件头 | libpag JS/WASM、图层及标记、文字图片替换 |
| SVGA | 10，扩展名和 ZIP/zlib 文件头 | JSZip、SVGA 解码和版本兼容 |
| Alpha Video | 100，强制命名、vapc、容器及像素探测 | 视频流范围请求、WebGL 合成、布局与蒙版模式 |
| Galacean | 20，JSON 顶层字段与 ZIP 场景检查 | 场景目录、ZIP 资源代理、运行时扩展、结构和性能面板 |

页面入口、引擎播放时钟、元数据内容和格式特有样式由各格式维护。统一按钮和手势向适配层调用回调。不要把解码器、所有格式的播放状态或导航白名单塞进共享壳。只加载命中页面的运行时。合并包内 SVGA 使用 player.html，Galacean 映射到 galacean-player.html，翻译分别放在 Translations 下。

## 第三轮公共 UI 与交互

四份播放器 HTML 相比本轮开始合计减少 774 行。这个数字仅统计格式入口文件，未扣除新增共享代码。修改公共 UI 时直接编辑本目录的 Shared/Web，独立仓内的 MotionCore 由同步脚本生成。

| 位置 | 维护内容 |
|---|---|
| motion-layout.js | 根据 data-features 和 data-metrics 生成工具栏、播放控件、时间轴、音量、结构头和性能面板。 |
| motion-ui.js、motion-ui.css | 公共样式、按钮、背景手势、自动隐藏、按键、性能面板拖动缩放与复位，以及合并版接管菜单。 |
| motion-interactions.js | 时间轴拖动与提交、音量滚轮、固定画布缩放与平移、结构搜索与宽度、PAG 和 SVGA 弹层互斥。 |
| 各格式页面 | 引擎时间换算和播放状态、专属菜单和数据、格式特有样式。Galacean 的画布随场景动态创建，保留场景内手势。Alpha 暂停后打开面板立即读取当前采样和时长。 |

Galacean 对普通 JSON 和 ZIP 的确定未命中结果可由同线程的独立版复用一次，要求路径、长度、UTC 修改时间一致且间隔小于一秒。更换检测规则须同步更新 MissSlot 版本。损坏 ZIP 或读取错误允许重新检测。

### 本地验收

- 五包分别构建并检查包内页面、共享资源和插件程序集名称。四个独立模块使用本机 NuGet 缓存和独立的源码副本构建通过。
- WebView2 运行四个独立入口和合并包的四个模块，另测合并版 ZIP。截图 30 张。八组交互、14 项识别回归通过。
- QuickLook 隔离便携副本共存 27 项、合并版 20 项、独立版 20 项均通过。记录窗口标题、插件入口、加载事件与扫描次数。外部设置修改后等待缓存更新，验证关闭接管的回退。测试已恢复原进程。未执行安装器升级、发布或远程 CI。
- 原始记录位于本机 host-matrix-ab4b3a0cb59f48f1b084e078c791acc5/results.csv 和 scratch/r4/accept.log。宿主与截图并行运行，宿主时间不作为独立性能基准。

### 本机识别耗时

measure-motion.ps1 -BothFirst 的 CanHandle 热态耗时，单位毫秒。每组运行 20 次取均值，重复五组取中位数。只包含路由和格式判定，不包含 WebView2 启动和播放引擎加载。各格式依赖本机文件缓存，不能据此推算其他机器的冷启动时间。

| 样本 | 四个独立版 | 合并版 | 共存 |
|---|---:|---:|---:|
| repos.json | 0.53808 | 0.50476 | 0.82632 |
| ordinary.zip | 1.54578 | 1.6275 | 1.704 |
| flower.json | 6.0237 | 5.96536 | 5.7436 |
| find-flower.zip | 6.73638 | 6.47096 | 6.15673 |

## UI 对齐与脚本核查

核对工作区脚本、子仓脚本、历史文件名及 skill。audit_alignment.py 原先只检查项目和发布元数据，sync_replicas.py 只同步 skill。临时目录 ql-bg-behavior-test.ps1 检查短按、长按、松手和右键，galacean-ui-test.ps1 与 galacean-func-test.ps1 使用真实面板检查弹层、性能与导出，alpha-auto-test.ps1 使用宿主交互。未定位到曾批量重写四份 HTML 的脚本，无法确认它的所有变换。保留已有选择器，用 Core 直接提供通用实现。新测试覆盖接管菜单、长按松手、关闭和右键。旧 PAG/SVGA 截图脚本收到 ready 后自行发送文件，现移除重复注入，等待真实 loaded。

## 逐文件清单

下表按改造前文件路径列出开发源码、运行库及构建脚本。行数取快照，第三方运行库与二进制仅按用途列出。文档站、样例、构建产物和 skill 副本不计入播放器源码。

### QuickLook.Plugin.PagViewer

| 原路径 | 原行数 | 去向与理由 |
|---|---:|---|
| .github/workflows/build.yml | 115 | 保留。独立工程、发布配置或元数据。 |
| Native/LibPagNative.cs | 79 | 保留。PAG 原生绑定与类型声明。 |
| Native/LibPagTypes.cs | 50 | 保留。PAG 原生绑定与类型声明。 |
| Native/PagDllResolver.cs | 69 | 保留。PAG 原生绑定与类型声明。 |
| PagViewerPanel.xaml | 51 | Core。使用同一份 MotionShell.xaml。 |
| PagViewerPanel.xaml.cs | 354 | 适配。继承 MotionShell，保留导航、源数据传输与资源回收。 |
| Plugin.cs | 73 | 拆分。宿主生命周期进 Viewer，格式判定与面板创建留在 Format。 |
| Properties/AssemblyInfo.cs | 19 | 保留。独立程序集身份与版本。 |
| QuickLook.Plugin.Metadata.Base.config | 6 | 保留。独立工程、发布配置或元数据。 |
| QuickLook.Plugin.Metadata.config | 6 | 保留。独立工程、发布配置或元数据。 |
| QuickLook.Plugin.PagViewer.csproj | 65 | 适配。导入 MotionModule.targets 和 MotionCore.targets。 |
| QuickLook.Plugin.PagViewer.sln | 25 | 保留。独立工程、发布配置或元数据。 |
| Resources/Web/libpag.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/libpag.wasm | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/pag-player.html | 2265 | 适配。共享工具栏按钮、逐帧、色板手势和样式，保留引擎与专用视图。 |
| Scripts/assemble-release-notes.js | 135 | 保留。独立产品发布说明。 |
| Scripts/build.ps1 | 45 | 保留。各自的包名、编译和打包入口。 |
| Scripts/capture-screenshots.ps1 | 401 | 适配。增加 BundleBin，复用独立版样例、相机和界面状态。 |
| Scripts/pack-zip.ps1 | 10 | 保留。按现有 Release 目录快速打包。 |
| Scripts/release-notes-scope.js | 184 | 保留。独立发布范围。 |
| Scripts/update-version.ps1 | 38 | 保留。仅处理各自版本。 |
| Translations.config | 111 | 适配。共享加载器，保留各格式词条。 |

### QuickLook.Plugin.SvgaViewer

| 原路径 | 原行数 | 去向与理由 |
|---|---:|---|
| .github/workflows/build.yml | 115 | 保留。独立工程、发布配置或元数据。 |
| Plugin.cs | 82 | 拆分。宿主生命周期进 Viewer，格式判定与面板创建留在 Format。 |
| Properties/AssemblyInfo.cs | 19 | 保留。独立程序集身份与版本。 |
| QuickLook.Plugin.Metadata.Base.config | 6 | 保留。独立工程、发布配置或元数据。 |
| QuickLook.Plugin.Metadata.config | 6 | 保留。独立工程、发布配置或元数据。 |
| QuickLook.Plugin.SvgaViewer.csproj | 64 | 适配。导入 MotionModule.targets 和 MotionCore.targets。 |
| QuickLook.Plugin.SvgaViewer.sln | 25 | 保留。独立工程、发布配置或元数据。 |
| Resources/Web/jszip-utils.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/jszip.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/perf-profiler.js | 246 | Core。统一性能采样与统计。 |
| Resources/Web/player.html | 2033 | 适配。共享工具栏按钮、逐帧、色板手势和样式，保留引擎与专用视图。 |
| Resources/Web/svga.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Scripts/assemble-release-notes.js | 135 | 保留。独立产品发布说明。 |
| Scripts/build.ps1 | 45 | 保留。各自的包名、编译和打包入口。 |
| Scripts/capture-screenshots.ps1 | 397 | 适配。增加 BundleBin，复用独立版样例、相机和界面状态。 |
| Scripts/pack-zip.ps1 | 10 | 保留。按现有 Release 目录快速打包。 |
| Scripts/release-notes-scope.js | 184 | 保留。独立发布范围。 |
| Scripts/update-version.ps1 | 38 | 保留。仅处理各自版本。 |
| SvgaViewerPanel.xaml | 51 | Core。使用同一份 MotionShell.xaml。 |
| SvgaViewerPanel.xaml.cs | 353 | 适配。继承 MotionShell，保留导航、源数据传输与资源回收。 |
| Translations.config | 86 | 适配。共享加载器，保留各格式词条。 |

### QuickLook.Plugin.AlphaVideoViewer

| 原路径 | 原行数 | 去向与理由 |
|---|---:|---|
| .github/workflows/build.yml | 115 | 保留。独立工程、发布配置或元数据。 |
| AlphaVideoViewerPanel.xaml | 51 | Core。使用同一份 MotionShell.xaml。 |
| AlphaVideoViewerPanel.xaml.cs | 552 | 适配。继承 MotionShell，保留导航、源数据传输与资源回收。 |
| Plugin.cs | 103 | 拆分。宿主生命周期进 Viewer，格式判定与面板创建留在 Format。 |
| Probing/FrameProbe.cs | 461 | 保留。解码帧及像素判定。 |
| Probing/Mp4Probe.cs | 460 | 保留。容器、布局与 vapc 元数据。 |
| Properties/AssemblyInfo.cs | 17 | 保留。独立程序集身份与版本。 |
| QuickLook.Plugin.AlphaVideoViewer.csproj | 66 | 适配。导入 MotionModule.targets 和 MotionCore.targets。 |
| QuickLook.Plugin.AlphaVideoViewer.sln | 25 | 保留。独立工程、发布配置或元数据。 |
| QuickLook.Plugin.Metadata.Base.config | 6 | 保留。独立工程、发布配置或元数据。 |
| QuickLook.Plugin.Metadata.config | 6 | 保留。独立工程、发布配置或元数据。 |
| Resources/Web/alpha-compositor.js | 240 | 保留。Alpha 视频专有着色器。 |
| Resources/Web/alpha-player.html | 2181 | 适配。共享工具栏按钮、逐帧、色板手势和样式，保留引擎与专用视图。 |
| Resources/Web/perf-profiler.js | 246 | Core。统一性能采样与统计。 |
| Scripts/assemble-release-notes.js | 135 | 保留。独立产品发布说明。 |
| Scripts/build.ps1 | 45 | 保留。各自的包名、编译和打包入口。 |
| Scripts/capture-screenshots.ps1 | 345 | 适配。增加 BundleBin，复用独立版样例、相机和界面状态。 |
| Scripts/pack-zip.ps1 | 10 | 保留。按现有 Release 目录快速打包。 |
| Scripts/release-notes-scope.js | 184 | 保留。独立发布范围。 |
| Scripts/test-cli.ps1 | 260 | 保留。Alpha 探测与功能测试。 |
| Scripts/update-version.ps1 | 38 | 保留。仅处理各自版本。 |
| Translations.config | 66 | 适配。共享加载器，保留各格式词条。 |

### QuickLook.Plugin.GalaceanEffectsViewer

| 原路径 | 原行数 | 去向与理由 |
|---|---:|---|
| GalaceanSceneDetector.cs | 100 | 保留。场景内容检查。 |
| GalaceanViewerPanel.xaml | 51 | Core。使用同一份 MotionShell.xaml。 |
| GalaceanViewerPanel.xaml.cs | 651 | 适配。继承 MotionShell，保留导航、源数据传输与资源回收。 |
| Plugin.cs | 77 | 拆分。宿主生命周期进 Viewer，格式判定与面板创建留在 Format。 |
| Properties/AssemblyInfo.cs | 17 | 保留。独立程序集身份与版本。 |
| QuickLook.Plugin.GalaceanEffectsViewer.csproj | 68 | 适配。导入 MotionModule.targets 和 MotionCore.targets。 |
| QuickLook.Plugin.GalaceanEffectsViewer.sln | 24 | 保留。独立工程、发布配置或元数据。 |
| QuickLook.Plugin.Metadata.Base.config | 6 | 保留。独立工程、发布配置或元数据。 |
| QuickLook.Plugin.Metadata.config | 6 | 保留。独立工程、发布配置或元数据。 |
| Resources/Web/effects.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/perf-profiler.js | 242 | Core。统一性能采样与统计。 |
| Resources/Web/player.html | 2696 | 适配。共享工具栏按钮、逐帧、色板手势和样式，保留引擎与专用视图。 |
| Resources/Web/plugin-dom-content.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/plugin-ffd.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/plugin-gui.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/plugin-ktx2.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/plugin-model.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/plugin-multimedia.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/plugin-orientation-transformer.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/plugin-rich-text.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Resources/Web/plugin-spine.min.js | — | 保留。引擎运行库或格式专用扩展，按页面引用。 |
| Scripts/build.ps1 | 45 | 保留。各自的包名、编译和打包入口。 |
| Scripts/capture-screenshots.ps1 | 326 | 适配。增加 BundleBin，复用独立版样例、相机和界面状态。 |
| Scripts/pack-zip.ps1 | 10 | 保留。按现有 Release 目录快速打包。 |
| Scripts/test-host.ps1 | 232 | 复用。提供命名管道、正反例、窗口标题和截图检查。 |
| Scripts/update-version.ps1 | 38 | 保留。仅处理各自版本。 |
| Translations.config | 79 | 适配。共享加载器，保留各格式词条。 |


