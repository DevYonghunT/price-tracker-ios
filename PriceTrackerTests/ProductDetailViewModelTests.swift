// ProductDetailViewModelTests.swift
// ProductDetailViewModel 테스트 — 가격 기록 필터, 통계 요약, 새 가격 추가

import XCTest
@testable import PriceTracker

@MainActor
final class ProductDetailViewModelTests: XCTestCase {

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

    private func makeProduct(prices: [Double]) -> Product {
        let calendar = Calendar.current
        let now = Date()
        let records = prices.enumerated().map { (i, price) in
            PriceRecord(price: price, date: calendar.date(byAdding: .day, value: -(prices.count - 1 - i), to: now)!)
        }
        return Product(name: "테스트", url: "url", category: .electronics, priceHistory: records)
    }

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_init_setsProduct() {
        let product = makeProduct(prices: [1000, 1200, 900])
        let sut = ProductDetailViewModel(product: product)

        XCTAssertEqual(sut.product.id, product.id)
        XCTAssertEqual(sut.chartPeriod, .all)
    }

    func test_filteredPriceHistory_all_returnsAllRecords() {
        let product = makeProduct(prices: [1000, 1200, 900])
        let sut = ProductDetailViewModel(product: product)
        sut.chartPeriod = .all

        XCTAssertEqual(sut.filteredPriceHistory.count, 3)
    }

    func test_filteredPriceHistory_week_filtersRecent() {
        let product = makeProduct(prices: Array(repeating: 1000, count: 30))
        let sut = ProductDetailViewModel(product: product)
        sut.chartPeriod = .week

        // 최근 7일 이내의 기록만
        XCTAssertLessThanOrEqual(sut.filteredPriceHistory.count, 8)
        XCTAssertGreaterThan(sut.filteredPriceHistory.count, 0)
    }

    func test_priceSummary_correctValues() {
        let product = makeProduct(prices: [1000, 1500, 800, 1200])
        let sut = ProductDetailViewModel(product: product)
        let summary = sut.priceSummary

        XCTAssertEqual(summary.current, 1200)
        XCTAssertEqual(summary.lowest, 800)
        XCTAssertEqual(summary.highest, 1500)
        XCTAssertEqual(summary.average!, 1125.0, accuracy: 0.01)
        XCTAssertEqual(summary.recordCount, 4)
    }

    func test_addNewPrice_validPrice_appendsRecord() {
        let product = makeProduct(prices: [1000])
        store.addProduct(product)
        let sut = ProductDetailViewModel(product: product)
        sut.newPriceText = "900"

        sut.addNewPrice(store: store)

        XCTAssertEqual(sut.product.priceHistory.count, 2)
        XCTAssertEqual(sut.product.currentPrice, 900)
        XCTAssertEqual(sut.newPriceText, "")
        XCTAssertFalse(sut.showAddPrice)
    }

    func test_chartPeriod_allCases_hasFour() {
        XCTAssertEqual(ProductDetailViewModel.ChartPeriod.allCases.count, 4)
    }

    func test_chartPeriod_startDate_allReturnsNil() {
        XCTAssertNil(ProductDetailViewModel.ChartPeriod.all.startDate)
    }

    func test_chartPeriod_week_startDateIsSevenDaysAgo() {
        let startDate = ProductDetailViewModel.ChartPeriod.week.startDate ?? Date()
        let daysAgo = Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0

        XCTAssertEqual(daysAgo, 7)
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_addNewPrice_emptyText_noEffect() {
        let product = makeProduct(prices: [1000])
        store.addProduct(product)
        let sut = ProductDetailViewModel(product: product)
        sut.newPriceText = ""

        sut.addNewPrice(store: store)

        // 가격이 추가되지 않아야 함
        XCTAssertEqual(store.products.first?.priceHistory.count, 1)
    }

    func test_addNewPrice_nonNumeric_noEffect() {
        let product = makeProduct(prices: [1000])
        store.addProduct(product)
        let sut = ProductDetailViewModel(product: product)
        sut.newPriceText = "abc"

        sut.addNewPrice(store: store)

        XCTAssertEqual(store.products.first?.priceHistory.count, 1)
    }

    func test_addNewPrice_zeroPrice_noEffect() {
        let product = makeProduct(prices: [1000])
        store.addProduct(product)
        let sut = ProductDetailViewModel(product: product)
        sut.newPriceText = "0"

        sut.addNewPrice(store: store)

        XCTAssertEqual(store.products.first?.priceHistory.count, 1)
    }

    func test_addNewPrice_negativePrice_noEffect() {
        let product = makeProduct(prices: [1000])
        store.addProduct(product)
        let sut = ProductDetailViewModel(product: product)
        sut.newPriceText = "-500"

        sut.addNewPrice(store: store)

        XCTAssertEqual(store.products.first?.priceHistory.count, 1)
    }

    func test_priceSummary_noHistory_nilValues() {
        let product = Product(name: "빈", url: "url", category: .other)
        let sut = ProductDetailViewModel(product: product)
        let summary = sut.priceSummary

        XCTAssertNil(summary.current)
        XCTAssertNil(summary.lowest)
        XCTAssertNil(summary.highest)
        XCTAssertNil(summary.average)
        XCTAssertEqual(summary.recordCount, 0)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_filteredPriceHistory_noRecordsInPeriod_returnsEmpty() {
        // 30일 전 기록만 있고 week 필터
        let oldDate = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let product = Product(
            name: "오래된",
            url: "url",
            category: .other,
            priceHistory: [PriceRecord(price: 1000, date: oldDate)]
        )
        let sut = ProductDetailViewModel(product: product)
        sut.chartPeriod = .week

        XCTAssertTrue(sut.filteredPriceHistory.isEmpty)
    }

    func test_priceSummary_singleRecord_changePercentNil() {
        let product = makeProduct(prices: [1000])
        let sut = ProductDetailViewModel(product: product)
        let summary = sut.priceSummary

        XCTAssertNil(summary.changePercent)
        XCTAssertEqual(summary.current, 1000)
        XCTAssertEqual(summary.lowest, 1000)
        XCTAssertEqual(summary.highest, 1000)
    }
}
