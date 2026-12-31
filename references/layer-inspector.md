# 图层预览与画布联动

本文件补充 `references/motion-core.md`，说明 `motion-inspector` 公共层、四个格式的接入能力、自动化测试和性能基准入口。适用于修改结构面板、资源反查、缩略图/悬停预览、画布选框、隐藏/独显、定位、导出或性能相关代码时查阅。

## 公共层与职责

- `quicklook-plugin-ship/core/Shared/Web/motion-inspector.js` / `motion-inspector.css`：图层/资源 Tab、按 `resourceId` 去重资源网格、引用图层反查、缩略图懒加载与缓存、300ms 悬停大图、底部固定预览、Ctrl/Cmd 多选、底部动作按钮体系、`createOverlay` 画布选框、`exportAsset` 导出入口、Esc 与生命周期清理。
- `quicklook-plugin-ship/core/Shared/MotionShell.xaml.cs`：处理 `saveAsset` 宿消息；按 `源文件_yyyyMMdd_HHmmss_asset_安全文件名` 保存到源文件同目录，不覆盖源文件。整帧导出仍走原有 `saveImage`。
- 各独立格式插件只在自身 `Resources/Web` 中提供：
  - 稳定的行 ID、父级 ID、资源 ID/资源解析函数；
  - 结构树行构建和 `MotionInspector.create({...})` 适配；
  - 按实际运行时能力声明的 `capabilities` 和 `actions`；
  - 可选的 `getBounds(item)` 选框投影与画布反向拾取。
- 禁止在独立插件或聚合快照里复制/手改公共 `motion-inspector.*`；公共层只改 `quicklook-plugin-ship/core/Shared`，再按 `references/motion-core.md` 同步。

## 接入与验收基线（2026-12-31）

| 插件 | 已验证能力 | 当前限制/边界 | 调试钩子 |
| --- | --- | --- | --- |
| SvgaViewer | 原始 sprite 图片/矢量/音频占位、资源网格与反查、替换后刷新、多资源导出、隐藏/恢复（含 matte）、独显/退出、首帧定位、选框、Esc | 素材预览为原始素材，不含父级变换/特效/遮罩；不是单层渲染 | `__svgaDebug(id)`、`__svgaVisibility()`、`__svgaOverlay.stats()`、`__miStats()` |
| PagViewer | 图层列表、当前帧图层预览、资源识别、多选、隐藏、独显、定位真实跳转、选框 | 无原始素材导出接口，资源预览标明“当前帧图层”；矩阵为数值属性而非方法 | `__pagInspector`、`__pagOverlay`、`__pagDebug()` |
| GalaceanEffectsViewer | JSON/ZIP 结构行、原始素材预览与导出、资源反查、多选、隐藏、独显、定位、选框对齐、画布点击反向拾取、拖拽不误选 | 重名 item 或无法唯一映射运行时节点时不声明 hide/isolate/选框；无可靠映射不伪造 | `__galaceanInspector`、`__galaceanOverlay`、`__galaceanVisibility`、`__galacean.pickAt(x,y)`、`__galacean.pickCenter()`、`__galacean.boundsFor(rowId)`、`__galacean.clearBoundsCache()`、`__miStats()` |
| AlphaVideoViewer | 合成/RGB/遮罩/源视频四通道预览、资源网格与反查、Esc、帧步进/切换模式/换文件后防抖刷新 | 无逐层运行时 API，不声明定位/隐藏/独显/导出/多选，仅通道检查 | `__alphaInspector`、`__alphaChannelItems()`、`__miStats()` |

选框与拾取约定：

- 选框只作为覆盖层，不参与 PNG 导出，不拦截原画布拖动。
- Galacean 选框以 `getHitTestParams(true).triangles` 的世界顶点经 `camera.worldToScreenPoint` 投影，并叠加 canvas 当前 `getBoundingClientRect()`（含缩放/平移）；无三角网格时使用组件包围盒经 `transform.getWorldMatrix().transformPoint` 回退。
- 缓存键须包含 canvas 矩形、缩放/平移和 `composition.time`；不能使用固定长时间节流，否则动画中的选框会滞后。
- 反向拾取用 `composition.hitTest(nx, ny, true)`，只映射回 `state.geRuntime` 中的可见/激活项，过滤隐藏、独显、非激活与未映射节点；拖拽平移后的 click 必须抑制。
- 选框和隐藏状态在选中、多选、Esc、隐藏、独显、换文件、缩放/平移后都要刷新或清理。

## 自动化测试

每个格式的专项脚本都在其仓内 `Scripts/test-inspector.ps1`，均支持 `-BundleBin <聚合版 bin 目录>` 和 `-OutDir <输出目录>`。脚本保持 UTF-8 BOM、PowerShell 5.1 兼容，截图与临时夹具只写入 `-OutDir` / `scratch`，不回写样本。

在总工作区根目录执行：

```powershell
# 改一个格式：先测独立版，再构建同步后的聚合版，再测聚合版
powershell -NoProfile -STA -ExecutionPolicy Bypass -File QuickLook.Plugin.GalaceanEffectsViewer\Scripts\test-inspector.ps1
powershell -ExecutionPolicy Bypass -File scripts\build-motion.ps1
powershell -NoProfile -STA -ExecutionPolicy Bypass -File QuickLook.Plugin.GalaceanEffectsViewer\Scripts\test-inspector.ps1 -BundleBin QuickLook.Plugin.MotionViewer\bin\Release
```

一次跑完四个格式的独立版和聚合版：

```powershell
powershell -NoProfile -STA -ExecutionPolicy Bypass -File scripts\test-motion-inspector.ps1
# 只测独立版 / 只测聚合版
powershell -NoProfile -STA -ExecutionPolicy Bypass -File scripts\test-motion-inspector.ps1 -StandaloneOnly
powershell -NoProfile -STA -ExecutionPolicy Bypass -File scripts\test-motion-inspector.ps1 -BundleOnly
```

Skill 入口：

```powershell
powershell -ExecutionPolicy Bypass -File quicklook-plugin-ship\scripts\test-motion.ps1 -Workspace . -Suite Inspector
```

`scripts/build-motion.ps1 -Test` / Skill 的 `-Suite Full` 也会在末尾调用 `test-motion-inspector.ps1`，使用已展开的聚合包作为 `-BundleBin`。最近一次基线：SVGA 146、PAG 30、GE 40、Alpha 24 条断言，独立版与聚合版均通过。断言新增/修改后应更新本基线和 `docs/layer-inspector-handoff.md`。

测试要点：

- 面板关闭时不加载缩略图/不创建 DOM 行；打开后资源索引与可视区懒加载正常，关闭后资源可回收。
- 单击固定预览、悬停取消、快速划动/换文件不串代次；替换资源后预览与引用同步刷新。
- 对 GE 选框还要验证：选中后 `overlay.stats().visible === true` 且矩形与 `boundsFor` 对齐；点击画布后 `selectedId` 等于 `pickAt` 结果；拖拽后不改变选择；隐藏/清除后选框隐藏。
- 对 GE 反向拾取要验证画布外返回 `null`，隐藏图层不参与拾取。
- 对 AlphaVideo 要验证四个通道的像素差异和帧步进后预览刷新。
- 离屏 WPF 测试窗口不投递原生 `focusin`，键盘用例使用合成 `FocusEvent`；宿主窗口内的人工焦点跟随另行确认。

## 性能基准

脚本：`scripts\benchmark-layer-inspector.ps1`（总工作区 `scripts/`）。默认以当前 `QuickLook.Plugin.GalaceanEffectsViewer\bin\Release` 和 `Samples/find-flower.zip` 为被测对象，在离屏 WPF + WebView2 窗口中采集，数据写入 JSON，不能手填数字。

```powershell
# 改后测量
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\benchmark-layer-inspector.ps1 -Tag after -OutJson scratch\layer-inspector\perf\after.json

# 改动前基线：传入改动前备份的插件解压目录
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\benchmark-layer-inspector.ps1 -Tag before -BinDir <改动前插件目录> -OutJson scratch\layer-inspector\perf\before.json
```

采集字段：`hostLoadMs`、`pageReadyMs`、`heapAfterReady`、`idlePacing`（面板关闭）、`panelOpenPacing`（面板打开稳态）、`selectedPacing`（选中图层+选框）、`boundsAvgMs`（清缓存后的选框计算）、`pickAvgMs`（画布拾取）。建议各跑 3 轮取中位数；不要用单轮或只测面板关闭状态代替。该脚本当前针对 GE 样本，其他格式若需同类结论应按相同方法补测并分别记录。

## 脚本分布与同步边界

- 总工作区 `scripts/`：`sync-motion-core.py`、`sync-motion-modules.py`、`test-motion-inspector.ps1`、`benchmark-layer-inspector.ps1`、`test-motion.ps1`（完整回归）、`test-motion-offline.ps1`、`audit_alignment.py` 等。
- Skill `quicklook-plugin-ship/scripts/`：`build-motion.ps1`、`test-motion.ps1` 入口包装；`-Suite Inspector` 转发到总工作区 `scripts/test-motion-inspector.ps1`。
- 独立插件仓各自维护 `Scripts/test-inspector.ps1` 和 `Scripts/build.ps1`；`MotionCore/` 为生成的共享核心快照。
- 只安装 Skill 而不带总工作区时无法运行 `sync-motion-*`、`test-motion-inspector.ps1`、`test-motion-offline.ps1` 和性能基准；这是总工作区与 Skill 的预期分工，单仓克隆仍可用仓内 `Scripts/build.ps1 -SkipVersion` 构建现有快照。
