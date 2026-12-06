import AppModules
import FamilyControls
import SwiftUI

private enum FocusGateScheduleType: String, CaseIterable, Identifiable {
    case recurring
    case oneTime
    case pomodoro
    case quickBlock
    case dailyLimit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recurring: FocusGateConstants.Schedules.RENDERED_RECURRING
        case .oneTime: FocusGateConstants.Schedules.RENDERED_ONE_TIME
        case .pomodoro: FocusGateConstants.Schedules.RENDERED_POMODORO
        case .quickBlock: FocusGateConstants.Schedules.RENDERED_QUICK_BLOCK
        case .dailyLimit: FocusGateConstants.Schedules.RENDERED_DAILY_LIMIT
        }
    }
}

@MainActor
struct FocusGateScheduleEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ErrorPresenter.self) private var errors
    @State private var title: String
    @State private var type: FocusGateScheduleType
    @State private var isEnabled: Bool
    @State private var weekdays: Set<ScheduleWeekday>
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var selectedDate: AppCalendarModel
    @State private var workMinutes: Int
    @State private var breakMinutes: Int
    @State private var cycles: Int
    @State private var durationMinutes: Int
    @State private var maximumMinutes: Int
    @State private var validationMessage: String?
    @State private var selection: FamilyActivitySelection
    @State private var options: FocusGateScheduleOptions
    @State private var locationRegion: AppLocationRegion?
    @State private var isActivityPickerPresented = false
    @State private var isSaving = false
    @State private var authorization: ScreenTimeAuthorizationModel
    @State private var locationManager: AppLocationManager
    @State private var notifications: AppNotificationsClient
    private let scheduleID: UUID
    private let isEditing: Bool
    private let store: FocusGateStore
    private let coordinator: FocusGateEnforcementCoordinator
    private let calendar: Calendar
    private let metrics: OnDeviceMetricsClient

    init(
        schedule: AppSchedule?,
        store: FocusGateStore,
        coordinator: FocusGateEnforcementCoordinator,
        authorization: ScreenTimeAuthorizationModel,
        locationManager: AppLocationManager,
        notifications: AppNotificationsClient,
        metrics: OnDeviceMetricsClient,
        calendar: Calendar = .current
    ) {
        self.store = store
        self.coordinator = coordinator
        self.calendar = calendar
        self.metrics = metrics
        scheduleID = schedule?.id ?? UUID()
        isEditing = schedule != nil

        var type = FocusGateScheduleType.recurring
        var weekdays = Set([ScheduleWeekday.monday, .tuesday, .wednesday, .thursday, .friday])
        var startTime = Self.time(hour: 9, minute: 0, calendar: calendar)
        var endTime = Self.time(hour: 10, minute: 0, calendar: calendar)
        var selectedDate: Date?
        var workMinutes = 25
        var breakMinutes = 5
        var cycles = 4
        var durationMinutes = 30
        var maximumMinutes = 60

        switch schedule?.rule {
        case let .recurring(days, start, end):
            weekdays = days
            startTime = Self.time(hour: start.hour, minute: start.minute, calendar: calendar)
            endTime = Self.time(hour: end.hour, minute: end.minute, calendar: calendar)
        case let .oneTime(start, end):
            type = .oneTime
            selectedDate = start
            startTime = start
            endTime = end
        case let .pomodoro(work, pause, count):
            type = .pomodoro
            workMinutes = work
            breakMinutes = pause
            cycles = count
        case let .quickBlock(duration):
            type = .quickBlock
            durationMinutes = duration
        case let .maximumAppUse(maximum):
            type = .dailyLimit
            maximumMinutes = maximum
        case nil:
            break
        }

        _title = State(initialValue: schedule?.title ?? FocusGateConstants.Schedules.RENDERED_DEFAULT_NAME)
        _type = State(initialValue: type)
        _isEnabled = State(initialValue: schedule?.isEnabled ?? true)
        _weekdays = State(initialValue: weekdays)
        _startTime = State(initialValue: startTime)
        _endTime = State(initialValue: endTime)
        _selectedDate = State(initialValue: AppCalendarModel(calendar: calendar, selectedDate: selectedDate))
        _workMinutes = State(initialValue: workMinutes)
        _breakMinutes = State(initialValue: breakMinutes)
        _cycles = State(initialValue: cycles)
        _durationMinutes = State(initialValue: durationMinutes)
        _maximumMinutes = State(initialValue: maximumMinutes)
        _selection = State(initialValue: store.selection(for: scheduleID))
        _options = State(initialValue: store.options(for: scheduleID))
        _locationRegion = State(initialValue: store.locationRegion(for: scheduleID))
        _authorization = State(initialValue: authorization)
        _locationManager = State(initialValue: locationManager)
        _notifications = State(initialValue: notifications)
    }

    var body: some View {
        Form {
            Section {
                TextField(FocusGateConstants.Schedules.RENDERED_NAME, text: $title)
                    .accessibilityIdentifier(FocusGateConstants.Schedules.ACCESSIBILITY_NAME_FIELD)
                Picker(FocusGateConstants.Schedules.RENDERED_TYPE, selection: $type) {
                    ForEach(FocusGateScheduleType.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                Toggle(FocusGateConstants.Schedules.RENDERED_ENABLED, isOn: $isEnabled)
                    .tint(.green)
            }

            ruleFields

            Section(FocusGateConstants.Schedules.RENDERED_APPS_HEADER) {
                Text(selectionDescription)
                    .foregroundStyle(selectionCount == 0 ? .secondary : .primary)
                Button(FocusGateConstants.Schedules.RENDERED_SELECT_APPS) {
                    Task {
                        do {
                            if !authorization.isApproved {
                                try await authorization.requestIndividualAuthorization()
                            }
                            guard authorization.isApproved else {
                                validationMessage = FocusGateConstants.Schedules.RENDERED_SCREEN_TIME_REQUIRED
                                return
                            }
                            isActivityPickerPresented = true
                        } catch {
                            validationMessage = error.localizedDescription
                        }
                    }
                }
                if !authorization.isApproved {
                    Button(FocusGateConstants.Schedules.RENDERED_REQUEST_SCREEN_TIME) {
                        Task {
                            do {
                                try await authorization.requestIndividualAuthorization()
                                validationMessage = nil
                            } catch {
                                validationMessage = error.localizedDescription
                            }
                        }
                    }
                }
            }

            Section(FocusGateConstants.Schedules.RENDERED_NOTIFICATIONS_HEADER) {
                Toggle(FocusGateConstants.Schedules.RENDERED_NOTIFY_ON_START, isOn: $options.notifyOnStart)
                Toggle(FocusGateConstants.Schedules.RENDERED_NOTIFY_ON_END, isOn: $options.notifyOnEnd)
                if options.notifyOnStart || options.notifyOnEnd,
                   notifications.permission != .authorized,
                   notifications.permission != .provisional,
                   notifications.permission != .ephemeral {
                    Button(FocusGateConstants.Notifications.RENDERED_REQUEST_PERMISSION) {
                        Task {
                            do {
                                let allowed = try await notifications.requestPermission()
                                if !allowed {
                                    validationMessage = FocusGateConstants.Settings.RENDERED_NOTIFICATIONS_DISABLED
                                }
                            } catch {
                                validationMessage = error.localizedDescription
                            }
                        }
                    }
                }
            }

            Section(FocusGateConstants.Schedules.RENDERED_LOCATION_TRIGGER) {
                Toggle(FocusGateConstants.Schedules.RENDERED_LOCATION_TRIGGER, isOn: $options.locationUnlockEnabled)
                Text(FocusGateConstants.Schedules.RENDERED_LOCATION_DETAIL)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if options.locationUnlockEnabled {
                    if locationRegion != nil {
                        Label(FocusGateConstants.Schedules.RENDERED_LOCATION_READY, systemImage: "location.fill")
                        Button(FocusGateConstants.Schedules.RENDERED_CANCEL, role: .destructive) {
                            self.locationRegion = nil
                        }
                    } else {
                        Button(FocusGateConstants.Schedules.RENDERED_SET_LOCATION) {
                            if locationManager.authorization == .whenInUse || locationManager.authorization == .always {
                                locationManager.requestCurrentLocation()
                            } else {
                                locationManager.requestWhenInUseAuthorization()
                            }
                        }
                    }
                    if let locationError = locationManager.errorMessage {
                        Text(locationError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }

            if let validationMessage {
                Text(validationMessage)
                    .foregroundStyle(.red)
            }
        }
        .sheet(isPresented: $isActivityPickerPresented) {
            NavigationStack {
                ScreenTimeActivityPicker(selection: $selection)
                    .navigationTitle(FocusGateConstants.Schedules.RENDERED_SELECT_APPS)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(FocusGateConstants.Schedules.RENDERED_SAVE) {
                                isActivityPickerPresented = false
                            }
                        }
                    }
            }
        }
        .navigationTitle(isEditing ? FocusGateConstants.Schedules.RENDERED_EDIT : FocusGateConstants.Schedules.RENDERED_NEW)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(FocusGateConstants.Schedules.RENDERED_CANCEL) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(FocusGateConstants.Schedules.RENDERED_SAVE, action: save)
                    .disabled(isSaving)
            }
        }
        .onAppear {
            authorization.refresh()
            Task { await notifications.refreshPermission() }
        }
        .onChange(of: locationManager.authorization) { _, authorization in
            switch authorization {
            case .whenInUse, .always:
                locationManager.requestCurrentLocation()
            case .notDetermined, .denied, .restricted:
                break
            }
        }
        .onChange(of: locationManager.currentLocation) { _, location in
            guard let location else { return }
            locationRegion = AppLocationRegion(
                id: scheduleID.uuidString,
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                radiusMeters: FocusGateConstants.Schedules.LOCATION_RADIUS_METERS
            )
        }
        .onChange(of: locationManager.errorMessage) { _, message in
            if let message { validationMessage = message }
        }
    }

    private var selectionCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
    }

    private var selectionDescription: String {
        selectionCount == 0
            ? FocusGateConstants.Schedules.RENDERED_NO_SELECTION
            : String(format: FocusGateConstants.Schedules.RENDERED_SELECTION_COUNT_FORMAT, selectionCount)
    }

    @ViewBuilder
    private var ruleFields: some View {
        switch type {
        case .recurring:
            Section(FocusGateConstants.Schedules.RENDERED_WEEKDAYS) {
                weekdayPicker
                DatePicker(FocusGateConstants.Schedules.RENDERED_START, selection: $startTime, displayedComponents: .hourAndMinute)
                DatePicker(FocusGateConstants.Schedules.RENDERED_END, selection: $endTime, displayedComponents: .hourAndMinute)
            }
        case .oneTime:
            Section(FocusGateConstants.Schedules.RENDERED_ONE_TIME) {
                AppCalendarView(model: selectedDate)
                DatePicker(FocusGateConstants.Schedules.RENDERED_START, selection: $startTime, displayedComponents: .hourAndMinute)
                DatePicker(FocusGateConstants.Schedules.RENDERED_END, selection: $endTime, displayedComponents: .hourAndMinute)
            }
        case .pomodoro:
            Section(FocusGateConstants.Schedules.RENDERED_POMODORO) {
                Stepper("\(FocusGateConstants.Schedules.RENDERED_FOCUS_MINUTES): \(workMinutes)", value: $workMinutes, in: 1...120)
                Stepper("\(FocusGateConstants.Schedules.RENDERED_BREAK_MINUTES): \(breakMinutes)", value: $breakMinutes, in: 1...60)
                Stepper("\(FocusGateConstants.Schedules.RENDERED_CYCLES): \(cycles)", value: $cycles, in: 1...12)
            }
        case .quickBlock:
            Section(FocusGateConstants.Schedules.RENDERED_QUICK_BLOCK) {
                Stepper("\(FocusGateConstants.Schedules.RENDERED_DURATION): \(durationMinutes)", value: $durationMinutes, in: 1...480)
            }
        case .dailyLimit:
            Section(FocusGateConstants.Schedules.RENDERED_DAILY_LIMIT) {
                Stepper("\(FocusGateConstants.Schedules.RENDERED_MAXIMUM_PER_DAY): \(maximumMinutes)", value: $maximumMinutes, in: 1...1440)
            }
        }
    }

    private var weekdayPicker: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7)) {
            ForEach(ScheduleWeekday.allCases) { weekday in
                Button {
                    if weekdays.contains(weekday) {
                        weekdays.remove(weekday)
                    } else {
                        weekdays.insert(weekday)
                    }
                } label: {
                    Text(String(weekday.symbol.prefix(1)))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(weekdays.contains(weekday) ? Color.accentColor.opacity(0.2) : .clear, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(weekday.symbol)
                .accessibilityAddTraits(weekdays.contains(weekday) ? .isSelected : [])
            }
        }
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            validationMessage = FocusGateConstants.Schedules.RENDERED_INVALID_NAME
            return
        }

        let rule: AppScheduleRule
        switch type {
        case .recurring:
            rule = .recurring(
                weekdays: weekdays,
                start: scheduleTime(startTime),
                end: scheduleTime(endTime)
            )
        case .oneTime:
            let day = selectedDate.selectedDate ?? calendar.startOfDay(for: .now)
            let start = combine(day, with: startTime)
            var end = combine(day, with: endTime)
            if end <= start, let nextDay = calendar.date(byAdding: .day, value: 1, to: end) {
                end = nextDay
            }
            rule = .oneTime(start: start, end: end)
        case .pomodoro:
            rule = .pomodoro(workMinutes: workMinutes, breakMinutes: breakMinutes, cycles: cycles)
        case .quickBlock:
            rule = .quickBlock(durationMinutes: durationMinutes)
        case .dailyLimit:
            rule = .maximumAppUse(maximumMinutesPerDay: maximumMinutes)
        }

        guard rule.isValid else {
            validationMessage = FocusGateConstants.Schedules.RENDERED_INVALID_RULE
            return
        }

        authorization.refresh()
        guard !isEnabled || authorization.isApproved else {
            validationMessage = FocusGateConstants.Schedules.RENDERED_SCREEN_TIME_REQUIRED
            return
        }
        guard !isEnabled || selectionCount > 0 else {
            validationMessage = FocusGateConstants.Schedules.RENDERED_SELECT_APPS
            return
        }
        guard !options.locationUnlockEnabled || locationRegion != nil else {
            validationMessage = FocusGateConstants.Schedules.RENDERED_LOCATION_REQUIRED
            return
        }

        let schedule = AppSchedule(
            id: scheduleID,
            title: trimmedTitle,
            isEnabled: isEnabled,
            rule: rule
        )
        let previousSchedule = store.schedules?.schedules.first(where: { $0.id == scheduleID })
        let previousSelection = store.selection(for: scheduleID)
        let previousOptions = store.options(for: scheduleID)
        let previousRegion = store.locationRegion(for: scheduleID)
        let previousSessionEnd = store.activeUntil[scheduleID.uuidString]

        isSaving = true
        Task {
            do {
                try store.update(
                    schedule,
                    selection: selection,
                    options: options,
                    locationRegion: options.locationUnlockEnabled ? locationRegion : nil
                )
                if schedule.isEnabled {
                    if supportsManualSession(schedule) {
                        let end = try coordinator.startManualSession(schedule, selection: selection)
                        do {
                            try store.setSession(until: end, for: scheduleID)
                        } catch {
                            coordinator.endManualSession(for: scheduleID)
                            throw error
                        }
                        scheduleSessionNotifications(for: schedule, endingAt: end)
                    } else {
                        try coordinator.activate(schedule, selection: selection)
                        try store.setSession(until: nil, for: scheduleID)
                    }
                } else {
                    coordinator.disable(scheduleID)
                    try store.setSession(until: nil, for: scheduleID)
                    cancelSessionNotifications(for: scheduleID)
                }

                if schedule.isEnabled, options.locationUnlockEnabled, let locationRegion {
                    try await locationManager.monitor(locationRegion)
                } else if let region = previousRegion ?? locationRegion {
                    await locationManager.stopMonitoring(regionID: region.id)
                }
                recordMetric(
                    FocusGateConstants.Metrics.SCHEDULE_SAVED,
                    attributes: [
                        FocusGateConstants.Metrics.EVENT_ACTION: isEditing ? "updated" : "created",
                        FocusGateConstants.Metrics.EVENT_ENABLED: String(schedule.isEnabled),
                        FocusGateConstants.Metrics.EVENT_KIND: metricKind(for: rule)
                    ]
                )
                if schedule.isEnabled, supportsManualSession(schedule) {
                    recordMetric(
                        FocusGateConstants.Metrics.SESSION_STARTED,
                        attributes: [FocusGateConstants.Metrics.EVENT_KIND: metricKind(for: rule)]
                    )
                }
                dismiss()
            } catch {
                let saveError = error
                coordinator.disable(scheduleID)
                do {
                    if let previousSchedule {
                        try store.update(
                            previousSchedule,
                            selection: previousSelection,
                            options: previousOptions,
                            locationRegion: previousRegion
                        )
                        if previousSchedule.isEnabled {
                            if supportsManualSession(previousSchedule),
                               let previousSessionEnd,
                               previousSessionEnd > .now {
                                let end = try coordinator.startManualSession(
                                    previousSchedule,
                                    selection: previousSelection,
                                    endingAt: previousSessionEnd
                                )
                                try store.setSession(until: end, for: scheduleID)
                            } else {
                                try coordinator.activate(previousSchedule, selection: previousSelection)
                                try store.setSession(until: previousSessionEnd, for: scheduleID)
                            }
                        }
                    } else {
                        try store.remove(scheduleID)
                    }
                    if let previousRegion, previousOptions.locationUnlockEnabled {
                        try await locationManager.monitor(previousRegion)
                    } else if let locationRegion {
                        await locationManager.stopMonitoring(regionID: locationRegion.id)
                    }
                    validationMessage = error.localizedDescription
                } catch {
                    validationMessage = String(
                        format: FocusGateConstants.Schedules.RENDERED_ROLLBACK_ERROR_FORMAT,
                        saveError.localizedDescription,
                        error.localizedDescription
                    )
                }
            }
            isSaving = false
        }
    }

    private func scheduleTime(_ date: Date) -> ScheduleTime {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return ScheduleTime(hour: components.hour ?? 0, minute: components.minute ?? 0)
    }

    private func supportsManualSession(_ schedule: AppSchedule) -> Bool {
        switch schedule.rule {
        case .quickBlock, .pomodoro: true
        default: false
        }
    }

    private func metricKind(for rule: AppScheduleRule) -> String {
        switch rule {
        case .recurring: "recurring"
        case .oneTime: "one_time"
        case .pomodoro: "pomodoro"
        case .quickBlock: "quick_block"
        case .maximumAppUse: "maximum_app_use"
        }
    }

    private func recordMetric(_ name: String, attributes: [String: String] = [:]) {
        do {
            try metrics.record(name, attributes: attributes)
        } catch {
            errors.show(error, title: FocusGateConstants.Metrics.RENDERED_ERROR_TITLE)
        }
    }

    private func scheduleSessionNotifications(for schedule: AppSchedule, endingAt end: Date) {
        let identifier = FocusGateConstants.Notifications.SESSION_ID_PREFIX + "." + schedule.id.uuidString
        notifications.cancel(identifier: identifier + ".start")
        notifications.cancel(identifier: identifier + ".end")
        guard options.notifyOnStart || options.notifyOnEnd else { return }

        Task {
            await notifications.refreshPermission()
            guard notifications.permission == .authorized ||
                    notifications.permission == .provisional ||
                    notifications.permission == .ephemeral else { return }
            do {
                if options.notifyOnStart {
                    try await notifications.notifyOnOpen(
                        identifier: identifier + ".start",
                        title: FocusGateConstants.Notifications.RENDERED_SESSION_STARTED_TITLE,
                        body: FocusGateConstants.Notifications.RENDERED_SESSION_STARTED_BODY
                    )
                }
                if options.notifyOnEnd {
                    try await notifications.schedule(AppNotificationRequest(
                        id: identifier + ".end",
                        title: FocusGateConstants.Notifications.RENDERED_SESSION_ENDED_TITLE,
                        body: FocusGateConstants.Notifications.RENDERED_SESSION_ENDED_BODY,
                        trigger: .date(end)
                    ))
                }
            } catch {
                validationMessage = error.localizedDescription
            }
        }
    }

    private func cancelSessionNotifications(for scheduleID: UUID) {
        let identifier = FocusGateConstants.Notifications.SESSION_ID_PREFIX + "." + scheduleID.uuidString
        notifications.cancel(identifier: identifier + ".start")
        notifications.cancel(identifier: identifier + ".end")
    }

    private func combine(_ day: Date, with time: Date) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
        components.hour = timeComponents.hour
        components.minute = timeComponents.minute
        return calendar.date(from: components) ?? day
    }

    private static func time(hour: Int, minute: Int, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now
    }
}
