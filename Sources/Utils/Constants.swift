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
        static let PERSISTENCE_STORE = UserDefaultsPersistenceStore()
        static let SCHEDULES_KEY = "focusgate.schedules.v1"
    }

    enum Dashboard {
        static let RENDERED_HEADLINE = "Make space for focus"
        static let RENDERED_INTRODUCTION = "Your plans are ready when you are."
        static let RENDERED_STATUS_HEADER = "Schedule status"
        static let RENDERED_NO_ACTIVE_SCHEDULE = "No schedule is active right now."
        static let RENDERED_ACTIVE_SCHEDULE_FORMAT = "Current schedule: %@"
        static let RENDERED_PLANS_HEADER = "Enabled schedules"
        static let RENDERED_EMPTY_PLANS = "Add a schedule to plan focused time."
        static let RENDERED_MANAGE_SCHEDULES = "Manage schedules"
    }

    enum Sessions {
        static let RENDERED_ENABLED_HEADER = "Enabled schedules"
        static let RENDERED_DISABLED_HEADER = "Disabled schedules"
        static let RENDERED_EMPTY_ENABLED = "No schedules are enabled."
        static let RENDERED_EMPTY_DISABLED = "No disabled schedules."
        static let RENDERED_CREATE = "Create schedule"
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
        static let RENDERED_WEEKDAYS = "Days"
        static let RENDERED_START = "Start"
        static let RENDERED_END = "End"
        static let RENDERED_FOCUS_MINUTES = "Focus minutes"
        static let RENDERED_BREAK_MINUTES = "Break minutes"
        static let RENDERED_CYCLES = "Cycles"
        static let RENDERED_DURATION = "Duration in minutes"
        static let RENDERED_MAXIMUM_PER_DAY = "Maximum minutes per day"
        static let RENDERED_SAVE = "Save"
        static let RENDERED_CANCEL = "Cancel"
        static let RENDERED_DEFAULT_NAME = "Focus plan"
        static let RENDERED_INVALID_NAME = "Enter a name for this schedule."
        static let RENDERED_INVALID_RULE = "Check the schedule settings and try again."
        static let RENDERED_SAVED_ON_DEVICE = "Schedules saved on this device."
        static let ACCESSIBILITY_ADD_BUTTON = "focusgate.schedule.add"
        static let ACCESSIBILITY_NAME_FIELD = "focusgate.schedule.name"

        static let DEFAULT_SCHEDULES: [AppSchedule] = [
            AppSchedule(
                title: RENDERED_WEEKDAY_FOCUS_TITLE,
                rule: .recurring(
                    weekdays: [.monday, .tuesday, .wednesday, .thursday, .friday],
                    start: ScheduleTime(hour: 9, minute: 0),
                    end: ScheduleTime(hour: 11, minute: 0)
                )
            ),
            AppSchedule(
                title: RENDERED_POMODORO_TITLE,
                rule: .pomodoro(workMinutes: 25, breakMinutes: 5, cycles: 4)
            ),
            AppSchedule(
                title: RENDERED_QUICK_BLOCK_TITLE,
                isEnabled: false,
                rule: .quickBlock(durationMinutes: 30)
            ),
            AppSchedule(
                title: RENDERED_DAILY_LIMIT_TITLE,
                rule: .maximumAppUse(maximumMinutesPerDay: 60)
            )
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
