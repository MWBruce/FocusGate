import Foundation
import OSLog

enum FocusGateActivityState {
    private static let logger = Logger(subsystem: "com.maxwellbruce.focusgate", category: "ActivityState")

    static func isActive(scheduleID: UUID, activityNames: [String]) -> Bool {
        let prefix = FocusGateExtensionConstants.ACTIVITY_PREFIX + scheduleID.uuidString
        return activityNames.contains { $0.hasPrefix(prefix) }
    }

    static func setActive(_ active: Bool, activityName: String, defaults: UserDefaults?) {
        guard let defaults else {
            logger.error("The shared App Group defaults are unavailable.")
            return
        }
        var activityNames = defaults.stringArray(forKey: FocusGateExtensionConstants.ACTIVE_ACTIVITIES_KEY) ?? []
        if active {
            if !activityNames.contains(activityName) { activityNames.append(activityName) }
        } else {
            activityNames.removeAll { $0 == activityName }
        }
        defaults.set(activityNames, forKey: FocusGateExtensionConstants.ACTIVE_ACTIVITIES_KEY)
    }

    static func clear(scheduleID: UUID, defaults: UserDefaults?) {
        guard let defaults else {
            logger.error("The shared App Group defaults are unavailable.")
            return
        }
        let prefix = FocusGateExtensionConstants.ACTIVITY_PREFIX + scheduleID.uuidString
        let activityNames = defaults.stringArray(forKey: FocusGateExtensionConstants.ACTIVE_ACTIVITIES_KEY) ?? []
        defaults.set(
            activityNames.filter { !$0.hasPrefix(prefix) },
            forKey: FocusGateExtensionConstants.ACTIVE_ACTIVITIES_KEY
        )
    }
}
