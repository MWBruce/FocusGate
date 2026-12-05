import AppModules
import DeviceActivity
import ExtensionKit
import Foundation
import SwiftUI

@main
struct FocusGateDeviceActivityReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        FocusGateDailyUsageScene()
    }
}

private struct FocusGateDailyUsageScene: DeviceActivityReportScene {
    let context = DeviceActivityReport.Context(rawValue: FocusGateExtensionConstants.REPORT_CONTEXT)
    let title = FocusGateExtensionConstants.REPORT_TITLE

    func makeConfiguration(
        representing results: DeviceActivityResults<DeviceActivityData>
    ) async -> FocusGateUsageSummary {
        var totalDuration: TimeInterval = 0
        for await device in results {
            for await segment in device.activitySegments {
                totalDuration += segment.totalActivityDuration
            }
        }
        return FocusGateUsageSummary(totalDuration: totalDuration)
    }

    var content: (FocusGateUsageSummary) -> some View {
        { summary in FocusGateUsageSummaryView(summary: summary) }
    }
}

private struct FocusGateUsageSummary {
    let totalDuration: TimeInterval
}

private struct FocusGateUsageSummaryView: View {
    @Environment(\.colorScheme) private var colorScheme
    let summary: FocusGateUsageSummary

    var body: some View {
        if summary.totalDuration == 0 {
            ContentUnavailableView {
                Label(
                    FocusGateExtensionConstants.RENDERED_REPORT_EMPTY_TITLE,
                    systemImage: "chart.bar"
                )
                .foregroundStyle(reportForeground)
            } description: {
                Text(FocusGateExtensionConstants.RENDERED_REPORT_EMPTY_DETAIL)
                    .foregroundStyle(reportForeground)
            }
        } else {
            let totalMinutes = Int(summary.totalDuration / 60)
            LabeledContent {
                Text(String(
                    format: FocusGateExtensionConstants.RENDERED_REPORT_DURATION_FORMAT,
                    totalMinutes / 60,
                    totalMinutes % 60
                ))
                .font(.title3.weight(.semibold))
                .foregroundStyle(reportForeground)
            } label: {
                Text(FocusGateExtensionConstants.RENDERED_REPORT_TOTAL)
                    .font(.body)
                    .foregroundStyle(reportForeground)
            }
            .padding(.horizontal)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var reportForeground: Color {
        let appearance = UserDefaults(suiteName: FocusGateExtensionConstants.APP_GROUP_SUITE)?
            .string(forKey: FocusGateExtensionConstants.REPORT_APPEARANCE_KEY)
            .flatMap(AppAppearance.init(rawValue:)) ?? .dark
        switch appearance {
        case .light:
            return Color.black
        case .dark:
            return Color.white
        case .system:
            return colorScheme == .dark ? Color.white : Color.black
        }
    }
}
