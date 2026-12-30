import XCTest
@testable import FoodTracker

final class AppStateManagerTests: XCTestCase {

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "hasCompletedOnboarding")
        UserDefaults.standard.removeObject(forKey: "isPremiumActivated")
    }

    func testInitialState() {
        let state = AppStateManager()
        XCTAssertFalse(state.hasCompletedOnboarding)
        XCTAssertTrue(state.isPremiumActivated)
        XCTAssertEqual(state.selectedTab, 0)
    }

    func testCompleteOnboarding() {
        let state = AppStateManager()
        state.completeOnboarding()
        
        XCTAssertTrue(state.hasCompletedOnboarding)
        XCTAssertTrue(UserDefaults.standard.bool(forKey: "hasCompletedOnboarding"))
    }
    
    func testActivatePremium() {
        let state = AppStateManager()
        state.activatePremium()
        
        XCTAssertTrue(state.isPremiumActivated)
        XCTAssertTrue(UserDefaults.standard.bool(forKey: "isPremiumActivated"))
    }
    
    func testLoadFromUserDefaults() {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        let state = AppStateManager()
        XCTAssertTrue(state.hasCompletedOnboarding)
    }

    func testHandleWidgetDeepLinks() {
        let state = AppStateManager()

        XCTAssertTrue(state.handleWidgetURL(URL(string: "foodtracker://metabolic")!))
        XCTAssertEqual(state.selectedTab, 3)
        XCTAssertEqual(state.requestedWidgetAction, "metabolic")

        XCTAssertTrue(state.handleWidgetURL(URL(string: "foodtracker://hydration")!))
        XCTAssertEqual(state.selectedTab, 0)
        XCTAssertEqual(state.requestedWidgetAction, "hydration")

        XCTAssertTrue(state.handleWidgetURL(URL(string: "foodtracker://shopping")!))
        XCTAssertEqual(state.requestedWidgetAction, "shopping")

        XCTAssertTrue(state.handleWidgetURL(URL(string: "foodtracker://fasting")!))
        XCTAssertEqual(state.requestedWidgetAction, "fasting")

        XCTAssertTrue(state.handleWidgetURL(URL(string: "foodtracker://")!))
        XCTAssertEqual(state.selectedTab, 0)
        XCTAssertNil(state.requestedWidgetAction)

        XCTAssertEqual(CrossAppLinkResolver.workoutTrackerAppURL.absoluteString, "workouttracker://tab?index=0")
        XCTAssertEqual(CrossAppLinkResolver.workoutTrackerStoreURL.absoluteString, "https://apps.apple.com/app/id6774895106")
        XCTAssertEqual(CrossAppLinkResolver.stepperAppURL.absoluteString, "stepper://today")

        XCTAssertFalse(state.handleWidgetURL(URL(string: "https://example.com/other")!))
    }

    func testStepperCrossAppLinkResolverURL() {
        XCTAssertEqual(CrossAppLinkResolver.stepperSchemeURL.absoluteString, "stepper://")
        XCTAssertEqual(CrossAppLinkResolver.stepperAppURL.scheme, "stepper")
        XCTAssertEqual(CrossAppLinkResolver.stepperAppURL.host, "today")
        XCTAssertEqual(CrossAppLinkResolver.stepperAppURL.absoluteString, "stepper://today")
        XCTAssertEqual(CrossAppLinkResolver.stepperLearnMoreURL.absoluteString, "https://borisserz.github.io/Stepper/")
    }

    @MainActor
    func testStepperTapRoutingInstalledAndNotInstalled() {
        XCTAssertEqual(
            CrossAppLinkResolver.resolveStepperTapDestination(isInstalled: true),
            .openApp(CrossAppLinkResolver.stepperAppURL)
        )
        XCTAssertEqual(
            CrossAppLinkResolver.resolveStepperTapDestination(isInstalled: false),
            .showTeaserSheet
        )

        var openedURL: URL?
        var didShowTeaser = false
        CrossAppLinkResolver.handleStepperTap(
            isInstalled: true,
            openURL: { openedURL = $0 },
            showTeaser: { didShowTeaser = true }
        )
        XCTAssertEqual(openedURL, CrossAppLinkResolver.stepperAppURL)
        XCTAssertFalse(didShowTeaser)

        openedURL = nil
        didShowTeaser = false
        CrossAppLinkResolver.handleStepperTap(
            isInstalled: false,
            openURL: { openedURL = $0 },
            showTeaser: { didShowTeaser = true }
        )
        XCTAssertNil(openedURL)
        XCTAssertTrue(didShowTeaser)

        XCTAssertEqual(WorkoutSyncManager.ecosystemStepperUpdatedNotification, "com.borisdev.ecosystem.stepper.updated")
        XCTAssertEqual(WorkoutSyncManager.ecosystemFoodUpdatedNotification, "com.borisdev.ecosystem.food.updated")
    }
}
