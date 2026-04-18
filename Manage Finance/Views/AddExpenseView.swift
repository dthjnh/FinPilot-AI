import SwiftUI
import CoreData

struct AddExpenseView: View {
    @Environment(\.managedObjectContext) private var ctx
    @StateObject private var vm = ExpenseViewModel(context: PersistenceController.shared.container.viewContext)
    @FocusState private var fieldFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Nhập chi tiêu")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            TextField("ăn phở 50k, grab $10...", text: $vm.inputText)
                                .padding(12)
                                .background(Color(.systemGray6))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .focused($fieldFocused)
                                .submitLabel(.done)
                                .onSubmit { Task { await vm.parseExpense() } }

                            Button {
                                fieldFocused = false
                                Task { await vm.parseExpense() }
                            } label: {
                                if vm.isLoading {
                                    ProgressView()
                                        .frame(width: 44, height: 44)
                                } else {
                                    Image(systemName: "sparkles")
                                        .font(.system(size: 16, weight: .semibold))
                                        .frame(width: 44, height: 44)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .clipShape(Circle())
                            .disabled(vm.inputText.isEmpty || vm.isLoading)
                        }
                    }
                    .modernCard()

                    // MARK: Parsed result (✨ premium look)
                    if let parsed = vm.parsedExpense {
                        ParsedResultCard(parsed: parsed) {
                            vm.saveExpense()
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    // MARK: Error banner (✨ cleaner)
                    if let err = vm.errorMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text(err)
                                .font(.caption)
                        }
                        .foregroundStyle(.red)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    // MARK: Recent transactions
                    RecentExpensesSection()
                }
                .padding()
                .animation(.spring(duration: 0.4), value: vm.parsedExpense != nil)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Add Expense")
            .toolbar {
                ToolbarItem(placement: .keyboard) {
                    Button("Done") { fieldFocused = false }
                }
            }
            .alert("Đã lưu!", isPresented: $vm.showSuccess) {
                Button("OK") {}
            } message: {
                Text("Chi tiêu đã được lưu thành công.")
            }
        }
    }
}


private struct ParsedResultCard: View {
    let parsed: ParsedExpense
    let onSave: () -> Void

    var body: some View {
        VStack(spacing: 16) {

            HStack {
                Label("Kết quả phân tích", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.blue)
                Spacer()
            }

            // 💰 Amount (big + modern font)
            Text(parsed.amount.formatted(currency: parsed.currency))
                .font(.system(size: 30, weight: .bold, design: .rounded))

            Divider().opacity(0.3)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Danh mục")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    CategoryBadge(category: parsed.category)
                }

                Spacer()
            }

            Button(action: onSave) {
                Label("Lưu chi tiêu", systemImage: "checkmark.circle.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .modernCard()
    }
}

private struct RecentExpensesSection: View {

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(key: "date", ascending: false)],
        animation: .default
    )
    private var expenses: FetchedResults<ExpenseEntity>

    @State private var selectedExpense: ExpenseEntity?
    @Environment(\.managedObjectContext) private var ctx

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            Text("Gần đây")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            if expenses.isEmpty {
                ContentUnavailableView("Chưa có chi tiêu", systemImage: "tray")
                    .padding(.vertical)
            } else {

                LazyVStack(spacing: 10) {
                    ForEach(expenses.prefix(8)) { expense in
                        ExpenseRow(expense: expense)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedExpense = expense
                            }
                            .contextMenu {

                                // ✏️ EDIT
                                Button {
                                    selectedExpense = expense
                                } label: {
                                    Label("Sửa", systemImage: "pencil")
                                }

                                // 🗑 DELETE
                                Button(role: .destructive) {
                                    delete(expense)
                                } label: {
                                    Label("Xóa", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .sheet(item: $selectedExpense) { expense in
            EditExpenseView(expense: expense)
        }
    }

    private func delete(_ expense: ExpenseEntity) {
        withAnimation {
            ctx.delete(expense)
            try? ctx.save()
        }
    }
}

struct ExpenseRow: View {
    let expense: ExpenseEntity

    var category: ExpenseCategory {
        ExpenseCategory.from(expense.category ?? "Other")
    }
    
    var currency: String {
        expense.currency ?? "USD"
    }

    var body: some View {
        HStack(spacing: 14) {

            Image(systemName: category.icon)
                .foregroundStyle(category.color)
                .frame(width: 36, height: 36)
                .background(category.lightBackground)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.rawText ?? "Chi tiêu")
                    .font(.subheadline)
                    .lineLimit(1)

                Text(expense.date?.formatted(date: .abbreviated, time: .shortened) ?? "")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("-\(expense.amount.formatted(currency: currency))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.red)
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct CategoryBadge: View {
    let category: ExpenseCategory

    var body: some View {
        Label(category.rawValue, systemImage: category.icon)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(category.color)
            .background(category.lightBackground)
            .clipShape(Capsule())
    }
}
