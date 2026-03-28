// AlertsViewModelTests.swift
// AlertsViewModel 테스트 — 알림 필터링, 토글, 목표 가격 업데이트

import XCTest
@testable import PriceTracker

@MainActor
final class AlertsViewModelTests: XCTestCase {

    private var sut: AlertsViewModel!
    private var store: ProductStore!

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "tracked_products")
        UserDefaults.standard.removeObject(forKey: "app_settings")
        sut = AlertsViewModel()
        store = ProductStore()
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "tracked_products")
        UserDefaults.standard.removeObject(forKey: "app_settings")
        sut = nil
        store = nil
        super.tearDown()
    }

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_productsWithAlerts_filtersEnabledOnly() {
        let products = [
            Product(name: "알림있음", url: "url", category: .other,
                    alert: PriceAlert(isEnabled: true)),
            Product(name: "알림없음", url: "url", category: .other,
                    alert: PriceAlert(isEnabled: false)),
        ]

        let result = sut.productsWithAlerts(from: products)

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.name, "알림있음")
    }

    func test_toggleAlert_enablesDisabledAlert() {
        var product = Product(name: "테스트", url: "url", category: .other,
                              alert: PriceAlert(isEnabled: false))
        store.addProduct(product)
        product = store.products.first!

        sut.toggleAlert(for: product, store: store)

        XCTAssertTrue(store.products.first!.alert.isEnabled)
    }

    func test_toggleAlert_disablesEnabledAlert() {
        var product = Product(name: "테스트", url: "url", category: .other,
                              alert: PriceAlert(isEnabled: true))
        store.addProduct(product)
        product = store.products.first!

        sut.toggleAlert(for: product, store: store)

        XCTAssertFalse(store.products.first!.alert.isEnabled)
    }

    func test_updateTargetPrice_changesPrice() {
        var product = Product(name: "테스트", url: "url", category: .other,
                              alert: PriceAlert(targetPrice: 10000))
        store.addProduct(product)
        product = store.products.first!

        sut.updateTargetPrice(for: product, targetPrice: 8000, store: store)

        XCTAssertEqual(store.products.first!.alert.targetPrice, 8000)
    }

    func test_toggleAnyDropAlert_togglesFlag() {
        var product = Product(name: "테스트", url: "url", category: .other,
                              alert: PriceAlert(alertOnAnyDrop: true))
        store.addProduct(product)
        product = store.products.first!

        sut.toggleAnyDropAlert(for: product, store: store)

        XCTAssertFalse(store.products.first!.alert.alertOnAnyDrop)
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_productsWithAlerts_noAlerts_returnsEmpty() {
        let products = [
            Product(name: "A", url: "url", category: .other),
            Product(name: "B", url: "url", category: .other),
        ]

        let result = sut.productsWithAlerts(from: products)

        XCTAssertTrue(result.isEmpty)
    }

    func test_productsWithAlerts_emptyArray_returnsEmpty() {
        let result = sut.productsWithAlerts(from: [])

        XCTAssertTrue(result.isEmpty)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_productsWithAlerts_allEnabled_returnsAll() {
        let products = (1...5).map {
            Product(name: "제품\($0)", url: "url", category: .other,
                    alert: PriceAlert(isEnabled: true))
        }

        let result = sut.productsWithAlerts(from: products)

        XCTAssertEqual(result.count, 5)
    }

    func test_updateTargetPrice_zeroPrice_allowed() {
        var product = Product(name: "테스트", url: "url", category: .other,
                              alert: PriceAlert(targetPrice: 10000))
        store.addProduct(product)
        product = store.products.first!

        sut.updateTargetPrice(for: product, targetPrice: 0, store: store)

        XCTAssertEqual(store.products.first!.alert.targetPrice, 0)
    }

    func test_toggleAlert_twiceReturnToOriginal() {
        var product = Product(name: "테스트", url: "url", category: .other,
                              alert: PriceAlert(isEnabled: false))
        store.addProduct(product)
        product = store.products.first!

        sut.toggleAlert(for: product, store: store)
        product = store.products.first!
        sut.toggleAlert(for: product, store: store)

        XCTAssertFalse(store.products.first!.alert.isEnabled)
    }
}
