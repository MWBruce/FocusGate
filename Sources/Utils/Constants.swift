import AppModules

enum FocusGateConstants {
    enum App {
        static let APP_NAME = "FocusGate"
    }

    enum Storage {
        static let PERSISTENCE_STORE = UserDefaultsPersistenceStore()
        static let SCHEDULES_KEY = "focusgate.schedules.v1"
    }

    enum Schedules {
        static let RENDERED_WEEKDAY_FOCUS_TITLE = "Weekday focus"
        static let RENDERED_POMODORO_TITLE = "Pomodoro"
        static let RENDERED_QUICK_BLOCK_TITLE = "Quick block"
        static let RENDERED_DAILY_LIMIT_TITLE = "Daily app limit"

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
