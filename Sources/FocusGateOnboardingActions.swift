import AppModules
import SwiftUI

@MainActor
struct FocusGateOnboardingActions: View {
    let stepID: String

    @State private var authorization: ScreenTimeAuthorizationModel
    @State private var locationManager: AppLocationManager
    @State private var notifications: AppNotificationsClient
    @State private var errorMessage: String?

    init(
        stepID: String,
        authorization: ScreenTimeAuthorizationModel,
        locationManager: AppLocationManager,
        notifications: AppNotificationsClient
    ) {
        self.stepID = stepID
        _authorization = State(initialValue: authorization)
        _locationManager = State(initialValue: locationManager)
        _notifications = State(initialValue: notifications)
    }

    var body: some View {
        VStack(spacing: 8) {
            switch stepID {
            case FocusGateConstants.Onboarding.SCREENTIME_STEP_ID:
                screenTimeAction
            case FocusGateConstants.Onboarding.LOCATION_STEP_ID:
                locationAction
            case FocusGateConstants.Onboarding.NOTIFICATIONS_STEP_ID:
                notificationAction
            default:
                EmptyView()
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
        .task {
            authorization.refresh()
            await notifications.refreshPermission()
        }
    }

    @ViewBuilder
    private var screenTimeAction: some View {
        if authorization.isApproved {
            Label(
                FocusGateConstants.Settings.RENDERED_SCREEN_TIME_APPROVED,
                systemImage: "checkmark.circle.fill"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.green)
        } else {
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
            .buttonStyle(FocusGateOnboardingPermissionButtonStyle())
            Label(
                authorization.status == .denied
                    ? FocusGateConstants.Settings.RENDERED_SCREEN_TIME_DENIED
                    : FocusGateConstants.Settings.RENDERED_SCREEN_TIME_NOT_APPROVED,
                systemImage: authorization.status == .denied ? "xmark.circle.fill" : "hourglass"
            )
            .font(.footnote)
            .foregroundStyle(authorization.status == .denied ? Color.red : Color.secondary)
        }
    }

    @ViewBuilder
    private var locationAction: some View {
        if locationIsAllowed {
            Label(
                FocusGateConstants.Settings.RENDERED_LOCATION_ALLOWED,
                systemImage: "checkmark.circle.fill"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.green)
        } else {
            Button(FocusGateConstants.Schedules.RENDERED_LOCATION_PERMISSION) {
                locationManager.requestWhenInUseAuthorization()
            }
            .buttonStyle(FocusGateOnboardingPermissionButtonStyle())
            Label(locationStatus, systemImage: locationIsDenied ? "xmark.circle.fill" : "location.circle")
                .font(.footnote)
                .foregroundStyle(locationIsDenied ? Color.red : Color.secondary)
        }
    }

    @ViewBuilder
    private var notificationAction: some View {
        if notificationsAllowed {
            Label(
                FocusGateConstants.Settings.RENDERED_NOTIFICATIONS_ALLOWED,
                systemImage: "checkmark.circle.fill"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.green)
        } else {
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
            .buttonStyle(FocusGateOnboardingPermissionButtonStyle())
            Label(
                notifications.permission == .denied
                    ? FocusGateConstants.Settings.RENDERED_NOTIFICATIONS_DENIED
                    : FocusGateConstants.Settings.RENDERED_NOTIFICATIONS_DISABLED,
                systemImage: notifications.permission == .denied ? "xmark.circle.fill" : "bell.badge"
            )
            .font(.footnote)
            .foregroundStyle(notifications.permission == .denied ? Color.red : Color.secondary)
        }
    }

    private var locationIsAllowed: Bool {
        locationManager.authorization == .whenInUse || locationManager.authorization == .always
    }

    private var locationIsDenied: Bool {
        locationManager.authorization == .denied || locationManager.authorization == .restricted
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

    private var notificationsAllowed: Bool {
        notifications.permission == .authorized ||
            notifications.permission == .provisional ||
            notifications.permission == .ephemeral
    }

    private func showError(_ error: Error) {
        errorMessage = String(
            format: FocusGateConstants.Settings.RENDERED_ERROR_FORMAT,
            error.localizedDescription
        )
    }
}
