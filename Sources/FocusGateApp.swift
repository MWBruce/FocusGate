import AppModules
import SwiftUI

@main
struct FocusGateApp: App {
    @State private var errors = ErrorPresenter()
    @State private var loading = AppLoadingModel(loadingMessages: FocusGateConstants.Loading.RENDERED_PHASES)
    @State private var store = FocusGateStore()

    var body: some Scene {
        WindowGroup {
            AppLoadingContainer(
                model: loading,
                operation: { try store.restore() }
            ) {
                if let schedules = store.schedules {
                    FocusGateRootView(schedules: schedules)
                        .appConfig(AppConfig(appName: FocusGateConstants.App.APP_NAME))
                        .errorPresenter()
                        .environment(errors)
                }
            }
            .theme(.monochrome)
        }
    }
}
