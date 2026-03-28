import SwiftUI

/// 메인 탭 뷰 — 앱의 루트 네비게이션
struct ContentView: View {
    @EnvironmentObject var store: ProductStore

    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("대시보드", systemImage: "chart.bar.fill")
                }

            AddProductView()
                .tabItem {
                    Label("추가", systemImage: "plus.circle.fill")
                }

            AlertsView()
                .tabItem {
                    Label("알림", systemImage: "bell.fill")
                }

            SettingsView()
                .tabItem {
                    Label("설정", systemImage: "gearshape.fill")
                }
        }
        .tint(Color.accentColor)
    }
}
