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

    // MARK: - v2 新增：三套表盘防重叠着色、方案 C 细线压缩 / +N 溢出、针尖外浮窗与轻加班

    func testDialLaneColoringAndSchemeCOverlapCompressionAndOverflow() {
        let baseTarget: DialArcTarget = .course(courseId: UUID())
        var fiveConcurrent: [DialArc] = []
        for i in 0..<5 {
            let startMin = Double(600 + i * 10)
            let endMin = Double(700 + i * 5)
            fiveConcurrent.append(DialArc(
                id: "ov-\(i)",
                title: "并发会 \(i)",
                kind: .event,
                startMinute: startMin,
                endMinute: endMin,
                colorHex: "#2FA4FF",
                symbol: "calendar",
                timeText: "10:00–11:40",
                target: baseTarget
            ))
        }

        // 方案 A：3 条泳道，5 条并发 → 放置 3 条 + 溢出 2 条
        let laneA = RhythmDialMath.assignLanes(fiveConcurrent, maxLanes: 3)
        XCTAssertEqual(laneA.placed.count, 3)
        XCTAssertEqual(Set(laneA.placed.map { $0.lane }), Set([0, 1, 2]))
        XCTAssertEqual(laneA.overflows.map { $0.count }.reduce(0, +), 2)

        // 方案 B：2 条日程泳道，5 条并发 → 放置 2 条 + 溢出 3 条
        let laneB = RhythmDialMath.assignLanes(fiveConcurrent, maxLanes: 2)
        XCTAssertEqual(laneB.placed.count, 2)
        XCTAssertEqual(laneB.overflows.map { $0.count }.reduce(0, +), 3)

        // 方案 C · 细线弹性压缩（最多 6 道）：5 条并发全部展开，0 溢出
        let thin5 = RhythmDialMath.assignSubLanes(fiveConcurrent, maxCols: SchemeCOverlapMode.thinCompress.maxColumns)
        XCTAssertEqual(thin5.placed.count, 5)
        XCTAssertTrue(thin5.placed.allSatisfy { $0.totalCols == 5 })
        XCTAssertTrue(thin5.overflows.isEmpty)

        // 方案 C · 细线压缩面对 7 条并发：最多展开 6 道 + 1 条收入 +N 溢出簇
        var sevenConcurrent: [DialArc] = fiveConcurrent
        for i in 5..<7 {
            sevenConcurrent.append(DialArc(
                id: "ov-\(i)",
                title: "加塞 \(i)",
                kind: .event,
                startMinute: 620,
                endMinute: 710,
                colorHex: "#FF6F47",
                symbol: "calendar",
                timeText: "",
                target: baseTarget
            ))
        }
        let thin7 = RhythmDialMath.assignSubLanes(sevenConcurrent, maxCols: SchemeCOverlapMode.thinCompress.maxColumns)
        XCTAssertEqual(thin7.placed.count, 6)
        XCTAssertEqual(thin7.overflows.map { $0.count }.reduce(0, +), 1)

        // 方案 C · 上限 3 道策略：5 条并发保持 3 道 + 溢出 2 条
        let cap3 = RhythmDialMath.assignSubLanes(fiveConcurrent, maxCols: SchemeCOverlapMode.capThree.maxColumns)
        XCTAssertEqual(cap3.placed.count, 3)
        XCTAssertEqual(cap3.overflows.map { $0.count }.reduce(0, +), 2)
    }

    func testNeedleTipPillCenterAvoidsClippingAndTipOverlap() {
        let stage = CGSize(width: 316, height: 316)
        let pill = CGSize(width: 108, height: 32)
        let center = CGPoint(x: stage.width / 2, y: stage.height / 2)
        for minute in [0.0, 210.0, 360.0, 645.0, 720.0, 990.0, 1080.0, 1320.0] {
            let pos = RhythmDialMath.needleTipPillCenter(
                minute: minute,
                stageSize: stage,
                pillSize: pill,
                tipRadius: 124,
                anchorRadius: 147,
                verticalSafeInset: 14
            )
            XCTAssertGreaterThanOrEqual(pos.x - pill.width / 2, 3.9, "minute \(minute) 左侧裁边")
            XCTAssertLessThanOrEqual(pos.x + pill.width / 2, stage.width - 3.9, "minute \(minute) 右侧裁边")
            XCTAssertGreaterThanOrEqual(pos.y - pill.height / 2, 13.9, "minute \(minute) 顶部裁边")
            XCTAssertLessThanOrEqual(pos.y + pill.height / 2, stage.height - 13.9, "minute \(minute) 底部裁边")
            let tip = RhythmDialMath.point(minute: minute, radius: 124, center: center)
            let overlaps = abs(tip.x - pos.x) < pill.width / 2 && abs(tip.y - pos.y) < pill.height / 2
            XCTAssertFalse(overlaps, "minute \(minute) 外浮窗不应遮挡针尖")
        }
    }

    func testCrossDayEventSpanFlagsOn24hDial() {
        let today = "2026-12-06"
        var doc = ScheduleDocument.makeDefault()
        doc.events = [
            CalendarEvent(id: "prev", title: "跨日延续", startDate: "2026-12-05", endDate: "2026-12-06",
                          isAllDay: false, startTime: "22:00", endTime: "03:00"),
            CalendarEvent(id: "next", title: "红眼航班", startDate: "2026-12-06", endDate: "2026-12-07",
                          isAllDay: false, startTime: "22:30", endTime: "01:30"),
        ]
        let summary = RhythmDialMath.build(for: today, document: doc)
        let prevArc = summary.foregroundArcs.first { $0.title == "跨日延续" }
        let nextArc = summary.foregroundArcs.first { $0.title == "红眼航班" }
        XCTAssertEqual(prevArc?.crossesFromPrevious, true)
        XCTAssertEqual(prevArc?.startMinute, 0)
        XCTAssertEqual(prevArc?.endMinute, 180)
        XCTAssertEqual(nextArc?.crossesToNext, true)
        XCTAssertEqual(nextArc?.startMinute, 1350)
        XCTAssertEqual(nextArc?.endMinute, 1440)
    }

    @MainActor
    func testQuickOvertimeReminderAndPreferencesPersistence() throws {
        let doc = ScheduleDocument.makeDefault()
        let store = ScheduleStore(document: doc)
        let today = store.todayKey
        let monthKey = String(today.prefix(7))

        store.addQuickOvertime(1.5, on: today)
        store.addQuickOvertime(0.5, on: today)
        XCTAssertEqual(store.quickOvertimeHours(on: today), 2.0, accuracy: 0.001)
        XCTAssertEqual(store.monthQuickOvertimeHours(monthKey: monthKey), 2.0, accuracy: 0.001)
        store.setOvertimeCompensation(.salary)
        XCTAssertEqual(store.document.work.compensation, .salary)
        store.clearQuickOvertime(on: today)
        XCTAssertEqual(store.quickOvertimeHours(on: today), 0.0, accuracy: 0.001)

        store.addQuickReminder(title: "复查体检", inDays: 2)
        XCTAssertTrue(store.document.countdowns.contains { $0.title == "复查体检" && $0.remind })

        let suiteName = "cadeno.prefs.test.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let p1 = AppPreferences(defaults: defaults)
        p1.dialArchitecture = .singleWideRing
        p1.schemeCOverlapMode = .capThree
        p1.needleTipPillMode = .onRelease
        p1.cardMaterialStyle = .softFrost
        p1.orbVisualStyle = .clay
        p1.dialSkinID = .chronoTi
        p1.calendarViewMode = .week
        p1.overtimeHourlyRate = 120

        let p2 = AppPreferences(defaults: defaults)
        XCTAssertEqual(p2.dialArchitecture, .singleWideRing)
        XCTAssertEqual(p2.schemeCOverlapMode, .capThree)
        XCTAssertEqual(p2.needleTipPillMode, .onRelease)
        XCTAssertEqual(p2.cardMaterialStyle, .softFrost)
        XCTAssertEqual(p2.orbVisualStyle, .clay)
        XCTAssertEqual(p2.dialSkinID, .chronoTi)
        XCTAssertEqual(p2.calendarViewMode, .week)
        XCTAssertEqual(p2.overtimeHourlyRate, 120, accuracy: 0.01)
    }
}
