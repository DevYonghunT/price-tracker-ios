// DashboardViewModelTests.swift
// DashboardViewModel 테스트 — 필터링, 정렬, 검색 로직

import XCTest
@testable import PriceTracker

@MainActor
final class DashboardViewModelTests: XCTestCase {

    private var sut: DashboardViewModel!

    override func setUp() {
        super.setUp()
        sut = DashboardViewModel()
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    private func makeSampleProducts() -> [Product] {
        [
            Product(name: "맥북", url: "url1", category: .electronics,
                    priceHistory: [PriceRecord(price: 2390000)],
                    createdAt: Date(timeIntervalSinceNow: -3600)),
            Product(name: "나이키 운동화", url: "url2", category: .fashion,
                    priceHistory: [PriceRecord(price: 179000)],
                    createdAt: Date(timeIntervalSinceNow: -1800)),
            Product(name: "아이패드", url: "url3", category: .electronics,
                    priceHistory: [PriceRecord(price: 1290000)],
                    createdAt: Date()),
        ]
    }

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_filteredProducts_noFilter_returnsAll() {
        let products = makeSampleProducts()
        let result = sut.filteredProducts(from: products)

        XCTAssertEqual(result.count, 3)
    }

    func test_filteredProducts_categoryFilter_returnsMatching() {
        sut.selectedCategory = .electronics
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertEqual(result.count, 2)
        XCTAssertTrue(result.allSatisfy { $0.category == .electronics })
    }

    func test_filteredProducts_searchFilter_returnsMatching() {
        sut.searchText = "맥북"
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.name, "맥북")
    }

    func test_filteredProducts_sortNewest_mostRecentFirst() {
        sut.sortOption = .newest
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertEqual(result.first?.name, "아이패드") // 가장 최근
    }

    func test_filteredProducts_sortPriceHigh_highestFirst() {
        sut.sortOption = .priceHigh
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertEqual(result.first?.name, "맥북") // 2,390,000
    }

    func test_filteredProducts_sortPriceLow_lowestFirst() {
        sut.sortOption = .priceLow
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertEqual(result.first?.name, "나이키 운동화") // 179,000
    }

    func test_filteredProducts_categoryAndSearch_combined() {
        sut.selectedCategory = .electronics
        sut.searchText = "아이패드"
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.name, "아이패드")
    }

    func test_sortOption_allCases_hasFour() {
        XCTAssertEqual(DashboardViewModel.SortOption.allCases.count, 4)
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_filteredProducts_emptyProducts_returnsEmpty() {
        let result = sut.filteredProducts(from: [])

        XCTAssertTrue(result.isEmpty)
    }

    func test_filteredProducts_noMatchingCategory_returnsEmpty() {
        sut.selectedCategory = .books
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertTrue(result.isEmpty)
    }

    func test_filteredProducts_noMatchingSearch_returnsEmpty() {
        sut.searchText = "존재하지않는제품"
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertTrue(result.isEmpty)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_filteredProducts_caseInsensitiveSearch() {
        sut.searchText = "맥북" // 한글은 대소문자 구분 없지만 로직 확인
        let products = [Product(name: "맥북 프로", url: "url", category: .electronics)]
        let result = sut.filteredProducts(from: products)

        XCTAssertEqual(result.count, 1)
    }

    func test_filteredProducts_sortBiggestDrop_mostDropFirst() {
        let products = [
            Product(name: "A", url: "url", category: .other,
                    priceHistory: [PriceRecord(price: 1000), PriceRecord(price: 900)]), // -10%
            Product(name: "B", url: "url", category: .other,
                    priceHistory: [PriceRecord(price: 1000), PriceRecord(price: 500)]), // -50%
        ]
        sut.sortOption = .biggestDrop
        let result = sut.filteredProducts(from: products)

        XCTAssertEqual(result.first?.name, "B") // -50% 가 더 큰 하락
    }

    func test_filteredProducts_emptySearch_returnsAll() {
        sut.searchText = ""
        let result = sut.filteredProducts(from: makeSampleProducts())

        XCTAssertEqual(result.count, 3)
    }

    func test_filteredProducts_productWithNoPrice_sortedToEnd() {
        let products = [
            Product(name: "가격없음", url: "url", category: .other),
            Product(name: "가격있음", url: "url", category: .other,
                    priceHistory: [PriceRecord(price: 1000)]),
        ]
        sut.sortOption = .priceHigh
        let result = sut.filteredProducts(from: products)

        XCTAssertEqual(result.first?.name, "가격있음")
    }
}
