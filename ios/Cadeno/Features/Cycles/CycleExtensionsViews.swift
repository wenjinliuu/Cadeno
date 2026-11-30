import SwiftUI

// MARK: - 单双周课程表管理

struct CourseScheduleView: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @State private var editingCourse: CourseItem?
    @State private var isAdding = false

    private var config: CourseScheduleConfig {
        store.document.courseSchedule ?? CourseScheduleConfig(semesterStartDate: store.todayKey)
    }

    var body: some View {
        Form {
            Section("学期设置") {
                DatePicker("第一周起始日",
                           selection: Binding(
                            get: { ScheduleCalendar.date(from: config.semesterStartDate) ?? Date() },
                            set: { date in
                                store.updateCourseSchedule { $0.semesterStartDate = ScheduleCalendar.key(date) }
                            }
                           ),
                           displayedComponents: [.date])
                Stepper("总教学周：\(config.totalWeeks) 周",
                        value: Binding(
                            get: { config.totalWeeks },
                            set: { weeks in store.updateCourseSchedule { $0.totalWeeks = weeks } }
                        ),
                        in: 1...30)
                if let currentWeek = CourseScheduleEngine.academicWeek(for: store.todayKey, config: config) {
                    LabeledContent("本周状态", value: "第 \(currentWeek) 周 · \(currentWeek % 2 == 1 ? "单周" : "双周")")
                } else {
                    LabeledContent("本周状态", value: "假期 / 未在学期内")
                }
            }

            Section("课程列表") {
                if config.courses.isEmpty {
                    Text("还没有课程。点下方添加后，会自动按单双周同步到今日 24h 表盘与月历。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                ForEach(config.courses.sorted { ($0.weekday, $0.startTime) < ($1.weekday, $1.startTime) }) { course in
                    Button {
                        editingCourse = course
                    } label: {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color(hexString: course.colorHex))
                                .frame(width: 6, height: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(course.name).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                                    Text(course.weekParity.label)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(Color(hexString: course.colorHex))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color(hexString: course.colorHex).opacity(0.14), in: Capsule())
                                }
                                Text("周\(ScheduleCalendar.weekdaySymbols[course.weekday]) \(course.startTime)–\(course.endTime) · 第\(course.startWeek)-\(course.endWeek)周" + (course.location.map { " · \($0)" } ?? ""))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button(role: .destructive) {
                            store.updateCourseSchedule { $0.courses.removeAll { $0.id == course.id } }
                            showToast("已删除课程", symbol: "trash")
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
                Button {
                    isAdding = true
                } label: {
                    Label("添加课程", systemImage: "plus.circle")
                }
            }
        }
        .pageBackground()
        .navigationTitle("单双周课程表")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isAdding) {
            CourseEditorSheet(existing: nil)
        }
        .sheet(item: $editingCourse) { course in
            CourseEditorSheet(existing: course)
        }
    }
}

private struct CourseEditorSheet: View {
    let existing: CourseItem?
    @Environment(ScheduleStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var location = ""
    @State private var weekday = 0
    @State private var startTime = "08:30"
    @State private var endTime = "10:05"
    @State private var parity: WeekParity = .all
    @State private var startWeek = 1
    @State private var endWeek = 18
    @State private var colorHex = AccentHex.indigo

    var body: some View {
        NavigationStack {
            Form {
                Section("课程信息") {
                    TextField("课程名（如 高等数学）", text: $name)
                    TextField("教室 / 地点（可选）", text: $location)
                }
                Section("上课时间") {
                    Picker("星期", selection: $weekday) {
                        ForEach(0..<7, id: \.self) { idx in
                            Text("周\(ScheduleCalendar.weekdaySymbols[idx])").tag(idx)
                        }
                    }
                    DatePicker("开始时间",
                               selection: Binding(
                                get: { EventClock.date(key: store.todayKey, time: startTime) },
                                set: { startTime = EventClock.split($0).time }
                               ),
                               displayedComponents: [.hourAndMinute])
                    DatePicker("结束时间",
                               selection: Binding(
                                get: { EventClock.date(key: store.todayKey, time: endTime) },
                                set: { endTime = EventClock.split($0).time }
                               ),
                               displayedComponents: [.hourAndMinute])
                }
                Section("周次规律") {
                    Picker("单双周", selection: $parity) {
                        ForEach(WeekParity.allCases) { p in Text(p.label).tag(p) }
                    }
                    .pickerStyle(.segmented)
                    Stepper("起始周：第 \(startWeek) 周", value: $startWeek, in: 1...30)
                    Stepper("结束周：第 \(endWeek) 周", value: $endWeek, in: startWeek...30)
                }
                Section("标签色") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach([AccentHex.indigo, AccentHex.navy, AccentHex.vividGreen, AccentHex.vividOrange, AccentHex.rose, AccentHex.mint, AccentHex.purple], id: \.self) { hex in
                                Button {
                                    colorHex = hex
                                } label: {
                                    Circle()
                                        .fill(Color(hexString: hex))
                                        .frame(width: 32, height: 32)
                                        .overlay {
                                            if colorHex == hex {
                                                Image(systemName: "checkmark")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(AccentHex.spokenName(hex))
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .pageBackground()
            .navigationTitle(existing == nil ? "添加课程" : "编辑课程")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let item = CourseItem(
                            id: existing?.id ?? UUID(),
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            location: location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : location,
                            weekday: weekday,
                            startTime: startTime,
                            endTime: endTime,
                            weekParity: parity,
                            startWeek: startWeek,
                            endWeek: endWeek,
                            colorHex: colorHex
                        )
                        store.updateCourseSchedule { config in
                            if let idx = config.courses.firstIndex(where: { $0.id == item.id }) {
                                config.courses[idx] = item
                            } else {
                                config.courses.append(item)
                            }
                        }
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    location = existing.location ?? ""
                    weekday = existing.weekday
                    startTime = existing.startTime
                    endTime = existing.endTime
                    parity = existing.weekParity
                    startWeek = existing.startWeek
                    endWeek = existing.endWeek
                    colorHex = existing.colorHex
                }
            }
        }
        .presentationDetents([.large])
    }
}

// MARK: - 生理期预测与隐私模式

struct MenstrualTrackerView: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @State private var newStartDate = Date()

    private var config: MenstrualCycleConfig {
        store.document.menstrualConfig ?? MenstrualCycleConfig()
    }

    var body: some View {
        let status = MenstrualEngine.status(on: store.todayKey, config: config)
        let daysLeft = MenstrualEngine.daysUntilNextPeriod(today: store.todayKey, config: config)
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: config.privacyMode ? "sparkle" : "heart.circle.fill")
                            .font(.title2)
                            .foregroundStyle(Palette.pink)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(status.map { config.privacyMode ? $0.phase.privacyLabel : $0.phase.label } ?? "尚未记录开始日")
                                .font(.headline)
                            if let daysLeft {
                                Text(daysLeft == 0 ? "当前正处于记录周期内" : "预计距下次周期约 \(daysLeft) 天")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("记录最近一次开始日期即可跨月推算预测")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)

                Button {
                    let key = store.todayKey
                    store.updateMenstrualConfig { cfg in
                        if !cfg.periodStartDates.contains(key) { cfg.periodStartDates.append(key) }
                    }
                    showToast("已记录今日为经期第 1 天", symbol: "heart.fill")
                } label: {
                    Label("标记今天为第 1 天", systemImage: "calendar.badge.plus")
                }
            } header: {
                Text("当前状态")
            }

            Section {
                Toggle("公共月历隐私模式", isOn: Binding(
                    get: { config.privacyMode },
                    set: { val in store.updateMenstrualConfig { $0.privacyMode = val } }
                ))
                Stepper("平均周期：\(config.averageCycleLength) 天", value: Binding(
                    get: { config.averageCycleLength },
                    set: { val in store.updateMenstrualConfig { $0.averageCycleLength = val } }
                ), in: 21...45)
                Stepper("平均经期：\(config.averagePeriodLength) 天", value: Binding(
                    get: { config.averagePeriodLength },
                    set: { val in store.updateMenstrualConfig { $0.averagePeriodLength = val } }
                ), in: 2...10)
            } header: {
                Text("隐私与周期参数")
            } footer: {
                Text("开启隐私模式后，公共月历格内仅显示极简淡色小圆点，不展示任何敏感字样；所有记录仅保存在设备本机。")
            }

            Section("补录历史开始日") {
                DatePicker("开始日期", selection: $newStartDate, displayedComponents: [.date])
                Button("添加记录") {
                    let key = ScheduleCalendar.key(newStartDate)
                    store.updateMenstrualConfig { cfg in
                        if !cfg.periodStartDates.contains(key) { cfg.periodStartDates.append(key) }
                    }
                    showToast("已添加 \(key)", symbol: "checkmark.circle.fill")
                }
            }

            if !config.periodStartDates.isEmpty {
                Section("历史开始记录") {
                    ForEach(config.periodStartDates.sorted(by: >), id: \.self) { dateKey in
                        Text(dateKey)
                            .monospacedDigit()
                            .swipeActions {
                                Button(role: .destructive) {
                                    store.updateMenstrualConfig { cfg in
                                        cfg.periodStartDates.removeAll { $0 == dateKey }
                                    }
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .pageBackground()
        .navigationTitle("生理期与隐私")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 周期性生活账单与耗材更换

struct RecurringBillsView: View {
    @Environment(ScheduleStore.self) private var store
    @Environment(\.showToast) private var showToast
    @State private var editingItem: RecurringCycleItem?
    @State private var isAdding = false

    var body: some View {
        Form {
            Section {
                if store.document.recurringBills.isEmpty {
                    Text("可添加换隐形眼镜（每 14 天）、净水器滤芯（每 90 天）、交房租（每月固定日）等周期提醒。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                ForEach(store.document.recurringBills) { item in
                    let remain = RecurringCycleEngine.daysRemaining(for: item, today: store.todayKey)
                    HStack(spacing: 12) {
                        Image(systemName: item.iconName)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color(hexString: item.colorHex), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).font(.subheadline.weight(.semibold))
                            Text(billSubtitle(item, remain: remain))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("已完成") {
                            store.markRecurringBillCompleted(id: item.id)
                            showToast("已记录完成，周期顺延至下次", symbol: "checkmark.circle.fill")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { editingItem = item }
                    .swipeActions {
                        Button(role: .destructive) {
                            store.deleteRecurringBill(id: item.id)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
                Button {
                    isAdding = true
                } label: {
                    Label("新增周期账单 / 耗材", systemImage: "plus.circle")
                }
            } header: {
                Text("周期项目")
            }
        }
        .pageBackground()
        .navigationTitle("周期耗材与账单")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isAdding) { RecurringBillEditorSheet(existing: nil) }
        .sheet(item: $editingItem) { item in RecurringBillEditorSheet(existing: item) }
    }

    private func billSubtitle(_ item: RecurringCycleItem, remain: Int?) -> String {
        var parts: [String] = []
        if let dom = item.dayOfMonth {
            parts.append("每月 \(dom) 日")
        } else {
            parts.append("每 \(item.intervalDays ?? 30) 天")
        }
        if let amount = item.amount, amount > 0 {
            parts.append(String(format: "¥%.0f", amount))
        }
        if let remain {
            parts.append(remain == 0 ? "今天到期" : "\(remain) 天后")
        }
        return parts.joined(separator: " · ")
    }
}

private struct RecurringBillEditorSheet: View {
    let existing: RecurringCycleItem?
    @Environment(ScheduleStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var useMonthlyDay = false
    @State private var intervalDays = 14
    @State private var dayOfMonth = 1
    @State private var startDate = Date()
    @State private var amountText = ""
    @State private var iconName = "arrow.triangle.2.circlepath.circle.fill"
    @State private var colorHex = AccentHex.mint

    private let icons = ["eye.fill", "drop.triangle.fill", "house.fill", "creditcard.fill", "wrench.and.screwdriver.fill", "sparkles", "arrow.triangle.2.circlepath.circle.fill"]

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("名称（如 换隐形眼镜 / 交房租）", text: $name)
                    TextField("参考金额 ¥（可选）", text: $amountText)
                        .keyboardType(.decimalPad)
                }
                Section("循环方式") {
                    Picker("方式", selection: $useMonthlyDay) {
                        Text("按固定天数").tag(false)
                        Text("按每月固定日").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if useMonthlyDay {
                        Stepper("每月 \(dayOfMonth) 日", value: $dayOfMonth, in: 1...31)
                    } else {
                        Stepper("每隔 \(intervalDays) 天", value: $intervalDays, in: 1...365)
                        DatePicker("参考起始日", selection: $startDate, displayedComponents: [.date])
                    }
                }
                Section("图标") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(icons, id: \.self) { sym in
                                Button {
                                    iconName = sym
                                } label: {
                                    Image(systemName: sym)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(iconName == sym ? .white : .primary)
                                        .frame(width: 38, height: 38)
                                        .background(iconName == sym ? Color(hexString: colorHex) : Palette.card, in: Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(sym)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .pageBackground()
            .navigationTitle(existing == nil ? "新增周期项" : "编辑周期项")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let item = RecurringCycleItem(
                            id: existing?.id ?? UUID(),
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            iconName: iconName,
                            colorHex: colorHex,
                            intervalDays: useMonthlyDay ? nil : intervalDays,
                            dayOfMonth: useMonthlyDay ? dayOfMonth : nil,
                            startDate: ScheduleCalendar.key(startDate),
                            amount: Double(amountText),
                            lastCompletedDate: existing?.lastCompletedDate
                        )
                        store.saveRecurringBill(item)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    useMonthlyDay = existing.dayOfMonth != nil
                    intervalDays = existing.intervalDays ?? 14
                    dayOfMonth = existing.dayOfMonth ?? 1
                    startDate = ScheduleCalendar.date(from: existing.startDate) ?? Date()
                    if let amt = existing.amount { amountText = String(format: "%.0f", amt) }
                    iconName = existing.iconName
                    colorHex = existing.colorHex
                }
            }
        }
        .presentationDetents([.large])
    }
}
