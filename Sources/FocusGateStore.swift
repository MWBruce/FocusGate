import AppModules
import Foundation
import Observation

@Observable
@MainActor
final class FocusGateStore {
    private let persistence: any PersistenceStore
    private let storageKey: String
    private let defaults: [AppSchedule]

    private(set) var schedules: AppSchedulesModel?

    init(
        persistence: any PersistenceStore = FocusGateConstants.Storage.PERSISTENCE_STORE,
        storageKey: String = FocusGateConstants.Storage.SCHEDULES_KEY,
        defaults: [AppSchedule] = FocusGateConstants.Schedules.DEFAULT_SCHEDULES
    ) {
        self.persistence = persistence
        self.storageKey = storageKey
        self.defaults = defaults
    }

    func restore() throws {
        let restored = try persistence.load([AppSchedule].self, forKey: storageKey)
        let schedules = restored ?? defaults
        guard schedules.allSatisfy({ $0.rule.isValid }) else {
            throw AppScheduleError.invalidRule
        }

        if restored == nil {
            try persistence.save(schedules, forKey: storageKey)
        }

        self.schedules = AppSchedulesModel(
            schedules: schedules,
            persistence: persistence,
            storageKey: storageKey
        )
    }
}
