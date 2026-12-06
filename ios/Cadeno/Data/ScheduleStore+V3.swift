import Foundation

/// ScheduleStore 的 v3 业务操作扩展：乐高模块开关、日历图层、万能追踪器、持久化计时、心情球罐、里程碑与周期扩展。
extension ScheduleStore {

    // MARK: - 场景预设与模块开关

    func applyScenePreset(_ preset: ScenePreset) {
        update { doc in
            doc.enabledModules = preset.defaultModules
            doc.features.shiftsEnabled = preset.defaultModules.shifts
            if doc.trackers.isEmpty {
                doc.trackers = TrackerTemplates.starter(for: preset)
            }
            if preset == .student && doc.courseSchedule == nil {
                doc.courseSchedule = CourseScheduleConfig(semesterStartDate: todayKey)
            }
            if preset == .lifestyle && doc.menstrualConfig == nil {
                doc.menstrualConfig = MenstrualCycleConfig()
            }
        }
    }

    func completeOnboarding(preset: ScenePreset) {
        applyScenePreset(preset)
        needsOnboarding = false
    }

    func updateModules(_ transform: (inout EnabledModules) -> Void) {
        update { doc in
            transform(&doc.enabledModules)
            doc.features.shiftsEnabled = doc.enabledModules.shifts
            if doc.enabledModules.courses && doc.courseSchedule == nil {
                doc.courseSchedule = CourseScheduleConfig(semesterStartDate: todayKey)
            }
            if doc.enabledModules.menstrual && doc.menstrualConfig == nil {
                doc.menstrualConfig = MenstrualCycleConfig()
            }
        }
    }

    func updateCalendarLayers(_ transform: (inout CalendarLayers) -> Void) {
        update { transform(&$0.calendarLayers) }
    }

    // MARK: - 万能追踪器与流水

    func saveTracker(_ tracker: TrackerDefinition) {
        update { doc in
            if let idx = doc.trackers.firstIndex(where: { $0.id == tracker.id }) {
                doc.trackers[idx] = tracker
            } else {
                var next = tracker
                next.sortOrder = (doc.trackers.map(\.sortOrder).max() ?? -1) + 1
                doc.trackers.append(next)
            }
        }
    }

    func archiveTracker(id: UUID, archived: Bool = true) {
        update { doc in
            if let idx = doc.trackers.firstIndex(where: { $0.id == id }) {
                doc.trackers[idx].isArchived = archived
            }
        }
    }

    func deleteTracker(id: UUID) {
        update { doc in
            doc.trackers.removeAll { $0.id == id }
            doc.trackerLogs.removeAll { $0.trackerId == id }
            if doc.activeTimer?.trackerId == id { doc.activeTimer = nil }
        }
    }

    func addTrackerLog(_ log: TrackerLog) {
        update { doc in
            doc.trackerLogs.append(log)
            doc.trackerLogs.sort { $0.timestamp > $1.timestamp }
        }
    }

    func deleteTrackerLog(id: UUID) {
        update { $0.trackerLogs.removeAll { $0.id == id } }
    }

    /// 打卡型追踪器：当日有记录则撤销，否则新增一条完成记录。
    @discardableResult
    func toggleCheckTracker(_ tracker: TrackerDefinition, on dateKey: String? = nil) -> Bool {
        let day = dateKey ?? todayKey
        let existing = document.trackerLogs.filter { $0.trackerId == tracker.id && $0.dateKey == day }
        if !existing.isEmpty {
            update { doc in
                doc.trackerLogs.removeAll { $0.trackerId == tracker.id && $0.dateKey == day }
            }
            return false
        } else {
            addTrackerLog(TrackerLog(trackerId: tracker.id, dateKey: day, value: 1))
            return true
        }
    }

    /// 计数或数值型一键快速追加（如喝奶茶 +1、喝水 +250ml）。
    func quickIncrementTracker(_ tracker: TrackerDefinition,
                               amount: Double? = nil,
                               costAmount: Double? = nil,
                               tags: [String] = [],
                               note: String? = nil,
                               on dateKey: String? = nil) {
        let day = dateKey ?? todayKey
        let step = amount ?? tracker.stepValue ?? 1
        addTrackerLog(TrackerLog(trackerId: tracker.id,
                                 dateKey: day,
                                 value: step,
                                 costAmount: costAmount,
                                 tags: tags,
                                 note: note))
    }

    // MARK: - 持久化实时计时（支持正计时 / 倒计时 / 番茄钟，结束自动反写 24h 表盘）

    func startTimer(for trackerId: UUID,
                    style: TimerStyle = .stopwatch,
                    targetSeconds: TimeInterval? = nil,
                    note: String? = nil,
                    now: Date = Date()) {
        // 如果已有别的计时器在跑，先结算落盘避免丢失
        if document.activeTimer != nil {
            _ = finishActiveTimer(now: now)
        }
        update { doc in
            doc.activeTimer = ActiveTimerSession(trackerId: trackerId,
                                                 now: now,
                                                 style: style,
                                                 targetSeconds: targetSeconds,
                                                 note: note)
        }
    }

    func togglePauseActiveTimer(now: Date = Date()) {
        update { doc in
            guard var session = doc.activeTimer else { return }
            if session.isPaused {
                session.segmentStart = now
                session.isPaused = false
            } else {
                session.accumulatedSeconds = session.elapsed(at: now)
                session.isPaused = true
            }
            doc.activeTimer = session
        }
    }

    /// 结束当前计时器并自动写入一条带起止时间的 `TrackerLog`。不足 10 秒可选择丢弃或至少记 60 秒。
    @discardableResult
    func finishActiveTimer(tags: [String] = [], note: String? = nil, now: Date = Date()) -> TrackerLog? {
        guard let session = document.activeTimer else { return nil }
        let elapsed = max(60, session.elapsed(at: now))
        let log = TrackerLog(
            trackerId: session.trackerId,
            dateKey: ScheduleCalendar.key(session.originStart),
            timestamp: now,
            startTime: session.originStart,
            endTime: now,
            value: elapsed,
            tags: tags,
            note: note ?? session.note
        )
        update { doc in
            doc.activeTimer = nil
            doc.trackerLogs.insert(log, at: 0)
        }
        return log
    }

    func discardActiveTimer() {
        update { $0.activeTimer = nil }
    }

    // MARK: - 心情玻璃球与人生里程碑

    func addMoodMoment(_ moment: MoodMoment) {
        update { doc in
            doc.moodMoments.insert(moment, at: 0)
        }
    }

    func deleteMoodMoment(id: UUID) {
        update { $0.moodMoments.removeAll { $0.id == id } }
    }

    func saveMilestone(_ milestone: LifeMilestone) {
        update { doc in
            if let idx = doc.milestones.firstIndex(where: { $0.id == milestone.id }) {
                doc.milestones[idx] = milestone
            } else {
                doc.milestones.append(milestone)
                doc.milestones.sort { $0.dateKey > $1.dateKey }
            }
        }
    }

    func deleteMilestone(id: UUID) {
        update { $0.milestones.removeAll { $0.id == id } }
    }

    // MARK: - 周期扩展（课表 / 生理期 / 周期耗材账单）

    func updateCourseSchedule(_ transform: (inout CourseScheduleConfig) -> Void) {
        update { doc in
            var config = doc.courseSchedule ?? CourseScheduleConfig(semesterStartDate: todayKey)
            transform(&config)
            doc.courseSchedule = config
        }
    }

    func updateMenstrualConfig(_ transform: (inout MenstrualCycleConfig) -> Void) {
        update { doc in
            var config = doc.menstrualConfig ?? MenstrualCycleConfig()
            transform(&config)
            config.periodStartDates = Array(Set(config.periodStartDates)).sorted()
            doc.menstrualConfig = config
        }
    }

    func saveRecurringBill(_ item: RecurringCycleItem) {
        update { doc in
            if let idx = doc.recurringBills.firstIndex(where: { $0.id == item.id }) {
                doc.recurringBills[idx] = item
            } else {
                doc.recurringBills.append(item)
            }
        }
    }

    func markRecurringBillCompleted(id: UUID, on dateKey: String? = nil) {
        let day = dateKey ?? todayKey
        update { doc in
            guard let idx = doc.recurringBills.firstIndex(where: { $0.id == id }) else { return }
            doc.recurringBills[idx].lastCompletedDate = day
        }
    }

    func deleteRecurringBill(id: UUID) {
        update { $0.recurringBills.removeAll { $0.id == id } }
    }

    // MARK: - 24h 表盘直拖编辑时间（日程时间块 / 当天班次时间）

    /// 在 24h 表盘上拖动日程弧段或起止端点时，直接更新该日程的起止时刻（分钟 0...1439）。
    func updateEventTime(eventId: String, startMinute: Int, endMinute: Int) {
        let clampedStart = max(0, min(23 * 60 + 45, startMinute))
        let clampedEnd = max(clampedStart + 15, min(23 * 60 + 59, endMinute))
        update { doc in
            guard let idx = doc.events.firstIndex(where: { $0.id == eventId }) else { return }
            doc.events[idx].isAllDay = false
            doc.events[idx].startTime = EventClock.text(clampedStart)
            doc.events[idx].endTime = EventClock.text(clampedEnd)
        }
    }

    /// 在 24h 表盘上拖动当天班次弧段时，仅调整这一天的自定义上下班时间并自动重算工时，不破坏后续循环。
    func updateShiftCustomTime(on dateKey: String, startMinute: Int, endMinute: Int) {
        let clampedStart = max(0, min(23 * 60 + 45, startMinute))
        let clampedEnd = max(clampedStart + 15, min(23 * 60 + 59, endMinute))
        let startStr = EventClock.text(clampedStart)
        let endStr = EventClock.text(clampedEnd)
        update { doc in
            guard var rec = doc.record(on: dateKey),
                  let shift = doc.shift(rec.shiftId), !shift.isRest else { return }
            rec.startTime = startStr
            rec.endTime = endStr
            let primary = shift.hours(startTime: startStr, endTime: endStr)
            let secondary = rec.secondaryShiftId.flatMap { doc.shift($0)?.defaultHours } ?? 0
            rec.hours = min(24, primary + secondary)
            rec.source = .manual
            doc.upsert(rec)
        }
    }

    // MARK: - 5×8 轻记加班（复用 DayRecord.manualOvertime，零侵入文档协议）

    /// 读取某一天手动登记的轻加班小时数。
    func quickOvertimeHours(on dateKey: String) -> Double {
        max(0, document.record(on: dateKey)?.manualOvertime ?? 0)
    }

    /// 统计某月（`"yyyy-MM"`）累计手动轻加班小时数。
    func monthQuickOvertimeHours(monthKey: String) -> Double {
        document.records
            .filter { $0.monthKey == monthKey }
            .reduce(0.0) { $0 + max(0, $1.manualOvertime ?? 0) }
    }

    /// 为指定日期累加轻加班时长（如 `+0.5 / +1.0 / +2.0h`）；若当天暂无排班记录则按默认工作日轻建一条。
    func addQuickOvertime(_ deltaHours: Double, on dateKey: String) {
        guard deltaHours > 0 else { return }
        update { doc in
            if var existing = doc.record(on: dateKey) {
                let next = min(16, max(0, ((existing.manualOvertime ?? 0) + deltaHours) * 10).rounded() / 10)
                existing.manualOvertime = next
                doc.upsert(existing)
            } else {
                let fallbackShift = doc.orderedShifts.first { !$0.isRest }
                let rec = DayRecord(
                    date: dateKey,
                    shiftId: fallbackShift?.id ?? ShiftID.day,
                    hours: fallbackShift?.defaultHours ?? doc.work.dailyStandard,
                    completed: false,
                    planned: false,
                    manualOvertime: min(16, (deltaHours * 10).rounded() / 10),
                    source: .manual
                )
                doc.upsert(rec)
            }
        }
    }

    /// 清零指定日期的轻加班记录。
    func clearQuickOvertime(on dateKey: String) {
        update { doc in
            guard var existing = doc.record(on: dateKey) else { return }
            existing.manualOvertime = nil
            if !existing.planned && existing.note == nil && existing.tagIds.isEmpty {
                doc.removeRecord(on: dateKey)
            } else {
                doc.upsert(existing)
            }
        }
    }

    /// 快速切换加班兑现方式（如换调休 `.timeOff` ⇄ 算加班费 `.salary`）。
    func setOvertimeCompensation(_ mode: CompensationMode) {
        update { $0.work.compensation = mode }
    }

    /// 首页左上角「临近提醒雷达」一键快记 N 天后提醒（复用 Countdown，联动日历与通知）。
    func addQuickReminder(title: String, inDays days: Int, color: String = AccentHex.purple) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let todayNum = DayNumber.of(todayKey) else { return }
        let targetDate = DayNumber.key(todayNum + max(0, days))
        let item = Countdown(
            title: trimmed,
            date: targetDate,
            kind: .countdown,
            repeatsYearly: false,
            color: color,
            pinned: true,
            remind: true,
            symbol: "bell.badge.fill"
        )
        saveCountdown(item)
    }
}
