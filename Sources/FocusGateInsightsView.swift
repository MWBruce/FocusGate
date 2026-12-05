import AppModules
import DeviceActivity
import SwiftUI

@MainActor
struct FocusGateInsightsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var authorization = ScreenTimeAuthorizationModel()
    @State private var calendar: AppCalendarModel
    @State private var reportID = UUID()
    @State private var message: String?

    init(calendar: Calendar = .current) {
        _calendar = State(initialValue: AppCalendarModel(
            calendar: calendar,
            selectedDate: calendar.startOfDay(for: .now)
        ))
    }

    private var filter: DeviceActivityFilter {
        let day = calendar.selectedDate ?? .now
        let interval = Calendar.current.dateInterval(of: .day, for: day)
            ?? DateInterval(start: Calendar.current.startOfDay(for: day), duration: 86_400)
        return DeviceActivityFilter(
            segment: .hourly(during: interval),
            applications: [],
            categories: [],
            webDomains: []
        )
    }

    var body: some View {
        List {
            Section {
                Text(FocusGateConstants.Reports.RENDERED_DETAIL)
                    .foregroundStyle(.secondary)
            }

            Section(FocusGateConstants.Reports.RENDERED_SELECTED_DAY) {
                AppCalendarView(model: calendar)
            }

            if authorization.isApproved {
                Section {
                    ScreenTimeUsageReport(
                        context: DeviceActivityReport.Context(
                            rawValue: FocusGateExtensionConstants.REPORT_CONTEXT
                        ),
                        filter: filter
                    )
                    .id(reportID)
                    .frame(minHeight: 180)
                    .listRowInsets(EdgeInsets())
                } header: {
                    Text(FocusGateConstants.Reports.RENDERED_USAGE_HEADER)
                        .font(.headline)
                        .foregroundStyle(reportForeground)
                }

                Section {
                    Button(FocusGateConstants.Reports.RENDERED_REFRESH, systemImage: "arrow.clockwise") {
                        reportID = UUID()
                    }
                }
            } else {
                Section {
                    ContentUnavailableView(
                        FocusGateConstants.Reports.RENDERED_PERMISSION_TITLE,
                        systemImage: "hourglass",
                        description: Text(FocusGateConstants.Reports.RENDERED_PERMISSION_DETAIL)
                    )
                    Button(FocusGateConstants.Reports.RENDERED_REQUEST_ACCESS) {
                        Task {
                            do {
                                try await authorization.requestIndividualAuthorization()
                                message = nil
                            } catch {
                                message = String(
                                    format: FocusGateConstants.Reports.RENDERED_ERROR_FORMAT,
                                    error.localizedDescription
                                )
                            }
                        }
                    }
                }
            }

            if let message {
                Section { Text(message).foregroundStyle(.red) }
            }
        }
        .navigationTitle(FocusGateConstants.Reports.RENDERED_TITLE)
        .onAppear { authorization.refresh() }
        .onChange(of: calendar.selectedDate) { _, _ in reportID = UUID() }
    }

    private var reportForeground: Color {
        colorScheme == .light ? .black : .primary
    }
}
