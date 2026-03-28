// IntegrationTests.swift
// 통합 테스트 — ViewModel 간 데이터 흐름, Add → Store → Dashboard → Detail 파이프라인

import XCTest
@testable import PriceTracker

@MainActor
final class IntegrationTests: XCTestCase {

    private var store: ProductStore!

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "tracked_products")
        UserDefaults.standard.removeObject(forKey: "app_settings")
        store = ProductStore()
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "tracked_products")
        UserDefaults.standard.removeObject(forKey: "app_settings")
        store = nil
        super.tearDown()
    }

    private func addProduct(name: String, url: String = "https://test.com", price: String = "10000") {
        let vm = AddProductViewModel()
        vm.productName = name
        vm.productURL = url
        vm.initialPrice = price
        vm.selectedCategory = .electronics
        _ = vm.addProduct(to: store)
    }

    // MARK: - νₑ 정상 경로 (Happy Path) — 통합 흐름

    /// AddProductVM → Store → DashboardVM 전체 흐름
    func test_addProduct_appearsInDashboard() {
        // Arrange & Act
        addProduct(name: "아이패드", price: "599000")
        let dashboard = DashboardViewModel()

        // Assert
        let filtered = dashboard.filteredProducts(from: store.products)
        XCTAssertEqual(filtered.count, 1)
        XCTAssertEqual(filtered.first?.name, "아이패드")
        XCTAssertEqual(filtered.first?.currentPrice, 599000)
    }

    /// Add → Store → Detail → 가격 추가 → Store 반영
    func test_addProduct_thenAddPrice_storeUpdated() {
        // Arrange
        addProduct(name: "맥북", price: "2390000")
        let product = store.products.first!
        let detail = ProductDetailViewModel(product: product)

        // Act — 새 가격 추가
        detail.newPriceText = "2190000"
        detail.addNewPrice(store: store)

        // Assert — Store에 반영됨
        let updatedProduct = store.products.first!
        XCTAssertEqual(updatedProduct.priceHistory.count, 2)
        XCTAssertEqual(updatedProduct.currentPrice, 2190000)
    }

    /// Add → Alerts 필터링
    func test_addProducts_alertsFiltersCorrectly() {
        // Arrange
        addProduct(name: "제품A", price: "10000")
        addProduct(name: "제품B", price: "20000")

        // 제품A에만 알림 활성화
        var productA = store.products.first { $0.name == "제품A" }!
        let alerts = AlertsViewModel()
        alerts.toggleAlert(for: productA, store: store)

        // Act
        let productsWithAlerts = alerts.productsWithAlerts(from: store.products)

        // Assert
        XCTAssertEqual(productsWithAlerts.count, 1)
        XCTAssertEqual(productsWithAlerts.first?.name, "제품A")
    }

    /// Dashboard 검색 → 필터링 결과
    func test_dashboardSearch_filtersProducts() {
        // Arrange
        addProduct(name: "삼성 갤럭시", price: "1000000")
        addProduct(name: "애플 아이폰", price: "1200000")
        addProduct(name: "삼성 버즈", price: "199000")

        let dashboard = DashboardViewModel()
        dashboard.searchText = "삼성"

        // Act
        let filtered = dashboard.filteredProducts(from: store.products)

        // Assert
        XCTAssertEqual(filtered.count, 2)
        XCTAssertTrue(filtered.allSatisfy { $0.name.contains("삼성") })
    }

    /// Dashboard 정렬 → 가격 높은 순
    func test_dashboardSort_priceHigh_orderedCorrectly() {
        // Arrange
        addProduct(name: "저렴", price: "10000")
        addProduct(name: "비쌈", price: "990000")
        addProduct(name: "중간", price: "50000")

        let dashboard = DashboardViewModel()
        dashboard.sortOption = .priceHigh

        // Act
        let sorted = dashboard.filteredProducts(from: store.products)

        // Assert
        if sorted.count == 3 {
            XCTAssertEqual(sorted[0].name, "비쌈")
            XCTAssertEqual(sorted[1].name, "중간")
            XCTAssertEqual(sorted[2].name, "저렴")
        }
    }

    /// Detail → priceSummary → 가격 변동률 계산
    func test_detailPriceSummary_afterMultiplePrices() {
        // Arrange
        addProduct(name: "테스트", price: "100000")
        let product = store.products.first!

        // 가격 추가
        store.addPriceRecord(productId: product.id, price: 90000)
        store.addPriceRecord(productId: product.id, price: 80000)

        let updatedProduct = store.products.first!
        let detail = ProductDetailViewModel(product: updatedProduct)

        // Act
        let summary = detail.priceSummary

        // Assert
        XCTAssertEqual(summary.current, 80000)
        XCTAssertEqual(summary.lowest, 80000)
        XCTAssertEqual(summary.highest, 100000)
        XCTAssertEqual(summary.recordCount, 3)
        XCTAssertNotNil(summary.average)
    }

    // MARK: - νμ 예외 경로 (Error Path) — 통합 흐름

    /// 무료 사용자 제한 → 6번째 제품 추가 실패
    func test_freeUserLimit_sixthProductFails() {
        // Arrange
        for i in 1...5 {
            addProduct(name: "제품\(i)", price: "\(i * 10000)")
        }

        // Act
        let vm = AddProductViewModel()
        vm.productName = "초과 제품"
        vm.productURL = "url"
        vm.initialPrice = "10000"
        let result = vm.addProduct(to: store)

        // Assert
        XCTAssertFalse(result)
        XCTAssertEqual(store.products.count, 5)
        XCTAssertTrue(vm.showError)
    }

    /// 프리미엄 전환 → 제한 해제 → 추가 가능
    func test_premiumToggle_unlimitsProducts() {
        // Arrange — 무료 한도 채우기
        for i in 1...5 {
            addProduct(name: "제품\(i)", price: "\(i * 10000)")
        }
        XCTAssertFalse(store.canAddProduct)

        // Act — 프리미엄 전환
        store.togglePremium()

        // Assert — 추가 가능
        XCTAssertTrue(store.canAddProduct)
        XCTAssertTrue(store.settings.isPremium)

        // 6번째 추가 성공
        addProduct(name: "프리미엄 제품", price: "999000")
        XCTAssertEqual(store.products.count, 6)
    }

    /// 삭제 후 Dashboard에서 사라지는지 확인
    func test_deleteProduct_removedFromDashboard() {
        // Arrange
        addProduct(name: "삭제할 제품", price: "10000")
        addProduct(name: "유지할 제품", price: "20000")
        let dashboard = DashboardViewModel()
        XCTAssertEqual(dashboard.filteredProducts(from: store.products).count, 2)

        // Act
        let deleteId = store.products.first { $0.name == "삭제할 제품" }!.id
        store.deleteProduct(id: deleteId)

        // Assert
        let filtered = dashboard.filteredProducts(from: store.products)
        XCTAssertEqual(filtered.count, 1)
        XCTAssertEqual(filtered.first?.name, "유지할 제품")
    }

    /// 전체 삭제 → Alerts도 비어야 함
    func test_removeAllProducts_alertsAlsoEmpty() {
        // Arrange
        addProduct(name: "제품", price: "10000")
        var product = store.products.first!
        let alerts = AlertsViewModel()
        alerts.toggleAlert(for: product, store: store)

        // Act
        store.removeAllProducts()

        // Assert
        let withAlerts = alerts.productsWithAlerts(from: store.products)
        XCTAssertTrue(withAlerts.isEmpty)
        XCTAssertTrue(store.products.isEmpty)
    }

    // MARK: - ντ 경계 경로 (Edge Case) — 통합 흐름

    /// 같은 카테고리로 검색 + 정렬 동시 적용
    func test_dashboardFilterAndSort_combined() {
        // Arrange
        let vm1 = AddProductViewModel()
        vm1.productName = "전자A"
        vm1.productURL = "url1"
        vm1.initialPrice = "50000"
        vm1.selectedCategory = .electronics
        _ = vm1.addProduct(to: store)

        let vm2 = AddProductViewModel()
        vm2.productName = "전자B"
        vm2.productURL = "url2"
        vm2.initialPrice = "100000"
        vm2.selectedCategory = .electronics
        _ = vm2.addProduct(to: store)

        let vm3 = AddProductViewModel()
        vm3.productName = "패션C"
        vm3.productURL = "url3"
        vm3.initialPrice = "30000"
        vm3.selectedCategory = .fashion
        _ = vm3.addProduct(to: store)

        let dashboard = DashboardViewModel()
        dashboard.selectedCategory = .electronics
        dashboard.sortOption = .priceHigh

        // Act
        let filtered = dashboard.filteredProducts(from: store.products)

        // Assert
        XCTAssertEqual(filtered.count, 2) // 전자만
        if filtered.count == 2 {
            XCTAssertEqual(filtered[0].name, "전자B") // 100000 > 50000
            XCTAssertEqual(filtered[1].name, "전자A")
        }
    }

    /// 제품 추가 → 가격 여러 번 추가 → Detail에서 차트 기간별 필터 확인
    func test_priceHistoryGrowth_chartPeriodsFilter() {
        // Arrange
        addProduct(name: "추적 제품", price: "100000")
        let product = store.products.first!

        // 30일간 가격 시뮬레이션
        for i in 1...29 {
            let date = Calendar.current.date(byAdding: .day, value: -29 + i, to: Date())!
            let price = 100000.0 + Double(i) * 1000
            // store에 직접 기록 추가
            store.addPriceRecord(productId: product.id, price: price)
        }

        let updatedProduct = store.products.first!
        let detail = ProductDetailViewModel(product: updatedProduct)

        // Act & Assert — All 기간
        detail.chartPeriod = .all
        let allRecords = detail.filteredPriceHistory
        XCTAssertEqual(allRecords.count, 30) // 초기 1 + 추가 29

        // Week 기간 — addPriceRecord는 현재 날짜로 기록하므로
        // 모든 기록이 오늘 날짜. week에 전부 포함됨
        detail.chartPeriod = .week
        let weekRecords = detail.filteredPriceHistory
        XCTAssertGreaterThan(weekRecords.count, 0)

        // Month 기간도 확인
        detail.chartPeriod = .month
        let monthRecords = detail.filteredPriceHistory
        XCTAssertGreaterThanOrEqual(monthRecords.count, weekRecords.count)
    }

    /// 데이터 영속성 — Store 재생성 시 데이터 유지
    func test_dataPersistence_acrossStoreInstances() {
        // Arrange
        addProduct(name: "영속 제품", price: "50000")
        XCTAssertEqual(store.products.count, 1)

        // Act — 새 Store 인스턴스 생성
        let newStore = ProductStore()

        // Assert — 이전 데이터가 유지됨
        XCTAssertEqual(newStore.products.count, 1)
        XCTAssertEqual(newStore.products.first?.name, "영속 제품")
    }

    /// Alert 목표 가격 설정 → 현재 가격과 비교 가능
    func test_alertTargetPrice_comparedToCurrentPrice() {
        // Arrange
        addProduct(name: "모니터링", price: "500000")
        let product = store.products.first!
        let alerts = AlertsViewModel()

        // Act — 알림 활성화 + 목표 가격 설정
        alerts.toggleAlert(for: product, store: store)
        let updatedProduct1 = store.products.first!
        alerts.updateTargetPrice(for: updatedProduct1, targetPrice: 400000, store: store)

        // Assert
        let updatedProduct2 = store.products.first!
        XCTAssertTrue(updatedProduct2.alert.isEnabled)
        XCTAssertEqual(updatedProduct2.alert.targetPrice, 400000)
        XCTAssertEqual(updatedProduct2.currentPrice, 500000)

        // 현재가 > 목표가
        XCTAssertGreaterThan(updatedProduct2.currentPrice!, updatedProduct2.alert.targetPrice)
    }

    /// 대량 제품 + 검색 성능
    func test_manyProducts_searchPerformance() {
        // Arrange — 프리미엄으로 전환 후 대량 추가
        store.togglePremium()
        for i in 0..<100 {
            let vm = AddProductViewModel()
            vm.productName = "제품_\(i)_\(i % 2 == 0 ? "전자" : "패션")"
            vm.productURL = "url_\(i)"
            vm.initialPrice = "\((i + 1) * 1000)"
            vm.selectedCategory = i % 2 == 0 ? .electronics : .fashion
            _ = vm.addProduct(to: store)
        }

        let dashboard = DashboardViewModel()
        dashboard.searchText = "전자"
        dashboard.sortOption = .priceLow

        // Act & Assert — 1초 이내 필터링
        let start = CFAbsoluteTimeGetCurrent()
        let filtered = dashboard.filteredProducts(from: store.products)
        let elapsed = CFAbsoluteTimeGetCurrent() - start

        XCTAssertLessThan(elapsed, 1.0, "검색+정렬이 1초를 초과함")
        XCTAssertEqual(filtered.count, 50) // 짝수 인덱스만
        // 가격 오름차순 확인
        for i in 1..<filtered.count {
            let prevPrice = filtered[i-1].currentPrice ?? 0
            let currPrice = filtered[i].currentPrice ?? 0
            XCTAssertLessThanOrEqual(prevPrice, currPrice)
        }
    }
}
