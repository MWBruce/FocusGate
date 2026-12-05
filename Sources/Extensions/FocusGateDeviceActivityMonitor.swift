import AppModules
import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import OSLog
import UserNotifications

final class FocusGateDeviceActivityMonitor: ScreenTimeDeviceActivityMonitor {
    private let logger = Logger(subsystem: "com.maxwellbruce.focusgate", category: "DeviceActivityMonitor")

    override func intervalDidStart(for activity: DeviceActivityName) {
        guard !activity.rawValue.hasPrefix(FocusGateExtensionConstants.PAUSE_PREFIX) else { return }
        guard let scheduleID = scheduleID(in: activity.rawValue),
              let schedule = schedule(with: scheduleID),
              schedule.isEnabled,
              let selection = selection(for: scheduleID) else { return }

        if case .maximumAppUse = schedule.rule { return }
        FocusGateActivityState.setActive(true, activityName: activity.rawValue, defaults: sharedDefaults)
        apply(selection, for: scheduleID)

        if !isManual(schedule), let options = options(for: scheduleID), options.notifyOnStart {
            notify(scheduleID: scheduleID, started: true)
        }
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        let rawName = activity.rawValue
        if rawName.hasPrefix(FocusGateExtensionConstants.PAUSE_PREFIX) {
            guard let scheduleID = scheduleID(in: rawName),
                  let schedule = schedule(with: scheduleID),
                  schedule.isEnabled else { return }
            if isScheduleActive(scheduleID) {
                guard let selection = selection(for: scheduleID) else { return }
                apply(selection, for: scheduleID)
            } else {
                managedStore(for: scheduleID).clearAllSettings()
            }
            return
        }

        guard let scheduleID = scheduleID(in: rawName) else { return }
        FocusGateActivityState.setActive(false, activityName: rawName, defaults: sharedDefaults)
        managedStore(for: scheduleID).clearAllSettings()
        guard let schedule = schedule(with: scheduleID), !isManual(schedule),
              let options = options(for: scheduleID), options.notifyOnEnd else { return }
        notify(scheduleID: scheduleID, started: false)
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        guard let scheduleID = scheduleID(in: activity.rawValue),
              let schedule = schedule(with: scheduleID),
              schedule.isEnabled,
              let selection = selection(for: scheduleID) else { return }
        FocusGateActivityState.setActive(true, activityName: activity.rawValue, defaults: sharedDefaults)
        apply(selection, for: scheduleID)

        if let options = options(for: scheduleID), options.notifyOnStart {
            notify(scheduleID: scheduleID, started: true)
        }
    }

    private func scheduleID(in activityName: String) -> String? {
        let prefix = activityName.hasPrefix(FocusGateExtensionConstants.PAUSE_PREFIX)
            ? FocusGateExtensionConstants.PAUSE_PREFIX
            : FocusGateExtensionConstants.ACTIVITY_PREFIX
        guard activityName.hasPrefix(prefix) else { return nil }
        return activityName.dropFirst(prefix.count).split(separator: ".").first.map(String.init)
    }

    private func schedule(with id: String) -> AppSchedule? {
        guard let data = sharedDefaults?.data(forKey: FocusGateExtensionConstants.SCHEDULES_KEY),
              let schedules = try? JSONDecoder().decode([AppSchedule].self, from: data) else { return nil }
        return schedules.first(where: { $0.id.uuidString == id })
    }

    private func selection(for id: String) -> FamilyActivitySelection? {
        guard let data = sharedDefaults?.data(forKey: FocusGateExtensionConstants.SELECTIONS_KEY),
              let selections = try? JSONDecoder().decode([String: FamilyActivitySelection].self, from: data) else { return nil }
        return selections[id]
    }

    private func options(for id: String) -> FocusGateScheduleOptions? {
        guard let data = sharedDefaults?.data(forKey: FocusGateExtensionConstants.OPTIONS_KEY),
              let options = try? JSONDecoder().decode([String: FocusGateScheduleOptions].self, from: data) else { return nil }
        return options[id]
    }

    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)
    }

    private func managedStore(for id: String) -> ManagedSettingsStore {
        ManagedSettingsStore(named: ManagedSettingsStore.Name(FocusGateExtensionConstants.STORE_PREFIX + id))
    }

    private func isScheduleActive(_ id: String) -> Bool {
        let prefix = FocusGateExtensionConstants.ACTIVITY_PREFIX + id
        let activeNames = sharedDefaults?.stringArray(forKey: FocusGateExtensionConstants.ACTIVE_ACTIVITIES_KEY) ?? []
        return activeNames.contains { $0.hasPrefix(prefix) }
    }

    private func apply(_ selection: FamilyActivitySelection, for id: String) {
        let store = managedStore(for: id)
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        store.shield.webDomainCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
    }

    private func isManual(_ schedule: AppSchedule) -> Bool {
        switch schedule.rule {
        case .quickBlock, .pomodoro: true
        default: false
        }
    }

    private func notify(scheduleID: String, started: Bool) {
        let content = UNMutableNotificationContent()
        content.title = started
            ? FocusGateExtensionConstants.RENDERED_SESSION_STARTED_TITLE
            : FocusGateExtensionConstants.RENDERED_SESSION_ENDED_TITLE
        content.body = started
            ? FocusGateExtensionConstants.RENDERED_SESSION_STARTED_BODY
            : FocusGateExtensionConstants.RENDERED_SESSION_ENDED_BODY
        let request = UNNotificationRequest(
            identifier: FocusGateExtensionConstants.NOTIFICATION_PREFIX + scheduleID + "." + UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request) { [logger] error in
            if let error {
                logger.error("Could not schedule a focus notification: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
