import Foundation

/// 제품 추가 뷰 모델
@MainActor
final class AddProductViewModel: ObservableObject {
    @Published var productName: String = ""
    @Published var productURL: String = ""
    @Published var selectedCategory: ProductCategory = .electronics
    @Published var initialPrice: String = ""
    @Published var showError: Bool = false
    @Published var errorMessage: String = ""

    /// 입력 유효성 검사
    var isValid: Bool {
        !productName.trimmingCharacters(in: .whitespaces).isEmpty
        && !productURL.trimmingCharacters(in: .whitespaces).isEmpty
        && Double(initialPrice) != nil
        && (Double(initialPrice) ?? 0) > 0
    }

    /// 제품 생성 및 스토어에 추가
    func addProduct(to store: ProductStore) -> Bool {
        // 입력값 검증
        let trimmedName = productName.trimmingCharacters(in: .whitespaces)
        let trimmedURL = productURL.trimmingCharacters(in: .whitespaces)

        guard !trimmedName.isEmpty else {
            showValidationError("제품 이름을 입력해주세요.")
            return false
        }

        guard !trimmedURL.isEmpty else {
            showValidationError("제품 URL을 입력해주세요.")
            return false
        }

        guard let price = Double(initialPrice), price > 0 else {
            showValidationError("올바른 가격을 입력해주세요.")
            return false
        }

        // 무료 사용자 제한 확인
        guard store.canAddProduct else {
            showValidationError("무료 사용자는 최대 \(AppSettings.freeProductLimit)개까지 추적할 수 있습니다. 프리미엄으로 업그레이드하세요.")
            return false
        }

        let initialRecord = PriceRecord(price: price)
        let product = Product(
            name: trimmedName,
            url: trimmedURL,
            category: selectedCategory,
            priceHistory: [initialRecord]
        )

        let success = store.addProduct(product)
        if success {
            resetForm()
        }
        return success
    }

    /// 폼 초기화
    func resetForm() {
        productName = ""
        productURL = ""
        selectedCategory = .electronics
        initialPrice = ""
        showError = false
        errorMessage = ""
    }

    private func showValidationError(_ message: String) {
        errorMessage = message
        showError = true
    }
}
