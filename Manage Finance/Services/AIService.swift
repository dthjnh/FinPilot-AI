import Foundation
import CoreData

final class AIService {
    
    static let shared = AIService()
    private init() {}
    
    private var apiKey: String {
        UserDefaults.standard.string(forKey: "openai_api_key") ?? ""
    }
    
    private let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!
    private let model = "gpt-4o-mini"
    
    func parseExpense(from text: String) async throws -> ParsedExpense {
        
        // Detect currency BEFORE calling AI
        let hasDollarSign = text.contains("$") || text.lowercased().contains("dollar") || text.lowercased().contains("usd")
        let detectedCurrency = hasDollarSign ? "USD" : "VND"
        
        let systemPrompt = """
        You are an expense parser. Extract amount and category from user input.
        
        AMOUNT CONVERSION RULES:
        1. If input contains $ or dollar or USD:
           - Keep amount as-is (e.g., "$5" = 5, "$12.50" = 12.5, "$1.5k" = 1500)
        
        2. If input does NOT contain $:
           - Assume Vietnamese dong
           - k or K = multiply by 1000
           - m or M = multiply by 1000000
           - Examples: "50k" = 50000, "2m" = 2000000, "5000" = 5000
        
        Categories: Food, Transport, Shopping, Bills, Daily, Other
        
        Key examples:
        - "coffee $5" → {"amount": 5, "category": "Food"}
        - "ăn phở 50k" → {"amount": 50000, "category": "Food"}
        - "hôm nay xài $50" → {"amount": 50, "category": "Daily"}
        - "hôm nay xài 50k" → {"amount": 50000, "category": "Daily"}
        - "grab $15" → {"amount": 15, "category": "Transport"}
        - "grab 35k" → {"amount": 35000, "category": "Transport"}
        
        Return ONLY JSON:
        {"amount": <number>, "category": "<category>"}
        """
        
        let messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": text]
        ]
        
        let raw = try await callAPI(messages: messages, maxTokens: 100)
        
        let clean = raw
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Parse JSON - only amount and category (NO currency from AI)
        guard let data = clean.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let amount = json["amount"] as? Double ?? (json["amount"] as? Int).map(Double.init),
              let catString = json["category"] as? String
        else {
            throw AIError.parseFailure
        }
        
        // Return with detected currency (not from AI)
        return ParsedExpense(
            amount: amount,
            category: ExpenseCategory.from(catString),
            currency: detectedCurrency
        )
    }
    
    // MARK: - Parse Budget

    func parseBudget(from text: String) async throws -> Double? {
        
        let systemPrompt = """
        Extract ONLY the budget amount from the user input.

        Rules:
        - If input contains $ → return USD value
        - If no $ → assume VND (k=1000, m=1000000)
        - If no budget mentioned → return 0

        Examples:
        "budget 1000" → 1000
        "$500" → 500
        "ngân sách 2 triệu" → 2000000
        "budget tháng này 800" → 800

        Return ONLY a number. No text.
        """

        let messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": text]
        ]

        let raw = try await callAPI(messages: messages, maxTokens: 50)

        let clean = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```", with: "")

        return Double(clean)
    }

    func parseBudgetWithPeriod(from text: String) async throws -> (amount: Double, period: String)? {
        
        let systemPrompt = """
        Extract budget amount AND period from user input.

        Period rules:
        - "week", "tuần" → weekly
        - "month", "tháng" → monthly
        - If not specified → monthly

        Amount rules:
        - $ = USD
        - no $ = VND (k=1000, m=1000000)

        Examples:
        "budget 500" → {"amount": 500, "period": "monthly"}
        "budget week 200" → {"amount": 200, "period": "weekly"}
        "ngân sách tuần 2 triệu" → {"amount": 2000000, "period": "weekly"}

        Return ONLY JSON:
        {"amount": number, "period": "weekly|monthly"}
        """

        let messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": text]
        ]

        let raw = try await callAPI(messages: messages, maxTokens: 100)

        let clean = raw
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = clean.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let amount = json["amount"] as? Double ?? (json["amount"] as? Int).map(Double.init),
              let period = json["period"] as? String
        else {
            return nil
        }

        return (amount, period)
    }
    
    // MARK: - Parse Saving

    func parseSaving(from text: String) async throws -> Double? {

        let systemPrompt = """
        Extract saving amount from user input.

        Rules:
        - $ = USD
        - no $ = VND (k=1000, m=1000000)
        - if not saving → return 0

        Examples:
        "save 200" → 200
        "saving $100" → 100
        "tiết kiệm 2 triệu" → 2000000

        Return ONLY number.
        """

        let messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": text]
        ]

        let raw = try await callAPI(messages: messages, maxTokens: 50)

        let clean = raw
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return Double(clean.filter { "0123456789.".contains($0) })
    }
    
    // MARK: - Chatbot response
    
    func chat(question: String, expenses: [ExpenseEntity], currency: String) async throws -> String {
        let expenseJSON = buildExpenseContext(expenses)
        
        let symbol = currency == "USD" ? "$" : "₫"
        
        let systemPrompt = """
        You are a smart personal finance assistant.
        
        Currency rules:
        - All amounts are in \(currency)
        - Use symbol: \(symbol)
        - NEVER use ₫ if currency is USD
        - NEVER mix currencies
        
        You are given a list of expenses in JSON format.
        
        Categories explained:
        - Food: Eating and drinking expenses
        - Transport: Travel, gas, ride-sharing
        - Shopping: Purchases, clothes, items
        - Bills: Rent, utilities, subscriptions
        - Daily: Daily pocket money, miscellaneous spending
        - Other: Everything else
        
        Your job:
        - Analyze spending patterns
        - Answer in Vietnamese language
        - Be helpful and conversational
        - Use specific numbers from the data
        - Keep answers to 3-4 sentences maximum
        
        Rules:
        - Do NOT return JSON or code
        - Return only plain text in Vietnamese
        - Base your answer on the provided data
        
        Example responses:
        Q: Tôi tiêu nhiều nhất vào đâu?
        A: Bạn chi tiêu nhiều nhất cho Ăn uống với 500,000₫. Tiếp theo là Di chuyển với 200,000₫.
        
        Q: Tháng này tôi chi bao nhiêu?
        A: Tháng này bạn đã chi tổng cộng 1,200,000₫ qua 15 giao dịch. Trung bình 80,000₫/ngày.
        """
        
        let userPrompt = """
        Câu hỏi của người dùng:
        \(question)
        
        Dữ liệu chi tiêu (JSON):
        \(expenseJSON)
        """
        
        let messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": userPrompt]
        ]
        
        return try await callAPI(messages: messages, maxTokens: 300)
    }
    
    // MARK: - API Call
    
    private func callAPI(messages: [[String: String]], maxTokens: Int) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingAPIKey }
        
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "model": model,
            "messages": messages,
            "max_tokens": maxTokens,
            "temperature": 0.3
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw AIError.networkError
        }
        
        if http.statusCode == 401 {
            throw AIError.invalidAPIKey
        }
        
        if http.statusCode != 200 {
            let msg = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AIError.serverError("HTTP \(http.statusCode): \(msg)")
        }
        
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let content = message["content"] as? String
        else {
            throw AIError.parseFailure
        }
        
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    // MARK: - Build expense context
    
    private func buildExpenseContext(_ expenses: [ExpenseEntity]) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        
        let items = expenses.prefix(50).map { expense -> [String: Any] in
            [
                "amount": expense.amount,
                "category": expense.category ?? "Other",
                "date": formatter.string(from: expense.date ?? Date())
            ]
        }
        
        guard let data = try? JSONSerialization.data(withJSONObject: items),
              let str = String(data: data, encoding: .utf8)
        else {
            return "[]"
        }
        
        return str
    }
}

// MARK: - Errors

enum AIError: LocalizedError {
    case missingAPIKey
    case invalidAPIKey
    case parseFailure
    case networkError
    case serverError(String)
    
    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Chưa có API key. Vào Settings để nhập key."
        case .invalidAPIKey:
            return "API key không hợp lệ. Kiểm tra lại trong Settings."
        case .parseFailure:
            return "Không đọc được phản hồi từ AI."
        case .networkError:
            return "Lỗi kết nối mạng."
        case .serverError(let msg):
            return "Lỗi server: \(msg)"
        }
    }
}
