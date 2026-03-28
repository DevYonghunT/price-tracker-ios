import Foundation
import UserNotifications

/// 로컬 알림 관리 서비스
final class NotificationService {
    static let shared = NotificationService()

    private init() {}

    /// 알림 권한 요청
    func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            return granted
        } catch {
            return false
        }
    }

    /// 가격 하락 알림 발송
    func sendPriceDropNotification(product: Product, oldPrice: Double, newPrice: Double) {
        let content = UNMutableNotificationContent()
        content.title = "가격 하락 알림 💰"

        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "KRW"
        formatter.maximumFractionDigits = 0

        let oldFormatted = formatter.string(from: NSNumber(value: oldPrice)) ?? "\(Int(oldPrice))원"
        let newFormatted = formatter.string(from: NSNumber(value: newPrice)) ?? "\(Int(newPrice))원"
        let dropPercent = abs((newPrice - oldPrice) / oldPrice * 100)

        content.body = "\(product.name)\n\(oldFormatted) → \(newFormatted) (\(String(format: "%.1f", dropPercent))% 하락)"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "price_drop_\(product.id.uuidString)_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    /// 목표 가격 도달 알림 발송
    func sendTargetPriceNotification(product: Product, targetPrice: Double, currentPrice: Double) {
        let content = UNMutableNotificationContent()
        content.title = "목표 가격 도달! 🎯"

        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "KRW"
        formatter.maximumFractionDigits = 0

        let currentFormatted = formatter.string(from: NSNumber(value: currentPrice)) ?? "\(Int(currentPrice))원"
        content.body = "\(product.name)이(가) \(currentFormatted)에 도달했습니다!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "target_\(product.id.uuidString)_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    /// 보류 중인 알림 모두 제거
    func removeAllPendingNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
