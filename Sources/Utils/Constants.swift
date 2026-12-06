import AppModules

enum FocusGateConstants {
    enum App {
        static let APP_NAME = "FocusGate"
    }

    enum Loading {
        static let RENDERED_PHASES = [
            "Starting FocusGate",
            "Restoring your schedules",
            "Preparing your focus space"
        ]
    }

    enum Storage {
        static let APP_GROUP_SUITE = FocusGateExtensionConstants.APP_GROUP_SUITE
        static let PERSISTENCE_STORE = UserDefaultsPersistenceStore(suiteName: APP_GROUP_SUITE)
        static let SCHEDULES_KEY = "focusgate.schedules.v1"
        static let SETTINGS_KEY = "focusgate.settings.v1"
        static let ONBOARDING_KEY = "focusgate.onboarding.completed"
        static let SELECTIONS_KEY = FocusGateExtensionConstants.SELECTIONS_KEY
        static let SCHEDULE_OPTIONS_KEY = FocusGateExtensionConstants.OPTIONS_KEY
        static let LOCATION_REGIONS_KEY = FocusGateExtensionConstants.LOCATION_REGIONS_KEY
        static let ACTIVE_UNTIL_KEY = "focusgate.sessions.active-until.v1"
        static let METRICS_KEY = "focusgate.metrics.events.v1"
    }

    enum Dashboard {
        static let RENDERED_HEADLINE = "Make space for focus"
        static let RENDERED_INTRODUCTION = "Your plans are ready when you are."
        static let RENDERED_STATUS_HEADER = "Schedule status"
        static let RENDERED_NO_ACTIVE_SCHEDULE = "No schedule is active right now."
        static let RENDERED_ACTIVE_SCHEDULE_FORMAT = "Current schedule: %@"
        static let RENDERED_PLANS_HEADER = "Enabled schedules"
        static let RENDERED_CREATE_SESSION = "Create session"
        static let RENDERED_EMPTY_PLANS = "Add a schedule to plan focused time."
        static let RENDERED_MANAGE_SCHEDULES = "Manage schedules"
    }

    enum Sessions {
        static let RENDERED_ENABLED_HEADER = "Enabled schedules"
        static let RENDERED_DISABLED_HEADER = "Disabled schedules"
        static let RENDERED_EMPTY_ENABLED = "No schedules are enabled."
        static let RENDERED_EMPTY_DISABLED = "No disabled schedules."
        static let RENDERED_CREATE_SESSION = "Create session"
        static let RENDERED_ACTIVE_STATUS = "Active"
        static let RENDERED_INACTIVE_STATUS = "Inactive"
        static let RENDERED_SELECT_APPS_FIRST = "Select apps before enabling this schedule."
        static let RENDERED_SCREEN_TIME_REQUIRED = "Allow Screen Time access before enabling this schedule."
        static let RENDERED_ACTIVE_UNTIL_FORMAT = "Session active until %@"
        static let RENDERED_ERROR_FORMAT = "Could not update this schedule: %@"
    }

    enum Schedules {
        static let RENDERED_WEEKDAY_FOCUS_TITLE = "Weekday focus"
        static let RENDERED_POMODORO_TITLE = "Pomodoro"
        static let RENDERED_QUICK_BLOCK_TITLE = "Quick block"
        static let RENDERED_DAILY_LIMIT_TITLE = "Daily app limit"
        static let RENDERED_NEW = "New schedule"
        static let RENDERED_EDIT = "Edit schedule"
        static let RENDERED_NAME = "Name"
        static let RENDERED_TYPE = "Type"
        static let RENDERED_RECURRING = "Recurring"
        static let RENDERED_ONE_TIME = "One time"
        static let RENDERED_POMODORO = "Pomodoro"
        static let RENDERED_QUICK_BLOCK = "Quick block"
        static let RENDERED_DAILY_LIMIT = "Daily app limit"
        static let RENDERED_ENABLED = "Enabled"
        static let RENDERED_APPS_HEADER = "Apps and websites"
        static let RENDERED_SELECT_APPS = "Choose apps and categories"
        static let RENDERED_NO_SELECTION = "No apps or websites selected."
        static let RENDERED_SELECTION_COUNT_FORMAT = "%d apps, categories, and websites selected"
        static let RENDERED_REQUEST_SCREEN_TIME = "Request Screen Time access"
        static let RENDERED_SCREEN_TIME_REQUIRED = "Allow Screen Time access before enabling this schedule."
        static let RENDERED_WEEKDAYS = "Days"
        static let RENDERED_START = "Start"
        static let RENDERED_END = "End"
        static let RENDERED_FOCUS_MINUTES = "Focus minutes"
        static let RENDERED_BREAK_MINUTES = "Break minutes"
        static let RENDERED_CYCLES = "Cycles"
        static let RENDERED_DURATION = "Duration in minutes"
        static let RENDERED_MAXIMUM_PER_DAY = "Maximum minutes per day"
        static let RENDERED_LOCATION_TRIGGER = "Pause when I leave a place"
        static let RENDERED_LOCATION_DETAIL = "Leaving this 200 m area pauses the block for 10 minutes."
        static let RENDERED_SET_LOCATION = "Use current location"
        static let RENDERED_LOCATION_READY = "Location trigger is ready."
        static let RENDERED_LOCATION_REQUIRED = "Set a location before enabling this trigger."
        static let RENDERED_LOCATION_PERMISSION = "Allow location while using FocusGate"
        static let RENDERED_NOTIFY_ON_START = "Notify when the schedule starts"
        static let RENDERED_NOTIFY_ON_END = "Notify when the schedule ends"
        static let RENDERED_NOTIFICATIONS_HEADER = "Notifications"
        static let RENDERED_SAVE = "Save"
        static let RENDERED_CANCEL = "Cancel"
        static let RENDERED_DEFAULT_NAME = "Focus plan"
        static let RENDERED_INVALID_NAME = "Enter a name for this schedule."
        static let RENDERED_INVALID_RULE = "Check the schedule settings and try again."
        static let RENDERED_SAVED_ON_DEVICE = "Schedules saved on this device."
        static let RENDERED_ROLLBACK_ERROR_FORMAT = "Could not save schedule: %@. Could not restore the previous settings: %@."
        static let ACCESSIBILITY_ADD_BUTTON = "focusgate.schedule.add"
        static let ACCESSIBILITY_NAME_FIELD = "focusgate.schedule.name"
        static let LOCATION_RADIUS_METERS = 200.0
        static let LOCATION_ACCESS_MINUTES = 10
        static let DEFAULT_SCHEDULES: [AppSchedule] = [
            AppSchedule(
                title: RENDERED_WEEKDAY_FOCUS_TITLE,
                isEnabled: false,
                rule: .recurring(
                    weekdays: [.monday, .tuesday, .wednesday, .thursday, .friday],
                    start: ScheduleTime(hour: 9, minute: 0),
                    end: ScheduleTime(hour: 11, minute: 0)
                )
            ),
            AppSchedule(
                title: RENDERED_POMODORO_TITLE,
                isEnabled: false,
                rule: .pomodoro(workMinutes: 25, breakMinutes: 5, cycles: 4)
            ),
            AppSchedule(
                title: RENDERED_QUICK_BLOCK_TITLE,
                isEnabled: false,
                rule: .quickBlock(durationMinutes: 30)
            ),
            AppSchedule(
                title: RENDERED_DAILY_LIMIT_TITLE,
                isEnabled: false,
                rule: .maximumAppUse(maximumMinutesPerDay: 60)
            )
        ]
    }

    enum Settings {
        static let RENDERED_TITLE = "Settings"
        static let RENDERED_PREFERENCES = "Personalise"
        static let RENDERED_PERMISSIONS = "Permissions"
        static let RENDERED_SCREEN_TIME = "Screen Time"
        static let RENDERED_SCREEN_TIME_APPROVED = "Screen Time access is approved."
        static let RENDERED_SCREEN_TIME_NOT_APPROVED = "Screen Time access is needed to enforce schedules."
        static let RENDERED_SCREEN_TIME_DENIED = "Screen Time access was not approved."
        static let RENDERED_NOTIFICATIONS = "Notifications"
        static let RENDERED_NOTIFICATIONS_ALLOWED = "Notifications are allowed."
        static let RENDERED_NOTIFICATIONS_DISABLED = "Notifications are not enabled."
        static let RENDERED_NOTIFICATIONS_DENIED = "Notifications are denied."
        static let RENDERED_LOCATION = "Location"
        static let RENDERED_LOCATION_NOT_REQUESTED = "Location is only requested when you set a location trigger."
        static let RENDERED_LOCATION_ALLOWED = "Location access is available."
        static let RENDERED_LOCATION_DENIED = "Location access is denied or restricted."
        static let RENDERED_ERROR_FORMAT = "Could not complete this action: %@"
        static let RENDERED_CLEAR_DATA_ERROR = "Could not clear local data: %@"
    }

    enum Reports {
        static let RENDERED_TITLE = "Screen Time"
        static let RENDERED_DETAIL = "Choose a day to review your device activity."
        static let RENDERED_SELECTED_DAY = "Selected day"
        static let RENDERED_USAGE_HEADER = "Daily usage"
        static let RENDERED_PERMISSION_TITLE = "Screen Time access needed"
        static let RENDERED_PERMISSION_DETAIL = "Allow Screen Time access in Settings to view your activity."
        static let RENDERED_EMPTY = "No Screen Time activity for this date."
        static let RENDERED_REFRESH = "Refresh report"
        static let RENDERED_REQUEST_ACCESS = "Request Screen Time access"
        static let RENDERED_ERROR_FORMAT = "Could not load Screen Time activity: %@"
    }

    enum Notifications {
        static let RENDERED_REQUEST_PERMISSION = "Allow notifications"
        static let RENDERED_SESSION_STARTED_TITLE = "Focus session started"
        static let RENDERED_SESSION_STARTED_BODY = "Your selected apps are now in a focus session."
        static let RENDERED_SESSION_ENDED_TITLE = "Focus session ended"
        static let RENDERED_SESSION_ENDED_BODY = "Your focus session is complete."
        static let RENDERED_ERROR_FORMAT = "Notification error: %@"
        static let SESSION_ID_PREFIX = "focusgate.session"
    }

    enum Metrics {
        static let APP_OPENED = "app.opened"
        static let SCHEDULE_SAVED = "schedule.saved"
        static let SESSION_STARTED = "session.started"
        static let SESSION_COMPLETED = "session.completed"
        static let EVENT_ACTION = "action"
        static let EVENT_ENABLED = "enabled"
        static let EVENT_KIND = "kind"
        static let RENDERED_SETTINGS_HEADER = "On-device activity"
        static let RENDERED_EVENT_COUNT_FORMAT = "%d activity events stored on this device"
        static let RENDERED_ERROR_TITLE = "Could not save on-device activity"
    }

    enum Onboarding {
        static let COMPLETION_KEY = "focusgate.onboarding.completed"
        static let PLAN_STEP_ID = "focusgate.onboarding.plan"
        static let SCREENTIME_STEP_ID = "focusgate.onboarding.screentime"
        static let LOCATION_STEP_ID = "focusgate.onboarding.location"
        static let NOTIFICATIONS_STEP_ID = "focusgate.onboarding.notifications"
        static let RENDERED_PLAN_TITLE = "Start with a focus plan"
        static let RENDERED_PLAN_DETAIL = "Create a schedule for the time you want to protect."
        static let RENDERED_SCREENTIME_TITLE = "Choose what to manage"
        static let RENDERED_SCREENTIME_DETAIL = "Screen Time lets FocusGate manage the apps and categories you select."
        static let RENDERED_LOCATION_TITLE = "Use location only if helpful"
        static let RENDERED_LOCATION_DETAIL = "Location triggers are optional and are only requested when you set one up."
        static let RENDERED_NOTIFICATIONS_TITLE = "Choose session notifications"
        static let RENDERED_NOTIFICATIONS_DETAIL = "Allow optional reminders for the start and end of focus sessions."
        static let SCREENTIME_SYMBOL = "hourglass"
        static let LOCATION_SYMBOL = "location.circle"
        static let NOTIFICATIONS_SYMBOL = "bell.badge"
        static let STEPS = [
            AppOnboardingStep(id: PLAN_STEP_ID, title: RENDERED_PLAN_TITLE, detail: RENDERED_PLAN_DETAIL, systemImage: "calendar"),
            AppOnboardingStep(id: SCREENTIME_STEP_ID, title: RENDERED_SCREENTIME_TITLE, detail: RENDERED_SCREENTIME_DETAIL, systemImage: SCREENTIME_SYMBOL),
            AppOnboardingStep(id: LOCATION_STEP_ID, title: RENDERED_LOCATION_TITLE, detail: RENDERED_LOCATION_DETAIL, systemImage: LOCATION_SYMBOL),
            AppOnboardingStep(id: NOTIFICATIONS_STEP_ID, title: RENDERED_NOTIFICATIONS_TITLE, detail: RENDERED_NOTIFICATIONS_DETAIL, systemImage: NOTIFICATIONS_SYMBOL)
        ]
    }

    enum Tabs {
        static let FOCUS_ID = "focus"
        static let FOCUS_SYMBOL = "house.fill"
        static let RENDERED_FOCUS_TITLE = "Home"

        static let SESSIONS_ID = "sessions"
        static let SESSIONS_SYMBOL = "timer"
        static let RENDERED_SESSIONS_TITLE = "Sessions"

        static let INSIGHTS_ID = "insights"
        static let INSIGHTS_SYMBOL = "chart.bar.xaxis"
        static let RENDERED_INSIGHTS_TITLE = "Reports"

        static let SETTINGS_ID = "settings"
        static let SETTINGS_SYMBOL = "gearshape"
        static let RENDERED_SETTINGS_TITLE = "Settings"
    }

    enum Placeholders {
        static let RENDERED_FOCUS = "Your focus plans will appear here."
        static let RENDERED_SESSIONS = "Your sessions will appear here."
        static let RENDERED_INSIGHTS = "Your reports will appear here."
        static let RENDERED_SETTINGS = "Your settings will appear here."
    }
}
