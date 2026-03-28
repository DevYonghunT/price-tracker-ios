import SwiftUI

/// 대시보드 뷰 — 추적 중인 제품 카드 목록
struct DashboardView: View {
    @EnvironmentObject var store: ProductStore
    @StateObject private var viewModel = DashboardViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()

                if store.products.isEmpty {
                    emptyStateView
                } else {
                    productListView
                }
            }
            .navigationTitle("Price Tracker")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    sortMenu
                }
            }
        }
    }

    // MARK: - 빈 상태 뷰

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "tag.slash")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)

            Text("추적 중인 제품이 없습니다")
                .font(.title3)
                .foregroundStyle(.secondary)

            Text("'추가' 탭에서 제품을 등록하세요")
                .font(.subheadline)
                .foregroundStyle(.tertiary)

            Button("샘플 데이터 불러오기") {
                store.loadSampleData()
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.accentColor)
        }
    }

    // MARK: - 제품 목록 뷰

    private var productListView: some View {
        VStack(spacing: 0) {
            // 카테고리 필터 스크롤
            categoryFilterBar

            // 검색 바
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("제품 검색...", text: $viewModel.searchText)
            }
            .padding(10)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal)
            .padding(.bottom, 8)

            // 제품 카드 리스트
            let filtered = viewModel.filteredProducts(from: store.products)
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(filtered) { product in
                        NavigationLink(destination: ProductDetailView(product: product)) {
                            ProductCardView(product: product)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
    }

    // MARK: - 카테고리 필터

    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // 전체 필터
                categoryChip(title: "전체", isSelected: viewModel.selectedCategory == nil) {
                    viewModel.selectedCategory = nil
                }

                ForEach(ProductCategory.allCases) { category in
                    categoryChip(
                        title: category.rawValue,
                        icon: category.iconName,
                        isSelected: viewModel.selectedCategory == category
                    ) {
                        viewModel.selectedCategory = category
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }

    private func categoryChip(title: String, icon: String? = nil, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon)
                        .font(.caption)
                }
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.accentColor : Color(.secondarySystemBackground))
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(Capsule())
        }
    }

    // MARK: - 정렬 메뉴

    private var sortMenu: some View {
        Menu {
            ForEach(DashboardViewModel.SortOption.allCases) { option in
                Button {
                    viewModel.sortOption = option
                } label: {
                    if viewModel.sortOption == option {
                        Label(option.rawValue, systemImage: "checkmark")
                    } else {
                        Text(option.rawValue)
                    }
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down.circle")
        }
    }
}

// MARK: - 제품 카드 컴포넌트

/// 제품 카드 뷰 — 대시보드 리스트에서 사용
struct ProductCardView: View {
    let product: Product

    var body: some View {
        HStack(spacing: 12) {
            // 카테고리 아이콘
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 48, height: 48)

                Image(systemName: product.category.iconName)
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
            }

            // 제품 정보
            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(1)

                Text(product.category.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // 가격 및 변동률
            VStack(alignment: .trailing, spacing: 4) {
                if let price = product.currentPrice {
                    Text(PriceFormatter.format(price))
                        .font(.subheadline)
                        .fontWeight(.bold)
                } else {
                    Text("가격 없음")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let change = product.priceChangePercent {
                    PriceChangeLabel(changePercent: change)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

}

/// 가격 변동률 라벨 컴포넌트
struct PriceChangeLabel: View {
    let changePercent: Double

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: changePercent < 0 ? "arrow.down.right" : changePercent > 0 ? "arrow.up.right" : "minus")
                .font(.caption2)
            Text(String(format: "%.1f%%", abs(changePercent)))
                .font(.caption)
                .fontWeight(.medium)
        }
        .foregroundStyle(changePercent < 0 ? .green : changePercent > 0 ? .red : .secondary)
    }
}
