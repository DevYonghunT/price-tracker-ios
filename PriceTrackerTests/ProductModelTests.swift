// ProductModelTests.swift
// Product, PriceRecord, PriceAlert, ProductCategory 모델 테스트

import XCTest
@testable import PriceTracker

final class ProductModelTests: XCTestCase {

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_productInit_defaultValues_createsValidProduct() {
        let product = Product(name: "맥북", url: "https://apple.com", category: .electronics)

        XCTAssertFalse(product.id.uuidString.isEmpty)
        XCTAssertEqual(product.name, "맥북")
        XCTAssertEqual(product.url, "https://apple.com")
        XCTAssertEqual(product.category, .electronics)
        XCTAssertTrue(product.priceHistory.isEmpty)
        XCTAssertNil(product.imageURL)
    }

    func test_currentPrice_withHistory_returnsLastPrice() {
        let records = [
            PriceRecord(price: 1000),
            PriceRecord(price: 1200),
            PriceRecord(price: 900),
        ]
        let product = Product(name: "테스트", url: "url", category: .other, priceHistory: records)

        XCTAssertEqual(product.currentPrice, 900)
    }

    func test_previousPrice_withMultipleRecords_returnsSecondToLast() {
        let records = [
            PriceRecord(price: 1000),
            PriceRecord(price: 1200),
            PriceRecord(price: 900),
        ]
        let product = Product(name: "테스트", url: "url", category: .other, priceHistory: records)

        XCTAssertEqual(product.previousPrice, 1200)
    }

    func test_priceChangePercent_priceDropped_returnsNegative() {
        let records = [
            PriceRecord(price: 1000),
            PriceRecord(price: 800),
        ]
        let product = Product(name: "테스트", url: "url", category: .other, priceHistory: records)

        XCTAssertEqual(product.priceChangePercent!, -20.0, accuracy: 0.01)
    }

    func test_priceChangePercent_priceIncreased_returnsPositive() {
        let records = [
            PriceRecord(price: 1000),
            PriceRecord(price: 1500),
        ]
        let product = Product(name: "테스트", url: "url", category: .other, priceHistory: records)

        XCTAssertEqual(product.priceChangePercent!, 50.0, accuracy: 0.01)
    }

    func test_lowestPrice_returnsMinimum() {
        let records = [
            PriceRecord(price: 1500),
            PriceRecord(price: 800),
            PriceRecord(price: 1200),
        ]
        let product = Product(name: "테스트", url: "url", category: .other, priceHistory: records)

        XCTAssertEqual(product.lowestPrice, 800)
    }

    func test_highestPrice_returnsMaximum() {
        let records = [
            PriceRecord(price: 1500),
            PriceRecord(price: 800),
            PriceRecord(price: 1200),
        ]
        let product = Product(name: "테스트", url: "url", category: .other, priceHistory: records)

        XCTAssertEqual(product.highestPrice, 1500)
    }

    func test_priceRecord_codable_roundTrip() throws {
        let record = PriceRecord(price: 29900, date: Date(timeIntervalSince1970: 1700000000))
        let data = try JSONEncoder().encode(record)
        let decoded = try JSONDecoder().decode(PriceRecord.self, from: data)

        XCTAssertEqual(decoded.id, record.id)
        XCTAssertEqual(decoded.price, record.price)
        XCTAssertEqual(decoded.date, record.date)
    }

    func test_product_codable_roundTrip() throws {
        let product = Product(
            name: "에어팟",
            url: "https://apple.com",
            category: .electronics,
            priceHistory: [PriceRecord(price: 199000)],
            alert: PriceAlert(isEnabled: true, targetPrice: 150000)
        )
        let data = try JSONEncoder().encode(product)
        let decoded = try JSONDecoder().decode(Product.self, from: data)

        XCTAssertEqual(decoded.id, product.id)
        XCTAssertEqual(decoded.name, product.name)
        XCTAssertEqual(decoded.category, .electronics)
        XCTAssertEqual(decoded.alert.isEnabled, true)
        XCTAssertEqual(decoded.alert.targetPrice, 150000)
    }

    func test_productCategory_allCases_hasNineCategories() {
        XCTAssertEqual(ProductCategory.allCases.count, 9)
    }

    func test_productCategory_iconName_notEmpty() {
        for category in ProductCategory.allCases {
            XCTAssertFalse(category.iconName.isEmpty, "\(category.rawValue) iconName is empty")
        }
    }

    func test_priceAlert_defaultValues() {
        let alert = PriceAlert()

        XCTAssertFalse(alert.isEnabled)
        XCTAssertEqual(alert.targetPrice, 0)
        XCTAssertTrue(alert.alertOnAnyDrop)
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_currentPrice_noHistory_returnsNil() {
        let product = Product(name: "빈제품", url: "url", category: .other)

        XCTAssertNil(product.currentPrice)
    }

    func test_previousPrice_singleRecord_returnsNil() {
        let product = Product(
            name: "단일기록",
            url: "url",
            category: .other,
            priceHistory: [PriceRecord(price: 1000)]
        )

        XCTAssertNil(product.previousPrice)
    }

    func test_priceChangePercent_noHistory_returnsNil() {
        let product = Product(name: "빈제품", url: "url", category: .other)

        XCTAssertNil(product.priceChangePercent)
    }

    func test_priceChangePercent_singleRecord_returnsNil() {
        let product = Product(
            name: "단일",
            url: "url",
            category: .other,
            priceHistory: [PriceRecord(price: 1000)]
        )

        XCTAssertNil(product.priceChangePercent)
    }

    func test_lowestHighestPrice_noHistory_returnsNil() {
        let product = Product(name: "빈제품", url: "url", category: .other)

        XCTAssertNil(product.lowestPrice)
        XCTAssertNil(product.highestPrice)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_priceChangePercent_previousPriceZero_returnsNil() {
        // previous > 0 guard 확인
        let records = [
            PriceRecord(price: 0),
            PriceRecord(price: 1000),
        ]
        let product = Product(name: "테스트", url: "url", category: .other, priceHistory: records)

        XCTAssertNil(product.priceChangePercent) // previous = 0이면 nil
    }

    func test_priceChangePercent_samePrices_returnsZero() {
        let records = [
            PriceRecord(price: 1000),
            PriceRecord(price: 1000),
        ]
        let product = Product(name: "테스트", url: "url", category: .other, priceHistory: records)

        XCTAssertEqual(product.priceChangePercent!, 0.0, accuracy: 0.01)
    }

    func test_product_manyPriceRecords_performsWell() {
        let records = (0..<10000).map { PriceRecord(price: Double($0) * 100) }
        let product = Product(name: "대량", url: "url", category: .other, priceHistory: records)

        XCTAssertEqual(product.currentPrice, 999900)
        XCTAssertEqual(product.lowestPrice, 0)
        XCTAssertEqual(product.highestPrice, 999900)
    }

    func test_productCategory_rawValues_korean() {
        XCTAssertEqual(ProductCategory.electronics.rawValue, "전자제품")
        XCTAssertEqual(ProductCategory.fashion.rawValue, "패션")
        XCTAssertEqual(ProductCategory.food.rawValue, "식품")
    }

    func test_priceRecord_equatable() {
        let id = UUID()
        let date = Date()
        let a = PriceRecord(id: id, price: 1000, date: date)
        let b = PriceRecord(id: id, price: 1000, date: date)

        XCTAssertEqual(a, b)
    }
}
