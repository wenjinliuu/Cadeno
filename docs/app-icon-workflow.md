# App Icon 维护工作流

## 文件位置

- 设计母版：`DesignAssets/AppIcon/*.svg`（四个独立闭合矢量图层）
- Xcode 编译文件：`ios/Cadeno/Resources/AppIcon.icon/`
- 素材同步脚本：`ios/Scripts/sync-app-icon.sh`
- 工程设置：`ios/project.yml`，App Icon 名称为 `AppIcon`

`Assets.xcassets` 继续保存 AccentColor、启动背景等普通资源。旧的 `AppIcon.appiconset` 已移除，避免和同名 `.icon` 冲突。

## 修改方式

修改四个 SVG 设计母版并 push 即可。三个 iOS workflow 都会先把它们同步成 1024 × 1024 的 `.icon` 矢量图层，再交给 Xcode。不要在 Asset Catalog 里重新创建另一个 `AppIcon`。

当前 `.icon` 使用 Apple 正式支持的 4 组分层 Liquid Glass 结构：系统底板（`system-light` / `system-dark`）+ 上短蓝胶囊、中绿胶囊、下长珊瑚胶囊、顶层紫色竖向时间指针（`X = 420 px`）各自独立分组。SVG 只保存闭合平面矢量形状与基础渐变，不包含位图、圆角蒙版、烘焙玻璃、高光或阴影；所有液态玻璃折射、零磨砂镜面高光、叠层透明混色（浅色 `multiply` / 深色 `screen` / 着色 `normal`）与多模式适配统一由 `icon.json` 与 Xcode 渲染。

## CI 的判断顺序

1. `App Icon / native-validation` 使用最新稳定版 Xcode 生成工程并执行 unsigned Release archive；只有归档内成功生成 `Assets.car` 与 `AppIcon*.png` 才算有效。
2. `Build & Test` 再次原生编译图标并运行全部单元测试与 UI 验收测试。
3. `TestFlight` 在归档后检查归档内的图标产物，再沿用原有签名与上传流程。
4. `App Icon / preview` 使用固定版 `icon-composer-mcp` 做 inspect、六种外观预览与营销 PNG 导出。它是非阻塞辅助工具，兼容问题不会否定已通过的 Xcode 构建。
