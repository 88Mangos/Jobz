import SwiftUI
import Inject

struct DashboardView: View {
    @ObserveInjection var inject
    @State private var records: [ApplicationStatusRecord] = []
    @State private var journeyMetrics = ApplicationJourneyMetrics.empty
    private let metricsService = MetricsService()
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 20) {
                        ApplicationJourneySankeyChart(metrics: journeyMetrics)
                            .frame(minWidth: 650, maxWidth: .infinity)
                        WeeklyGoalDonutChart(records: records)
                            .frame(width: 320)
                    }

                    VStack(spacing: 20) {
                        ApplicationJourneySankeyChart(metrics: journeyMetrics)
                        WeeklyGoalDonutChart(records: records)
                    }
                }
                
                HStack {
                    ApplicationsOverTimeChart()
                        .frame(maxWidth: .infinity)
                    Spacer()
                }
            }
            .padding()
        }
        .onAppear {
            loadMetrics()
        }
        .enableInjection()
    }
    
    private func loadMetrics() {
        do {
            records = try metricsService.fetchAllStatusRecords()
            journeyMetrics = try metricsService.fetchApplicationJourneyMetrics()
        } catch {
            print("Failed to load metrics: \(error)")
        }
    }
}
