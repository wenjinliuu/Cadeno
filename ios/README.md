# 日律 iOS（Cadeno）

「日律 · Cadeno」的 iOS 原生实现：SwiftUI + iOS 26 Liquid Glass，本地优先的排班、工时、日程与生活节律系统。

| 项目 | 值 |
| --- | --- |
| 桌面显示名 | 日律 |
| App Store 名称 | 日律 - 排班工时、习惯打卡与心情日历 |
| Bundle ID | `com.wenjinliu.cadeno` |
| SKU | `cadeno-ios` |
| Xcode 工程 / Target / Scheme | `Cadeno.xcodeproj` / `Cadeno` / `Cadeno` |
| iCloud 容器 | `iCloud.com.wenjinliu.cadeno`（云盘文件夹名「日律」） |
| App Group | `group.com.wenjinliu.cadeno` |
| 最低系统 / 设备 | iOS 26 / 仅 iPhone 竖屏 |

## 目录结构

```text
ios/
├── project.yml                    XcodeGen 工程定义（.xcodeproj 不入库）
├── Fast.xctestplan                快线计划：逻辑、迁移与组件快照
├── Full.xctestplan                全部测试：含 UI 关键流程与无障碍审计
├── Cadeno/
│   ├── App/                       CadenoApp、RootView 与偏好设置
│   ├── Models/                    数据模型（排班、日程、倒数日等）
│   ├── Rules/                     纯规则层（循环推算、工时加班、节假日）
│   ├── Data/                      存储、备份（本机 + iCloud）、节假日拉取、本地提醒
│   ├── Design/                    配色与液态玻璃表面组件
│   ├── Features/                  业务页面
│   └── Resources/                 AppIcon.icon、Assets.xcassets、Cadeno.entitlements、PrivacyInfo.xcprivacy
├── Tests/
│   ├── CadenoTests/               排班、加班、节假日、日程与备份策略单测
│   ├── CadenoSnapshotTests/       组件快照（参考图在 __Snapshots__，仅在 CI 上录制）
│   └── CadenoUITests/             关键流程与无障碍审计（--demo-data）
└── Scripts/
    ├── bootstrap.sh               同步图标、生成 Cadeno.xcodeproj 并回填测试计划 ID
    ├── sync-app-icon.sh           同步 DesignAssets/AppIcon/*.svg 到 AppIcon.icon
    └── sync-test-plans.py         自动把生成的 Target ID 填入 *.xctestplan
```

## 存储与旧版备份兼容

- **主数据文件**：应用沙盒 `Application Support/cadeno.json`（合并写盘、原子替换）。
- **备份文件**：新备份命名为 `cadeno-auto-*` / `cadeno-manual-*` / `cadeno-safety-*`，导出 JSON 的 `app` 字段写 `"cadeno"`。
- **老版本兼容**：备份列表与导入器同时识别并无损恢复旧版「省心日历 (`calenease-*`)」和「循环班表 (`shift-ledger-*`)」的备份文件。

## CI 与测试

| 工作流 | 触发方式 | 说明 |
| --- | --- | --- |
| `Build & Test` | PR/分支跑快线；合并到 `main` 跑慢线；手动可选 `fast` / `ui` / `full` | 使用 `ios-ci-workflows`（Xcode 27.2 / iPhone 18 Pro Max / iOS 27.2）。支持勾选 `record_snapshots` 在 CI 上重录并提交快照 |
| `TestFlight` | 推 `v*` 标签或手动运行 | 校验 Apple 注册 → 复用测试结果 → 自动云签名上传 TestFlight → 开验收 Issue |
| `Live Preview` | 手动运行 | 启动临时网页模拟器实时预览 |
| `App Icon` | 图标素材变更或手动运行 | 校验 Xcode 原生图标编译并渲染多外观预览 |
