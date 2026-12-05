import AppModules
import SwiftUI

@main
struct FocusGateApp: App {
    @State private var errors = ErrorPresenter()
    @State private var schedules: AppSchedulesModel

    var body: some Scene {
        WindowGroup {
            TabShell(tabs: [
                AppTab(
                    FocusGateConstants.Tabs.FOCUS_ID,
                    title: FocusGateConstants.Tabs.RENDERED_FOCUS_TITLE,
                    systemImage: FocusGateConstants.Tabs.FOCUS_SYMBOL
                ) {
                    Text(FocusGateConstants.Placeholders.RENDERED_FOCUS)
                },
                AppTab(
                    FocusGateConstants.Tabs.SESSIONS_ID,
                    title: FocusGateConstants.Tabs.RENDERED_SESSIONS_TITLE,
                    systemImage: FocusGateConstants.Tabs.SESSIONS_SYMBOL
                ) {
                    AppSchedulesView(model: schedules)
                },
                AppTab(
                    FocusGateConstants.Tabs.INSIGHTS_ID,
                    title: FocusGateConstants.Tabs.RENDERED_INSIGHTS_TITLE,
                    systemImage: FocusGateConstants.Tabs.INSIGHTS_SYMBOL
                ) {
                    Text(FocusGateConstants.Placeholders.RENDERED_INSIGHTS)
                },
                AppTab(
                    FocusGateConstants.Tabs.SETTINGS_ID,
                    title: FocusGateConstants.Tabs.RENDERED_SETTINGS_TITLE,
                    systemImage: FocusGateConstants.Tabs.SETTINGS_SYMBOL
                ) {
                    Text(FocusGateConstants.Placeholders.RENDERED_SETTINGS)
                }
            ])
            .appConfig(AppConfig(appName: FocusGateConstants.App.APP_NAME))
            .errorPresenter()
            .environment(errors)
            .theme(.monochrome)
        }
    }

    init() {
        _schedules = State(initialValue: AppSchedulesModel(
            schedules: FocusGateConstants.Schedules.DEFAULT_SCHEDULES,
            persistence: FocusGateConstants.Storage.PERSISTENCE_STORE,
            storageKey: FocusGateConstants.Storage.SCHEDULES_KEY
        ))
    }
}
