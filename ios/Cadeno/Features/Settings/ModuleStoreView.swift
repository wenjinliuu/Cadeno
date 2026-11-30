import SwiftUI

/// 乐高式模块商店：自由开启或隐藏任一核心模块，未开启的模块将从今日、日历图层与页面中彻底收起。
struct ModuleStoreView: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast

    private var modules: EnabledModules { store.document.enabledModules }

    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(ScenePreset.allCases) { preset in
                        let active = modules.scenePreset == preset
                        Button {
                            withAnimation(.snappy(duration: 0.3)) {
                                store.applyScenePreset(preset)
                            }
                            showToast("已切换到「\(preset.title)」预设", symbol: preset.symbol)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Image(systemName: preset.symbol)
                                        .font(.headline)
                                        .foregroundStyle(active ? .white : Color(hexString: preset.colorHex))
                                    Spacer()
                                    if active {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.caption)
                                            .foregroundStyle(.white)
                                    }
                                }
                                Text(preset.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(active ? .white : .primary)
                                Text(preset.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(active ? .white.opacity(0.88) : .secondary)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                active ? Color(hexString: preset.colorHex) : Palette.card,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
                .listRowBackground(Color.clear)
            } header: {
                Text("场景一键预设")
            } footer: {
                Text("切换预设只改变启用的模块组合，你已经记录的历史数据永远完整保留。")
            }

            Section("01 节律与周期引擎") {
                moduleToggle("排班与工时核算", subtitle: "循环排班、班次覆盖、工时与加班统计",
                             symbol: "arrow.triangle.2.circlepath", tint: Palette.blue, keyPath: \.shifts)
                moduleToggle("单双周课程表", subtitle: "按教学周自动区分每周 / 单周 / 双周课程",
                             symbol: "graduationcap.fill", tint: Palette.purple, keyPath: \.courses)
                moduleToggle("生理期周期预测", subtitle: "周期预测与阶段提示，默认开启月历隐私淡点",
                             symbol: "heart.circle.fill", tint: Palette.pink, keyPath: \.menstrual)
                moduleToggle("周期耗材与账单", subtitle: "隐形眼镜、滤芯、房租等固定周期到期提醒",
                             symbol: "arrow.clockwise.circle.fill", tint: Palette.cyan, keyPath: \.recurringBills)
            }

            Section("02–04 追踪、情绪与承诺") {
                moduleToggle("万能追踪与实时计时", subtitle: "打卡、奶茶计数、学习健身计时与同心圆习惯环",
                             symbol: "bolt.circle.fill", tint: Palette.green, keyPath: \.trackers)
                moduleToggle("心情玻璃球罐与里程碑", subtitle: "物理碰撞心情球罐、随手记与人生变迁轴",
                             symbol: "sparkles", tint: Palette.orange, keyPath: \.moodJar)
                moduleToggle("倒数日与纪念日", subtitle: "重要日程置顶提醒与天数正倒计时",
                             symbol: "hourglass", tint: Palette.blue, keyPath: \.countdowns)
            }
        }
        .pageBackground()
        .navigationTitle("模块商店")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func moduleToggle(_ title: String,
                              subtitle: String,
                              symbol: String,
                              tint: Color,
                              keyPath: WritableKeyPath<EnabledModules, Bool>) -> some View {
        Toggle(isOn: Binding(
            get: { modules[keyPath: keyPath] },
            set: { value in
                withAnimation(.snappy(duration: 0.25)) {
                    store.updateModules { $0[keyPath: keyPath] = value }
                }
            }
        )) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(tint)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.medium))
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}
