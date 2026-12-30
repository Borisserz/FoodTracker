import SwiftUI
import Observation

enum CrossAppLinkResolver {
    enum StepperTapDestination: Equatable {
        case openApp(URL)
        case showTeaserSheet
    }

    static let workoutTrackerAppURL = URL(string: "workouttracker://tab?index=0")!
    static let workoutTrackerStoreURL = URL(string: "https://apps.apple.com/app/id6774895106")!
    static let stepperSchemeURL = URL(string: "stepper://")!
    static let stepperAppURL = URL(string: "stepper://today")!
    static let stepperLearnMoreURL = URL(string: "https://borisserz.github.io/Stepper/")!

    @MainActor
    static var isStepperInstalled: Bool {
        UIApplication.shared.canOpenURL(stepperSchemeURL)
    }

    static func resolveStepperTapDestination(isInstalled: Bool) -> StepperTapDestination {
        isInstalled ? .openApp(stepperAppURL) : .showTeaserSheet
    }

    @MainActor
    static func openWorkoutTracker() {
        if UIApplication.shared.canOpenURL(workoutTrackerAppURL) {
            UIApplication.shared.open(workoutTrackerAppURL)
        } else {
            UIApplication.shared.open(workoutTrackerStoreURL)
        }
    }

    @MainActor
    static func openStepper() {
        guard isStepperInstalled else { return }
        UIApplication.shared.open(stepperAppURL)
    }

    @MainActor
    static func handleStepperTap(
        isInstalled: Bool? = nil,
        openURL: (@MainActor (URL) -> Void)? = nil,
        showTeaser: () -> Void
    ) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()

        switch resolveStepperTapDestination(isInstalled: isInstalled ?? isStepperInstalled) {
        case .openApp(let url):
            if let openURL {
                openURL(url)
            } else {
                UIApplication.shared.open(url)
            }
        case .showTeaserSheet:
            showTeaser()
        }
    }

    @MainActor
    static func openStepperLearnMore() {
        UIApplication.shared.open(stepperLearnMoreURL)
    }
}

@Observable
final class AppStateManager {
    var selectedTab: Int = 0
    var hasCompletedOnboarding: Bool = false
    var isPremiumActivated: Bool = true
    var requestedWidgetAction: String? = nil
    var spotlightTourRestartToken: Int = 0

    func requestSpotlightTourRestart() {
        selectedTab = 0
        spotlightTourRestartToken += 1
    }
    
    init() {
        self.isPremiumActivated = true // All features free
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    }
    
    func completeOnboarding() {
        self.hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
    }
    
    func activatePremium() {
        self.isPremiumActivated = true
        UserDefaults.standard.set(true, forKey: "isPremiumActivated")
    }

    @discardableResult
    func handleWidgetURL(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "foodtracker" else { return false }
        let route = (url.host ?? url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))).lowercased()
        switch route {
        case "":
            selectedTab = 0
            requestedWidgetAction = nil
            return true
        case "hydration", "macros":
            selectedTab = 0
            requestedWidgetAction = route
            return true
        case "metabolic", "analytics":
            selectedTab = 3
            requestedWidgetAction = route
            return true
        case "shopping":
            requestedWidgetAction = "shopping"
            return true
        case "fasting":
            requestedWidgetAction = "fasting"
            return true
        default:
            return false
        }
    }
}
