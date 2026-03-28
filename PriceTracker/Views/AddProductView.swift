import SwiftUI

/// 제품 추가 뷰 — 새로운 제품 등록 폼
struct AddProductView: View {
    @EnvironmentObject var store: ProductStore
    @StateObject private var viewModel = AddProductViewModel()
    @State private var showSuccess: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - 제품 정보 섹션
                Section {
                    TextField("제품 이름", text: $viewModel.productName)
                        .textInputAutocapitalization(.never)

                    TextField("제품 URL", text: $viewModel.productURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    TextField("현재 가격 (원)", text: $viewModel.initialPrice)
                        .keyboardType(.numberPad)
                } header: {
                    Text("제품 정보")
                } footer: {
                    if !store.settings.isPremium {
                        Text("무료 사용자: \(store.remainingFreeSlots)개 추가 가능 (최대 \(AppSettings.freeProductLimit)개)")
                            .foregroundStyle(.secondary)
                    }
                }

                // MARK: - 카테고리 선택 섹션
                Section("카테고리") {
                    Picker("카테고리", selection: $viewModel.selectedCategory) {
                        ForEach(ProductCategory.allCases) { category in
                            Label(category.rawValue, systemImage: category.iconName)
                                .tag(category)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                // MARK: - 추가 버튼
                Section {
                    Button {
                        let success = viewModel.addProduct(to: store)
                        if success {
                            showSuccess = true
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label("제품 추가", systemImage: "plus.circle.fill")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(!viewModel.isValid)
                    .listRowBackground(
                        viewModel.isValid
                            ? Color.accentColor
                            : Color.accentColor.opacity(0.3)
                    )
                    .foregroundStyle(.white)
                }
            }
            .navigationTitle("제품 추가")
            .alert("오류", isPresented: $viewModel.showError) {
                Button("확인", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage)
            }
            .alert("추가 완료", isPresented: $showSuccess) {
                Button("확인", role: .cancel) {}
            } message: {
                Text("제품이 추적 목록에 추가되었습니다.")
            }
        }
    }
}
