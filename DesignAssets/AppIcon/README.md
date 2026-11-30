# App Icon source artwork

最终采用「日律 · Cadeno」三层同心双缺口 C 环 + 内闭环方案（默认正右开口 C · 标准明快配色 · 74px 弧宽 · 68° 缺口 · 102px 环距），拆分为 5 个 1024×1024 独立闭合矢量图层，叠加在系统级 Liquid Glass 底板（`system-light` / `system-dark`）之上：

- `outer-blue.svg`：外圈天蓝 C 弧（`r=368`，`#52B2FF → #2C8CEB`），构成 Cadeno 的首字母 C 轮廓。
- `mid-green.svg`：中圈翠绿主 C 弧（`r=266`，`#3DD6A4 → #22B886`）。
- `mid-amber.svg`：中圈暖橙叠压段（`r=266`，`#FFB36B → #FF8347`），顶端与中绿弧端头形成液态玻璃半透明叠加。
- `inner-coral.svg`：内圈珊瑚弧（`r=164`，`#FF9B6A → #F97352`）。
- `inner-violet.svg`：内圈薰衣草紫叠压弧（`r=164`，`#9D7BFF → #C084FC`），两端与内珊瑚弧闭合交叠，呈现清透玻璃叠色效果。

设计约定：
- 全部采用 1024×1024 画布的精确闭合矢量 `<path>`（与原 74px 圆角描边几何完全一致），不包含圆角蒙版、位图、烘焙阴影或烘焙高光。
- 液态玻璃折射、镜面边缘高光、叠层透明度及浅色（`multiply`）/ 深色（`screen`）/ 着色（`normal`）/ 透明模式适配统一由 `ios/Cadeno/Resources/AppIcon.icon/icon.json` 与 Apple Icon Composer / Xcode 渲染。

`ios/Cadeno/Resources/AppIcon.icon/Assets/` 保存同步后的可编译图层。修改这里只需运行 `bash ios/Scripts/sync-app-icon.sh` 并 push；CI 会先自动同步再交给 Xcode 编译并生成 6 种系统外观预览。完整维护流程见 [`../../docs/app-icon-workflow.md`](../../docs/app-icon-workflow.md)。
