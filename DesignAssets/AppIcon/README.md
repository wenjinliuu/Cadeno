# App Icon source artwork

采用「日律 · Cadeno」阶梯日程胶囊 + 竖向此刻时间指针方案（苹果鲜亮默认配色、时间条中心 `X = 420 px`、时间条宽度 `74 px`、胶囊高度 `154 px`、行距 `52 px`），拆分为 4 个 1024×1024 纯净闭合 `<rect>` 矢量图层，叠加在系统级 Liquid Glass 底板（`system-light` / `system-dark`）之上：

- `bar-top.svg`：上短胶囊（天蓝 `#2FA4FF`，`x=148, y=229, w=416, h=154, rx=77`）
- `bar-mid.svg`：中胶囊（鲜翠绿 `#32D583`，`x=296, y=435, w=580, h=154, rx=77`）
- `bar-bottom.svg`：下长胶囊（珊瑚橙 `#FF6F47`，`x=148, y=641, w=728, h=154, rx=77`）
- `time-cursor.svg`：最顶层竖向时间指针（清透紫 `#8B5CF6`，中心 `X=420`，`x=383, y=165, w=74, h=694, rx=37`）

设计约定：
- 全部采用 1024×1024 画布的纯净零滤镜闭合 `<rect>`，不包含圆角蒙版、位图、烘焙阴影或烘焙高光。
- 液态玻璃折射、镜面边缘高光、叠层透明度（胶囊 `92%` / 时间条 `90%`）及浅色（`multiply`）/ 深色（`screen`）/ 着色（`normal`）/ 透明模式适配统一由 `ios/Cadeno/Resources/AppIcon.icon/icon.json` 与 Xcode 原生渲染（4 个独立 group，符合 `actool` 规范）。

`ios/Cadeno/Resources/AppIcon.icon/Assets/` 保存同步后的可编译图层。修改这里只需运行 `bash ios/Scripts/sync-app-icon.sh` 并 push；CI 会先自动同步再交给 Xcode 编译并生成 6 种系统外观预览。完整维护流程见 [`../../docs/app-icon-workflow.md`](../../docs/app-icon-workflow.md)。
