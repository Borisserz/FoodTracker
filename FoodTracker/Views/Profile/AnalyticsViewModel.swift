import Foundation
import SwiftData

@MainActor
@Observable
class AnalyticsViewModel {
    private let summaryRepository: SummaryRepositoryProtocol
    private var loadTask: Task<Void, Never>?

    var summaries: [DailySummary] = []
    private(set) var refreshRevision: Int = 0

    init(summaryRepository: SummaryRepositoryProtocol) {
        self.summaryRepository = summaryRepository
    }

    func loadData(for period: AnalyticsPeriod) {
        loadTask?.cancel()

        let endDate = Date()
        // Ensure we fetch at least 14 days for the heatmap, or up to 30 days for month period.
        let daysToFetch = max(period.daysCount, 14)
        let todayStart = Calendar.current.startOfDay(for: endDate)
        let startDate = Calendar.current.date(byAdding: .day, value: -daysToFetch, to: todayStart)
            ?? todayStart.addingTimeInterval(-Double(daysToFetch) * 86_400)

        loadTask = Task {
            do {
                guard let mainContext = summaryRepository.mainModelContainer?.mainContext else {
                    self.summaries = []
                    self.refreshRevision &+= 1
                    return
                }
                let ids = try await summaryRepository.fetchSummaryIDs(startDate: startDate, endDate: endDate)
                guard !Task.isCancelled else { return }
                self.summaries = ids.compactMap { mainContext.model(for: $0) as? DailySummary }
                self.refreshRevision &+= 1
            } catch is CancellationError {
                return
            } catch {
                #if DEBUG
                print("Failed to load analytics data: \(error)")
                #endif
            }
        }
    }
}
