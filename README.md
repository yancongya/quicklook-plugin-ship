# quicklook-plugin-ship

QuickLook 播放器与管理器插件族的开发、落地页、文档、打包发布和规范同步工作流。覆盖 PAG、SVGA、AlphaVideo、Galacean Effects 四个独立播放器、MotionViewer 四格式聚合预览插件、MotionCore 共享核心，以及原生 WPF PluginManager。

## 文件
- SKILL.md：入口与分层验收规则。
- references/plugin-structure.md：插件仓库统一文件结构、根目录/脚本/文档约定、双语 README 固定章节表与产品例外。
- references/motion-core.md：共享核心框架组成、优缺点与代价、使用方法、独立格式模块、总预览插件自动同步构建与回归流程。
- references/layer-inspector.md：图层预览公共层、各格式能力/限制、`test-inspector` 专项测试与性能基准。
- references/product-contracts.md：产品差异及源码锚点。
- references/landing-contract.md：复制改造、资产与动态交互契约。
- references/webview2-patterns.md：按需读取的播放器模式；不适用于所有产品。
- workflow.md / checklist.md：执行与验收。
- scripts/audit_alignment.py：只读跨仓审计，支持 sparse 工作树。
- scripts/build-motion.ps1 / scripts/test-motion.ps1：总工作区联编与回归入口（支持 Check / Full / Inspector / Offline / Landing / Performance / Host）。
- references/scenarios.md：回归情景。
- templates/host-smoke-test.ps1：真实 QuickLook 宿主的命名管道冒烟脚本模板（SKILL.md §9）。
- templates/ui-capture.ps1 / templates/record-demo.ps1 / templates/mock-explorer.ps1：真实 WPF/WebView2 面板自动截图、自动录屏与 mock 文件管理器合成模板（SKILL.md §9.1 / §9.2）。
- templates/README.skeleton.md / templates/README.en.skeleton.md：双语拆分的 README 模板，含 GitHub 附件 URL 内嵌演示视频写法（SKILL.md §3.1）。
- templates/release-notes.md：Release 双语文案模板与 CI 拼装占位符（SKILL.md §8，参考实现见 PluginManager）。

## 使用和同步

优先通过 SkillDo 安装/同步，不手工复制到各工具目录。远端版本使用 skilldo install --url 指向本仓库；本地未发布修改使用 skilldo track-local 指向本 Skill 源，再 update、sync。中心位于 SkillDo 管理目录，工具用真实软链接。插件仓库不内嵌 Skill 副本，只在 README 和 AGENTS.md 中说明安装并配合全局 Skill 使用。

本地审计和 Skill 同步不会自动发布插件、页面或官方 Issue。详见 SKILL.md。

License: MIT
