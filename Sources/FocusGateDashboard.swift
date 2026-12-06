import AppModules
import SwiftUI

struct FocusGateDashboard: View {
    let schedules: AppSchedulesModel
    let store: FocusGateStore
    let coordinator: FocusGateEnforcementCoordinator
    let authorization: ScreenTimeAuthorizationModel
    let locationManager: AppLocationManager
    let notifications: AppNotificationsClient
    let calendar: Calendar
    let metrics: OnDeviceMetricsClient
    let onManageSchedules: () -> Void

    @State private var isPresentingScheduleEditor = false

    private var enabledSchedules: [AppSchedule] {
        schedules.schedules.filter(\.isEnabled)
    }

    private var scheduleStatus: String {
        guard let schedule = schedules.evaluate().blockingSchedule else {
            return FocusGateConstants.Dashboard.RENDERED_NO_ACTIVE_SCHEDULE
        }
        return String(
            format: FocusGateConstants.Dashboard.RENDERED_ACTIVE_SCHEDULE_FORMAT,
            schedule.title
        )
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(FocusGateConstants.Dashboard.RENDERED_HEADLINE)
                        .font(.largeTitle.bold())
                    Text(FocusGateConstants.Dashboard.RENDERED_INTRODUCTION)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section {
                Text(scheduleStatus)
                    .accessibilityIdentifier("focusgate.dashboard.scheduleStatus")
            } header: {
                Text(FocusGateConstants.Dashboard.RENDERED_STATUS_HEADER)
            }

            Section {
                if enabledSchedules.isEmpty {
                    Text(FocusGateConstants.Dashboard.RENDERED_EMPTY_PLANS)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(enabledSchedules) { schedule in
                        VStack(alignment: .leading, spacing: 4) {
                            Label(schedule.title, systemImage: schedule.rule.kind.systemImage)
                                .font(.headline)
                            Text(schedule.rule.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 3)
                    }
                }
            } header: {
                Text(FocusGateConstants.Dashboard.RENDERED_PLANS_HEADER)
            }

            Section {
                Button(
                    FocusGateConstants.Dashboard.RENDERED_MANAGE_SCHEDULES,
                    systemImage: "calendar"
                ) {
                    onManageSchedules()
                }
            }
        }
        .navigationTitle(FocusGateConstants.Tabs.RENDERED_FOCUS_TITLE)
        .safeAreaInset(edge: .bottom) {
            Button(FocusGateConstants.Dashboard.RENDERED_CREATE_SESSION, systemImage: "plus") {
                isPresentingScheduleEditor = true
            }
            .buttonStyle(FocusGatePrimaryButtonStyle())
            .frame(maxWidth: .infinity)
            .padding()
            .accessibilityIdentifier("focusgate.dashboard.create")
        }
        .sheet(isPresented: $isPresentingScheduleEditor) {
            NavigationStack {
                FocusGateScheduleEditor(
                    schedule: nil,
                    store: store,
                    coordinator: coordinator,
                    authorization: authorization,
                    locationManager: locationManager,
                    notifications: notifications,
                    metrics: metrics,
                    calendar: calendar
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
        }
    }
}
