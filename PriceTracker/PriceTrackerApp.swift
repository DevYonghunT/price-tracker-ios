import SwiftUI
import Combine

/// AI Price Tracker 앱 진입점
@main
struct PriceTrackerApp: App {
    @StateObject private var store = ProductStore()
    private let storeService = StoreService.shared

    init() {
        // 탭바 외형 설정
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithDefaultBackground()
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance

        // 네비게이션바 외형 설정
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithDefaultBackground()
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(storeService)
                .preferredColorScheme(.dark)
                .tint(Color("AccentColor"))
                .onAppear {
                    // 알림 권한 요청
                    Task {
                        await NotificationService.shared.requestPermission()
                    }
                }
        }
    }
}
