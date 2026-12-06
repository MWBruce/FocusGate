import AppModules
import SwiftUI

@MainActor
struct FocusGateRootView: View {
    @State private var selectedTab: String?
    private let schedules: AppSchedulesModel
    private let store: FocusGateStore
    private let settings: AppSettingsModel
    private let authorization: ScreenTimeAuthorizationModel
    private let coordinator: FocusGateEnforcementCoordinator
    private let locationManager: AppLocationManager
    private let notifications: AppNotificationsClient
    private let onboarding: AppOnboardingModel
    private let metrics: OnDeviceMetricsClient

    init(
        schedules: AppSchedulesModel,
        store: FocusGateStore,
        settings: AppSettingsModel,
        authorization: ScreenTimeAuthorizationModel,
        coordinator: FocusGateEnforcementCoordinator,
        locationManager: AppLocationManager,
        notifications: AppNotificationsClient,
        onboarding: AppOnboardingModel,
        metrics: OnDeviceMetricsClient
    ) {
        self.schedules = schedules
        self.store = store
        self.settings = settings
        self.authorization = authorization
        self.coordinator = coordinator
        self.locationManager = locationManager
        self.notifications = notifications
        self.onboarding = onboarding
        self.metrics = metrics
    }

    private var calendar: Calendar {
        settings.preferences.weekStart.applying(to: .current)
    }

    var body: some View {
        TabShell<EmptyView>(
            tabs: [
                AppTab(
                    FocusGateConstants.Tabs.FOCUS_ID,
                    title: FocusGateConstants.Tabs.RENDERED_FOCUS_TITLE,
                    systemImage: FocusGateConstants.Tabs.FOCUS_SYMBOL
                ) {
                    FocusGateDashboard(
                        schedules: schedules,
                        store: store,
                        coordinator: coordinator,
                        authorization: authorization,
                        locationManager: locationManager,
                        notifications: notifications,
                        calendar: calendar,
                        metrics: metrics
                    ) {
                        selectedTab = FocusGateConstants.Tabs.SESSIONS_ID
                    }
                },
                AppTab(
                    FocusGateConstants.Tabs.SESSIONS_ID,
                    title: FocusGateConstants.Tabs.RENDERED_SESSIONS_TITLE,
                    systemImage: FocusGateConstants.Tabs.SESSIONS_SYMBOL
                ) {
                    FocusGateSessionsView(
                        schedules: schedules,
                        store: store,
                        coordinator: coordinator,
                        authorization: authorization,
                        locationManager: locationManager,
                        notifications: notifications,
                        calendar: calendar,
                        metrics: metrics
                    )
                },
                AppTab(
                    FocusGateConstants.Tabs.INSIGHTS_ID,
                    title: FocusGateConstants.Tabs.RENDERED_INSIGHTS_TITLE,
                    systemImage: FocusGateConstants.Tabs.INSIGHTS_SYMBOL
                ) {
                    FocusGateInsightsView(calendar: calendar)
                },
                AppTab(
                    FocusGateConstants.Tabs.SETTINGS_ID,
                    title: FocusGateConstants.Tabs.RENDERED_SETTINGS_TITLE,
                    systemImage: FocusGateConstants.Tabs.SETTINGS_SYMBOL
                ) {
                    FocusGateSettingsView(
                        settings: settings,
                        authorization: authorization,
                        notifications: notifications,
                        locationManager: locationManager,
                        store: store,
                        coordinator: coordinator,
                        onboarding: onboarding,
                        metrics: metrics
                    )
                }
            ],
            selection: $selectedTab
        )
    }
}
