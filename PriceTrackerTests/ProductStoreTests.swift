// ProductStoreTests.swift
// ProductStore 테스트 — 제품 CRUD, 프리미엄 제한, 설정 관리

import XCTest
@testable import PriceTracker

@MainActor
final class ProductStoreTests: XCTestCase {

    private var sut: ProductStore!

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "tracked_products")
        UserDefaults.standard.removeObject(forKey: "app_settings")
        sut = ProductStore()
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "tracked_products")
        UserDefaults.standard.removeObject(forKey: "app_settings")
        sut = nil
        super.tearDown()
    }

    private func makeProduct(name: String = "테스트", price: Double = 10000) -> Product {
        Product(
            name: name,
            url: "https://example.com",
            category: .electronics,
            priceHistory: [PriceRecord(price: price)]
        )
    }

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_addProduct_success_returnsTrue() {
        let result = sut.addProduct(makeProduct())

        XCTAssertTrue(result)
        XCTAssertEqual(sut.products.count, 1)
    }

    func test_addProduct_multiple_allAdded() {
        for i in 1...3 {
            sut.addProduct(makeProduct(name: "제품\(i)"))
        }

        XCTAssertEqual(sut.products.count, 3)
    }

    func test_updateProduct_changesName() {
        let product = makeProduct()
        sut.addProduct(product)

        var updated = product
        updated.name = "수정됨"
        sut.updateProduct(updated)

        XCTAssertEqual(sut.products.first?.name, "수정됨")
    }

    func test_deleteProduct_byID_removesProduct() {
        let product = makeProduct()
        sut.addProduct(product)

        sut.deleteProduct(id: product.id)

        XCTAssertTrue(sut.products.isEmpty)
    }

    func test_deleteProduct_atOffsets_removesCorrectProduct() {
        sut.addProduct(makeProduct(name: "A"))
        sut.addProduct(makeProduct(name: "B"))
        sut.addProduct(makeProduct(name: "C"))

        sut.deleteProduct(at: IndexSet(integer: 1)) // B 삭제

        XCTAssertEqual(sut.products.count, 2)
        XCTAssertEqual(sut.products[0].name, "A")
        XCTAssertEqual(sut.products[1].name, "C")
    }

    func test_removeAllProducts_clearsAndSaves() {
        sut.addProduct(makeProduct(name: "A"))
        sut.addProduct(makeProduct(name: "B"))

        sut.removeAllProducts()

        XCTAssertTrue(sut.products.isEmpty)

        // 재로드 시에도 비어있어야 함 (저장 확인)
        let reloaded = ProductStore()
        XCTAssertTrue(reloaded.products.isEmpty)
    }

    func test_addPriceRecord_appendsToHistory() {
        let product = makeProduct()
        sut.addProduct(product)

        sut.addPriceRecord(productId: product.id, price: 9000)

        XCTAssertEqual(sut.products.first?.priceHistory.count, 2)
        XCTAssertEqual(sut.products.first?.currentPrice, 9000)
    }

    func test_canAddProduct_freeUser_underLimit_returnsTrue() {
        XCTAssertTrue(sut.canAddProduct)
    }

    func test_remainingFreeSlots_noProducts_returnsFive() {
        XCTAssertEqual(sut.remainingFreeSlots, 5)
    }

    func test_togglePremium_enablesPremium() {
        sut.togglePremium()

        XCTAssertTrue(sut.settings.isPremium)
        XCTAssertEqual(sut.settings.checkIntervalHours, AppSettings.premiumCheckIntervalHours)
    }

    func test_togglePremium_disablesPremium() {
        sut.togglePremium() // on
        sut.togglePremium() // off

        XCTAssertFalse(sut.settings.isPremium)
        XCTAssertEqual(sut.settings.checkIntervalHours, AppSettings.freeCheckIntervalHours)
    }

    func test_toggleNotifications_togglesCorrectly() {
        XCTAssertTrue(sut.settings.notificationsEnabled) // 기본값

        sut.toggleNotifications()
        XCTAssertFalse(sut.settings.notificationsEnabled)

        sut.toggleNotifications()
        XCTAssertTrue(sut.settings.notificationsEnabled)
    }

    func test_dataPersistence_productsPersistedAcrossInstances() {
        sut.addProduct(makeProduct(name: "저장테스트"))

        let reloaded = ProductStore()
        XCTAssertEqual(reloaded.products.count, 1)
        XCTAssertEqual(reloaded.products.first?.name, "저장테스트")
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_canAddProduct_freeUser_atLimit_returnsFalse() {
        for i in 1...5 {
            sut.addProduct(makeProduct(name: "제품\(i)"))
        }

        XCTAssertFalse(sut.canAddProduct)
    }

    func test_addProduct_freeUser_overLimit_returnsFalse() {
        for i in 1...5 {
            sut.addProduct(makeProduct(name: "제품\(i)"))
        }

        let result = sut.addProduct(makeProduct(name: "초과"))

        XCTAssertFalse(result)
        XCTAssertEqual(sut.products.count, 5)
    }

    func test_updateProduct_nonExistentID_noEffect() {
        sut.addProduct(makeProduct(name: "원래"))
        let phantom = makeProduct(name: "유령")

        sut.updateProduct(phantom)

        XCTAssertEqual(sut.products.count, 1)
        XCTAssertEqual(sut.products.first?.name, "원래")
    }

    func test_deleteProduct_nonExistentID_noEffect() {
        sut.addProduct(makeProduct())

        sut.deleteProduct(id: UUID()) // 없는 ID

        XCTAssertEqual(sut.products.count, 1)
    }

    func test_addPriceRecord_nonExistentProduct_noEffect() {
        sut.addPriceRecord(productId: UUID(), price: 5000)

        XCTAssertTrue(sut.products.isEmpty)
    }

    func test_remainingFreeSlots_atLimit_returnsZero() {
        for i in 1...5 {
            sut.addProduct(makeProduct(name: "제품\(i)"))
        }

        XCTAssertEqual(sut.remainingFreeSlots, 0)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_premiumUser_canAddBeyondLimit() {
        sut.togglePremium() // 프리미엄 활성화

        for i in 1...10 {
            let result = sut.addProduct(makeProduct(name: "제품\(i)"))
            XCTAssertTrue(result)
        }

        XCTAssertEqual(sut.products.count, 10)
    }

    func test_removeAllProducts_thenAdd_works() {
        sut.addProduct(makeProduct(name: "A"))
        sut.removeAllProducts()
        sut.addProduct(makeProduct(name: "B"))

        XCTAssertEqual(sut.products.count, 1)
        XCTAssertEqual(sut.products.first?.name, "B")
    }

    func test_removeAllProducts_calledTwice_noError() {
        sut.addProduct(makeProduct())
        sut.removeAllProducts()
        sut.removeAllProducts()

        XCTAssertTrue(sut.products.isEmpty)
    }

    func test_loadSampleData_emptyStore_loadsSamples() {
        sut.loadSampleData()

        XCTAssertEqual(sut.products.count, 3)
        XCTAssertFalse(sut.products[0].priceHistory.isEmpty)
    }

    func test_loadSampleData_nonEmptyStore_doesNotOverwrite() {
        sut.addProduct(makeProduct(name: "내제품"))

        sut.loadSampleData()

        XCTAssertEqual(sut.products.count, 1)
        XCTAssertEqual(sut.products.first?.name, "내제품")
    }

    func test_addPriceRecord_multiplePrices_allRecorded() {
        let product = makeProduct()
        sut.addProduct(product)

        for price in stride(from: 9000.0, through: 5000.0, by: -1000.0) {
            sut.addPriceRecord(productId: product.id, price: price)
        }

        XCTAssertEqual(sut.products.first?.priceHistory.count, 6) // 초기 1개 + 5개
        XCTAssertEqual(sut.products.first?.currentPrice, 5000)
    }
}
