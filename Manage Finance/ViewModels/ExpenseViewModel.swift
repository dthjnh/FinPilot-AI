import CoreData
import SwiftUI

@MainActor
final class ExpenseViewModel: ObservableObject {

    // MARK: - Published state
    @Published var inputText       = ""
    @Published var parsedExpense:  ParsedExpense?
    @Published var isLoading       = false
    @Published var errorMessage:   String?
    @Published var showSuccess     = false

    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // MARK: - Parse via AI

    func parseExpense() async {
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        isLoading    = true
        errorMessage = nil

        do {
            parsedExpense = try await AIService.shared.parseExpense(from: inputText)
        } catch {
            errorMessage  = error.localizedDescription
            parsedExpense = nil
        }

        isLoading = false
    }

    // MARK: - Save to Core Data

    func saveExpense() {
        guard let parsed = parsedExpense else { return }

        let entity       = ExpenseEntity(context: context)
        entity.rawText   = inputText
        entity.amount    = parsed.amount
        entity.category  = parsed.category.rawValue
        entity.currency  = parsed.currency
        entity.date      = Date()

        PersistenceController.shared.save()

        // Reset
        inputText     = ""
        parsedExpense = nil
        showSuccess   = true
    }

    // MARK: - Delete

    func delete(_ expense: ExpenseEntity) {
        context.delete(expense)
        PersistenceController.shared.save()
    }

    // MARK: - Category summary from a list

    func categorySummary(from expenses: [ExpenseEntity]) -> [(category: ExpenseCategory, total: Double)] {
        var totals: [ExpenseCategory: Double] = [:]
        for e in expenses {
            let cat = ExpenseCategory.from(e.category ?? "Other")
            totals[cat, default: 0] += e.amount
        }
        return totals
            .map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 }
    }
}
