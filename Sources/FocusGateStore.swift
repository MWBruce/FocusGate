import AppModules
import FamilyControls
import Foundation
import Observation

@Observable
@MainActor
final class FocusGateStore {
    private let persistence: any PersistenceStore
    private let legacyPersistence = UserDefaultsPersistenceStore()
    private let storageKey: String
    private let defaults: [AppSchedule]

    private(set) var schedules: AppSchedulesModel?
    private(set) var selections: [String: FamilyActivitySelection] = [:]
    private(set) var scheduleOptions: [String: FocusGateScheduleOptions] = [:]
    private(set) var locationRegions: [String: AppLocationRegion] = [:]
    private(set) var activeUntil: [String: Date] = [:]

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
        let savedInSharedSuite = try persistence.load([AppSchedule].self, forKey: storageKey)
        let savedInStandardDefaults: [AppSchedule]?
        if savedInSharedSuite == nil {
            savedInStandardDefaults = try legacyPersistence.load([AppSchedule].self, forKey: storageKey)
        } else {
            savedInStandardDefaults = nil
        }

        let restored = savedInSharedSuite ?? savedInStandardDefaults
        let schedules = restored ?? defaults
        guard schedules.allSatisfy({ $0.rule.isValid }) else {
            throw AppScheduleError.invalidRule
        }

        if savedInSharedSuite == nil {
            try persistence.save(schedules, forKey: storageKey)
            if savedInStandardDefaults != nil {
                try legacyPersistence.removeValue(forKey: storageKey)
            }
        }

        let selections = try persistence.load(
            [String: FamilyActivitySelection].self,
            forKey: FocusGateConstants.Storage.SELECTIONS_KEY
        ) ?? [:]
        let options = try persistence.load(
            [String: FocusGateScheduleOptions].self,
            forKey: FocusGateConstants.Storage.SCHEDULE_OPTIONS_KEY
        ) ?? [:]
        let regions = try persistence.load(
            [String: AppLocationRegion].self,
            forKey: FocusGateConstants.Storage.LOCATION_REGIONS_KEY
        ) ?? [:]
        let activeUntil = try persistence.load(
            [String: Date].self,
            forKey: FocusGateConstants.Storage.ACTIVE_UNTIL_KEY
        ) ?? [:]

        self.selections = selections
        scheduleOptions = options
        locationRegions = regions
        self.activeUntil = activeUntil
        self.schedules = AppSchedulesModel(
            schedules: schedules,
            persistence: persistence,
            storageKey: storageKey
        )
    }

    func selection(for scheduleID: UUID) -> FamilyActivitySelection {
        selections[scheduleID.uuidString] ?? FamilyActivitySelection()
    }

    func options(for scheduleID: UUID) -> FocusGateScheduleOptions {
        scheduleOptions[scheduleID.uuidString] ?? FocusGateScheduleOptions()
    }

    func locationRegion(for scheduleID: UUID) -> AppLocationRegion? {
        locationRegions[scheduleID.uuidString]
    }

    func update(
        _ schedule: AppSchedule,
        selection: FamilyActivitySelection,
        options: FocusGateScheduleOptions,
        locationRegion: AppLocationRegion?
    ) throws {
        guard let schedules else { throw FocusGateStoreError.schedulesUnavailable }
        try schedules.upsert(schedule)
        try verifyScheduleSave(schedules)

        var updatedSelections = self.selections
        updatedSelections[schedule.id.uuidString] = selection
        var updatedOptions = scheduleOptions
        updatedOptions[schedule.id.uuidString] = options
        var updatedRegions = locationRegions
        updatedRegions[schedule.id.uuidString] = locationRegion

        try persistence.save(updatedSelections, forKey: FocusGateConstants.Storage.SELECTIONS_KEY)
        try persistence.save(updatedOptions, forKey: FocusGateConstants.Storage.SCHEDULE_OPTIONS_KEY)
        try persistence.save(updatedRegions, forKey: FocusGateConstants.Storage.LOCATION_REGIONS_KEY)

        self.selections = updatedSelections
        scheduleOptions = updatedOptions
        locationRegions = updatedRegions
    }

    func setEnabled(_ enabled: Bool, for scheduleID: UUID) throws {
        guard let schedules else { throw FocusGateStoreError.schedulesUnavailable }
        schedules.setEnabled(enabled, for: scheduleID)
        try verifyScheduleSave(schedules)
    }

    func remove(_ scheduleID: UUID) throws {
        guard let schedules else { throw FocusGateStoreError.schedulesUnavailable }
        schedules.remove(scheduleID)
        try verifyScheduleSave(schedules)

        var updatedSelections = selections
        updatedSelections[scheduleID.uuidString] = nil
        var updatedOptions = scheduleOptions
        updatedOptions[scheduleID.uuidString] = nil
        var updatedRegions = locationRegions
        updatedRegions[scheduleID.uuidString] = nil
        var updatedActiveUntil = activeUntil
        updatedActiveUntil[scheduleID.uuidString] = nil

        try persistence.save(updatedSelections, forKey: FocusGateConstants.Storage.SELECTIONS_KEY)
        try persistence.save(updatedOptions, forKey: FocusGateConstants.Storage.SCHEDULE_OPTIONS_KEY)
        try persistence.save(updatedRegions, forKey: FocusGateConstants.Storage.LOCATION_REGIONS_KEY)
        try persistence.save(updatedActiveUntil, forKey: FocusGateConstants.Storage.ACTIVE_UNTIL_KEY)

        selections = updatedSelections
        scheduleOptions = updatedOptions
        locationRegions = updatedRegions
        activeUntil = updatedActiveUntil
    }

    func setSession(until: Date?, for scheduleID: UUID) throws {
        var updatedActiveUntil = activeUntil
        updatedActiveUntil[scheduleID.uuidString] = until
        try persistence.save(updatedActiveUntil, forKey: FocusGateConstants.Storage.ACTIVE_UNTIL_KEY)
        activeUntil = updatedActiveUntil
    }

    func clearLocalData() throws {
        guard let schedules else { throw FocusGateStoreError.schedulesUnavailable }
        try schedules.replaceAll(with: [])
        try verifyScheduleSave(schedules)

        try persistence.removeValue(forKey: FocusGateConstants.Storage.SELECTIONS_KEY)
        try persistence.removeValue(forKey: FocusGateConstants.Storage.SCHEDULE_OPTIONS_KEY)
        try persistence.removeValue(forKey: FocusGateConstants.Storage.LOCATION_REGIONS_KEY)
        try persistence.removeValue(forKey: FocusGateConstants.Storage.ACTIVE_UNTIL_KEY)
        try persistence.removeValue(forKey: FocusGateConstants.Storage.SETTINGS_KEY)
        try persistence.removeValue(forKey: FocusGateConstants.Storage.ONBOARDING_KEY)

        selections = [:]
        scheduleOptions = [:]
        locationRegions = [:]
        activeUntil = [:]
    }

    private func verifyScheduleSave(_ schedules: AppSchedulesModel) throws {
        guard schedules.statusMessage == FocusGateConstants.Schedules.RENDERED_SAVED_ON_DEVICE else {
            throw FocusGateStoreError.scheduleSaveFailed(schedules.statusMessage)
        }
    }
}

enum FocusGateStoreError: LocalizedError {
    case schedulesUnavailable
    case scheduleSaveFailed(String)

    var errorDescription: String? {
        switch self {
        case .schedulesUnavailable:
            "Schedules have not been restored."
        case let .scheduleSaveFailed(message):
            message
        }
    }
}
