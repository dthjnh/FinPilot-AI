//
//  EditExpenseView.swift
//  Manage Finance
//
//  Created by Admin on 18/4/26.
//
import SwiftUI

struct EditExpenseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var ctx

    @State private var rawText: String
    @State private var amount: Double
    @State private var category: ExpenseCategory
    @State private var currency: String

    let expense: ExpenseEntity

    init(expense: ExpenseEntity) {
        self.expense = expense
        _rawText = State(initialValue: expense.rawText ?? "")
        _amount = State(initialValue: expense.amount)
        _category = State(initialValue: ExpenseCategory.from(expense.category ?? "Other"))
        _currency = State(initialValue: expense.currency ?? "USD")
    }

    var body: some View {
        NavigationStack {
            Form {

                Section("Thông tin") {
                    TextField("Mô tả", text: $rawText)

                    TextField("Số tiền", value: $amount, format: .number)
                        .keyboardType(.decimalPad)

                    Picker("Danh mục", selection: $category) {
                        ForEach(ExpenseCategory.allCases) {
                            Text($0.rawValue).tag($0)
                        }
                    }

                    Picker("Tiền tệ", selection: $currency) {
                        Text("USD").tag("USD")
                        Text("VND").tag("VND")
                    }
                }
            }
            .navigationTitle("Chỉnh sửa")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Hủy") { dismiss() }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Lưu") {
                        save()
                        dismiss()
                    }
                }
            }
        }
    }

    private func save() {
        expense.rawText = rawText
        expense.amount = amount
        expense.category = category.rawValue
        expense.currency = currency

        try? ctx.save()
    }
}
