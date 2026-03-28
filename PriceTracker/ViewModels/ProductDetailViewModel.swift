import Foundation

/// 제품 상세 뷰 모델 — 가격 기록 차트 및 통계 담당
@MainActor
final class ProductDetailViewModel: ObservableObject {
    @Published var product: Product
    @Published var newPriceText: String = ""
    @Published var showAddPrice: Bool = false

    /// 차트에 표시할 기간 필터
    @Published var chartPeriod: ChartPeriod = .all

    enum ChartPeriod: String, CaseIterable, Identifiable {
        case week = "1주"
        case month = "1개월"
        case threeMonths = "3개월"
        case all = "전체"

        var id: String { rawValue }

        /// 필터 시작 날짜 계산
        var startDate: Date? {
            let calendar = Calendar.current
            switch self {
            case .week: return calendar.date(byAdding: .day, value: -7, to: Date())
            case .month: return calendar.date(byAdding: .month, value: -1, to: Date())
            case .threeMonths: return calendar.date(byAdding: .month, value: -3, to: Date())
            case .all: return nil
            }
        }
    }

    init(product: Product) {
        self.product = product
    }

    /// 선택된 기간에 해당하는 가격 기록
    var filteredPriceHistory: [PriceRecord] {
        guard let startDate = chartPeriod.startDate else {
            return product.priceHistory
        }
        return product.priceHistory.filter { $0.date >= startDate }
    }

    /// 새 가격 추가
    func addNewPrice(store: ProductStore) {
        guard let price = Double(newPriceText), price > 0 else { return }
        store.addPriceRecord(productId: product.id, price: price)
        // 스토어에서 업데이트된 제품 가져오기
        if let updated = store.products.first(where: { $0.id == product.id }) {
            product = updated
        }
        newPriceText = ""
        showAddPrice = false
    }

    /// 가격 통계 요약
    var priceSummary: PriceSummary {
        PriceSummary(
            current: product.currentPrice,
            lowest: product.lowestPrice,
            highest: product.highestPrice,
            average: product.priceHistory.isEmpty ? nil :
                product.priceHistory.map(\.price).reduce(0, +) / Double(product.priceHistory.count),
            changePercent: product.priceChangePercent,
            recordCount: product.priceHistory.count
        )
    }

    struct PriceSummary {
        let current: Double?
        let lowest: Double?
        let highest: Double?
        let average: Double?
        let changePercent: Double?
        let recordCount: Int
    }
}
