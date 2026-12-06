import AppModules
import FamilyControls
import SwiftUI

private struct ScheduleEditorPresentation: Identifiable {
    let id = UUID()
    let schedule: AppSchedule?
}

@MainActor
struct FocusGateSessionsView: View {
    @Environment(ErrorPresenter.self) private var errors
    @State private var schedules: AppSchedulesModel
    @State private var store: FocusGateStore
    @State private var authorization: ScreenTimeAuthorizationModel
    @State private var locationManager: AppLocationManager
    @State private var notifications: AppNotificationsClient
    @State private var presentation: ScheduleEditorPresentation?
    @State private var errorMessage: String?
    @State private var didStartLocationMonitoring = false
    @State private var statusRefreshDate = Date.now

    private let coordinator: FocusGateEnforcementCoordinator
    private let calendar: Calendar
    private let metrics: OnDeviceMetricsClient

    init(
        schedules: AppSchedulesModel,
        store: FocusGateStore,
        coordinator: FocusGateEnforcementCoordinator,
        authorization: ScreenTimeAuthorizationModel,
        locationManager: AppLocationManager,
        notifications: AppNotificationsClient,
        calendar: Calendar,
        metrics: OnDeviceMetricsClient
    ) {
        _schedules = State(initialValue: schedules)
        _store = State(initialValue: store)
        _authorization = State(initialValue: authorization)
        _locationManager = State(initialValue: locationManager)
        _notifications = State(initialValue: notifications)
        self.coordinator = coordinator
        self.calendar = calendar
        self.metrics = metrics
    }

    private var enabledSchedules: [AppSchedule] {
        schedules.schedules.filter(\.isEnabled)
    }

    private var activeSchedules: [AppSchedule] {
        enabledSchedules.filter(isActive)
    }

    private var disabledSchedules: [AppSchedule] {
        schedules.schedules.filter { !$0.isEnabled }
    }

    var body: some View {
        List {
            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section {
                if enabledSchedules.isEmpty {
                    Text(FocusGateConstants.Sessions.RENDERED_EMPTY_ENABLED)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(enabledSchedules) { schedule in
                        scheduleRow(schedule)
                    }
                    .onDelete { delete($0, from: enabledSchedules) }
                }
            } header: {
                Text(FocusGateConstants.Sessions.RENDERED_ENABLED_HEADER)
            }

            Section {
                if disabledSchedules.isEmpty {
                    Text(FocusGateConstants.Sessions.RENDERED_EMPTY_DISABLED)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(disabledSchedules) { schedule in
                        scheduleRow(schedule)
                    }
                    .onDelete { delete($0, from: disabledSchedules) }
                }
            } header: {
                Text(FocusGateConstants.Sessions.RENDERED_DISABLED_HEADER)
            }

            if schedules.statusMessage != FocusGateConstants.Schedules.RENDERED_SAVED_ON_DEVICE {
                Section {
                    Label(schedules.statusMessage, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(FocusGateConstants.Tabs.RENDERED_SESSIONS_TITLE)
        .safeAreaInset(edge: .bottom) {
            Button(FocusGateConstants.Sessions.RENDERED_CREATE_SESSION, systemImage: "plus") {
                presentation = ScheduleEditorPresentation(schedule: nil)
            }
            .buttonStyle(FocusGatePrimaryButtonStyle())
            .frame(maxWidth: .infinity)
            .padding()
            .accessibilityIdentifier(FocusGateConstants.Schedules.ACCESSIBILITY_ADD_BUTTON)
        }
        .sheet(item: $presentation) { editor in
            NavigationStack {
                FocusGateScheduleEditor(
                    schedule: editor.schedule,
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
        .task {
            authorization.refresh()
            await notifications.refreshPermission()
            await restoreLocationMonitoringIfNeeded()
            expireCompletedSessions()
        }
        .task {
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(30))
                } catch {
                    return
                }
                statusRefreshDate = .now
                expireCompletedSessions()
            }
        }
        .onChange(of: locationManager.regionStates) { oldStates, newStates in
            handleLocationChanges(from: oldStates, to: newStates)
        }
    }

    private func scheduleRow(_ schedule: AppSchedule) -> some View {
        Button {
            presentation = ScheduleEditorPresentation(schedule: schedule)
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Label(schedule.title, systemImage: schedule.rule.kind.systemImage)
                            .font(.headline)
                        if schedule.isEnabled {
                            statusBadge(active: activeSchedules.contains(where: { $0.id == schedule.id }))
                        }
                        Spacer(minLength: 4)
                    }
                    Text(schedule.rule.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(
                        format: FocusGateConstants.Schedules.RENDERED_SELECTION_COUNT_FORMAT,
                        selectionCount(store.selection(for: schedule.id))
                    ))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    if let end = store.activeUntil[schedule.id.uuidString], end > statusRefreshDate {
                        Text(String(
                            format: FocusGateConstants.Sessions.RENDERED_ACTIVE_UNTIL_FORMAT,
                            end.formatted(date: .omitted, time: .shortened)
                        ))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 5)
    }

    private func statusBadge(active: Bool) -> some View {
        let color: Color = active ? .green : .blue
        return Text(active
            ? FocusGateConstants.Sessions.RENDERED_ACTIVE_STATUS
            : FocusGateConstants.Sessions.RENDERED_INACTIVE_STATUS
        )
        .font(.caption.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.12), in: Capsule())
    }

    private func delete(_ offsets: IndexSet, from schedulesToDelete: [AppSchedule]) {
        for index in offsets {
            let schedule = schedulesToDelete[index]
            coordinator.disable(schedule.id)
            Task {
                do {
                    if let region = store.locationRegion(for: schedule.id) {
                        await locationManager.stopMonitoring(regionID: region.id)
                    }
                    do {
                        try store.remove(schedule.id)
                    } catch {
                        if let region = store.locationRegion(for: schedule.id),
                           store.options(for: schedule.id).locationUnlockEnabled {
                            try await locationManager.monitor(region)
                        }
                        try coordinator.activate(schedule, selection: store.selection(for: schedule.id))
                        throw error
                    }
                    let identifier = FocusGateConstants.Notifications.SESSION_ID_PREFIX + "." + schedule.id.uuidString
                    notifications.cancel(identifier: identifier + ".start")
                    notifications.cancel(identifier: identifier + ".end")
                } catch {
                    showError(error)
                }
            }
        }
    }

    private func restoreLocationMonitoringIfNeeded() async {
        guard !didStartLocationMonitoring else { return }
        didStartLocationMonitoring = true
        for schedule in enabledSchedules where store.options(for: schedule.id).locationUnlockEnabled {
            guard let region = store.locationRegion(for: schedule.id) else { continue }
            do {
                try await locationManager.monitor(region)
            } catch {
                showError(error)
            }
        }
    }

    private func handleLocationChanges(
        from oldStates: [String: AppLocationManager.RegionState],
        to newStates: [String: AppLocationManager.RegionState]
    ) {
        for (regionID, state) in newStates where state == .outside && oldStates[regionID] != .outside {
            guard let scheduleID = UUID(uuidString: regionID),
                  let schedule = schedules.schedules.first(where: { $0.id == scheduleID }),
                  schedule.isEnabled else { continue }
            let activeNames = UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)?
                .stringArray(forKey: FocusGateExtensionConstants.ACTIVE_ACTIVITIES_KEY) ?? []
            let activeSession = (store.activeUntil[regionID] ?? .distantPast) > .now
            guard activeSession || FocusGateActivityState.isActive(scheduleID: scheduleID, activityNames: activeNames) else {
                continue
            }
            do {
                try coordinator.pauseAccess(
                    for: scheduleID,
                    durationMinutes: FocusGateConstants.Schedules.LOCATION_ACCESS_MINUTES
                )
            } catch {
                showError(error)
            }
        }
    }

    private func expireCompletedSessions() {
        for (scheduleID, end) in store.activeUntil where end <= .now {
            guard let id = UUID(uuidString: scheduleID) else { continue }
            coordinator.endManualSession(for: id)
            do {
                try store.setSession(until: nil, for: id)
            } catch {
                showError(error)
                continue
            }
            do {
                try metrics.record(FocusGateConstants.Metrics.SESSION_COMPLETED)
            } catch {
                errors.show(error, title: FocusGateConstants.Metrics.RENDERED_ERROR_TITLE)
            }
        }
    }

    private func selectionCount(_ selection: FamilyActivitySelection) -> Int {
        selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
    }

    private func isActive(_ schedule: AppSchedule) -> Bool {
        let selection = store.selection(for: schedule.id)
        guard selectionCount(selection) > 0, !coordinator.isAccessPaused(for: schedule.id) else {
            return false
        }
        if (store.activeUntil[schedule.id.uuidString] ?? .distantPast) > statusRefreshDate {
            return true
        }
        let activeNames = UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)?
            .stringArray(forKey: FocusGateExtensionConstants.ACTIVE_ACTIVITIES_KEY) ?? []
        if FocusGateActivityState.isActive(scheduleID: schedule.id, activityNames: activeNames) {
            return true
        }
        return isScheduledNow(schedule.rule, at: statusRefreshDate)
    }

    private func isScheduledNow(_ rule: AppScheduleRule, at date: Date) -> Bool {
        switch rule {
        case let .recurring(weekdays, start, end):
            let components = calendar.dateComponents([.weekday, .hour, .minute], from: date)
            guard let weekday = components.weekday,
                  let hour = components.hour,
                  let minute = components.minute else { return false }
            let currentMinute = hour * 60 + minute
            if start.minutesSinceMidnight < end.minutesSinceMidnight {
                return weekdays.contains(where: { $0.rawValue == weekday }) &&
                    currentMinute >= start.minutesSinceMidnight &&
                    currentMinute < end.minutesSinceMidnight
            }
            let previousWeekday = weekday == 1 ? 7 : weekday - 1
            return (weekdays.contains(where: { $0.rawValue == weekday }) && currentMinute >= start.minutesSinceMidnight)
                || (weekdays.contains(where: { $0.rawValue == previousWeekday }) && currentMinute < end.minutesSinceMidnight)
        case let .oneTime(start, end):
            return start <= date && date < end
        case .pomodoro, .quickBlock, .maximumAppUse:
            return false
        }
    }

    private func showError(_ error: Error) {
        errorMessage = String(
            format: FocusGateConstants.Sessions.RENDERED_ERROR_FORMAT,
            error.localizedDescription
        )
    }
}
