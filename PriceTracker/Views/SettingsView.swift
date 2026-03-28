import SwiftUI

/// 설정 뷰 — 프리미엄 구독, 알림, 앱 설정
struct SettingsView: View {
    @EnvironmentObject var store: ProductStore
    @EnvironmentObject var storeService: StoreService
    @State private var showPremiumAlert: Bool = false
    @State private var showResetConfirmation: Bool = false

    var body: some View {
        NavigationStack {
            List {
                // MARK: - 프리미엄 섹션
                Section {
                    premiumCard
                } header: {
                    Text("구독")
                }

                // MARK: - 알림 설정
                Section("알림") {
                    Toggle("푸시 알림", isOn: Binding(
                        get: { store.settings.notificationsEnabled },
                        set: { _ in
                            store.toggleNotifications()
                            if store.settings.notificationsEnabled {
                                Task {
                                    await NotificationService.shared.requestPermission()
                                }
                            } else {
                                // 알림 비활성화 시 보류 중인 알림 모두 제거
                                NotificationService.shared.removeAllPendingNotifications()
                            }
                        }
                    ))
                    .tint(Color.accentColor)

                    HStack {
                        Text("가격 확인 주기")
                        Spacer()
                        Text(checkIntervalText)
                            .foregroundStyle(.secondary)
                    }
                }

                // MARK: - 데이터 관리
                Section("데이터") {
                    HStack {
                        Text("추적 중인 제품")
                        Spacer()
                        Text("\(store.products.count)개")
                            .foregroundStyle(.secondary)
                    }

                    Button("샘플 데이터 불러오기") {
                        store.loadSampleData()
                    }

                    Button("전체 데이터 초기화", role: .destructive) {
                        showResetConfirmation = true
                    }
                }

                // MARK: - 앱 정보
                Section("앱 정보") {
                    HStack {
                        Text("버전")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("개발")
                        Spacer()
                        Text("Team Entangle")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("설정")
            .alert("데이터 초기화", isPresented: $showResetConfirmation) {
                Button("삭제", role: .destructive) {
                    store.removeAllProducts()
                }
                Button("취소", role: .cancel) {}
            } message: {
                Text("모든 추적 데이터가 삭제됩니다. 이 작업은 되돌릴 수 없습니다.")
            }
        }
    }

    // MARK: - 프리미엄 카드

    private var premiumCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: store.settings.isPremium ? "crown.fill" : "crown")
                            .foregroundStyle(.yellow)
                        Text(store.settings.isPremium ? "Premium" : "Free")
                            .font(.headline)
                            .fontWeight(.bold)
                    }

                    if store.settings.isPremium {
                        Text("무제한 추적 + 매시간 가격 확인")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("최대 \(AppSettings.freeProductLimit)개 제품 / 일 1회 확인")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
            }

            if !store.settings.isPremium {
                // 프리미엄 혜택 목록
                VStack(alignment: .leading, spacing: 6) {
                    premiumFeatureRow(icon: "infinity", text: "무제한 제품 추적")
                    premiumFeatureRow(icon: "clock.arrow.circlepath", text: "매시간 가격 확인")
                    premiumFeatureRow(icon: "bell.badge", text: "고급 알림 설정")
                    premiumFeatureRow(icon: "chart.line.uptrend.xyaxis", text: "상세 가격 분석")
                }
                .padding(.vertical, 4)
            }

            if !store.settings.isPremium {
                // 구매 버튼
                Button {
                    Task {
                        await storeService.purchasePremium()
                    }
                } label: {
                    HStack {
                        if storeService.isPurchasing {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text(premiumPriceText)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .disabled(storeService.isPurchasing || storeService.premiumProduct == nil)

                // 구매 복원
                Button {
                    Task {
                        await storeService.restorePurchases()
                    }
                } label: {
                    Text("이전 구매 복원")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private func premiumFeatureRow(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(Color.accentColor)
                .frame(width: 20)
            Text(text)
                .font(.caption)
        }
    }

    /// 프리미엄 가격 텍스트
    private var premiumPriceText: String {
        if let product = storeService.premiumProduct {
            return "Premium 업그레이드 — \(product.displayPrice)/월"
        }
        return "Premium 업그레이드 — \(AppSettings.premiumMonthlyPrice)/월"
    }

    private var checkIntervalText: String {
        let hours = store.settings.checkIntervalHours
        if hours == 1 {
            return "매시간"
        } else if hours == 24 {
            return "1일 1회"
        } else {
            return "\(hours)시간마다"
        }
    }
}
