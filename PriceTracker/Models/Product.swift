import Foundation

/// 제품 카테고리 열거형
enum ProductCategory: String, Codable, CaseIterable, Identifiable {
    case electronics = "전자제품"
    case fashion = "패션"
    case food = "식품"
    case beauty = "뷰티"
    case home = "홈/리빙"
    case sports = "스포츠"
    case books = "도서"
    case toys = "완구"
    case other = "기타"

    var id: String { rawValue }

    /// 카테고리별 SF Symbol 아이콘
    var iconName: String {
        switch self {
        case .electronics: return "desktopcomputer"
        case .fashion: return "tshirt"
        case .food: return "cart"
        case .beauty: return "sparkles"
        case .home: return "house"
        case .sports: return "figure.run"
        case .books: return "book"
        case .toys: return "gamecontroller"
        case .other: return "tag"
        }
    }
}

/// 특정 시점의 가격 기록
struct PriceRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let price: Double
    let date: Date

    init(id: UUID = UUID(), price: Double, date: Date = Date()) {
        self.id = id
        self.price = price
        self.date = date
    }
}

/// 가격 알림 설정
struct PriceAlert: Codable, Equatable {
    var isEnabled: Bool
    var targetPrice: Double
    var alertOnAnyDrop: Bool

    init(isEnabled: Bool = false, targetPrice: Double = 0, alertOnAnyDrop: Bool = true) {
        self.isEnabled = isEnabled
        self.targetPrice = targetPrice
        self.alertOnAnyDrop = alertOnAnyDrop
    }
}

/// 추적 대상 제품 모델
struct Product: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var url: String
    var category: ProductCategory
    var priceHistory: [PriceRecord]
    var alert: PriceAlert
    var imageURL: String?
    let createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        url: String,
        category: ProductCategory,
        priceHistory: [PriceRecord] = [],
        alert: PriceAlert = PriceAlert(),
        imageURL: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.url = url
        self.category = category
        self.priceHistory = priceHistory
        self.alert = alert
        self.imageURL = imageURL
        self.createdAt = createdAt
    }

    /// 현재(최신) 가격
    var currentPrice: Double? {
        priceHistory.last?.price
    }

    /// 직전 가격
    var previousPrice: Double? {
        guard priceHistory.count >= 2 else { return nil }
        return priceHistory[priceHistory.count - 2].price
    }

    /// 가격 변동률 (%)
    var priceChangePercent: Double? {
        guard let current = currentPrice, let previous = previousPrice, previous > 0 else {
            return nil
        }
        return ((current - previous) / previous) * 100
    }

    /// 최저가
    var lowestPrice: Double? {
        priceHistory.map(\.price).min()
    }

    /// 최고가
    var highestPrice: Double? {
        priceHistory.map(\.price).max()
    }
}
