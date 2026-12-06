import SwiftUI

/// 24 小时表盘与全站视觉工坊：把所有已确认的表盘架构、重叠策略、紫针外浮窗、排班权重、
/// 圆心读数、四角微组件、卡片玻璃材质、3 套心情/习惯球风格与 6 套皮肤集中收纳为可选项。
struct DialStudioView: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(AppPreferences.self) private var preferences

    private var todayArcs: [DialArc] {
        RhythmDialMath.build(for: store.todayKey, document: store.document).arcs
    }

    var body: some View {
        @Bindable var prefs = preferences
        Form {
            // 1. 三套表盘架构（全部保留，实时缩略预览）
            Section {
                HStack(spacing: 10) {
                    ForEach(DialArchitecture.allCases) { item in
                        let selected = prefs.dialArchitecture == item
                        Button {
                            withAnimation(.snappy(duration: 0.24)) { prefs.dialArchitecture = item }
                        } label: {
                            VStack(spacing: 8) {
                                MiniDial24hPreview(
                                    arcs: todayArcs,
                                    architecture: item,
                                    skinID: prefs.dialSkinID,
                                    overlapMode: prefs.schemeCOverlapMode,
                                    size: 64
                                )
                                VStack(spacing: 2) {
                                    Text("方案 \(item.shortCode)")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(selected ? Palette.brandViolet : .secondary)
                                    Text(item.shortTitle)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 6)
                            .background(
                                selected ? Palette.brandViolet.opacity(0.11) : Palette.card,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(selected ? Palette.brandViolet : Color.clear, lineWidth: 1.8)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(item.title)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 8, trailing: 12))

                Text(prefs.dialArchitecture.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if prefs.dialArchitecture == .singleWideRing {
                    Picker("重叠 >3 条时策略", selection: $prefs.schemeCOverlapMode) {
                        ForEach(SchemeCOverlapMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                }
            } header: {
                Text("表盘架构（三套全保留）")
            } footer: {
                Text("方案 C 遇到重度重叠时支持自动收细为精密彩线（最多 6 道 +N），或固定 3 道粗胶囊并将多余项收入 +N 气泡。")
            }

            // 2. 指针与表盘交互细节
            Section("指针与显示权重") {
                Picker("紫针外侧新建浮窗", selection: $prefs.needleTipPillMode) {
                    ForEach(NeedleTipPillMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                Picker("排班 / 加班外环权重", selection: $prefs.dialShiftStyle) {
                    ForEach(DialShiftStyle.allCases) { style in
                        Text(style.label).tag(style)
                    }
                }
                Picker("圆心信息模式", selection: $prefs.dialCenterMode) {
                    ForEach(DialCenterMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                Picker("四角微组件样式", selection: $prefs.dialCornerStyle) {
                    ForEach(DialCornerStyle.allCases) { style in
                        Text(style.label).tag(style)
                    }
                }
                Picker("卡片玻璃材质", selection: $prefs.cardMaterialStyle) {
                    ForEach(CardMaterialStyle.allCases) { style in
                        Text(style.label).tag(style)
                    }
                }
            }

            // 3. 重绘心情球与习惯矢量球风格（跨 5 页 + 物理罐联动）
            Section {
                ForEach(OrbVisualStyle.allCases) { style in
                    let selected = prefs.orbVisualStyle == style
                    Button {
                        withAnimation(.snappy(duration: 0.24)) { prefs.orbVisualStyle = style }
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(style.label)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.primary)
                                if style == .glass {
                                    Text("推荐")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 1.5)
                                        .background(Palette.brandViolet, in: Capsule())
                                }
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Palette.brandViolet)
                                }
                            }
                            HStack(spacing: 8) {
                                ForEach(MoodLevel.allCases) { mood in
                                    MoodSmileyOrb(mood: mood, size: 30, style: style)
                                }
                                Spacer(minLength: 4)
                                TrackerOrbView(colorHex: "#2FA4FF", symbol: "drop.fill", size: 28, style: style)
                                TrackerOrbView(colorHex: "#FF6F47", symbol: "dumbbell.fill", size: 28, style: style)
                            }
                            Text(style.caption)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(style.label)球体风格")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            } header: {
                Text("心情球 & 习惯球风格")
            } footer: {
                Text("切换后首页角标、原地投球气泡、积攒物理玻璃罐和洞察情绪占比球会同步更新。")
            }

            // 4. 表盘皮肤（6 套内置预览）
            Section {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(DialSkinID.allCases) { skin in
                        let selected = prefs.dialSkinID == skin
                        Button {
                            withAnimation(.snappy(duration: 0.24)) { prefs.dialSkinID = skin }
                        } label: {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: skin.spec.swatchHexes.map { Color(hexString: $0) },
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 28, height: 28)
                                    .overlay(Circle().strokeBorder(.white.opacity(0.8), lineWidth: 1.5))
                                    .shadow(color: .black.opacity(0.12), radius: 3, y: 1)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(skin.name)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Text(skin.isProPreview ? "体验开放" : "免费默认")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(skin.isProPreview ? .white : Palette.brandGreen)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(
                                            skin.isProPreview
                                                ? AnyShapeStyle(LinearGradient(colors: [Color(hexString: "#FFB020"), Palette.brandCoral], startPoint: .leading, endPoint: .trailing))
                                                : AnyShapeStyle(Palette.brandGreen.opacity(0.16)),
                                            in: RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        )
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .background(selected ? Palette.brandViolet.opacity(0.10) : Palette.card,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(selected ? Palette.brandViolet : Color.clear, lineWidth: 1.6)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(skin.name)皮肤")
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
            } header: {
                Text("表盘皮肤（当前版本全部开放体验）")
            }

            // 5. 5×8 轻记加班参考时薪
            Section("5×8 轻记加班换算") {
                Stepper(value: $prefs.overtimeHourlyRate, in: 20...500, step: 5) {
                    HStack {
                        Text("参考加班时薪")
                        Spacer()
                        Text("¥\(Int(prefs.overtimeHourlyRate)) / 小时")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .pageBackground()
        .navigationTitle("表盘与外观工坊")
        .navigationBarTitleDisplayMode(.inline)
    }
}
