import AppModules
import SwiftUI

@main
struct FocusGateApp: App {
    @State private var errors = ErrorPresenter()
    @State private var loading = AppLoadingModel(loadingMessages: FocusGateConstants.Loading.RENDERED_PHASES)
    @State private var store = FocusGateStore()
    @State private var settings = AppSettingsModel(
        defaults: AppSettingsPreferences(appearance: .dark),
        persistence: FocusGateConstants.Storage.PERSISTENCE_STORE,
        storageKey: FocusGateConstants.Storage.SETTINGS_KEY
    )
    @State private var authorization = ScreenTimeAuthorizationModel()
    @State private var coordinator = FocusGateEnforcementCoordinator()
    @State private var locationManager = AppLocationManager()
    @State private var notifications = AppNotificationsClient()
    @State private var onboarding = AppOnboardingModel(
        steps: FocusGateConstants.Onboarding.STEPS,
        persistence: FocusGateConstants.Storage.PERSISTENCE_STORE,
        completionKey: FocusGateConstants.Storage.ONBOARDING_KEY
    )

    var body: some Scene {
        WindowGroup {
            AppLoadingContainer(
                model: loading,
                operation: { try store.restore() }
            ) {
                if let schedules = store.schedules {
                    AppOnboardingFlow(
                        model: onboarding,
                        stepSupplement: { step in
                            AnyView(
                                FocusGateOnboardingActions(
                                    stepID: step.id,
                                    authorization: authorization,
                                    locationManager: locationManager,
                                    notifications: notifications
                                )
                            )
                        }
                    ) {
                        FocusGateRootView(
                            schedules: schedules,
                            store: store,
                            settings: settings,
                            authorization: authorization,
                            coordinator: coordinator,
                            locationManager: locationManager,
                            notifications: notifications,
                            onboarding: onboarding
                        )
                        .appConfig(AppConfig(appName: FocusGateConstants.App.APP_NAME))
                        .errorPresenter()
                        .environment(errors)
                    }
                }
            }
            .theme(.monochrome)
            .preferredColorScheme(settings.preferences.appearance.preferredColorScheme)
            .onAppear(perform: persistReportAppearance)
            .onChange(of: settings.preferences.appearance.rawValue) { _, _ in
                persistReportAppearance()
            }
        }
    }

    private func persistReportAppearance() {
        UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)?
            .set(
                settings.preferences.appearance.rawValue,
                forKey: FocusGateExtensionConstants.REPORT_APPEARANCE_KEY
            )
    }
}
