import CoreData
import SwiftUI

@MainActor
final class ChatViewModel: ObservableObject {

    @Published var messages:     [ChatMessage] = []
    @Published var inputText     = ""
    @Published var isLoading     = false
    @Published var errorMessage: String?

    private let context: NSManagedObjectContext
    private let currency: String

    init(context: NSManagedObjectContext, currency: String = "USD") {
        self.context = context
        self.currency = currency
        messages = [
            ChatMessage(role: .assistant,
                        text: "Xin chào! Tôi là trợ lý tài chính của bạn. Hỏi tôi bất cứ điều gì về chi tiêu của bạn nhé 💬")
        ]
    }

    func sendMessage() async {
        let question = inputText.trimmingCharacters(in: .whitespaces)
        guard !question.isEmpty else { return }

        messages.append(ChatMessage(role: .user, text: question))
        inputText   = ""
        isLoading   = true
        errorMessage = nil

        // Fetch all expenses for context
        let request = NSFetchRequest<ExpenseEntity>(entityName: "ExpenseEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        let expenses = (try? context.fetch(request)) ?? []

        do {
            let reply = try await AIService.shared.chat(question: question, expenses: expenses, currency: currency)
            messages.append(ChatMessage(role: .assistant, text: reply))
        } catch {
            errorMessage = error.localizedDescription
            messages.append(ChatMessage(role: .assistant,
                                        text: "❌ \(error.localizedDescription)"))
        }

        isLoading = false
    }

    func clearHistory() {
        messages = [
            ChatMessage(role: .assistant,
                        text: "Xin chào! Tôi là trợ lý tài chính của bạn. Hỏi tôi bất cứ điều gì về chi tiêu nhé 💬")
        ]
    }
}
