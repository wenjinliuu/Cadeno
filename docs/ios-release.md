# 日律 · Cadeno iOS 上架与发版指南

## 一、现状与 Apple 标识速览

| 项目 | 值 |
| --- | --- |
| App Store Connect App 名称 | 日律（Apple ID `6840945260`，主要语言 zh-Hans） |
| SKU | `cadeno-ios` |
| Bundle ID | `com.wenjinliu.cadeno`（已启用 iCloud 与 App Groups） |
| App 桌面显示名 | 日律 |
| Xcode 工程 / Scheme | `ios/Cadeno.xcodeproj` / `Cadeno` |
| iCloud 容器 | `iCloud.com.wenjinliu.cadeno`（云盘内显示为「日律」文件夹） |
| App Group | `group.com.wenjinliu.cadeno`（预留给 WidgetKit 与 ActivityKit） |
| 版本 / Build | `MARKETING_VERSION = 1.0.0`，发版时 Build 号默认取 GitHub run number |
| 设备与系统 | 仅 iPhone（竖屏），最低 iOS 26 |
| 隐私清单 | `ios/Cadeno/Resources/PrivacyInfo.xcprivacy`（无收集、无跟踪） |
| 隐私政策页 | https://wenjinliuu.github.io/Cadeno/privacy/ |
| 技术支持页 | https://wenjinliuu.github.io/Cadeno/support/ |

旧版「省心日历」（`com.wenjinliu.calenease`）与「循环班表」（`com.wenjinliu.shiftledger`）是独立 App，
沙盒互相隔离。老用户在旧版导出 JSON 备份后，在「日律」的「设置 › 备份与恢复 › 从文件导入」即可无损恢复。

版本号、Bundle ID、Info.plist 全部由 `ios/project.yml` 生成，不要手工修改 `.xcodeproj`（不入库）。

## 二、GitHub Actions Secrets 清单

在仓库 `Settings → Secrets and variables → Actions` 配置：

| Secret | 用途 | 来源 |
| --- | --- | --- |
| `APPLE_TEAM_ID` | TestFlight | Apple Developer → Membership details（10 位） |
| `APP_STORE_CONNECT_KEY_ID` | TestFlight | App Store Connect API 团队密钥 ID |
| `APP_STORE_CONNECT_ISSUER_ID` | TestFlight | App Store Connect API 页面顶部 |
| `APP_STORE_CONNECT_PRIVATE_KEY` | TestFlight | `.p8` 私钥全文（含首尾 BEGIN/END 行） |
| `AGENT_PREVIEW_PASSWORD` | Live Preview | 自定义 ≥12 位预览密码 |
| `CLOUDBASE_API_KEY` | Update China holidays | 腾讯云 CloudBase `wenjin-cloudbase-d1empq882391ac1` API Key |

> 不需要手动导出 `.p12` 证书或描述文件；`ios-ci-workflows` 通过 App Store Connect API Key 自动云端签名。

## 三、发版流程

1. **核对 Apple 注册**：在 Actions 手动运行 `TestFlight` 并勾选 `lookup_only`，日志会列出全部 Bundle ID、App、SKU 及 iCloud 容器状态。
2. **干跑验证**：手动运行 `TestFlight` 并勾选 `dry_run`，验证测试门槛与无签名归档通过。
3. **正式上传 TestFlight**：确认 `main` 上快线和慢线测试均通过后，推送 `v*` 标签或手动运行 `TestFlight`。
   - **首次上传提示**：首次导出前 Apple 后台还没有为 `com.wenjinliu.cadeno` 生成过描述文件，`icloud-verified` 模式会在首次上传时跳过嵌入 iCloud 权限并打印警告，备份先落在本机。第一次上传成功后描述文件即自动创建，从第二次构建起自动校验并启用 iCloud 与 App Group 权限。
4. **验收与提审**：按自动创建的「发版验收」Issue 真机走查，随后在 App Store Connect 填好元数据、6.9 寸截图（1320×2868）、隐私政策链接并提交审核。

## 四、iCloud 与 App Group 一致性检查点

修改 iCloud 容器 ID 时，必须同步修改以下四处：
1. `ios/Cadeno/Resources/Cadeno.entitlements`
2. `ios/Cadeno/Data/BackupStorage.swift` 中的 `ICloudBackupStore.containerID`
3. `ios/project.yml` 中的 `NSUbiquitousContainers`
4. `.ios-ci.yml` 中的 `testflight.icloud_container`

## 五、App Store 元数据参考

- **名称**：日律 - 排班工时、习惯打卡与心情日历
- **副标题**：循环班表、专注计时、倒数日与玻璃罐
- **关键词**：排班,倒班,轮班,班表,工时,加班,习惯打卡,专注计时,心情日历,倒数日
- **年龄分级**：4+
- **类别**：主要「效率」，次要「生活」
- **App 隐私**：不收集数据；加密合规已在 `project.yml` 设为 `ITSAppUsesNonExemptEncryption: false`
