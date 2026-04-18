import SwiftUI
import CoreData

struct SettingsView: View {
    @AppStorage("openai_api_key") private var apiKey = ""
    @State private var isRevealed = false
    @FocusState private var keyFocused: Bool

    @FetchRequest(sortDescriptors: [])
    private var expenses: FetchedResults<ExpenseEntity>

    @Environment(\.managedObjectContext) private var ctx

    @State private var showDeleteConfirm = false

    var totalAmount: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        NavigationStack {
            Form {

                // MARK: API KEY
                Section {
                    VStack(alignment: .leading, spacing: 10) {

                        Label("OpenAI API Key", systemImage: "key.fill")
                            .font(.subheadline.weight(.semibold))

                        HStack(spacing: 8) {
                            Group {
                                if isRevealed {
                                    TextField("sk-...", text: $apiKey)
                                } else {
                                    SecureField("sk-...", text: $apiKey)
                                }
                            }
                            .font(.system(.caption, design: .monospaced))
                            .padding(10)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .focused($keyFocused)

                            Button {
                                isRevealed.toggle()
                            } label: {
                                Image(systemName: isRevealed ? "eye.slash" : "eye")
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if !apiKey.isEmpty {
                            Label("API key đã lưu", systemImage: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.green)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("AI Configuration")
                } footer: {
                    Text("Key được lưu trên thiết bị của bạn. Không chia sẻ công khai.")
                }

                // MARK: INFO
                Section {
                    InfoRow(title: "Tổng giao dịch", value: "\(expenses.count)")
                    InfoRow(title: "Tổng chi tiêu", value: formatAmount(totalAmount))
                    InfoRow(title: "Phiên bản", value: "1.0.0")
                    InfoRow(title: "AI Model", value: "gpt-4o-mini")
                } header: {
                    Text("Thông tin")
                }

                // MARK: DELETE DATA
                Section {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Xóa tất cả giao dịch", systemImage: "trash.fill")
                    }
                } header: {
                    Text("Dữ liệu")
                }

                // MARK: GUIDE
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cách lấy API key")
                            .font(.caption.weight(.semibold))

                        Text("1. Truy cập platform.openai.com")
                        Text("2. Đăng nhập / đăng ký")
                        Text("3. Vào API keys → Create new key")
                        Text("4. Copy và dán vào ô trên")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
                } header: {
                    Text("Hướng dẫn")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Settings")
            .confirmationDialog(
                "Xóa tất cả \(expenses.count) giao dịch?",
                isPresented: $showDeleteConfirm
            ) {
                Button("Xóa tất cả", role: .destructive) {
                    expenses.forEach { ctx.delete($0) }
                    PersistenceController.shared.save()
                }
            } message: {
                Text("Hành động này không thể hoàn tác.")
            }
        }
    }

    // MARK: - Safe formatter
    private func formatAmount(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let number = formatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
        return "$\(number)"
    }
}

// MARK: - Info Row

struct InfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }
}
