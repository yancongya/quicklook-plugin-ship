# 插件文件结构与 README 规范

适用于 `QuickLook.Plugin.PagViewer`、`QuickLook.Plugin.SvgaViewer`、`QuickLook.Plugin.AlphaVideoViewer`、`QuickLook.Plugin.GalaceanEffectsViewer`、`QuickLook.Plugin.MotionViewer`、`QuickLook.Plugin.PluginManager`。目标是对外形成统一的根目录、脚本入口、文档位置和 README 章节结构，同时保留各格式与管理器真正需要的专属目录。

## 文件结构

### 所有插件共有的根目录文件

```text
QuickLook.Plugin.<Product>/
├── .github/
│   ├── workflows/build.yml          # CI 构建/打包/测试入口
│   └── release-notes/<tag>.md       # 发布文案（有发布版本时需要）
├── docs/
│   ├── index.html                   # 落地页（有公开页面时）
│   └── assets/                      # README/落地页共用图片与 showcase.mp4
├── Scripts/
│   ├── build.ps1                    # 唯一构建与打包入口
│   ├── update-version.ps1           # 版本写入
│   ├── capture-screenshots.ps1      # 真实面板截图与 -Check
│   ├── release-notes-scope.js       # 发布文案范围校验
│   └── assemble-release-notes.js    # 发布文案拼装
├── AGENTS.md                        # 仓库协作规则与全局 Skill 声明
├── CHANGELOG.md
├── LICENSE
├── README.md                        # English
├── README.zh-CN.md                  # 简体中文，与英文结构对等
├── Plugin.cs                        # QuickLook IViewer 入口
├── QuickLook.Plugin.<Product>.csproj
├── QuickLook.Plugin.<Product>.sln
├── QuickLook.Plugin.Metadata.Base.config
├── QuickLook.Plugin.Metadata.config
├── Translations.config
├── .gitignore
└── .gitattributes
```

- `Scripts/pack-zip.ps1` 只作为可选的已有构建产物快速重新打包脚本；打包命名、版本和资产顺序以 `Scripts/build.ps1` 为准。
- `Scripts/test-cli.ps1`、`Scripts/test-host.ps1`、`Scripts/test-inspector.ps1`、`Scripts/record-demo.ps1`、`Scripts/mock-explorer.ps1` 按产品能力提供，不是所有插件都强制拥有；提供时统一放在 `Scripts/` 并保持 `.ps1` 为 UTF-8 BOM / PowerShell 5.1 兼容。
- `.ps1` 不放进随机目录或 `%TEMP%` 作为仓库资产；临时夹具只写 `-OutDir` 或 `scratch`。

### 独立播放器插件

```text
QuickLook.Plugin.<Format>Viewer/
├── MotionCore/                      # 共享核心同步快照，不手改；带 manifest.json
├── MotionModule.targets             # 格式模块编译声明
├── Resources/Web/                   # 格式专属 HTML/JS/CSS 与引擎资产
├── Properties/                      # 程序集元数据（按项目需要）
├── Native/                          # 原生运行库（如格式需要）
├── Probing/                         # 帧/容器/格式探测（如格式需要）
├── Samples/                         # 可公开的样例素材
├── <Product>Panel.xaml.cs           # WPF/WebView2 面板入口
└── Plugin.cs
```

- 公共 WPF/WebView2 外壳、公共 Web 控件和图层预览公共层只在 `quicklook-plugin-ship/core/Shared` 维护，通过 `sync-motion-core.py` 同步到各独立仓 `MotionCore/`。
- 本格式独有逻辑不得放进 `MotionCore/`；需要新增公开核心文件时先改 Skill 核心再同步。
- `Properties/`、`Native/`、`Probing/` 等按格式需要存在，不为了“看起来一样”创建空目录。

### 聚合播放器 `QuickLook.Plugin.MotionViewer`

聚合仓是自包含发布快照，不复制一份独立格式实现：

```text
QuickLook.Plugin.MotionViewer/
├── MotionViewer.Core/Shared/        # 共享核心同步快照（由 sync-motion-modules.py 生成）
├── pagviewer/                       # PAG 格式模块快照
├── SvgaViewer/                      # SVGA 格式模块快照
├── alphavideoviewer/                # Alpha Video 格式模块快照
├── galaceaneffectsviewer/           # Galacean Effects 格式模块快照
├── Scripts/
│   ├── build.ps1
│   ├── test-menu.ps1                # 聚合菜单/接管与独立版回退测试
│   ├── test-host.ps1
│   └── ...
├── docs/
├── Plugin.cs                        # 只做四格式路由、接管菜单与设置
└── QuickLook.Plugin.MotionViewer.csproj
```

- 四个格式目录和 `MotionViewer.Core/` 是同步快照，不在聚合仓手改；格式业务修改在对应独立插件仓完成，再由总工作区 `sync-motion-modules.py` 同步。
- 聚合仓可以直接用 `Scripts/build.ps1 -SkipVersion` 单仓构建；不要另建 `Resources/Web` 复制一份公共资源。

### 原生 WPF 插件 `QuickLook.Plugin.PluginManager`

```text
QuickLook.Plugin.PluginManager/
├── Models/                          # 数据模型
├── Services/                        # 文件/配置/插件服务
├── Localization/                    # 本地化资源
├── Tests/                           # 可独立运行的测试
├── docs/
├── Scripts/
├── Plugin.cs
└── PluginManagerPanel.xaml / .xaml.cs
```

- 管理器不引入 WebView2 播放器壳层，不需要 `MotionCore/`、`Resources/Web`、`test-inspector.ps1` 或截图/录屏模板的播放器专用脚本。

## README 结构

`README.md` 和 `README.zh-CN.md` 必须成对存在、章节顺序一一对应、链接可点、内容语义对等；英文固定标题与中文固定标题如下：

| 顺序 | English (`README.md`) | 简体中文 (`README.zh-CN.md`) |
|---|---|---|
| 1 | `# QuickLook.Plugin.<Product>` | `# QuickLook.Plugin.<Product>` |
| 2 | `## Related repositories` | `## 相关仓库` |
| 3 | `## Features` | `## 功能特性` |
| 4 | `## Screenshots` | `## 界面预览` |
| 5 | `## Installation` | `## 安装` |
| 6 | `## Usage` | `## 使用方法` |
| 7 | `## Notes and caveats` | `## 注意事项` |
| 8 | `## Requirements` | `## 系统要求` |
| 9 | `## Build from source` | `## 从源码构建` |
| 10 | `## Project structure` | `## 项目结构` |
| 11 | `### Shared core and maintenance`（仅播放器插件） | `### 共用核心与维护方式`（仅播放器插件） |
| 12 | `## Feedback` | `## 反馈` |
| 13 | `## Changelog` | `## 更新日志` |
| 14 | `## Credits & License` | `## 版权与许可` |

补充规则：

- 顶部使用居中的 Logo、shields.io 徽章和语言切换（Skill §3.1）；开头放相关仓库表，不写私有工作仓库。
- 界面预览使用 `docs/assets/` 同源图片，Markdown 表格排版，禁止裸图或原始 HTML `<img>`；没有真实截图时不拿示意图冒充实拍。
- 播放器五个仓库必须保留 `### Shared core and maintenance` / `### 共用核心与维护方式`，说明 Skill 内 `quicklook-plugin-ship/core/Shared` 是权威源、本仓 `MotionCore/` 或聚合版 `MotionViewer.Core/` 是快照、聚合版复用与独立发布边界。
- 管理器 README 不写不存在的共享核心快照段；只写自身原生 WPF 架构与独立发布边界。
- 文案中的入口、优先级、格式限制、未发布修复和只读/写操作必须与源码、测试和 CHANGELOG 一致；未发布内容标注 `Unreleased`。
- 项目结构章节使用目录树加简短注释，不把构建产物、临时目录或 `scratch/` 写进结构说明。
- English 标题统一用 `## Screenshots`（不要写 `## Preview`），与 Skill 模板 `templates/README.en.skeleton.md` 一致。
