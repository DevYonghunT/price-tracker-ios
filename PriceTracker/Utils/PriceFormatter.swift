import Foundation

/// 가격 포맷팅 유틸리티 — 앱 전역에서 사용하는 통합 가격 포맷터
enum PriceFormatter {
    /// 통화 형식으로 가격 포맷팅 (예: ₩2,390,000)
    static func format(_ price: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "KRW"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: price)) ?? "\(Int(price))원"
    }
}
