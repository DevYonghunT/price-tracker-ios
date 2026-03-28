import Foundation

/// 알림 뷰 모델 — 제품별 알림 설정 관리
@MainActor
final class AlertsViewModel: ObservableObject {
    /// 알림이 설정된 제품만 필터링
    func productsWithAlerts(from products: [Product]) -> [Product] {
        products.filter { $0.alert.isEnabled }
    }

    /// 제품의 알림 토글
    func toggleAlert(for product: Product, store: ProductStore) {
        var updated = product
        updated.alert.isEnabled.toggle()
        store.updateProduct(updated)
    }

    /// 목표 가격 업데이트
    func updateTargetPrice(for product: Product, targetPrice: Double, store: ProductStore) {
        var updated = product
        updated.alert.targetPrice = targetPrice
        store.updateProduct(updated)
    }

    /// 가격 하락 시 알림 토글
    func toggleAnyDropAlert(for product: Product, store: ProductStore) {
        var updated = product
        updated.alert.alertOnAnyDrop.toggle()
        store.updateProduct(updated)
    }
}
