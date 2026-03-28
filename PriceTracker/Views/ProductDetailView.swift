import SwiftUI
import Charts

/// 제품 상세 뷰 — 가격 히스토리 차트 및 통계
struct ProductDetailView: View {
    @EnvironmentObject var store: ProductStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ProductDetailViewModel

    init(product: Product) {
        _viewModel = StateObject(wrappedValue: ProductDetailViewModel(product: product))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 제품 헤더
                productHeader

                // 가격 통계 카드
                priceStatsCard

                // 기간 필터
                periodPicker

                // 가격 차트
                priceChart

                // 가격 수동 추가 버튼
                addPriceButton

                // 알림 설정 카드
                alertSettingsCard
            }
            .padding()
        }
        .navigationTitle(viewModel.product.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        store.deleteProduct(id: viewModel.product.id)
                        dismiss()
                    } label: {
                        Label("제품 삭제", systemImage: "trash")
                    }

                    if let url = URL(string: viewModel.product.url) {
                        Link(destination: url) {
                            Label("웹에서 보기", systemImage: "safari")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $viewModel.showAddPrice) {
            addPriceSheet
        }
    }

    // MARK: - 제품 헤더

    private var productHeader: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 64, height: 64)

                Image(systemName: viewModel.product.category.iconName)
                    .font(.title)
                    .foregroundStyle(Color.accentColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.product.name)
                    .font(.title3)
                    .fontWeight(.bold)

                Text(viewModel.product.category.rawValue)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if let url = URL(string: viewModel.product.url) {
                    Text(url.host ?? viewModel.product.url)
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                        .lineLimit(1)
                }
            }

            Spacer()
        }
    }

    // MARK: - 가격 통계

    private var priceStatsCard: some View {
        let summary = viewModel.priceSummary

        return VStack(spacing: 12) {
            // 현재 가격 (대)
            if let current = summary.current {
                HStack(alignment: .firstTextBaseline) {
                    Text(PriceFormatter.format(current))
                        .font(.system(size: 34, weight: .bold, design: .rounded))

                    if let change = summary.changePercent {
                        PriceChangeLabel(changePercent: change)
                    }
                }
            }

            // 통계 그리드
            HStack(spacing: 0) {
                statItem(title: "최저가", value: summary.lowest.map { PriceFormatter.format($0) } ?? "-")
                Divider().frame(height: 40)
                statItem(title: "최고가", value: summary.highest.map { PriceFormatter.format($0) } ?? "-")
                Divider().frame(height: 40)
                statItem(title: "평균가", value: summary.average.map { PriceFormatter.format($0) } ?? "-")
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func statItem(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 기간 선택기

    private var periodPicker: some View {
        Picker("기간", selection: $viewModel.chartPeriod) {
            ForEach(ProductDetailViewModel.ChartPeriod.allCases) { period in
                Text(period.rawValue).tag(period)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - 가격 차트

    private var priceChart: some View {
        let records = viewModel.filteredPriceHistory

        return Group {
            if records.count >= 2 {
                Chart(records) { record in
                    LineMark(
                        x: .value("날짜", record.date),
                        y: .value("가격", record.price)
                    )
                    .foregroundStyle(Color.accentColor)
                    .interpolationMethod(.catmullRom)

                    AreaMark(
                        x: .value("날짜", record.date),
                        y: .value("가격", record.price)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor.opacity(0.3), Color.accentColor.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let price = value.as(Double.self) {
                                Text(shortPrice(price))
                                    .font(.caption2)
                            }
                        }
                    }
                }
                .frame(height: 220)
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("가격 데이터가 부족합니다")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("2개 이상의 가격 기록이 필요합니다")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .frame(height: 220)
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    // MARK: - 가격 수동 추가

    private var addPriceButton: some View {
        Button {
            viewModel.showAddPrice = true
        } label: {
            HStack {
                Image(systemName: "plus.circle.fill")
                Text("새 가격 기록 추가")
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.accentColor.opacity(0.15))
            .foregroundStyle(Color.accentColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var addPriceSheet: some View {
        NavigationStack {
            Form {
                Section("새 가격 입력") {
                    TextField("가격 (원)", text: $viewModel.newPriceText)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle("가격 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        viewModel.showAddPrice = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("추가") {
                        viewModel.addNewPrice(store: store)
                    }
                    .disabled((Double(viewModel.newPriceText) ?? 0) <= 0)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - 알림 설정

    private var alertSettingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("알림 설정")
                .font(.headline)

            Toggle("가격 하락 시 알림", isOn: Binding(
                get: { viewModel.product.alert.alertOnAnyDrop },
                set: { newValue in
                    var updated = viewModel.product
                    updated.alert.alertOnAnyDrop = newValue
                    updated.alert.isEnabled = newValue || updated.alert.targetPrice > 0
                    store.updateProduct(updated)
                    viewModel.product = updated
                }
            ))

            HStack {
                Text("목표 가격")
                Spacer()
                TextField("0", value: Binding(
                    get: { viewModel.product.alert.targetPrice },
                    set: { newValue in
                        var updated = viewModel.product
                        updated.alert.targetPrice = newValue
                        updated.alert.isEnabled = updated.alert.alertOnAnyDrop || newValue > 0
                        store.updateProduct(updated)
                        viewModel.product = updated
                    }
                ), format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 120)
                Text("원")
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 포맷터

    /// 차트 축 라벨용 축약 가격
    private func shortPrice(_ price: Double) -> String {
        if price >= 1_000_000 {
            return String(format: "%.0f만", price / 10_000)
        } else if price >= 10_000 {
            return String(format: "%.1f만", price / 10_000)
        } else {
            return "\(Int(price))"
        }
    }
}
