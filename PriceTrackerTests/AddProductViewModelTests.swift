// AddProductViewModelTests.swift
// AddProductViewModel 테스트 — 입력 유효성 검사, 제품 추가 로직

import XCTest
@testable import PriceTracker

@MainActor
final class AddProductViewModelTests: XCTestCase {

    private var sut: AddProductViewModel!
    private var store: ProductStore!

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: "tracked_products")
        UserDefaults.standard.removeObject(forKey: "app_settings")
        sut = AddProductViewModel()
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

    func test_isValid_allFieldsFilled_returnsTrue() {
        sut.productName = "맥북"
        sut.productURL = "https://apple.com"
        sut.initialPrice = "2390000"

        XCTAssertTrue(sut.isValid)
    }

    func test_addProduct_validInput_returnsTrue() {
        sut.productName = "맥북 프로"
        sut.productURL = "https://apple.com"
        sut.initialPrice = "2390000"

        let result = sut.addProduct(to: store)

        XCTAssertTrue(result)
        XCTAssertEqual(store.products.count, 1)
        XCTAssertEqual(store.products.first?.name, "맥북 프로")
    }

    func test_addProduct_success_resetsForm() {
        sut.productName = "에어팟"
        sut.productURL = "https://apple.com"
        sut.initialPrice = "199000"

        _ = sut.addProduct(to: store)

        XCTAssertEqual(sut.productName, "")
        XCTAssertEqual(sut.productURL, "")
        XCTAssertEqual(sut.initialPrice, "")
    }

    func test_resetForm_clearsAllFields() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = "1000"
        sut.showError = true
        sut.errorMessage = "에러"

        sut.resetForm()

        XCTAssertEqual(sut.productName, "")
        XCTAssertEqual(sut.productURL, "")
        XCTAssertEqual(sut.initialPrice, "")
        XCTAssertFalse(sut.showError)
        XCTAssertEqual(sut.errorMessage, "")
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_isValid_emptyName_returnsFalse() {
        sut.productName = ""
        sut.productURL = "https://example.com"
        sut.initialPrice = "1000"

        XCTAssertFalse(sut.isValid)
    }

    func test_isValid_emptyURL_returnsFalse() {
        sut.productName = "테스트"
        sut.productURL = ""
        sut.initialPrice = "1000"

        XCTAssertFalse(sut.isValid)
    }

    func test_isValid_emptyPrice_returnsFalse() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = ""

        XCTAssertFalse(sut.isValid)
    }

    func test_isValid_nonNumericPrice_returnsFalse() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = "abc"

        XCTAssertFalse(sut.isValid)
    }

    func test_isValid_zeroPrice_returnsFalse() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = "0"

        XCTAssertFalse(sut.isValid)
    }

    func test_isValid_negativePrice_returnsFalse() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = "-1000"

        XCTAssertFalse(sut.isValid)
    }

    func test_addProduct_emptyName_showsError() {
        sut.productName = ""
        sut.productURL = "url"
        sut.initialPrice = "1000"

        let result = sut.addProduct(to: store)

        XCTAssertFalse(result)
        XCTAssertTrue(sut.showError)
        XCTAssertFalse(sut.errorMessage.isEmpty)
    }

    func test_addProduct_emptyURL_showsError() {
        sut.productName = "테스트"
        sut.productURL = ""
        sut.initialPrice = "1000"

        let result = sut.addProduct(to: store)

        XCTAssertFalse(result)
        XCTAssertTrue(sut.showError)
    }

    func test_addProduct_invalidPrice_showsError() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = "abc"

        let result = sut.addProduct(to: store)

        XCTAssertFalse(result)
        XCTAssertTrue(sut.showError)
    }

    func test_addProduct_zeroPriceBlocked_showsError() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = "0"

        let result = sut.addProduct(to: store)

        XCTAssertFalse(result)
        XCTAssertTrue(sut.showError)
    }

    func test_addProduct_freeUserOverLimit_showsError() {
        // 5개 먼저 추가
        for i in 1...5 {
            let vm = AddProductViewModel()
            vm.productName = "제품\(i)"
            vm.productURL = "url\(i)"
            vm.initialPrice = "\(i * 1000)"
            _ = vm.addProduct(to: store)
        }

        sut.productName = "초과"
        sut.productURL = "url"
        sut.initialPrice = "1000"
        let result = sut.addProduct(to: store)

        XCTAssertFalse(result)
        XCTAssertTrue(sut.showError)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_isValid_whitespaceOnlyName_returnsFalse() {
        sut.productName = "   "
        sut.productURL = "url"
        sut.initialPrice = "1000"

        XCTAssertFalse(sut.isValid)
    }

    func test_addProduct_trimmingWhitespace_trimmedNameSaved() {
        sut.productName = "  에어팟  "
        sut.productURL = "  https://apple.com  "
        sut.initialPrice = "199000"

        _ = sut.addProduct(to: store)

        XCTAssertEqual(store.products.first?.name, "에어팟")
        XCTAssertEqual(store.products.first?.url, "https://apple.com")
    }

    func test_isValid_verySmallPositivePrice_returnsTrue() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = "0.01"

        XCTAssertTrue(sut.isValid)
    }

    func test_addProduct_initialPriceRecordCreated() {
        sut.productName = "테스트"
        sut.productURL = "url"
        sut.initialPrice = "29900"

        _ = sut.addProduct(to: store)

        XCTAssertEqual(store.products.first?.priceHistory.count, 1)
        XCTAssertEqual(store.products.first?.currentPrice, 29900)
    }
}
