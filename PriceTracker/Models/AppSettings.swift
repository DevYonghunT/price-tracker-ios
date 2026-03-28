import Foundation

/// 앱 설정 모델
struct AppSettings: Codable {
    /// 프리미엄 구독 여부
    var isPremium: Bool
    /// 알림 활성화 여부
    var notificationsEnabled: Bool
    /// 가격 확인 주기 (시간 단위)
    var checkIntervalHours: Int
    /// 다크 모드 강제 여부
    var forceDarkMode: Bool

    /// 무료 사용자 최대 추적 가능 제품 수
    static let freeProductLimit = 5
    /// 무료 사용자 가격 확인 주기 (24시간)
    static let freeCheckIntervalHours = 24
    /// 프리미엄 사용자 가격 확인 주기 (1시간)
    static let premiumCheckIntervalHours = 1
    /// 프리미엄 월 구독 가격
    static let premiumMonthlyPrice = "$1.99"

    init(
        isPremium: Bool = false,
        notificationsEnabled: Bool = true,
        checkIntervalHours: Int = freeCheckIntervalHours,
        forceDarkMode: Bool = true
    ) {
        self.isPremium = isPremium
        self.notificationsEnabled = notificationsEnabled
        self.checkIntervalHours = checkIntervalHours
        self.forceDarkMode = forceDarkMode
    }
}
