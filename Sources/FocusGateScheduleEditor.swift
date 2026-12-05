import AppModules
import SwiftUI

private enum FocusGateScheduleType: String, CaseIterable, Identifiable {
    case recurring
    case oneTime
    case pomodoro
    case quickBlock
    case dailyLimit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recurring: FocusGateConstants.Schedules.RENDERED_RECURRING
        case .oneTime: FocusGateConstants.Schedules.RENDERED_ONE_TIME
        case .pomodoro: FocusGateConstants.Schedules.RENDERED_POMODORO
        case .quickBlock: FocusGateConstants.Schedules.RENDERED_QUICK_BLOCK
        case .dailyLimit: FocusGateConstants.Schedules.RENDERED_DAILY_LIMIT
        }
    }
}

@MainActor
struct FocusGateScheduleEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var type: FocusGateScheduleType
    @State private var isEnabled: Bool
    @State private var weekdays: Set<ScheduleWeekday>
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var selectedDate: AppCalendarModel
    @State private var workMinutes: Int
    @State private var breakMinutes: Int
    @State private var cycles: Int
    @State private var durationMinutes: Int
    @State private var maximumMinutes: Int
    @State private var validationMessage: String?
    private let scheduleID: UUID
    private let isEditing: Bool
    private let schedules: AppSchedulesModel
    private let calendar: Calendar

    init(schedule: AppSchedule?, schedules: AppSchedulesModel, calendar: Calendar = .current) {
        self.schedules = schedules
        self.calendar = calendar
        scheduleID = schedule?.id ?? UUID()
        isEditing = schedule != nil

        var type = FocusGateScheduleType.recurring
        var weekdays = Set([ScheduleWeekday.monday, .tuesday, .wednesday, .thursday, .friday])
        var startTime = Self.time(hour: 9, minute: 0, calendar: calendar)
        var endTime = Self.time(hour: 10, minute: 0, calendar: calendar)
        var selectedDate: Date?
        var workMinutes = 25
        var breakMinutes = 5
        var cycles = 4
        var durationMinutes = 30
        var maximumMinutes = 60

        switch schedule?.rule {
        case let .recurring(days, start, end):
            weekdays = days
            startTime = Self.time(hour: start.hour, minute: start.minute, calendar: calendar)
            endTime = Self.time(hour: end.hour, minute: end.minute, calendar: calendar)
        case let .oneTime(start, end):
            type = .oneTime
            selectedDate = start
            startTime = start
            endTime = end
        case let .pomodoro(work, pause, count):
            type = .pomodoro
            workMinutes = work
            breakMinutes = pause
            cycles = count
        case let .quickBlock(duration):
            type = .quickBlock
            durationMinutes = duration
        case let .maximumAppUse(maximum):
            type = .dailyLimit
            maximumMinutes = maximum
        case nil:
            break
        }

        _title = State(initialValue: schedule?.title ?? FocusGateConstants.Schedules.RENDERED_DEFAULT_NAME)
        _type = State(initialValue: type)
        _isEnabled = State(initialValue: schedule?.isEnabled ?? true)
        _weekdays = State(initialValue: weekdays)
        _startTime = State(initialValue: startTime)
        _endTime = State(initialValue: endTime)
        _selectedDate = State(initialValue: AppCalendarModel(calendar: calendar, selectedDate: selectedDate))
        _workMinutes = State(initialValue: workMinutes)
        _breakMinutes = State(initialValue: breakMinutes)
        _cycles = State(initialValue: cycles)
        _durationMinutes = State(initialValue: durationMinutes)
        _maximumMinutes = State(initialValue: maximumMinutes)
    }

    var body: some View {
        Form {
            Section {
                TextField(FocusGateConstants.Schedules.RENDERED_NAME, text: $title)
                    .accessibilityIdentifier(FocusGateConstants.Schedules.ACCESSIBILITY_NAME_FIELD)
                Picker(FocusGateConstants.Schedules.RENDERED_TYPE, selection: $type) {
                    ForEach(FocusGateScheduleType.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                Toggle(FocusGateConstants.Schedules.RENDERED_ENABLED, isOn: $isEnabled)
            }

            ruleFields

            if let validationMessage {
                Text(validationMessage)
                    .foregroundStyle(.red)
            }
        }
        .navigationTitle(isEditing ? FocusGateConstants.Schedules.RENDERED_EDIT : FocusGateConstants.Schedules.RENDERED_NEW)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(FocusGateConstants.Schedules.RENDERED_CANCEL) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(FocusGateConstants.Schedules.RENDERED_SAVE, action: save)
            }
        }
    }

    @ViewBuilder
    private var ruleFields: some View {
        switch type {
        case .recurring:
            Section(FocusGateConstants.Schedules.RENDERED_WEEKDAYS) {
                weekdayPicker
                DatePicker(FocusGateConstants.Schedules.RENDERED_START, selection: $startTime, displayedComponents: .hourAndMinute)
                DatePicker(FocusGateConstants.Schedules.RENDERED_END, selection: $endTime, displayedComponents: .hourAndMinute)
            }
        case .oneTime:
            Section(FocusGateConstants.Schedules.RENDERED_ONE_TIME) {
                AppCalendarView(model: selectedDate)
                DatePicker(FocusGateConstants.Schedules.RENDERED_START, selection: $startTime, displayedComponents: .hourAndMinute)
                DatePicker(FocusGateConstants.Schedules.RENDERED_END, selection: $endTime, displayedComponents: .hourAndMinute)
            }
        case .pomodoro:
            Section(FocusGateConstants.Schedules.RENDERED_POMODORO) {
                Stepper("\(FocusGateConstants.Schedules.RENDERED_FOCUS_MINUTES): \(workMinutes)", value: $workMinutes, in: 1...120)
                Stepper("\(FocusGateConstants.Schedules.RENDERED_BREAK_MINUTES): \(breakMinutes)", value: $breakMinutes, in: 1...60)
                Stepper("\(FocusGateConstants.Schedules.RENDERED_CYCLES): \(cycles)", value: $cycles, in: 1...12)
            }
        case .quickBlock:
            Section(FocusGateConstants.Schedules.RENDERED_QUICK_BLOCK) {
                Stepper("\(FocusGateConstants.Schedules.RENDERED_DURATION): \(durationMinutes)", value: $durationMinutes, in: 1...480)
            }
        case .dailyLimit:
            Section(FocusGateConstants.Schedules.RENDERED_DAILY_LIMIT) {
                Stepper("\(FocusGateConstants.Schedules.RENDERED_MAXIMUM_PER_DAY): \(maximumMinutes)", value: $maximumMinutes, in: 1...1440)
            }
        }
    }

    private var weekdayPicker: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7)) {
            ForEach(ScheduleWeekday.allCases) { weekday in
                Button {
                    if weekdays.contains(weekday) {
                        weekdays.remove(weekday)
                    } else {
                        weekdays.insert(weekday)
                    }
                } label: {
                    Text(String(weekday.symbol.prefix(1)))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(weekdays.contains(weekday) ? Color.accentColor.opacity(0.2) : .clear, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(weekday.symbol)
                .accessibilityAddTraits(weekdays.contains(weekday) ? .isSelected : [])
            }
        }
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            validationMessage = FocusGateConstants.Schedules.RENDERED_INVALID_NAME
            return
        }

        let rule: AppScheduleRule
        switch type {
        case .recurring:
            rule = .recurring(
                weekdays: weekdays,
                start: scheduleTime(startTime),
                end: scheduleTime(endTime)
            )
        case .oneTime:
            let day = selectedDate.selectedDate ?? calendar.startOfDay(for: .now)
            let start = combine(day, with: startTime)
            var end = combine(day, with: endTime)
            if end <= start, let nextDay = calendar.date(byAdding: .day, value: 1, to: end) {
                end = nextDay
            }
            rule = .oneTime(start: start, end: end)
        case .pomodoro:
            rule = .pomodoro(workMinutes: workMinutes, breakMinutes: breakMinutes, cycles: cycles)
        case .quickBlock:
            rule = .quickBlock(durationMinutes: durationMinutes)
        case .dailyLimit:
            rule = .maximumAppUse(maximumMinutesPerDay: maximumMinutes)
        }

        guard rule.isValid else {
            validationMessage = FocusGateConstants.Schedules.RENDERED_INVALID_RULE
            return
        }

        do {
            try schedules.upsert(
                AppSchedule(
                    id: scheduleID,
                    title: trimmedTitle,
                    isEnabled: isEnabled,
                    rule: rule
                )
            )
            dismiss()
        } catch {
            validationMessage = error.localizedDescription
        }
    }

    private func scheduleTime(_ date: Date) -> ScheduleTime {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return ScheduleTime(hour: components.hour ?? 0, minute: components.minute ?? 0)
    }

    private func combine(_ day: Date, with time: Date) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
        components.hour = timeComponents.hour
        components.minute = timeComponents.minute
        return calendar.date(from: components) ?? day
    }

    private static func time(hour: Int, minute: Int, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now
    }
}
