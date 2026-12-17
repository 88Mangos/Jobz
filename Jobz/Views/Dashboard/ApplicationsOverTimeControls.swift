import SwiftUI

struct ApplicationsOverTimeControls: View {
    let timeData: [MetricsService.TimeSeriesDataPoint]
    let hoveredDate: Date?
    @Binding var showApplications: Bool
    @Binding var showOAs: Bool
    @Binding var showInterviews: Bool
    let currentWeekCount: Int
    let weeklyGoal: Int
    let weeklyGoalProgress: Double
    @Binding var dateFilter: ChartDateFilter

    private var hoveredWeekData: MetricsService.TimeSeriesDataPoint? {
        guard let hoveredDate else { return nil }
        return timeData.first {
            Calendar.current.isDate(
                $0.weekStart,
                equalTo: hoveredDate,
                toGranularity: .weekOfYear
            )
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            HoveredWeekSummary(
                hoveredDate: hoveredDate,
                data: hoveredWeekData,
                visibility: [
                    .applications: showApplications,
                    .onlineAssessments: showOAs,
                    .interviews: showInterviews
                ]
            )

            Divider()

            MetricVisibilityControls(
                showApplications: $showApplications,
                showOAs: $showOAs,
                showInterviews: $showInterviews
            )

            Divider()

            WeeklyApplicationGoal(
                currentWeekCount: currentWeekCount,
                weeklyGoal: weeklyGoal,
                progress: weeklyGoalProgress
            )

            Divider()
            ChartDateFilterControls(dateFilter: $dateFilter)
            Spacer()
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct HoveredWeekSummary: View {
    let hoveredDate: Date?
    let data: MetricsService.TimeSeriesDataPoint?
    let visibility: [TimeSeriesMetric: Bool]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(hoveredDate?.formatted(date: .abbreviated, time: .omitted) ?? "Hover for week")
                .font(.caption.bold())
                .foregroundStyle(hoveredDate == nil ? .secondary : .primary)

            ForEach(TimeSeriesMetric.allCases) { metric in
                HStack(spacing: 4) {
                    Text("\(metric.rawValue):")
                    Text("\(data.map(metric.value) ?? 0)")
                        .monospacedDigit()
                }
                .font(.caption)
                .foregroundStyle(metric.color)
                .opacity(visibility[metric, default: true] ? 1 : 0.3)
            }
        }
        .padding(8)
        .frame(minWidth: 135, alignment: .leading)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(6)
    }
}

private struct MetricVisibilityControls: View {
    @Binding var showApplications: Bool
    @Binding var showOAs: Bool
    @Binding var showInterviews: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            metricToggle(.applications, isOn: $showApplications)
            metricToggle(.onlineAssessments, isOn: $showOAs)
            metricToggle(.interviews, isOn: $showInterviews)
        }
    }

    private func metricToggle(
        _ metric: TimeSeriesMetric,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            HStack {
                Circle()
                    .fill(metric.color)
                    .frame(width: 8, height: 8)
                Text(metric.rawValue)
                    .font(.subheadline)
            }
        }
        .toggleStyle(.checkbox)
    }
}

private struct WeeklyApplicationGoal: View {
    let currentWeekCount: Int
    let weeklyGoal: Int
    let progress: Double

    private var percentage: Int {
        guard weeklyGoal > 0 else { return 0 }
        return Int(Double(currentWeekCount) / Double(weeklyGoal) * 100)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("Within the last week...")
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("\(currentWeekCount)/\(weeklyGoal) (\(percentage)%)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color.secondary.opacity(0.2))
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color.green)
                        .frame(width: geometry.size.width * progress)
                }
            }
            .frame(height: 10)
            .animation(.easeInOut(duration: 0.25), value: progress)
        }
        .frame(minWidth: 170, maxWidth: 240, alignment: .leading)
    }
}

private struct ChartDateFilterControls: View {
    @Binding var dateFilter: ChartDateFilter

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Filter by Date", isOn: $dateFilter.isEnabled)
                .toggleStyle(.switch)

            if dateFilter.isEnabled {
                Picker("Filter Mode", selection: $dateFilter.mode) {
                    ForEach(ChartDateFilterMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .controlSize(.small)
                .frame(width: 160)

                filterValueControls

                Button("Reset") {
                    dateFilter.isEnabled = false
                }
                .buttonStyle(.plain)
                .foregroundStyle(.blue)
            }
        }
    }

    @ViewBuilder
    private var filterValueControls: some View {
        switch dateFilter.mode {
        case .relative:
            HStack(spacing: 6) {
                Text("Last")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("Count", selection: $dateFilter.relativeCount) {
                    ForEach(1...30, id: \.self) { count in
                        Text("\(count)").tag(count)
                    }
                }
                .labelsHidden()
                .frame(width: 60)

                Picker("Unit", selection: $dateFilter.relativeUnit) {
                    ForEach(RelativeDateUnit.allCases) { unit in
                        Text(unit.label(for: dateFilter.relativeCount)).tag(unit)
                    }
                }
                .labelsHidden()
                .frame(width: 90)
            }
        case .dateRange:
            HStack(spacing: 6) {
                DatePicker("From", selection: $dateFilter.startDate, displayedComponents: .date)
                    .labelsHidden()
                Text("to")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                DatePicker("To", selection: $dateFilter.endDate, displayedComponents: .date)
                    .labelsHidden()
            }
        }
    }
}
