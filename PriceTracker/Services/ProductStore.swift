import Foundation
import Combine
import os

/// 제품 데이터 영속화 및 관리 서비스
@MainActor
final class ProductStore: ObservableObject {
    private static let logger = Logger(
        subsystem: "com.teamentangle.pricetracker",
        category: "ProductStore"
    )

    /// 추적 중인 제품 목록
    @Published var products: [Product] = []
    /// 앱 설정
    @Published var settings: AppSettings = AppSettings()

    private let productsKey = "tracked_products"
    private let settingsKey = "app_settings"
    private let defaults = UserDefaults.standard
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        loadProducts()
        loadSettings()
    }

    // MARK: - 제품 CRUD

    /// 새 제품 추가 (무료 사용자 제한 확인 포함)
    @discardableResult
    func addProduct(_ product: Product) -> Bool {
        guard canAddProduct else { return false }
        products.append(product)
        saveProducts()
        return true
    }

    /// 제품 업데이트
    func updateProduct(_ product: Product) {
        guard let index = products.firstIndex(where: { $0.id == product.id }) else { return }
        products[index] = product
        saveProducts()
    }

    /// 제품 삭제
    func deleteProduct(at offsets: IndexSet) {
        products.remove(atOffsets: offsets)
        saveProducts()
    }

    /// ID로 제품 삭제
    func deleteProduct(id: UUID) {
        products.removeAll { $0.id == id }
        saveProducts()
    }

    /// 전체 제품 삭제 및 저장
    func removeAllProducts() {
        products.removeAll()
        saveProducts()
    }

    /// 제품에 가격 기록 추가
    func addPriceRecord(productId: UUID, price: Double) {
        guard let index = products.firstIndex(where: { $0.id == productId }) else { return }
        let record = PriceRecord(price: price)
        products[index].priceHistory.append(record)
        saveProducts()
    }

    /// 추가 가능 여부 (프리미엄 또는 제한 미달)
    var canAddProduct: Bool {
        settings.isPremium || products.count < AppSettings.freeProductLimit
    }

    /// 남은 무료 슬롯 수
    var remainingFreeSlots: Int {
        max(0, AppSettings.freeProductLimit - products.count)
    }

    // MARK: - 설정

    /// 프리미엄 토글
    func togglePremium() {
        settings.isPremium.toggle()
        if settings.isPremium {
            settings.checkIntervalHours = AppSettings.premiumCheckIntervalHours
        } else {
            settings.checkIntervalHours = AppSettings.freeCheckIntervalHours
        }
        saveSettings()
    }

    /// 알림 토글
    func toggleNotifications() {
        settings.notificationsEnabled.toggle()
        saveSettings()
    }

    /// 설정 저장
    func saveSettings() {
        do {
            let data = try encoder.encode(settings)
            defaults.set(data, forKey: settingsKey)
        } catch {
            Self.logger.error("설정 인코딩 실패: \(error.localizedDescription)")
        }
    }

    // MARK: - 영속화

    private func saveProducts() {
        do {
            let data = try encoder.encode(products)
            defaults.set(data, forKey: productsKey)
        } catch {
            Self.logger.error("제품 인코딩 실패: \(error.localizedDescription)")
        }
    }

    private func loadProducts() {
        guard let data = defaults.data(forKey: productsKey) else { return }
        do {
            products = try decoder.decode([Product].self, from: data)
        } catch {
            Self.logger.error("제품 디코딩 실패: \(error.localizedDescription)")
        }
    }

    private func loadSettings() {
        guard let data = defaults.data(forKey: settingsKey) else { return }
        do {
            settings = try decoder.decode(AppSettings.self, from: data)
        } catch {
            Self.logger.error("설정 디코딩 실패: \(error.localizedDescription)")
        }
    }

    // MARK: - 데모 데이터

    /// 데모용 샘플 데이터 생성
    func loadSampleData() {
        guard products.isEmpty else { return }

        let calendar = Calendar.current
        let now = Date()

        /// 가격 기록 생성 헬퍼
        func makePriceHistory(basePrice: Double, variance: Double, count: Int) -> [PriceRecord] {
            (0..<count).map { dayOffset in
                let date = calendar.date(byAdding: .day, value: -(count - 1 - dayOffset), to: now) ?? now
                let fluctuation = Double.random(in: -variance...variance)
                let price = max(basePrice * 0.7, basePrice + fluctuation)
                return PriceRecord(price: round(price * 100) / 100, date: date)
            }
        }

        let sampleProducts: [Product] = [
            Product(
                name: "맥북 프로 14인치 M4",
                url: "https://www.apple.com/kr/shop/buy-mac/macbook-pro",
                category: .electronics,
                priceHistory: makePriceHistory(basePrice: 2390000, variance: 150000, count: 30)
            ),
            Product(
                name: "나이키 에어맥스 97",
                url: "https://www.nike.com/kr/t/air-max-97",
                category: .fashion,
                priceHistory: makePriceHistory(basePrice: 179000, variance: 20000, count: 20)
            ),
            Product(
                name: "다이슨 에어랩",
                url: "https://www.dyson.co.kr/airwrap",
                category: .beauty,
                priceHistory: makePriceHistory(basePrice: 699000, variance: 50000, count: 25)
            ),
        ]

        products = sampleProducts
        saveProducts()
    }
}
