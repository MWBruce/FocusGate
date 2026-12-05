import AppModules
import SwiftUI

private struct ScheduleEditorPresentation: Identifiable {
    let id = UUID()
    let schedule: AppSchedule?
}

struct FocusGateSessionsView: View {
    @State private var schedules: AppSchedulesModel
    @State private var editor: ScheduleEditorPresentation?

    init(schedules: AppSchedulesModel) {
        _schedules = State(initialValue: schedules)
    }

    private var enabledSchedules: [AppSchedule] {
        schedules.schedules.filter(\.isEnabled)
    }

    private var disabledSchedules: [AppSchedule] {
        schedules.schedules.filter { !$0.isEnabled }
    }

    var body: some View {
        List {
            Section {
                if enabledSchedules.isEmpty {
                    Text(FocusGateConstants.Sessions.RENDERED_EMPTY_ENABLED)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(enabledSchedules) { schedule in
                        scheduleRow(schedule)
                    }
                    .onDelete { delete($0, from: enabledSchedules) }
                }
            } header: {
                Text(FocusGateConstants.Sessions.RENDERED_ENABLED_HEADER)
            }

            Section {
                if disabledSchedules.isEmpty {
                    Text(FocusGateConstants.Sessions.RENDERED_EMPTY_DISABLED)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(disabledSchedules) { schedule in
                        scheduleRow(schedule)
                    }
                    .onDelete { delete($0, from: disabledSchedules) }
                }
            } header: {
                Text(FocusGateConstants.Sessions.RENDERED_DISABLED_HEADER)
            }

            if schedules.statusMessage != FocusGateConstants.Schedules.RENDERED_SAVED_ON_DEVICE {
                Section {
                    Label(schedules.statusMessage, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(FocusGateConstants.Tabs.RENDERED_SESSIONS_TITLE)
        .safeAreaInset(edge: .bottom) {
            Button(
                FocusGateConstants.Sessions.RENDERED_CREATE,
                systemImage: "plus"
            ) {
                editor = ScheduleEditorPresentation(schedule: nil)
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: .infinity)
            .padding()
            .accessibilityIdentifier(FocusGateConstants.Schedules.ACCESSIBILITY_ADD_BUTTON)
        }
        .sheet(item: $editor) { presentation in
            NavigationStack {
                FocusGateScheduleEditor(schedule: presentation.schedule, schedules: schedules)
            }
        }
    }

    private func scheduleRow(_ schedule: AppSchedule) -> some View {
        HStack(spacing: 16) {
            Button {
                editor = ScheduleEditorPresentation(schedule: schedule)
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    Label(schedule.title, systemImage: schedule.rule.kind.systemImage)
                        .font(.headline)
                    Text(schedule.rule.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Toggle(
                schedule.title,
                isOn: Binding(
                    get: { schedule.isEnabled },
                    set: { schedules.setEnabled($0, for: schedule.id) }
                )
            )
            .labelsHidden()
            .accessibilityIdentifier("focusgate.schedule.enabled.\(schedule.id.uuidString)")
        }
        .padding(.vertical, 5)
    }

    private func delete(_ offsets: IndexSet, from schedulesToDelete: [AppSchedule]) {
        for index in offsets {
            schedules.remove(schedulesToDelete[index].id)
        }
    }
}
