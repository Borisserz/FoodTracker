import XCTest

final class FoodTrackerUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testGuestOnboardingFlowEnforcesProtocolGateAndReachesMainTabs() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingResetOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()

        let guestButton = app.buttons["onboarding_guest_button"]
        XCTAssertTrue(guestButton.waitForExistence(timeout: 10.0), "Expected guest entry button on welcome screen")
        guestButton.tap()

        let stayGuestButton = app.buttons["onboarding_stay_guest_button"]
        XCTAssertTrue(stayGuestButton.waitForExistence(timeout: 5.0), "Expected stay guest confirmation button")
        stayGuestButton.tap()

        let stage0Next = app.buttons["onboarding_stage0_next"]
        XCTAssertTrue(stage0Next.waitForExistence(timeout: 5.0))
        stage0Next.tap()

        let stage1Next = app.buttons["onboarding_stage1_next"]
        XCTAssertTrue(stage1Next.waitForExistence(timeout: 5.0))
        stage1Next.tap()

        let stage2Next = app.buttons["onboarding_stage2_next"]
        XCTAssertTrue(stage2Next.waitForExistence(timeout: 5.0))
        XCTAssertFalse(stage2Next.isEnabled, "Lock Protocol CTA must stay disabled until an activity level is picked")

        app.swipeUp()
        let activeOption = app.buttons["onboarding_activity_active"]
        XCTAssertTrue(activeOption.waitForExistence(timeout: 5.0))
        if !activeOption.isHittable {
            app.swipeUp()
        }
        activeOption.tap()

        let stage2EnabledExpectation = NSPredicate(format: "enabled == true")
        expectation(for: stage2EnabledExpectation, evaluatedWith: stage2Next)
        waitForExpectations(timeout: 5.0)
        if !stage2Next.isHittable {
            app.swipeUp()
        }
        stage2Next.tap()

        let stage3Next = app.buttons["onboarding_stage3_next"]
        XCTAssertTrue(stage3Next.waitForExistence(timeout: 5.0))
        stage3Next.tap()

        let stage4Finish = app.buttons["onboarding_stage4_finish"]
        XCTAssertTrue(stage4Finish.waitForExistence(timeout: 5.0))
        let enabledExpectation = NSPredicate(format: "enabled == true")
        expectation(for: enabledExpectation, evaluatedWith: stage4Finish)
        waitForExpectations(timeout: 8.0)
        stage4Finish.tap()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 8.0))
        XCTAssertEqual(tabBar.buttons.count, 5)
    }

    func testMainTabNavigationSwitchesBetweenAllFiveTabs() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 10.0), "Main tab bar should appear when onboarding is skipped")
        XCTAssertEqual(tabBar.buttons.count, 5)

        for index in 0..<5 {
            let tabButton = tabBar.buttons.element(boundBy: index)
            XCTAssertTrue(tabButton.exists, "Expected tab button at index \(index)")
            tabButton.tap()
            XCTAssertTrue(tabButton.isSelected, "Expected tab at index \(index) to become selected")
        }
    }

    func testQuickHydrationAddUpdatesFlaskOnHome() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()

        let add250 = app.buttons["hydration_add_250ml_button"]
        if !add250.waitForExistence(timeout: 8.0) {
            app.swipeUp()
        }
        XCTAssertTrue(add250.waitForExistence(timeout: 5.0), "Expected +250ml hydration button")
        let volumeLabel = app.staticTexts["hydration_current_volume_label"]
        XCTAssertTrue(volumeLabel.waitForExistence(timeout: 5.0))
        let initialValue = Double(volumeLabel.label.replacingOccurrences(of: ",", with: ".")) ?? -1

        if !add250.isHittable {
            app.swipeUp()
        }
        add250.tap()

        let updatedPredicate = NSPredicate { _, _ in
            let current = Double(volumeLabel.label.replacingOccurrences(of: ",", with: ".")) ?? -1
            return current > initialValue + 0.1
        }
        expectation(for: updatedPredicate, evaluatedWith: volumeLabel)
        waitForExpectations(timeout: 5.0)
    }

    func testQuickAddMealFlowSavesFoodItemToDiary() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()

        let fab = app.buttons["home_quick_add_fab"]
        XCTAssertTrue(fab.waitForExistence(timeout: 10.0))
        fab.tap()

        let logMealButton = app.buttons["speed_dial_log_meal"]
        XCTAssertTrue(logMealButton.waitForExistence(timeout: 5.0))
        logMealButton.tap()

        let addFoodButton = app.buttons["add_meal_add_food_button"]
        if addFoodButton.waitForExistence(timeout: 3.0) {
            if !addFoodButton.isHittable { app.swipeUp() }
            addFoodButton.tap()
        } else {
            let addAnother = app.buttons["add_meal_add_another_button"]
            for _ in 0..<3 where !addAnother.waitForExistence(timeout: 1.5) {
                app.swipeUp()
            }
            XCTAssertTrue(addAnother.waitForExistence(timeout: 5.0))
            if !addAnother.isHittable { app.swipeUp() }
            addAnother.tap()
        }

        let firstRow = app.buttons["smart_add_food_row_0"]
        XCTAssertTrue(firstRow.waitForExistence(timeout: 8.0))
        firstRow.tap()

        let confirmFood = app.buttons["food_detail_confirm_button"]
        XCTAssertTrue(confirmFood.waitForExistence(timeout: 5.0))
        confirmFood.tap()

        let cartConfirm = app.buttons["smart_add_confirm_cart_button"]
        XCTAssertTrue(cartConfirm.waitForExistence(timeout: 5.0))
        cartConfirm.tap()

        let saveMeal = app.buttons["add_meal_save_button"]
        XCTAssertTrue(saveMeal.waitForExistence(timeout: 5.0))
        XCTAssertTrue(saveMeal.isEnabled)
        saveMeal.tap()

        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 8.0))
    }

    func testSmartScannerOpensFromQuickAddAndDismissesSafely() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()

        let fab = app.buttons["home_quick_add_fab"]
        XCTAssertTrue(fab.waitForExistence(timeout: 10.0))
        fab.tap()

        let scanButton = app.buttons["speed_dial_scan_barcode"]
        XCTAssertTrue(scanButton.waitForExistence(timeout: 5.0))
        scanButton.tap()

        let closeButton = app.buttons["scanner_close_button"]
        XCTAssertTrue(closeButton.waitForExistence(timeout: 8.0))
        closeButton.tap()

        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 5.0))
    }

    func testMoreTabProfileDeleteConfirmationCanBeCancelledSafely() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 10.0))
        tabBar.buttons.element(boundBy: 4).tap()

        let profileCard = app.buttons["more_profile_card"]
        if !profileCard.waitForExistence(timeout: 5.0) {
            app.swipeUp()
        }
        XCTAssertTrue(profileCard.waitForExistence(timeout: 5.0))
        profileCard.tap()

        let settingsButton = app.buttons["profile_settings_button"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5.0))
        settingsButton.tap()

        let accountRow = app.buttons["settings_account_row"]
        XCTAssertTrue(accountRow.waitForExistence(timeout: 5.0))
        accountRow.tap()

        let deleteButton = app.buttons["profile_delete_account_button"]
        for _ in 0..<4 where !deleteButton.exists || !deleteButton.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5.0))
        deleteButton.tap()

        let destructiveButton = app.buttons["Delete Account"]
        XCTAssertTrue(destructiveButton.waitForExistence(timeout: 5.0))
        let cancelButton = app.buttons["Cancel"]
        if cancelButton.waitForExistence(timeout: 2.0) {
            cancelButton.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
        }

        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5.0))
    }

    func testHomeMealCardQuickAddButtonExists() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()
        let breakfast = app.buttons["meal_card_quick_add_Breakfast"]
        XCTAssertTrue(breakfast.waitForExistence(timeout: 8))
        for _ in 0..<5 where !breakfast.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(breakfast.isHittable)
        breakfast.tap()
        XCTAssertTrue(app.textFields["hud_quick_log_search_field"].waitForExistence(timeout: 5))
    }

    private func openQuickLogFromBreakfast(in app: XCUIApplication) -> XCUIElement {
        let breakfast = app.buttons["meal_card_quick_add_Breakfast"]
        if !breakfast.waitForExistence(timeout: 5) {
            app.swipeUp()
        }
        XCTAssertTrue(breakfast.waitForExistence(timeout: 8))
        for _ in 0..<5 where !breakfast.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(breakfast.isHittable)
        breakfast.tap()
        return breakfast
    }

    func testHUDQuickLogPlusDoesNotOpenDetailAndRemoveClearsTray() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()

        _ = openQuickLogFromBreakfast(in: app)

        let field = app.textFields["hud_quick_log_search_field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("apple")

        let row0 = app.buttons["hud_quick_log_add_row_0"]
        let row100 = app.buttons["hud_quick_log_add_row_100"]
        var addRow = row100
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline {
            if row0.exists { addRow = row0; break }
            if row100.exists { addRow = row100; break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        }
        XCTAssertTrue(addRow.waitForExistence(timeout: 2))
        addRow.tap()

        let detailConfirm = app.buttons["food_detail_confirm_button"]
        XCTAssertFalse(detailConfirm.waitForExistence(timeout: 1), "Plus should stage the food, not open its card")

        let commit = app.buttons["hud_quick_log_commit_tray_button"]
        XCTAssertTrue(commit.waitForExistence(timeout: 4))

        let removeId = addRow.identifier.replacingOccurrences(of: "hud_quick_log_add_row_", with: "hud_quick_log_remove_row_")
        let remove = app.buttons[removeId]
        XCTAssertTrue(remove.waitForExistence(timeout: 2))
        remove.tap()

        let trayGone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: commit)
        _ = XCTWaiter.wait(for: [trayGone], timeout: 3)
        XCTAssertFalse(commit.exists)

        let detailId = addRow.identifier.replacingOccurrences(of: "hud_quick_log_add_row_", with: "hud_quick_log_detail_row_")
        let detailRow = app.buttons[detailId]
        XCTAssertTrue(detailRow.waitForExistence(timeout: 2))
        detailRow.tap()
        XCTAssertTrue(detailConfirm.waitForExistence(timeout: 4), "The name button should open the food card")
    }

    func testHUDQuickLogKeepsEarlierFoodWhenAddingAnother() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight"]
        app.launch()

        logFirstHUDResult(in: app, query: "apple")
        logFirstHUDResult(in: app, query: "rice")

        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "apple")).firstMatch.waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "rice")).firstMatch.waitForExistence(timeout: 6))
        app.swipeUp()
        saveShot("home-meals", app: app)
        saveShot("home-after-two-logs", app: app)

        app.tabBars.buttons.element(boundBy: 4).tap()
        saveShot("coach-tab", app: app)
    }

    private func logFirstHUDResult(in app: XCUIApplication, query: String) {
        let breakfast = openQuickLogFromBreakfast(in: app)
        let field = app.textFields["hud_quick_log_search_field"]
        if !field.waitForExistence(timeout: 3) {
            saveShot("reopen-miss-\(query)", app: app)
            breakfast.tap()
        }
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(query)

        let row0 = app.buttons["hud_quick_log_add_row_0"]
        let row100 = app.buttons["hud_quick_log_add_row_100"]
        var row = row100
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline {
            if row0.exists { row = row0; break }
            if row100.exists { row = row100; break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        }
        XCTAssertTrue(row.waitForExistence(timeout: 2))
        if !row.isHittable {
            app.swipeUp()
        }
        row.tap()
        saveShot("hud-\(query)", app: app)

        let commit = app.buttons["hud_quick_log_commit_tray_button"]
        XCTAssertTrue(commit.waitForExistence(timeout: 4))
        if !commit.isHittable {
            app.swipeDown()
        }
        commit.tap()
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: field)
        _ = XCTWaiter.wait(for: [closed], timeout: 4)
        let breakfastAfter = app.buttons["meal_card_quick_add_Breakfast"]
        XCTAssertTrue(breakfastAfter.waitForExistence(timeout: 8), "Quick log should dismiss back to Home")
    }

    func testCaptureAppStoreShowcaseScreens() throws {
        let baseArgs = ["-uiTestingSkipOnboarding", "-uiTestingDisableSpotlight", "-uiTestingAppStoreSeed"]

        // Launch A: Home, Foods, AI Chef, Analytics, AI Coach, Ecosystem, and HUD Quick Log
        let app = XCUIApplication()
        app.launchArguments = baseArgs
        app.launch()

        XCTAssertTrue(waitForMainTabs(in: app, timeout: 12.0))
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        saveShowcaseShot("01_home", app: app)

        selectMainTab(1, in: app)
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        saveShowcaseShot("07_foods_and_diets", app: app)

        selectMainTab(2, in: app)
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        saveShowcaseShot("05_ai_chef_studio", app: app)

        selectMainTab(3, in: app)
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        saveShowcaseShot("09_analytics_top", app: app)

        let weekButton = app.buttons["Week"]
        if weekButton.waitForExistence(timeout: 2.0) && weekButton.isHittable {
            weekButton.tap()
            RunLoop.current.run(until: Date().addingTimeInterval(1.0))
            saveShowcaseShot("09_analytics_week", app: app)
        }
        let dayButton = app.buttons["Day"]
        if dayButton.waitForExistence(timeout: 2.0) && dayButton.isHittable {
            dayButton.tap()
            RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        }
        app.swipeUp()
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        saveShowcaseShot("09_analytics_hydration", app: app)

        selectMainTab(4, in: app)
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        saveShowcaseShot("04_ai_coach", app: app)

        app.swipeUp()
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        saveShowcaseShot("10_more_ecosystem", app: app)

        let healthBtn = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Apple Health")).firstMatch
        if healthBtn.waitForExistence(timeout: 2.0) && healthBtn.isHittable {
            healthBtn.tap()
            RunLoop.current.run(until: Date().addingTimeInterval(0.9))
            saveShowcaseShot("10_apple_health", app: app)
        }

        selectMainTab(0, in: app)
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        let burnedButton = app.buttons["Burned"]
        if burnedButton.waitForExistence(timeout: 3.0) && burnedButton.isHittable {
            burnedButton.tap()
            RunLoop.current.run(until: Date().addingTimeInterval(0.8))
            saveShowcaseShot("10_burned_health", app: app)
            let eatenButton = app.buttons["Eaten"]
            if eatenButton.exists && eatenButton.isHittable { eatenButton.tap() }
        }

        _ = openQuickLogFromBreakfast(in: app)

        let field = app.textFields["hud_quick_log_search_field"]
        XCTAssertTrue(field.waitForExistence(timeout: 6.0))
        field.tap()
        field.typeText("salmon\n")

        let row0 = app.buttons["hud_quick_log_add_row_0"]
        let row100 = app.buttons["hud_quick_log_add_row_100"]
        var addRow = row100
        let deadline = Date().addingTimeInterval(8.0)
        while Date() < deadline {
            if row0.exists { addRow = row0; break }
            if row100.exists { addRow = row100; break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        }
        XCTAssertTrue(addRow.waitForExistence(timeout: 2.0))
        addRow.tap()
        RunLoop.current.run(until: Date().addingTimeInterval(0.9))
        saveShowcaseShot("03_hud_quick_log", app: app)

        // Launch B: AI Meal Vision Scanner showcase
        let scannerApp = XCUIApplication()
        scannerApp.launchArguments = baseArgs + ["-uiTestingAppStoreScannerDemo"]
        scannerApp.launch()
        let fab = scannerApp.buttons["home_quick_add_fab"]
        XCTAssertTrue(fab.waitForExistence(timeout: 10.0))
        fab.tap()
        let scanBtn = scannerApp.buttons["speed_dial_scan_barcode"]
        XCTAssertTrue(scanBtn.waitForExistence(timeout: 5.0))
        scanBtn.tap()
        let closeBtn = scannerApp.buttons["scanner_close_button"]
        XCTAssertTrue(closeBtn.waitForExistence(timeout: 8.0))
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        saveShowcaseShot("02_smart_scanner", app: scannerApp)

        // Launch C: 7-Day AI Weekly Protocol
        let protocolApp = XCUIApplication()
        protocolApp.launchArguments = baseArgs + ["-uiTestingShowcaseTab=2", "-uiTestingOpenProtocol"]
        protocolApp.launch()
        let protocolHeader = protocolApp.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Protocol")).firstMatch
        _ = protocolHeader.waitForExistence(timeout: 8.0)
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        saveShowcaseShot("06_weekly_protocol", app: protocolApp)

        // Launch D: Intermittent Fasting live ring
        let fastingApp = XCUIApplication()
        fastingApp.launchArguments = baseArgs + ["-uiTestingShowcaseAction=fasting"]
        fastingApp.launch()
        RunLoop.current.run(until: Date().addingTimeInterval(2.5))
        saveShowcaseShot("08_intermittent_fasting", app: fastingApp)
    }

    private func saveShot(_ name: String, app: XCUIApplication) {
        let url = URL(fileURLWithPath: "/tmp/ft-ui-\(name).png")
        try? app.screenshot().pngRepresentation.write(to: url)
    }

    private func waitForMainTabs(in app: XCUIApplication, timeout: TimeInterval = 12.0) -> Bool {
        if app.tabBars.firstMatch.waitForExistence(timeout: 3.0) {
            return true
        }
        return app.buttons["Home"].firstMatch.waitForExistence(timeout: timeout)
    }

    private func selectMainTab(_ index: Int, in app: XCUIApplication) {
        let tabBar = app.tabBars.firstMatch
        if tabBar.exists {
            tabBar.buttons.element(boundBy: index).tap()
            return
        }
        let identifiers = ["house.fill", "leaf.arrow.circlepath", "frying.pan.fill", "chart.bar.fill", "sparkles"]
        let labels = ["Home", "Explore", "AI Chef", "Analytics", "AI Coach"]
        let byId = app.buttons[identifiers[index]].firstMatch
        if byId.exists && byId.isHittable {
            byId.tap()
        } else {
            app.buttons[labels[index]].firstMatch.tap()
        }
    }

    private func saveShowcaseShot(_ name: String, app: XCUIApplication) {
        let prefix = UIDevice.current.userInterfaceIdiom == .pad ? "ipad-" : ""
        let url = URL(fileURLWithPath: "/tmp/ft-showcase-\(prefix)\(name).png")
        try? app.screenshot().pngRepresentation.write(to: url)
    }
}
