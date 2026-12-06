import AppModules
import SwiftUI

@MainActor
struct FocusGateSettingsView: View {
    @State private var settings: AppSettingsModel
    @State private var authorization: ScreenTimeAuthorizationModel
    @State private var notifications: AppNotificationsClient
    @State private var locationManager: AppLocationManager
    @State private var metrics: OnDeviceMetricsClient
    @State private var errorMessage: String?

    private let store: FocusGateStore
    private let coordinator: FocusGateEnforcementCoordinator
    private let onboarding: AppOnboardingModel

    init(
        settings: AppSettingsModel,
        authorization: ScreenTimeAuthorizationModel,
        notifications: AppNotificationsClient,
        locationManager: AppLocationManager,
        store: FocusGateStore,
        coordinator: FocusGateEnforcementCoordinator,
        onboarding: AppOnboardingModel,
        metrics: OnDeviceMetricsClient
    ) {
        _settings = State(initialValue: settings)
        _authorization = State(initialValue: authorization)
        _notifications = State(initialValue: notifications)
        _locationManager = State(initialValue: locationManager)
        _metrics = State(initialValue: metrics)
        self.store = store
        self.coordinator = coordinator
        self.onboarding = onboarding
    }

    var body: some View {
        Form {
            Section(FocusGateConstants.Settings.RENDERED_PERMISSIONS) {
                LabeledContent(
                    FocusGateConstants.Settings.RENDERED_SCREEN_TIME,
                    value: authorization.isApproved
                        ? FocusGateConstants.Settings.RENDERED_SCREEN_TIME_APPROVED
                        : FocusGateConstants.Settings.RENDERED_SCREEN_TIME_NOT_APPROVED
                )
                if !authorization.isApproved {
                    Button(FocusGateConstants.Schedules.RENDERED_REQUEST_SCREEN_TIME) {
                        Task {
                            do {
                                try await authorization.requestIndividualAuthorization()
                                errorMessage = nil
                            } catch {
                                showError(error)
                            }
                        }
                    }
                }

                LabeledContent(
                    FocusGateConstants.Settings.RENDERED_NOTIFICATIONS,
                    value: notifications.permission.isAllowed
                        ? FocusGateConstants.Settings.RENDERED_NOTIFICATIONS_ALLOWED
                        : FocusGateConstants.Settings.RENDERED_NOTIFICATIONS_DISABLED
                )
                if !notifications.permission.isAllowed {
                    Button(FocusGateConstants.Notifications.RENDERED_REQUEST_PERMISSION) {
                        Task {
                            do {
                                let allowed = try await notifications.requestPermission()
                                errorMessage = allowed ? nil : FocusGateConstants.Settings.RENDERED_NOTIFICATIONS_DISABLED
                            } catch {
                                showError(error)
                            }
                        }
                    }
                }

                LabeledContent(
                    FocusGateConstants.Settings.RENDERED_LOCATION,
                    value: locationStatus
                )
                if locationManager.authorization == .notDetermined {
                    Button(FocusGateConstants.Schedules.RENDERED_LOCATION_PERMISSION) {
                        locationManager.requestWhenInUseAuthorization()
                    }
                }
            }

            Section {
                NavigationLink(FocusGateConstants.Settings.RENDERED_PREFERENCES) {
                    AppSettingsView(model: settings, onClearLocalData: clearLocalData)
                        .navigationTitle(FocusGateConstants.Settings.RENDERED_PREFERENCES)
                }
            }

            Section(FocusGateConstants.Metrics.RENDERED_SETTINGS_HEADER) {
                Text(String(
                    format: FocusGateConstants.Metrics.RENDERED_EVENT_COUNT_FORMAT,
                    metrics.events.count
                ))
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("focusgate.metrics.eventCount")
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(FocusGateConstants.Settings.RENDERED_TITLE)
        .task {
            authorization.refresh()
            await notifications.refreshPermission()
        }
        .onChange(of: locationManager.errorMessage) { _, message in
            errorMessage = message
        }
    }

    private var locationStatus: String {
        switch locationManager.authorization {
        case .notDetermined:
            FocusGateConstants.Settings.RENDERED_LOCATION_NOT_REQUESTED
        case .whenInUse, .always:
            FocusGateConstants.Settings.RENDERED_LOCATION_ALLOWED
        case .denied, .restricted:
            FocusGateConstants.Settings.RENDERED_LOCATION_DENIED
        }
    }

    private func clearLocalData() {
        Task {
            do {
                coordinator.stopAll(schedules: store.schedules?.schedules ?? [])
                notifications.cancelAll()
                for region in store.locationRegions.values {
                    await locationManager.stopMonitoring(regionID: region.id)
                }
                try store.clearLocalData()
                settings.clearPersistedPreferences()
                try onboarding.reset()
                try metrics.clear()
                errorMessage = nil
            } catch {
                showError(error)
            }
        }
    }

    private func showError(_ error: Error) {
        errorMessage = String(
            format: FocusGateConstants.Settings.RENDERED_ERROR_FORMAT,
            error.localizedDescription
        )
    }
}

private extension AppNotificationPermission {
    var isAllowed: Bool {
        self == .authorized || self == .provisional || self == .ephemeral
    }
}
