import SwiftUI
import Charts

enum ChartDateFilterMode: String, CaseIterable, Identifiable {
    case relative = "Relative"
    case dateRange = "Date Range"

    var id: String { rawValue }
}

enum RelativeDateUnit: String, CaseIterable, Identifiable {
    case day, week, month, year

    var id: String { rawValue }

    var calendarComponent: Calendar.Component {
        switch self {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        }
    }

    func label(for count: Int) -> String {
        count == 1 ? rawValue : "\(rawValue)s"
    }
}

struct ChartDateFilter: Equatable {
    var isEnabled = false
    var mode: ChartDateFilterMode = .relative
    var relativeCount = 1
    var relativeUnit: RelativeDateUnit = .year
    var startDate = Calendar.current.date(byAdding: .month, value: -6, to: Date()) ?? Date()
    var endDate = Date()

    func effectiveRange(
        relativeTo now: Date = Date(),
        calendar: Calendar = .current
    ) -> (start: Date?, end: Date?) {
        guard isEnabled else { return (nil, nil) }

        switch mode {
        case .relative:
            let start = calendar.date(
                byAdding: relativeUnit.calendarComponent,
                value: -max(1, relativeCount),
                to: now
            ) ?? now
            return (start, now)
        case .dateRange:
            return (startDate, endDate)
        }
    }
}

struct ApplicationsOverTimeChart: View {
    var records: [ApplicationStatusRecord] = []

    @State private var timeData: [MetricsService.TimeSeriesDataPoint] = []
    @State private var dateFilter = ChartDateFilter()
    @State private var showApplications = true
    @State private var showInterviews = true
    @State private var showOAs = true
    @State private var hoveredDate: Date?

    private let metricsService = MetricsService()
    private let weeklyGoal = 15

    private var currentWeekCount: Int {
        records.compactMap(\.appliedAt).count {
            Calendar.current.isDate($0, equalTo: Date(), toGranularity: .weekOfYear)
        }
    }

    private var weeklyGoalProgress: Double {
        min(Double(currentWeekCount) / Double(weeklyGoal), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Metrics Over Time")
                .font(.headline)

            ApplicationsTimeSeriesChart(
                timeData: timeData,
                visibility: metricVisibility,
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
                dateFilter: $dateFilter
            )
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
        .shadow(radius: 2)
        .onChange(of: dateFilter) { loadData() }
        .onAppear(perform: loadData)
    }

    private var metricVisibility: [TimeSeriesMetric: Bool] {
        [
            .applications: showApplications,
            .onlineAssessments: showOAs,
            .interviews: showInterviews
        ]
    }

    private func loadData() {
        do {
            let range = dateFilter.effectiveRange()
            let data = try metricsService.fetchTimeSeriesData(
                startDate: range.start,
                endDate: range.end
            )
            timeData = data.fillingMissingWeeks()
        } catch {
            print("Failed to load time series data: \(error)")
        }
    }
}

enum TimeSeriesMetric: String, CaseIterable, Identifiable {
    case applications = "Applications"
    case onlineAssessments = "OAs"
    case interviews = "Interviews"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .applications: .blue
        case .onlineAssessments: .purple
        case .interviews: .orange
        }
    }

    func value(in dataPoint: MetricsService.TimeSeriesDataPoint) -> Int {
        switch self {
        case .applications: dataPoint.applications
        case .onlineAssessments: dataPoint.oas
        case .interviews: dataPoint.interviews
        }
    }
}

private struct ApplicationsTimeSeriesChart: View {
    let timeData: [MetricsService.TimeSeriesDataPoint]
    let visibility: [TimeSeriesMetric: Bool]
    @Binding var hoveredDate: Date?

    var body: some View {
        Chart {
            ForEach(TimeSeriesMetric.allCases) { metric in
                ForEach(timeData, id: \.weekStart) { item in
                    let isVisible = visibility[metric, default: true]

                    LineMark(
                        x: .value("Date", item.weekStart, unit: .weekOfYear),
                        y: .value("Count", metric.value(in: item)),
                        series: .value("Metric", metric.rawValue)
                    )
                    .foregroundStyle(metric.color.opacity(isVisible ? 1 : 0.2))
                    .interpolationMethod(.monotone)

                    AreaMark(
                        x: .value("Date", item.weekStart, unit: .weekOfYear),
                        yStart: .value("Count", 0),
                        yEnd: .value("Count", metric.value(in: item)),
                        series: .value("Metric", metric.rawValue)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [metric.color.opacity(isVisible ? 0.2 : 0.05), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.monotone)
                }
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

private extension Array where Element == MetricsService.TimeSeriesDataPoint {
    func fillingMissingWeeks(calendar: Calendar = .current) -> Self {
        guard let firstDate = first?.weekStart, let lastDate = last?.weekStart else {
            return self
        }

        let dataByWeek = Dictionary(uniqueKeysWithValues: map {
            (calendar.dateInterval(of: .weekOfYear, for: $0.weekStart)?.start ?? $0.weekStart, $0)
        })
        var result: Self = []
        var date = firstDate

        while date <= lastDate {
            let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
            result.append(
                dataByWeek[weekStart]
                    ?? MetricsService.TimeSeriesDataPoint(
                        weekStart: date,
                        applications: 0,
                        interviews: 0,
                        oas: 0
                    )
            )
            guard let nextWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: date) else {
                break
            }
            date = nextWeek
        }
        return result
    }
}
