# QuickLook 播放器共享核心（Skill 内）

本目录位于 `quicklook-plugin-ship` Skill 仓内，是 QuickLook 动效播放器族共享核心的唯一权威源码，不再维护独立的 `MotionViewer.Core` Git 仓库。

## 职责

- `Shared/` 是唯一权威源：公共 WPF 外壳、WebView2 生命周期、消息桥接、导出、界面语言、公共播放控件、背景交互、性能采样、通用 Web 布局/交互与图层预览公共层（`Shared/Web/motion-inspector.js`、`motion-inspector.css`）。
- 格式识别、播放适配及各引擎运行库留在四个独立插件中，不迁入本目录。

## 相关仓库

| 仓库 | 说明 |
| --- | --- |
| [QuickLook.Plugin.PagViewer](https://github.com/yancongya/QuickLook.Plugin.PagViewer) | PAG 独立预览插件，包含 `pagviewer/` 格式模块 |
| [QuickLook.Plugin.SvgaViewer](https://github.com/yancongya/QuickLook.Plugin.SvgaViewer) | SVGA 独立预览插件，包含 `SvgaViewer/` 格式模块 |
| [QuickLook.Plugin.AlphaVideoViewer](https://github.com/yancongya/QuickLook.Plugin.AlphaVideoViewer) | Alpha Video 独立预览插件，包含 `alphavideoviewer/` 格式模块 |
| [QuickLook.Plugin.GalaceanEffectsViewer](https://github.com/yancongya/QuickLook.Plugin.GalaceanEffectsViewer) | Galacean Effects 独立预览插件，包含 `galaceaneffectsviewer/` 格式模块 |
| [QuickLook.Plugin.MotionViewer](https://github.com/yancongya/QuickLook.Plugin.MotionViewer) | 四格式聚合预览插件，复用同一共享核心与四个格式模块 |
| [quicklook-plugin-ship](https://github.com/yancongya/quicklook-plugin-ship) | 开发、构建、验收与发布规范（Agent Skill），本共享核心源码位于其 `core/Shared` |

各插件仓库的 `README.md` / `README.zh-CN.md` 都包含“共享核心与维护方式”和“相关仓库”说明，指向本 Skill 的 `core/Shared` 作为公共源码，并说明各自 `MotionCore/` 或聚合版 `MotionViewer.Core/` 只是同步快照、不可手改。

## 优点与代价

- 优点：公共 WPF/WebView2 外壳、交互、导出、性能采样和图层预览只维护一份；四个独立版和聚合版通过快照复用，避免多仓重复修 Bug；格式模块仍独立演进；`manifest.json` 校验可防止快照被手改；核心与 Skill 规范、构建测试文档同仓维护，不再维护独立 Core 仓库。
- 代价：Skill 携带核心源码；插件内仍保留同步快照，改核心后必须同步并提交相关仓库；不能手改 `MotionCore/` 或聚合版 `MotionViewer.Core/Shared`；当前同步脚本和测试入口仍在总工作区 `scripts/`，单独安装 Skill 不能完成跨仓联编；公共层改动需要独立版、聚合版、宿主和图层预览回归。
- 完整说明见 `../references/motion-core.md` 的“框架定位、优点与代价”和“使用方法”。

## 同步与构建（在总工作区 `F:\quicklook-dev` 执行）

1. 只改本目录的 `Shared/`，不要直接改插件仓库里的 `MotionCore/` 或聚合仓库中的 `MotionViewer.Core/` 同步快照。
2. `python scripts\sync-motion-core.py --apply`：把 `Shared/` 同步为四个独立插件的 `MotionCore/` 快照，并校验 `manifest.json`。
3. `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build-motion.ps1 -All -Test`（或按需 `scripts\build-motion.ps1` 只更新聚合版）：脚本会先执行 `sync-motion-core.py --apply` 和 `sync-motion-modules.py --apply`，再构建插件并运行完整回归。
4. 图层预览相关改动额外运行各插件 `Scripts\test-inspector.ps1`（独立版）与 `-BundleBin` 聚合版测试，或总工作区 `scripts\test-motion-inspector.ps1`。

公共核心的改动在用户确认前不要提交、打 tag、升级版本或推送；本目录随 Skill 仓管理，没有独立的远端仓库。
