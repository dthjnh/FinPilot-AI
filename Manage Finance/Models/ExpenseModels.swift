import SwiftUI

// MARK: - Category

enum ExpenseCategory: String, CaseIterable, Identifiable {
    case food       = "Food"
    case transport  = "Transport"
    case shopping   = "Shopping"
    case bills      = "Bills"
    case daily      = "Daily"
    case other      = "Other"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .food:      return "fork.knife"
        case .transport: return "car.fill"
        case .shopping:  return "bag.fill"
        case .bills:     return "doc.text.fill"
        case .daily:     return "house.circle"
        case .other:     return "ellipsis.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .food:      return Color(hex: "639922")
        case .transport: return Color(hex: "378ADD")
        case .shopping:  return Color(hex: "D4537E")
        case .bills:     return Color(hex: "EF9F27")
        case .daily:     return Color(hex: "008080")
        case .other:     return Color(hex: "888780")
        }
    }

    var lightBackground: Color {
        switch self {
        case .food:      return Color(hex: "EAF3DE")
        case .transport: return Color(hex: "E6F1FB")
        case .shopping:  return Color(hex: "FBEAF0")
        case .bills:     return Color(hex: "FAEEDA")
        case .daily:     return Color(hex: "E6F1FB")
        case .other:     return Color(hex: "F1EFE8")
        }
    }

    static func from(_ string: String) -> ExpenseCategory {
        allCases.first { $0.rawValue.lowercased() == string.lowercased() } ?? .other
    }
}

// MARK: - Parsed Result

struct ParsedExpense {
    let amount: Double
    let category: ExpenseCategory
    let currency: String
}

// MARK: - Chat Message

struct ChatMessage: Identifiable {
    enum Role { case user, assistant }
    let id = UUID()
    let role: Role
    let text: String
}

// MARK: - Color hex init

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8)  & 0xFF) / 255
        let b = Double( rgb        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - Double formatting

extension Double {
    /// Returns "50,000 ₫" or "$50" based on currency
    func formatted(currency: String) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        f.maximumFractionDigits = currency == "USD" ? 2 : 0
        
        let num = f.string(from: NSNumber(value: self)) ?? "\(Int(self))"
        
        if currency == "USD" {
            return "$\(num)"
        } else {
            return "\(num) ₫"
        }
    }
    
    /// Returns "50,000 ₫" style string (legacy - VND only)
    var vndFormatted: String {
        formatted(currency: "VND")
    }

    /// Short form with currency: $1.2k, 1.2M ₫, etc.
    func shortFormatted(currency: String) -> String {
        if currency == "USD" {
            switch self {
            case 1_000_000...: return String(format: "$%.1fM", self / 1_000_000)
            case 1_000...:     return String(format: "$%.0fk", self / 1_000)
            default:           return String(format: "$%.2f", self)
            }
        } else {
            switch self {
            case 1_000_000...: return String(format: "%.1fM ₫", self / 1_000_000)
            case 1_000...:     return String(format: "%.0fk ₫", self / 1_000)
            default:           return "\(Int(self)) ₫"
            }
        }
    }
    
    /// Legacy short format (VND only)
    var shortFormatted: String {
        shortFormatted(currency: "VND")
    }
}
