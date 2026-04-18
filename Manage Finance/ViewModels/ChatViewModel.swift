import CoreData
import SwiftUI

@MainActor
final class ChatViewModel: ObservableObject {

    @AppStorage("app_currency") private var currency = "USD"

    @Published var messages: [ChatMessage] = []
    @Published var inputText = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
        messages = [
            ChatMessage(
                role: .assistant,
                text: "Xin chào! Tôi là trợ lý tài chính của bạn. Bạn có thể đặt ngân sách theo tuần hoặc tháng 💬"
            )
        ]
    }

    func sendMessage() async {
        let question = inputText.trimmingCharacters(in: .whitespaces)
        guard !question.isEmpty else { return }

        messages.append(ChatMessage(role: .user, text: question))
        inputText = ""
        isLoading = true
        errorMessage = nil

        let lower = question.lowercased()
        // SAVING DETECTION FIRST
        if lower.contains("save") || lower.contains("saving") || lower.contains("tiết kiệm") {

            if let amount = try? await AIService.shared.parseSaving(from: question),amount > 0 {

                let current = UserDefaults.standard.double(forKey: "total_saving")
                let newTotal = current + amount

                UserDefaults.standard.set(newTotal, forKey: "total_saving")

                messages.append(
                    ChatMessage(
                        role: .assistant,
                        text: "💰 Đã thêm tiết kiệm \(amount.formatted(currency: currency)). Tổng tiết kiệm: \(newTotal.formatted(currency: currency))"
                    )
                )

                isLoading = false
                return
            }
        }

        // Budget detection (WEEK + MONTH together)
        if let amount = try? await AIService.shared.parseBudget(from: question),
           amount > 0 {

            if lower.contains("week") || lower.contains("tuần") {
                UserDefaults.standard.set(amount, forKey: "weekly_budget")

                messages.append(
                    ChatMessage(
                        role: .assistant,
                        text: "📅 Ngân sách tuần: \(amount.formatted(currency: currency))"
                    )
                )
                
                NotificationManager.shared.scheduleWeeklyNotification(
                    context: context,
                    currency: currency
                )

            } else {
                UserDefaults.standard.set(amount, forKey: "monthly_budget")

                messages.append(
                    ChatMessage(
                        role: .assistant,
                        text: "📆 Ngân sách tháng: \(amount.formatted(currency: currency))"
                    )
                )
                NotificationManager.shared.scheduleMonthlyNotification(
                    context: context,
                    currency: currency
                    )
            }

            isLoading = false
            return
        }

        // Normal chat
        let request = NSFetchRequest<ExpenseEntity>(entityName: "ExpenseEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        let expenses = (try? context.fetch(request)) ?? []

        do {
            let reply = try await AIService.shared.chat(
                question: question,
                expenses: expenses,
                currency: currency
            )

            messages.append(ChatMessage(role: .assistant, text: reply))
        } catch {
            errorMessage = error.localizedDescription
            messages.append(
                ChatMessage(role: .assistant,
                            text: "❌ \(error.localizedDescription)")
            )
        }

        isLoading = false
    }

    func clearHistory() {
        messages = [
            ChatMessage(
                role: .assistant,
                text: "Xin chào! Tôi là trợ lý tài chính của bạn 💬"
            )
        ]
    }
    

}
