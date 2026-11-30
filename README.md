# 日律 · Cadeno

模块化个人生活节律、循环排班、工时核算与日常可视化记录 **iOS 原生应用**（Swift 5.0 + SwiftUI + iOS 26 Liquid Glass）。

本项目由原「省心日历 / CalenEase」全面品牌升级并独立迁移而来，聚焦 100% iOS 原生体验（不再维护 Web 端），并保留旧版「省心日历 / 循环班表」JSON 备份的无损导入能力。

## 仓库结构

```text
.ios-ci.yml                  # ios-ci-workflows 中央 CI 配置
AGENTS.md                    # AI 协作与测试规范
ios/                         # SwiftUI 原生工程（XcodeGen 管理，.xcodeproj 不入库）
├── project.yml              # 工程配置：Cadeno / CadenoTests / CadenoSnapshotTests / CadenoUITests
├── Cadeno/                  # 主 App 源码与资源（含 AppIcon.icon、Cadeno.entitlements）
├── Tests/                   # 逻辑单测、快照测试、UI 关键流程与无障碍审计
└── Scripts/                 # bootstrap.sh / sync-app-icon.sh / sync-test-plans.py
DesignAssets/AppIcon/        # 矢量分层 App 图标母版
holidays/v1/                 # 打包进 App 的中国法定节假日静态快照
cloudbase/holiday-api/       # 腾讯云 CloudBase 公开只读节假日 HTTP 云函数
scripts/holidays/            # 节假日拉取校验与发布脚本
site/                        # 极简纯静态 HTML（App Store 审核用隐私政策与技术支持页）
docs/
├── spec/cadeno-handoff-spec.md  # 「日律 · Cadeno」分阶段演进蓝图（PRD / IA / v3 数据模型）
├── ios-release.md               # Apple 标识、Secrets、签名与 TestFlight 发版指南
├── holidays-v1.md               # 节假日管线维护说明
└── app-icon-workflow.md         # 分层图标维护流程
```

## 应用标识速查

| 项目 | 值 |
| --- | --- |
| 桌面显示名 | 日律 |
| App Store 名称 | 日律 - 排班工时、习惯打卡与心情日历 |
| Bundle ID | `com.wenjinliu.cadeno` |
| iCloud 容器 | `iCloud.com.wenjinliu.cadeno`（云盘文件夹名「日律」） |
| App Group | `group.com.wenjinliu.cadeno`（供小组件与灵动岛共享） |
| SKU | `cadeno-ios` |
| 隐私政策 / 技术支持 | `https://wenjinliuu.github.io/Cadeno/privacy/` · `.../support/` |

## 开发与发版

- **CI 唯一测试入口**：本地不跑 Xcode，改完代码推送由 GitHub Actions（`wenjinliuu/ios-ci-workflows`）自动编译、跑快线/慢线测试、无障碍审计和快照校验。
- **本地生成工程**（仅限 macOS + Xcode）：
  ```bash
  cd ios
  brew install xcodegen
  ./Scripts/bootstrap.sh --open
  ```
- **发版与验收**：详细流程见 [`docs/ios-release.md`](docs/ios-release.md)，产品演进路线见 [`docs/spec/cadeno-handoff-spec.md`](docs/spec/cadeno-handoff-spec.md)。

## 免责声明与源码许可

本工具用于个人排班记录、工时预估与生活节律管理，最终工时以公司考勤记录和适用制度为准。

© 2026 Wenjin Liu. All rights reserved. 本项目采用 **PolyForm Noncommercial License 1.0.0**，详见 [LICENSE](LICENSE) 与 [NOTICE](NOTICE)。
