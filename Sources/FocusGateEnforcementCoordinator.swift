import AppModules
import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

@MainActor
final class FocusGateEnforcementCoordinator {
    private let center: DeviceActivityCenter
    private let calendar: Calendar

    init(center: DeviceActivityCenter = DeviceActivityCenter(), calendar: Calendar = .current) {
        self.center = center
        self.calendar = calendar
    }

    func activate(_ schedule: AppSchedule, selection: FamilyActivitySelection) throws {
        guard schedule.isEnabled else { return }
        try requireAuthorization()
        try requireSelection(selection)
        stopActivities(for: schedule.id)
        enforcementClient(for: schedule.id).removeShields()

        do {
            switch schedule.rule {
            case let .recurring(weekdays, start, end):
                for weekday in weekdays {
                    let nextWeekday = weekday.rawValue == 7 ? 1 : weekday.rawValue + 1
                    var intervalStart = DateComponents()
                    intervalStart.weekday = weekday.rawValue
                    intervalStart.hour = start.hour
                    intervalStart.minute = start.minute
                    var intervalEnd = DateComponents()
                    intervalEnd.weekday = end.minutesSinceMidnight <= start.minutesSinceMidnight ? nextWeekday : weekday.rawValue
                    intervalEnd.hour = end.hour
                    intervalEnd.minute = end.minute
                    try center.startMonitoring(
                        activityName(for: schedule.id, suffix: ".day\(weekday.rawValue)"),
                        during: DeviceActivitySchedule(intervalStart: intervalStart, intervalEnd: intervalEnd, repeats: true)
                    )
                }
            case let .oneTime(start, end):
                try center.startMonitoring(
                    activityName(for: schedule.id, suffix: ".once"),
                    during: DeviceActivitySchedule(
                        intervalStart: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: start),
                        intervalEnd: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: end),
                        repeats: false
                    )
                )
            case let .maximumAppUse(minutes):
                let event = DeviceActivityEvent(
                    applications: selection.applicationTokens,
                    categories: selection.categoryTokens,
                    webDomains: selection.webDomainTokens,
                    threshold: DateComponents(minute: minutes)
                )
                let activity = activityName(for: schedule.id, suffix: ".limit")
                try center.startMonitoring(
                    activity,
                    during: DeviceActivitySchedule(
                        intervalStart: DateComponents(hour: 0, minute: 0),
                        intervalEnd: DateComponents(hour: 23, minute: 59),
                        repeats: true
                    ),
                    events: [DeviceActivityEvent.Name(activity.rawValue + ".threshold"): event]
                )
            case .quickBlock, .pomodoro:
                break
            }

            if let activity = activeActivityName(for: schedule) {
                try enforcementClient(for: schedule.id).shield(selection)
                FocusGateActivityState.setActive(
                    true,
                    activityName: activity.rawValue,
                    defaults: UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)
                )
            }
        } catch {
            stopActivities(for: schedule.id)
            throw error
        }
    }

    func startManualSession(
        _ schedule: AppSchedule,
        selection: FamilyActivitySelection,
        endingAt requestedEnd: Date? = nil
    ) throws -> Date {
        try requireAuthorization()
        try requireSelection(selection)

        let durationMinutes: Int
        switch schedule.rule {
        case let .quickBlock(duration):
            durationMinutes = duration
        case let .pomodoro(work, pause, cycles):
            durationMinutes = work * cycles + pause * max(0, cycles - 1)
        default:
            throw FocusGateEnforcementError.manualSessionUnsupported
        }

        stopActivities(for: schedule.id)
        enforcementClient(for: schedule.id).removeShields()
        let start = Date.now
        let end = requestedEnd ?? start.addingTimeInterval(TimeInterval(durationMinutes * 60))
        guard end > start else { throw FocusGateEnforcementError.manualSessionUnsupported }
        let activity = activityName(for: schedule.id, suffix: ".session")
        try center.startMonitoring(
            activity,
            during: DeviceActivitySchedule(
                intervalStart: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: start),
                intervalEnd: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: end),
                repeats: false
            )
        )
        do {
            try enforcementClient(for: schedule.id).shield(selection)
            FocusGateActivityState.setActive(
                true,
                activityName: activity.rawValue,
                defaults: UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)
            )
        } catch {
            center.stopMonitoring([activity])
            throw error
        }
        return end
    }

    func endManualSession(for scheduleID: UUID) {
        center.stopMonitoring([activityName(for: scheduleID, suffix: ".session")])
        FocusGateActivityState.clear(
            scheduleID: scheduleID,
            defaults: UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)
        )
        enforcementClient(for: scheduleID).removeShields()
    }

    func pauseAccess(for scheduleID: UUID, durationMinutes: Int) throws {
        guard durationMinutes > 0 else { throw ScreenTimeError.invalidLimit }
        try requireAuthorization()

        let end = Date.now.addingTimeInterval(TimeInterval(durationMinutes * 60))
        try center.startMonitoring(
            DeviceActivityName(FocusGateExtensionConstants.PAUSE_PREFIX + scheduleID.uuidString),
            during: DeviceActivitySchedule(
                intervalStart: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: .now),
                intervalEnd: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: end),
                repeats: false
            )
        )
        enforcementClient(for: scheduleID).removeShields()
    }

    func disable(_ scheduleID: UUID) {
        stopActivities(for: scheduleID)
        enforcementClient(for: scheduleID).removeShields()
    }

    func stopAll(schedules: [AppSchedule]) {
        center.stopMonitoring(center.activities)
        UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)?
            .removeObject(forKey: FocusGateExtensionConstants.ACTIVE_ACTIVITIES_KEY)
        for schedule in schedules {
            enforcementClient(for: schedule.id).removeShields()
        }
    }

    func isAccessPaused(for scheduleID: UUID) -> Bool {
        let pauseName = FocusGateExtensionConstants.PAUSE_PREFIX + scheduleID.uuidString
        return center.activities.contains { $0.rawValue == pauseName }
    }

    private func requireAuthorization() throws {
        guard ScreenTimeAuthorizationModel().isApproved else {
            throw ScreenTimeError.permissionRequired
        }
    }

    private func requireSelection(_ selection: FamilyActivitySelection) throws {
        guard !selection.applicationTokens.isEmpty ||
                !selection.categoryTokens.isEmpty ||
                !selection.webDomainTokens.isEmpty else {
            throw ScreenTimeError.selectionRequired
        }
    }

    private func activityName(for scheduleID: UUID, suffix: String) -> DeviceActivityName {
        DeviceActivityName(FocusGateExtensionConstants.ACTIVITY_PREFIX + scheduleID.uuidString + suffix)
    }

    private func activeActivityName(for schedule: AppSchedule) -> DeviceActivityName? {
        let now = Date.now
        switch schedule.rule {
        case let .recurring(weekdays, start, end):
            let components = calendar.dateComponents([.weekday, .hour, .minute], from: now)
            guard let rawWeekday = components.weekday,
                  let weekday = ScheduleWeekday(rawValue: rawWeekday),
                  let hour = components.hour,
                  let minute = components.minute else { return nil }
            let nowMinutes = hour * 60 + minute
            let activeStartWeekday: ScheduleWeekday?

            if start.minutesSinceMidnight < end.minutesSinceMidnight {
                activeStartWeekday = weekdays.contains(weekday) &&
                    nowMinutes >= start.minutesSinceMidnight &&
                    nowMinutes < end.minutesSinceMidnight ? weekday : nil
            } else if nowMinutes >= start.minutesSinceMidnight {
                activeStartWeekday = weekdays.contains(weekday) ? weekday : nil
            } else if nowMinutes < end.minutesSinceMidnight {
                let previousRawWeekday = rawWeekday == 1 ? 7 : rawWeekday - 1
                let previousWeekday = ScheduleWeekday(rawValue: previousRawWeekday)
                activeStartWeekday = previousWeekday.flatMap { weekdays.contains($0) ? $0 : nil }
            } else {
                activeStartWeekday = nil
            }
            return activeStartWeekday.map { activityName(for: schedule.id, suffix: ".day\($0.rawValue)") }
        case let .oneTime(start, end):
            return start <= now && now < end ? activityName(for: schedule.id, suffix: ".once") : nil
        case .maximumAppUse, .quickBlock, .pomodoro:
            return nil
        }
    }

    private func enforcementClient(for scheduleID: UUID) -> ScreenTimeEnforcementClient {
        ScreenTimeEnforcementClient(
            store: ManagedSettingsStore(
                named: ManagedSettingsStore.Name(FocusGateExtensionConstants.STORE_PREFIX + scheduleID.uuidString)
            )
        )
    }

    private func stopActivities(for scheduleID: UUID) {
        let prefix = FocusGateExtensionConstants.ACTIVITY_PREFIX + scheduleID.uuidString
        let pauseName = FocusGateExtensionConstants.PAUSE_PREFIX + scheduleID.uuidString
        center.stopMonitoring(center.activities.filter {
            $0.rawValue.hasPrefix(prefix) || $0.rawValue == pauseName
        })
        FocusGateActivityState.clear(
            scheduleID: scheduleID,
            defaults: UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)
        )
    }
}

enum FocusGateEnforcementError: LocalizedError {
    case manualSessionUnsupported

    var errorDescription: String? {
        "Only quick blocks and Pomodoro schedules can be started as a manual session."
    }
}
