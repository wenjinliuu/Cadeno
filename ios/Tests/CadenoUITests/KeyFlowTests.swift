import XCTest

/// 关键流程：守住 5 标签主架构（今日 / 日历 / 积攒 / 洞察 / 设置 + 悬浮液态玻璃速记胶囊）的核心路径与无障碍审计。
/// 用 `--demo-data` 启动：App 加载完整示例节律数据，改动只在内存里，不读写用户数据。
final class KeyFlowTests: XCTestCase {

    private static let auditTypes: XCUIAccessibilityAuditType = [
        .hitRegion, .sufficientElementDescription, .elementDetection, .trait,
    ]

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["--demo-data"]
        app.launch()
    }

    /// 五个主页面（含底部「设置」）都能打开，每个页面各跑一遍无障碍审计。
    func testEveryMainTabOpens() {
        auditAccessibility(of: "今日")
        for tab in ["日历", "积攒", "洞察", "设置", "今日"] {
            let button = app.tabBars.buttons[tab]
            XCTAssertTrue(button.waitForExistence(timeout: 10), "找不到标签：\(tab)")
            button.tap()
            XCTAssertTrue(button.isSelected, "点了「\(tab)」没有切过去")
            if tab != "今日" { auditAccessibility(of: tab) }
        }
    }

    /// 月历左右滑动切月，再一键回到今天。
    func testMonthSwitcherMovesAndReturnsToToday() {
        openTab("日历")
        let title = monthTitle()
        let start = title.label
        // 取当月 15 号所在行横向拖：无论前后月是 5 行还是 6 行，都落在翻页器内。
        let row = midMonthCell().frame.midY

        swipeMonth(title, from: 0.85, to: 0.15, atY: row)
        XCTAssertNotEqual(title.label, start, "向左滑后月份没变")
        let next = title.label
        swipeMonth(title, from: 0.15, to: 0.85, atY: row)
        swipeMonth(title, from: 0.15, to: 0.85, atY: row)
        XCTAssertTrue(title.label != start && title.label != next, "向右滑后月份没变")

        tapButton("回到今天")
        XCTAssertTrue(waitFor(title) { $0.label == start }, "「回到今天」没有回到本月")
    }

    /// 点今天打开编辑器，改成请假，格子跟着变。
    func testEditingTodayChangesItsShift() {
        openTab("日历")
        tapButton("回到今天")
        let cell = todayCell()
        cell.tap()

        let leave = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "请假")).firstMatch
        XCTAssertTrue(leave.waitForExistence(timeout: 10), "编辑器里没有「请假」")
        // 当天编辑默认 0.78 半高，先拉到全高避免背景被遮罩隐藏的日历文字触发 OCR 误报。
        expandSheetToLarge()
        auditAccessibility(of: "当天编辑")
        leave.tap()
        tapButton("完成")

        XCTAssertTrue(waitFor(todayCell()) { $0.label.contains("请假") }, "保存后今天没有显示请假")
    }

    /// 通过全局悬浮快捷胶囊新建一条日程并投一颗心情球。
    func testQuickActionPillCreatesEventAndDropsMoodOrb() {
        // 1. 悬浮胶囊新建日程
        tapButton("打开快捷记录胶囊")
        tapButton("快捷日程")

        let title = app.textFields["标题"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), "新建日程没有标题输入框")
        auditAccessibility(of: "新建日程")
        title.tap()
        title.typeText("CI 验收会")
        tapButton("保存")

        let created = app.staticTexts["CI 验收会"].firstMatch
        XCTAssertTrue(created.waitForExistence(timeout: 10), "保存后今日页没有出现这条日程")

        // 2. 悬浮胶囊投一颗心情笑脸球
        tapButton("打开快捷记录胶囊")
        tapButton("快捷心情")
        let dropButton = app.buttons["投入玻璃球罐"].firstMatch
        XCTAssertTrue(dropButton.waitForExistence(timeout: 10), "找不到「投入玻璃球罐」按钮")
        dropButton.tap()
        XCTAssertTrue(dropButton.waitForNonExistence(timeout: 10), "投入心情球后抽屉没有收起")
    }

    /// 积攒页统一玻璃罐支持合并大罐、拆分心情笑脸罐/习惯罐，以及摇一摇互动。
    func testAccumulateJarMergeSplitAndShake() {
        openTab("积攒")
        tapButton("心情笑脸玻璃罐")
        tapButton("全部习惯玻璃罐")
        tapButton("全部合并玻璃罐")
        tapButton("摇一摇玻璃罐")
    }

    // MARK: - 工具

    private func openTab(_ name: String) {
        let button = app.tabBars.buttons[name]
        XCTAssertTrue(button.waitForExistence(timeout: 10), "找不到标签：\(name)")
        button.tap()
    }

    private func auditAccessibility(of page: String) {
        let stopOnFailure = !continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = !stopOnFailure }
        for attempt in 1...2 {
            var issues: [String] = []
            do {
                try app.performAccessibilityAudit(for: Self.auditTypes) { issue in
                    let element = issue.element.map { element in
                        let frame = element.frame
                        return "「\(element.label)」\(element.identifier) "
                            + "\(Int(frame.minX)),\(Int(frame.minY)) \(Int(frame.width))×\(Int(frame.height))"
                    } ?? "（没有元素）"
                    let detail = issue.detailedDescription.isEmpty || issue.detailedDescription == issue.compactDescription
                        ? issue.compactDescription
                        : "\(issue.compactDescription)（\(issue.detailedDescription)）"
                    issues.append("\(detail) — \(element)")
                    return true
                }
                for issue in issues { XCTFail("Accessibility audit（\(page)）：\(issue)") }
                return
            } catch where attempt == 1 {
                continue
            } catch {
                XCTFail("Accessibility audit（\(page)）没有完成：\(error.localizedDescription)")
            }
        }
    }

    private func tapButton(_ label: String) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "找不到按钮：\(label)")
        button.tap()
    }

    private func swipeMonth(_ title: XCUIElement, from startX: CGFloat, to endX: CGFloat, atY y: CGFloat) {
        let before = title.label
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let width = window.frame.width
        origin.withOffset(CGVector(dx: width * startX, dy: y))
            .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: width * endX, dy: y)))
        _ = waitFor(title) { $0.label != before }
    }

    private func monthTitle() -> XCUIElement {
        let title = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "^\\d{4}年\\d{1,2}月$")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10), "找不到月份标题")
        return title
    }

    private func midMonthCell() -> XCUIElement {
        let todayId = todayCell().identifier
        let midId = String(todayId.dropLast(2)) + "15"
        let cell = app.buttons[midId].firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 10), "日历上没有找到当月 15 号（\(midId)）")
        return cell
    }

    private func expandSheetToLarge() {
        let done = app.buttons["完成"].firstMatch
        guard done.waitForExistence(timeout: 5) else { return }
        let startY = done.frame.midY
        let window = app.windows.firstMatch
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: window.frame.midX, dy: startY))
        let top = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
        start.press(forDuration: 0.05, thenDragTo: top)
        _ = waitFor(done) { $0.frame.midY < startY - 40 }
    }

    private func todayCell() -> XCUIElement {
        let cell = app.buttons
            .matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "day-", "今天"))
            .firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 10), "日历上没有找到今天")
        return cell
    }

    private func waitFor(_ element: XCUIElement, timeout: TimeInterval = 5,
                         _ condition: @escaping (XCUIElement) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if element.exists && condition(element) { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        }
        return element.exists && condition(element)
    }
}
