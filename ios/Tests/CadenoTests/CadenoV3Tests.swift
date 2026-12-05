import XCTest
@testable import Cadeno

/// v3 数据模型、v2 无损升级、万能追踪器、24h 表盘、周期扩展与洞察引擎单测。
final class CadenoV3Tests: XCTestCase {

    // MARK: - v2 → v3 无损迁移与备份导入

    func testV2DocumentDecodesLosslesslyIntoV3() throws {
        let v2JSON = """
        {
          "app": "calenease",
          "version": 2,
          "exportedAt": "2026-10-01T08:00:00Z",
          "data": {
            "dataVersion": 2,
            "careerPreset": "medical",
            "shifts": [
              {"id": "day", "name": "白班", "shortName": "白", "color": "#FF9500", "startTime": "08:00", "endTime": "18:00", "crossesMidnight": false, "isRest": false, "countsAsWork": true, "defaultHours": 10},
              {"id": "rest", "name": "休息", "shortName": "休", "color": "#8E8E93", "startTime": "", "endTime": "", "crossesMidnight": false, "isRest": true, "countsAsWork": false, "defaultHours": 0}
            ],
            "tags": [{"id": "tag-1", "name": "值班", "shortName": "值", "color": "#34C759"}],
            "cycleTemplates": [],
            "activeCycle": {"id": "c1", "name": "做一休一", "startDate": "2026-10-01", "shiftIds": ["day", "rest"]},
            "records": [
              {"date": "2026-10-01", "shiftId": "day", "hours": 10, "tagIds": ["tag-1"], "completed": true, "planned": true, "source": "manual", "note": "保留备注"}
            ],
            "events": [
              {"id": "e1", "title": "旧版日程", "startDate": "2026-10-02", "endDate": "2026-10-02", "isAllDay": false, "startTime": "09:00", "endTime": "10:00", "color": "#32ADE6", "recurrence": {"kind": "none"}, "exceptions": [], "completions": []}
            ],
            "countdowns": [
              {"id": "cd1", "title": "旧版倒数日", "date": "2026-12-31", "kind": "countdown", "repeatsYearly": false, "color": "#FF9500", "pinned": true, "remind": true}
            ],
            "features": {"shiftsEnabled": false}
          }
        }
        """

        // 1. 通过 BackupService（DocumentNormalizer）导入老备份
        let restored = try BackupService.decode(data: Data(v2JSON.utf8))
        XCTAssertEqual(restored.dataVersion, ScheduleDocument.version)
        XCTAssertEqual(restored.careerPreset, .medical)
        XCTAssertEqual(restored.shifts.count, 2)
        XCTAssertEqual(restored.records.first?.note, "保留备注")
        XCTAssertEqual(restored.events.first?.title, "旧版日程")
        XCTAssertEqual(restored.countdowns.first?.title, "旧版倒数日")
        XCTAssertFalse(restored.features.shiftsEnabled)
        XCTAssertFalse(restored.enabledModules.shifts)
        XCTAssertFalse(restored.trackers.isEmpty, "从 v2 升级后应自动带入默认追踪器模版")

        // 2. 直接 JSONDecoder 解码裸 v2 数据体
        let rawObj = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(v2JSON.utf8)) as? [String: Any])
        let innerData = try JSONSerialization.data(withJSONObject: XCTUnwrap(rawObj["data"]))
        let decoded = try JSONDecoder().decode(ScheduleDocument.self, from: innerData)
        XCTAssertEqual(decoded.dataVersion, 3)
        XCTAssertFalse(decoded.enabledModules.shifts)
        XCTAssertEqual(decoded.records.count, 1)
    }

    func testV3RoundTripPreservesAllNewFields() throws {
        var doc = DemoData.document(today: ScheduleCalendar.date(from: "2026-11-30")!)
        doc.enabledModules.courses = true
        doc.enabledModules.menstrual = true
        doc.courseSchedule = CourseScheduleConfig(semesterStartDate: "2026-09-07", totalWeeks: 18, courses: [
            CourseItem(name: "算法设计", weekday: 0, startTime: "08:30", endTime: "10:05", weekParity: .odd),
        ])
        doc.menstrualConfig = MenstrualCycleConfig(averageCycleLength: 28, averagePeriodLength: 5,
                                                   privacyMode: true, periodStartDates: ["2026-11-05"])

        let encoded = try BackupService.encode(doc)
        let decoded = try BackupService.decode(data: encoded)
        XCTAssertEqual(decoded.dataVersion, 3)
        XCTAssertEqual(decoded.trackers.count, doc.trackers.count)
        XCTAssertEqual(decoded.trackerLogs.count, doc.trackerLogs.count)
        XCTAssertEqual(decoded.moodMoments.count, doc.moodMoments.count)
        XCTAssertEqual(decoded.milestones.count, doc.milestones.count)
        XCTAssertEqual(decoded.courseSchedule?.courses.first?.name, "算法设计")
        XCTAssertEqual(decoded.menstrualConfig?.periodStartDates, ["2026-11-05"])
    }

    // MARK: - 万能追踪器与连击 / 消费 / 同心圆习惯环

    func testTrackerEngineStreakSkipsRestDaysAndAggregatesCost() {
        var doc = ScheduleDocument.makeDefault()
        // 11-28 打卡，11-29 是休息日没打卡，11-30 打卡 → 开启 skipRestDaysForStreak 连击应为 2 天
        doc.records = [
            DayRecord(date: "2026-11-29", shiftId: ShiftID.rest, hours: 0, planned: true),
        ]
        let sleep = TrackerTemplates.earlySleep
        let tea = TrackerTemplates.milkTea
        doc.trackers = [sleep, tea]
        doc.trackerLogs = [
            TrackerLog(trackerId: sleep.id, dateKey: "2026-11-28", value: 1),
            TrackerLog(trackerId: sleep.id, dateKey: "2026-11-30", value: 1),
            TrackerLog(trackerId: tea.id, dateKey: "2026-11-10", value: 1, costAmount: 22, tags: ["霸王茶姬", "三分糖"]),
            TrackerLog(trackerId: tea.id, dateKey: "2026-11-20", value: 1, costAmount: 19, tags: ["霸王茶姬", "去冰"]),
        ]

        XCTAssertEqual(TrackerEngine.currentStreak(for: sleep, today: "2026-11-30", document: doc), 2)

        let teaSummary = TrackerEngine.monthSummary(for: tea, monthKey: "2026-11", in: doc.trackerLogs)
        XCTAssertEqual(teaSummary.totalCount, 2)
        XCTAssertEqual(teaSummary.totalCost, 41, accuracy: 0.01)
        XCTAssertEqual(teaSummary.topTags.first?.tag, "霸王茶姬")
        XCTAssertEqual(teaSummary.topTags.first?.count, 2)

        let rings = TrackerEngine.habitRings(year: 2026, month: 10, document: doc)
        XCTAssertEqual(rings.count, 1) // 只有 earlySleep 开启了 showInHabitRing
        XCTAssertEqual(rings[0].completedCount, 2)
    }

    // MARK: - 持久化计时器与 24h 表盘跨夜班次计算

    @MainActor
    func testLiveTimerWritesBackLogAndAppearsOn24hDial() {
        var doc = ScheduleDocument.makeDefault()
        // 2026-11-29 排夜班（20:00–次日 08:00），2026-11-30 应出现 00:00–08:00 跨夜延续弧段
        doc.records = [
            DayRecord(date: "2026-11-29", shiftId: ShiftID.night, hours: 12, planned: true),
            DayRecord(date: "2026-11-30", shiftId: ShiftID.rest, hours: 0, planned: true),
        ]
        let store = ScheduleStore(document: doc)
        let start = EventClock.date(key: "2026-11-30", time: "14:00")
        let pauseAt = start.addingTimeInterval(1200)
        let resumeAt = pauseAt.addingTimeInterval(300)
        let finishAt = resumeAt.addingTimeInterval(1800)

        store.startTimer(for: TrackerTemplates.focusID, style: .stopwatch, now: start)
        store.togglePauseActiveTimer(now: pauseAt)
        XCTAssertEqual(store.document.activeTimer?.elapsed(at: resumeAt) ?? 0, 1200, accuracy: 0.1)
        store.togglePauseActiveTimer(now: resumeAt)
        let log = store.finishActiveTimer(tags: ["备考"], now: finishAt)

        XCTAssertNil(store.document.activeTimer)
        XCTAssertEqual(log?.value ?? 0, 3000, accuracy: 0.1)

        let dial = RhythmDialMath.build(for: "2026-11-30", document: store.document, now: finishAt)
        XCTAssertTrue(dial.arcs.contains { $0.kind == .shift && $0.startMinute == 0 && $0.endMinute == 480 })
        XCTAssertTrue(dial.arcs.contains { $0.kind == .timer && $0.title == "学习专注" })
        XCTAssertLessThan(dial.freeHours, 16.0)
    }

    // MARK: - 周期扩展引擎（课表 / 生理期 / 周期耗材）

    func testCourseScheduleOddAndEvenWeeks() {
        let config = CourseScheduleConfig(semesterStartDate: "2026-09-07", totalWeeks: 18, courses: [
            CourseItem(name: "每周高数", weekday: 0, startTime: "08:00", endTime: "09:40", weekParity: .all),
            CourseItem(name: "单周实验", weekday: 0, startTime: "10:00", endTime: "11:40", weekParity: .odd),
            CourseItem(name: "双周研讨", weekday: 0, startTime: "14:00", endTime: "15:40", weekParity: .even),
        ])

        XCTAssertEqual(CourseScheduleEngine.academicWeek(for: "2026-09-07", config: config), 1)
        XCTAssertEqual(CourseScheduleEngine.courses(on: "2026-09-07", config: config).map(\.name), ["每周高数", "单周实验"])

        XCTAssertEqual(CourseScheduleEngine.academicWeek(for: "2026-09-14", config: config), 2)
        XCTAssertEqual(CourseScheduleEngine.courses(on: "2026-09-14", config: config).map(\.name), ["每周高数", "双周研讨"])
    }

    func testMenstrualPredictionAndPrivacyLabel() {
        let config = MenstrualCycleConfig(averageCycleLength: 28, averagePeriodLength: 5,
                                          privacyMode: true, periodStartDates: ["2026-11-01"])
        let day2 = MenstrualEngine.status(on: "2026-11-02", config: config)
        XCTAssertEqual(day2?.phase, .loggedPeriod)
        XCTAssertEqual(day2?.phase.privacyLabel, "节律记录日")

        let nextPredicted = MenstrualEngine.status(on: "2026-11-29", config: config)
        XCTAssertEqual(nextPredicted?.phase, .predictedPeriod)

        let daysLeft = MenstrualEngine.daysUntilNextPeriod(today: "2026-11-20", config: config)
        XCTAssertEqual(daysLeft, 9)
    }

    func testRecurringCycleEngineAdvancesAfterCompletion() {
        var lens = RecurringCycleItem(name: "隐形眼镜", intervalDays: 14, dayOfMonth: nil, startDate: "2026-11-01")
        XCTAssertEqual(RecurringCycleEngine.nextDueDate(for: lens, referenceDate: "2026-11-10"), "2026-11-15")
        XCTAssertTrue(RecurringCycleEngine.isDue(lens, on: "2026-11-15"))

        lens.lastCompletedDate = "2026-11-15"
        XCTAssertEqual(RecurringCycleEngine.nextDueDate(for: lens, referenceDate: "2026-11-16"), "2026-11-29")

        let rent = RecurringCycleItem(name: "房租", intervalDays: nil, dayOfMonth: 5, startDate: "2026-01-01")
        XCTAssertEqual(RecurringCycleEngine.nextDueDate(for: rent, referenceDate: "2026-11-10"), "2026-12-05")
    }

    // MARK: - 洞察聚合引擎

    func testInsightsEngineGeneratesAllChartsFromDemoData() {
        let today = "2026-11-30"
        let doc = DemoData.document(today: ScheduleCalendar.date(from: today)!)
        let score = InsightsEngine.rhythmScore(year: 2026, month: 10, document: doc, today: today)
        XCTAssertEqual(score.dimensions.count, 4)
        XCTAssertTrue((0...100).contains(score.overall))

        let heat = InsightsEngine.heatmapDays(endingAt: today, weeks: 12, filter: .all, document: doc)
        XCTAssertEqual(heat.count, 84)
        XCTAssertTrue(heat.contains { $0.intensity > 0 })

        XCTAssertFalse(InsightsEngine.moodBubbles(monthKey: "2026-11", document: doc).isEmpty)
        XCTAssertFalse(InsightsEngine.trackerBubbles(monthKey: "2026-11", document: doc).isEmpty)
        XCTAssertFalse(InsightsEngine.weeklyWaveSeries(endingAt: today, weeks: 6, document: doc).isEmpty)
        XCTAssertFalse(InsightsEngine.generateInsights(monthKey: "2026-11", document: doc).isEmpty)
    }

    // MARK: - 24h 三层表盘几何、直拖调时与习惯节点

    func test24hDialThreeLayersHabitNodesAndDragMath() {
        let today = "2026-11-30"
        let doc = DemoData.document(today: ScheduleCalendar.date(from: today)!)
        let dial = RhythmDialMath.build(for: today, document: doc, now: EventClock.date(key: today, time: "15:00"))

        XCTAssertEqual(DialArcKind.shift.lane, 0)
        XCTAssertEqual(DialArcKind.course.lane, 0)
        XCTAssertEqual(DialArcKind.timer.lane, 1)
        XCTAssertEqual(DialArcKind.event.lane, 2)

        XCTAssertTrue(dial.arcs.contains { $0.kind == .event && $0.isEditable })
        XCTAssertFalse(dial.habitNodes.isEmpty, "今日打卡/计数/数值习惯应映射为中环绿习惯节点")
        XCTAssertGreaterThan(dial.completedHabits, 0)

        // 坐标 ↔ 分钟映射（00:00 在正上方 12 点钟方向，顺时针旋转）
        let center = CGPoint(x: 150, y: 150)
        XCTAssertEqual(RhythmDialMath.minute(for: CGPoint(x: 150, y: 50), center: center), 0, accuracy: 0.5)
        XCTAssertEqual(RhythmDialMath.minute(for: CGPoint(x: 250, y: 150), center: center), 360, accuracy: 0.5)
        XCTAssertEqual(RhythmDialMath.minute(for: CGPoint(x: 150, y: 250), center: center), 720, accuracy: 0.5)
        XCTAssertEqual(RhythmDialMath.minute(for: CGPoint(x: 50, y: 150), center: center), 1080, accuracy: 0.5)

        // 拖拽起止端点与整段平移（至少保留 15 分钟且不越界）
        let resizedStart = RhythmDialMath.adjustedRange(originalStart: 540, originalEnd: 600, mode: .startHandle, pointerMinute: 595, step: 15)
        XCTAssertEqual(resizedStart.start, 585)
        XCTAssertEqual(resizedStart.end, 600)

        let resizedEnd = RhythmDialMath.adjustedRange(originalStart: 540, originalEnd: 600, mode: .endHandle, pointerMinute: 673, step: 15)
        XCTAssertEqual(resizedEnd.start, 540)
        XCTAssertEqual(resizedEnd.end, 675)

        let moved = RhythmDialMath.adjustedRange(originalStart: 540, originalEnd: 600, mode: .moveBody(initialMinute: 570), pointerMinute: 630, step: 15)
        XCTAssertEqual(moved.start, 600)
        XCTAssertEqual(moved.end, 660)

        let active = RhythmDialMath.activeArcs(at: 525, in: dial.arcs) // 08:45 覆盖「交接班例会」
        XCTAssertTrue(active.contains { $0.title == "交接班例会" })
    }

    @MainActor
    func testStoreDirectDialTimeEditingForEventsAndShifts() {
        let today = "2026-11-30"
        var doc = ScheduleDocument.makeDefault()
        doc.records = [
            DayRecord(date: today, shiftId: ShiftID.day, hours: 12, planned: true),
        ]
        doc.events = [
            CalendarEvent(id: "evt-dial-1", title: "午后复盘", startDate: today, isAllDay: false, startTime: "14:00", endTime: "15:00"),
        ]

        let store = ScheduleStore(document: doc)
        store.updateEventTime(eventId: "evt-dial-1", startMinute: 15 * 60 + 15, endMinute: 16 * 60 + 45)
        XCTAssertEqual(store.document.events.first?.startTime, "15:15")
        XCTAssertEqual(store.document.events.first?.endTime, "16:45")

        // 仅改当天班次时间，工时同步重算
        store.updateShiftCustomTime(on: today, startMinute: 9 * 60, endMinute: 18 * 60)
        let rec = store.record(on: today)
        XCTAssertEqual(rec?.startTime, "09:00")
        XCTAssertEqual(rec?.endTime, "18:00")
        XCTAssertEqual(rec?.hours ?? 0, 9.0, accuracy: 0.01)
    }

    // MARK: - 统一液态玻璃球罐（合并/拆分、动态球径与 PBD 物理稳定性）

    func testUnifiedGlassJarMergeSplitDynamicRadiusAndPhysics() {
        let today = "2026-11-30"
        var doc = DemoData.document(today: ScheduleCalendar.date(from: today)!)
        // 同一天追加多条喝水数值日志，验证数值型按日聚合成 1 颗球不刷屏
        doc.trackerLogs.append(TrackerLog(trackerId: TrackerTemplates.waterID, dateKey: today, value: 250))
        doc.trackerLogs.append(TrackerLog(trackerId: TrackerTemplates.waterID, dateKey: today, value: 250))

        let combined = CadenoJarBuilder.build(document: doc, scope: .combined, period: .month, focusedMonthKey: "2026-11", focusedYear: 2026)
        let moodOnly = CadenoJarBuilder.build(document: doc, scope: .moodOnly, period: .month, focusedMonthKey: "2026-11", focusedYear: 2026)
        let habitsOnly = CadenoJarBuilder.build(document: doc, scope: .habitsOnly, period: .month, focusedMonthKey: "2026-11", focusedYear: 2026)
        let milkTeaOnly = CadenoJarBuilder.build(document: doc, scope: .tracker(TrackerTemplates.milkTeaID), period: .month, focusedMonthKey: "2026-11", focusedYear: 2026)

        XCTAssertGreaterThan(moodOnly.totalCount, 0)
        XCTAssertGreaterThan(habitsOnly.totalCount, 0)
        XCTAssertEqual(combined.totalCount, moodOnly.totalCount + habitsOnly.totalCount, "合并大罐球数应等于心情罐与习惯总罐之和")
        XCTAssertGreaterThan(milkTeaOnly.totalCount, 0)
        XCTAssertLessThan(milkTeaOnly.totalCount, habitsOnly.totalCount)

        // 动态球径随数量单调缩小并落在合理范围内
        let r5 = CadenoJarBuilder.radius(count: 5, width: 360, height: 292)
        let r40 = CadenoJarBuilder.radius(count: 40, width: 360, height: 292)
        let r180 = CadenoJarBuilder.radius(count: 180, width: 360, height: 292)
        let r360 = CadenoJarBuilder.radius(count: 360, width: 360, height: 292)
        XCTAssertGreaterThanOrEqual(r5, r40)
        XCTAssertGreaterThanOrEqual(r40, r180)
        XCTAssertGreaterThanOrEqual(r180, r360)
        XCTAssertGreaterThanOrEqual(r360, CadenoJarBuilder.minDiameter / 2 - 0.01)
        XCTAssertLessThanOrEqual(r5, CadenoJarBuilder.maxDiameter / 2 + 0.01)

        // PBD 物理引擎：密排 + 轻点 + 搅动 + 摇一摇后所有球仍在圆角罐体内且无 NaN
        var physics = CadenoJarPhysics()
        physics.corner = 30
        physics.fillPacked(count: 45, radius: r40, width: 360, height: 292)
        XCTAssertEqual(physics.balls.count, 45)
        physics.poke(at: 180, y: 220)
        physics.stir(at: 190, y: 210, vx: 320, vy: -180)
        physics.blow(seconds: 0.4)
        for _ in 0..<45 {
            physics.step(1.0 / 60.0)
        }
        for ball in physics.balls {
            XCTAssertFalse(ball.x.isNaN || ball.y.isNaN)
            XCTAssertGreaterThanOrEqual(ball.x, ball.radius - 0.5)
            XCTAssertLessThanOrEqual(ball.x, 360 - ball.radius + 0.5)
            XCTAssertGreaterThanOrEqual(ball.y, ball.radius - 0.5)
            XCTAssertLessThanOrEqual(ball.y, 292 - ball.radius + 0.5)
        }
    }
}
