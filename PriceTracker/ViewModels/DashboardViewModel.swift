import Foundation
import Combine

/// 대시보드 뷰 모델 — 제품 목록 필터링 및 정렬 담당
@MainActor
final class DashboardViewModel: ObservableObject {
    /// 검색 키워드
    @Published var searchText: String = ""
    /// 선택된 카테고리 필터 (nil이면 전체)
    @Published var selectedCategory: ProductCategory?
    /// 정렬 기준
    @Published var sortOption: SortOption = .newest

    enum SortOption: String, CaseIterable, Identifiable {
        case newest = "최신순"
        case priceHigh = "가격 높은순"
        case priceLow = "가격 낮은순"
        case biggestDrop = "최대 하락순"

        var id: String { rawValue }
    }

    /// 필터 및 정렬 적용된 제품 목록 반환
    func filteredProducts(from products: [Product]) -> [Product] {
        var result = products

        // 카테고리 필터
        if let category = selectedCategory {
            result = result.filter { $0.category == category }
        }

        // 검색 필터
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText)
            }
        }

        // 정렬
        switch sortOption {
        case .newest:
            result.sort { $0.createdAt > $1.createdAt }
        case .priceHigh:
            result.sort { ($0.currentPrice ?? 0) > ($1.currentPrice ?? 0) }
        case .priceLow:
            result.sort { ($0.currentPrice ?? 0) < ($1.currentPrice ?? 0) }
        case .biggestDrop:
            result.sort { ($0.priceChangePercent ?? 0) < ($1.priceChangePercent ?? 0) }
        }

        return result
    }
}
