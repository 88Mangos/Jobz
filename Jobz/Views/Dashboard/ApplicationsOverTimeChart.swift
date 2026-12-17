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
    var relativeUnit: RelativeDateUnit = .month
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
    let metricsService = MetricsService()
    
    @State private var timeData: [MetricsService.TimeSeriesDataPoint] = []
    
    @State private var dateFilter = ChartDateFilter()
    
    @State private var showApplications: Bool = true
    @State private var showInterviews: Bool = true
    @State private var showOAs: Bool = true
    
    @State private var hoveredDate: Date?
    
    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            // Left Controls Section
            VStack(alignment: .leading, spacing: 16) {
                Text("Metrics Over Time")
                    .font(.headline)
                
                let data = hoveredDate.flatMap { date in timeData.first(where: { Calendar.current.isDate($0.weekStart, equalTo: date, toGranularity: .weekOfYear) }) }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(hoveredDate?.formatted(date: .abbreviated, time: .omitted) ?? "Hover for week")
                        .font(.caption.bold())
                        .foregroundColor(hoveredDate == nil ? .secondary : .primary)
                    
                    HStack(spacing: 4) {
                        Text("Applications:").foregroundColor(.blue)
                        Text("\(data?.applications ?? 0)").foregroundColor(.blue)
                    }
                    .font(.caption)
                    .opacity(showApplications ? 1.0 : 0.3)
                    
                    HStack(spacing: 4) {
                        Text("OAs:").foregroundColor(.purple)
                        Text("\(data?.oas ?? 0)").foregroundColor(.purple)
                    }
                    .font(.caption)
                    .opacity(showOAs ? 1.0 : 0.3)
                    
                    HStack(spacing: 4) {
                        Text("Interviews:").foregroundColor(.orange)
                        Text("\(data?.interviews ?? 0)").foregroundColor(.orange)
                    }
                    .font(.caption)
                    .opacity(showInterviews ? 1.0 : 0.3)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(6)
                
                Divider()
                
                // Date Filter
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

                        switch dateFilter.mode {
                        case .relative:
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Last")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                HStack(spacing: 6) {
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
                                    .frame(maxWidth: .infinity)
                                }
                            }
                        case .dateRange:
                            VStack(alignment: .leading, spacing: 4) {
                                DatePicker("From", selection: $dateFilter.startDate, displayedComponents: .date)
                                    .labelsHidden()
                                Text("to")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                DatePicker("To", selection: $dateFilter.endDate, displayedComponents: .date)
                                    .labelsHidden()
                            }
                        }
                        
                        Button("Reset") {
                            dateFilter.isEnabled = false
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.blue)
                        .padding(.top, 4)
                    }
                }
                
                Divider()
                
                // Legend / Toggles
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $showApplications) {
                        HStack {
                            Circle().fill(Color.blue).frame(width: 8, height: 8)
                            Text("Applications").font(.subheadline)
                        }
                    }
                    .toggleStyle(.checkbox)
                    
                    Toggle(isOn: $showOAs) {
                        HStack {
                            Circle().fill(Color.purple).frame(width: 8, height: 8)
                            Text("OAs").font(.subheadline)
                        }
                    }
                    .toggleStyle(.checkbox)
                    
                    Toggle(isOn: $showInterviews) {
                        HStack {
                            Circle().fill(Color.orange).frame(width: 8, height: 8)
                            Text("Interviews").font(.subheadline)
                        }
                    }
                    .toggleStyle(.checkbox)
                }
                
                Spacer()
            }
            .frame(width: 190)
            
            // Chart Section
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
                    .foregroundStyle(LinearGradient(colors: [Color.blue.opacity(showApplications ? 0.2 : 0.05), Color.clear], startPoint: .top, endPoint: .bottom))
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
                    .foregroundStyle(LinearGradient(colors: [Color.purple.opacity(showOAs ? 0.2 : 0.05), Color.clear], startPoint: .top, endPoint: .bottom))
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
                    .foregroundStyle(LinearGradient(colors: [Color.orange.opacity(showInterviews ? 0.2 : 0.05), Color.clear], startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.monotone)
                }
                
                if let hoveredDate = hoveredDate {
                    RuleMark(x: .value("Hover", hoveredDate, unit: .weekOfYear))
                        .foregroundStyle(Color.gray.opacity(0.5))
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                        .foregroundStyle(Color.gray.opacity(0.25))
                    AxisTick()
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                        .font(.caption2)
                }
            }
            .chartXSelection(value: $hoveredDate)
            .frame(minHeight: 280) // Maximally tall
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
        .shadow(radius: 2)
        .onChange(of: dateFilter) { _ in loadData() }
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
