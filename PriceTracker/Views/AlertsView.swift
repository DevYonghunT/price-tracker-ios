import SwiftUI

/// 알림 뷰 — 제품별 가격 알림 관리
struct AlertsView: View {
    @EnvironmentObject var store: ProductStore
    @StateObject private var viewModel = AlertsViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if store.products.isEmpty {
                    emptyState
                } else {
                    alertList
                }
            }
            .navigationTitle("가격 알림")
        }
    }

    // MARK: - 빈 상태

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "bell.slash")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)

            Text("추적 중인 제품이 없습니다")
                .font(.title3)
                .foregroundStyle(.secondary)

            Text("제품을 먼저 추가한 후 알림을 설정하세요")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - 알림 목록

    private var alertList: some View {
        List {
            // 알림 활성화된 제품
            let alertProducts = viewModel.productsWithAlerts(from: store.products)
            if !alertProducts.isEmpty {
                Section("활성 알림") {
                    ForEach(alertProducts) { product in
                        alertRow(product: product)
                    }
                }
            }

            // 전체 제품 (알림 토글 가능)
            Section("전체 제품") {
                ForEach(store.products) { product in
                    alertConfigRow(product: product)
                }
            }

            // 프리미엄 안내
            if !store.settings.isPremium {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(.yellow)
                            .font(.title2)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("프리미엄으로 업그레이드")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Text("매시간 가격 확인 + 고급 알림")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    /// 활성 알림 행
    private func alertRow(product: Product) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.fill")
                .foregroundStyle(Color.accentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(product.name)
                    .font(.subheadline)
                    .fontWeight(.medium)

                if product.alert.targetPrice > 0 {
                    Text("목표: \(PriceFormatter.format(product.alert.targetPrice))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if product.alert.alertOnAnyDrop {
                    Text("가격 하락 시 알림")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }

            Spacer()

            if let price = product.currentPrice {
                Text(PriceFormatter.format(price))
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// 제품별 알림 설정 행
    private func alertConfigRow(product: Product) -> some View {
        HStack(spacing: 12) {
            Image(systemName: product.category.iconName)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)

            Text(product.name)
                .font(.subheadline)
                .lineLimit(1)

            Spacer()

            Toggle("", isOn: Binding(
                get: { product.alert.isEnabled },
                set: { _ in
                    viewModel.toggleAlert(for: product, store: store)
                }
            ))
            .labelsHidden()
            .tint(Color.accentColor)
        }
    }

}
