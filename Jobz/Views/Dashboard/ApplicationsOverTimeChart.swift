import SwiftUI
import Charts

enum ChartDateFilterMode: String, CaseIterable, Identifiable {
    case relative = "Relative"
    case dateRange = "Date Range"

    var id: String { rawValue }
}

enum RelativeDateUnit: String, CaseIterable, Identifiable {
    case day = "day"
    case week = "week"
    case month = "month"
    case year = "year"

    var id: String { rawValue }

    var calendarComponent: Calendar.Component {
        switch self {
        case .day: return .day
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }

    func label(for count: Int) -> String {
        count == 1 ? rawValue : "\(rawValue)s"
    }
}

struct ChartDateFilter: Equatable {
    var isEnabled: Bool = false
    var mode: ChartDateFilterMode = .relative
    var relativeCount: Int = 1
    var relativeUnit: RelativeDateUnit = .year
    var startDate: Date = Calendar.current.date(byAdding: .month, value: -6, to: Date()) ?? Date()
    var endDate: Date = Date()

    func effectiveRange(relativeTo now: Date = Date(), calendar: Calendar = .current) -> (start: Date?, end: Date?) {
        guard isEnabled else {
            return (nil, nil)
        }
        switch mode {
        case .relative:
            let clampedCount = max(1, relativeCount)
            let start = calendar.date(byAdding: relativeUnit.calendarComponent, value: -clampedCount, to: now) ?? now
            return (start, now)
        case .dateRange:
            return (startDate, endDate)
        }
    }
}

struct ApplicationsOverTimeChart: View {
    var records: [ApplicationStatusRecord] = []
    let metricsService = MetricsService()
    private let weeklyGoal: Int = 15
    
    @State private var timeData: [MetricsService.TimeSeriesDataPoint] = []
    
    @State private var dateFilter = ChartDateFilter()
    
    @State private var showApplications: Bool = true
    @State private var showInterviews: Bool = true
    @State private var showOAs: Bool = true
    
    @State private var hoveredDate: Date?

    private var currentWeekCount: Int {
        let calendar = Calendar.current
        let now = Date()
        return records.compactMap { $0.appliedAt }.filter { date in
            calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear)
        }.count
    }

    private var weeklyGoalProgress: Double {
        guard weeklyGoal > 0 else { return 0 }
        return min(Double(currentWeekCount) / Double(weeklyGoal), 1.0)
    }

    private var weeklyGoalPercentage: Int {
        guard weeklyGoal > 0 else { return 0 }
        return Int((Double(currentWeekCount) / Double(weeklyGoal)) * 100)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Metrics Over Time")
                .font(.headline)

            ApplicationsTimeSeriesChart(
                timeData: timeData,
                showApplications: showApplications,
                showOAs: showOAs,
                showInterviews: showInterviews,
                hoveredDate: $hoveredDate
            )

            ApplicationsOverTimeControls(
                timeData: timeData,
                hoveredDate: hoveredDate,
                showApplications: $showApplications,
                showOAs: $showOAs,
                showInterviews: $showInterviews,
                currentWeekCount: currentWeekCount,
                weeklyGoal: weeklyGoal,
                weeklyGoalProgress: weeklyGoalProgress,
                weeklyGoalPercentage: weeklyGoalPercentage,
                dateFilter: $dateFilter
            )
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
        .shadow(radius: 2)
        .onChange(of: dateFilter) { loadData() }
        .onAppear { loadData() }
    }
    
    private func loadData() {
        do {
            let range = dateFilter.effectiveRange()
            let rawData = try metricsService.fetchTimeSeriesData(startDate: range.start, endDate: range.end)
            
            if let firstDate = rawData.first?.weekStart, let lastDate = rawData.last?.weekStart {
                var filledData: [MetricsService.TimeSeriesDataPoint] = []
                var currentDate = firstDate
                var dataIndex = 0
                
                while currentDate <= lastDate {
                    if dataIndex < rawData.count, Calendar.current.isDate(rawData[dataIndex].weekStart, equalTo: currentDate, toGranularity: .weekOfYear) {
                        filledData.append(rawData[dataIndex])
                        dataIndex += 1
                    } else {
                        filledData.append(MetricsService.TimeSeriesDataPoint(weekStart: currentDate, applications: 0, interviews: 0, oas: 0))
                    }
                    currentDate = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: currentDate)!
                }
                timeData = filledData
            } else {
                timeData = rawData
            }
        } catch {
            print("Failed to load time series data: \(error)")
        }
    }
}

/// Line and area chart for weekly application activity.
///
/// Selection is passed back to the parent so the controls can describe the
/// week currently under the pointer.
private struct ApplicationsTimeSeriesChart: View {
    let timeData: [MetricsService.TimeSeriesDataPoint]
    let showApplications: Bool
    let showOAs: Bool
    let showInterviews: Bool
    @Binding var hoveredDate: Date?

    var body: some View {
        Chart {
            ForEach(timeData, id: \.weekStart) { item in
                LineMark(
                    x: .value("Date", item.weekStart, unit: .weekOfYear),
                    y: .value("Count", item.applications),
                    series: .value("Metric", "Applications")
                )
                .foregroundStyle(Color.blue.opacity(showApplications ? 1.0 : 0.2))
                .interpolationMethod(.monotone)

                AreaMark(
                    x: .value("Date", item.weekStart, unit: .weekOfYear),
                    yStart: .value("Count", 0),
                    yEnd: .value("Count", item.applications),
                    series: .value("Metric", "Applications")
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.blue.opacity(showApplications ? 0.2 : 0.05), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.monotone)
            }

            ForEach(timeData, id: \.weekStart) { item in
                LineMark(
                    x: .value("Date", item.weekStart, unit: .weekOfYear),
                    y: .value("Count", item.oas),
                    series: .value("Metric", "OAs")
                )
                .foregroundStyle(Color.purple.opacity(showOAs ? 1.0 : 0.2))
                .interpolationMethod(.monotone)

                AreaMark(
                    x: .value("Date", item.weekStart, unit: .weekOfYear),
                    yStart: .value("Count", 0),
                    yEnd: .value("Count", item.oas),
                    series: .value("Metric", "OAs")
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.purple.opacity(showOAs ? 0.2 : 0.05), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.monotone)
            }

            ForEach(timeData, id: \.weekStart) { item in
                LineMark(
                    x: .value("Date", item.weekStart, unit: .weekOfYear),
                    y: .value("Count", item.interviews),
                    series: .value("Metric", "Interviews")
                )
                .foregroundStyle(Color.orange.opacity(showInterviews ? 1.0 : 0.2))
                .interpolationMethod(.monotone)

                AreaMark(
                    x: .value("Date", item.weekStart, unit: .weekOfYear),
                    yStart: .value("Count", 0),
                    yEnd: .value("Count", item.interviews),
                    series: .value("Metric", "Interviews")
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.orange.opacity(showInterviews ? 0.2 : 0.05), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.monotone)
            }

            if let hoveredDate {
                RuleMark(x: .value("Hover", hoveredDate, unit: .weekOfYear))
                    .foregroundStyle(Color.gray.opacity(0.5))
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                    .foregroundStyle(Color.gray.opacity(0.25))
                AxisTick()
                AxisValueLabel(format: .dateTime.month(.abbreviated))
                    .font(.caption2)
            }
        }
        .chartXSelection(value: $hoveredDate)
        .frame(minHeight: 280)
    }
}

/// Horizontal collection of controls and statistics shown below the chart.
///
/// This view only arranges the groups. Each group has its own component below
/// so its content can be changed without navigating one large HStack.
private struct ApplicationsOverTimeControls: View {
    let timeData: [MetricsService.TimeSeriesDataPoint]
    let hoveredDate: Date?
    @Binding var showApplications: Bool
    @Binding var showOAs: Bool
    @Binding var showInterviews: Bool
    let currentWeekCount: Int
    let weeklyGoal: Int
    let weeklyGoalProgress: Double
    let weeklyGoalPercentage: Int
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
                showApplications: showApplications,
                showOAs: showOAs,
                showInterviews: showInterviews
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
                progress: weeklyGoalProgress,
                percentage: weeklyGoalPercentage
            )

            Divider()

            ChartDateFilterControls(dateFilter: $dateFilter)

            Spacer()
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Statistics for the week currently selected by hovering over the chart.
private struct HoveredWeekSummary: View {
    let hoveredDate: Date?
    let data: MetricsService.TimeSeriesDataPoint?
    let showApplications: Bool
    let showOAs: Bool
    let showInterviews: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(hoveredDate?.formatted(date: .abbreviated, time: .omitted) ?? "Hover for week")
                .font(.caption.bold())
                .foregroundColor(hoveredDate == nil ? .secondary : .primary)

            metricRow("Applications", count: data?.applications ?? 0, color: .blue)
                .opacity(showApplications ? 1.0 : 0.3)
            metricRow("OAs", count: data?.oas ?? 0, color: .purple)
                .opacity(showOAs ? 1.0 : 0.3)
            metricRow("Interviews", count: data?.interviews ?? 0, color: .orange)
                .opacity(showInterviews ? 1.0 : 0.3)
        }
        .padding(8)
        .frame(minWidth: 135, alignment: .leading)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(6)
    }

    private func metricRow(_ label: String, count: Int, color: Color) -> some View {
        HStack(spacing: 4) {
            Text("\(label):")
            Text("\(count)")
                .monospacedDigit()
        }
        .font(.caption)
        .foregroundColor(color)
    }
}

/// Checkboxes that control the emphasis of each metric in the chart.
private struct MetricVisibilityControls: View {
    @Binding var showApplications: Bool
    @Binding var showOAs: Bool
    @Binding var showInterviews: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            metricToggle("Applications", color: .blue, isOn: $showApplications)
            metricToggle("OAs", color: .purple, isOn: $showOAs)
            metricToggle("Interviews", color: .orange, isOn: $showInterviews)
        }
    }

    private func metricToggle(
        _ label: String,
        color: Color,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            HStack {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                Text(label)
                    .font(.subheadline)
            }
        }
        .toggleStyle(.checkbox)
    }
}

/// Progress toward the configured weekly application goal.
private struct WeeklyApplicationGoal: View {
    let currentWeekCount: Int
    let weeklyGoal: Int
    let progress: Double
    let percentage: Int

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

/// Controls for limiting chart data to a relative or explicit date range.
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

                switch dateFilter.mode {
                case .relative:
                    relativeDateControls
                case .dateRange:
                    dateRangeControls
                }

                Button("Reset") {
                    dateFilter.isEnabled = false
                }
                .buttonStyle(.plain)
                .foregroundColor(.blue)
            }
        }
    }

    private var relativeDateControls: some View {
        HStack(spacing: 6) {
            Text("Last")
                .font(.caption)
                .foregroundColor(.secondary)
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
    }

    private var dateRangeControls: some View {
        HStack(spacing: 6) {
            DatePicker("From", selection: $dateFilter.startDate, displayedComponents: .date)
                .labelsHidden()
            Text("to")
                .font(.caption)
                .foregroundColor(.secondary)
            DatePicker("To", selection: $dateFilter.endDate, displayedComponents: .date)
                .labelsHidden()
        }
    }
}
