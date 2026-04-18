import SwiftUI
import Charts

struct DashboardView: View {
    
    @AppStorage("monthly_budget") private var monthlyBudget: Double = 0
    @AppStorage("weekly_budget") private var weeklyBudget: Double = 0
    @AppStorage("total_saving") private var saving: Double = 0
    @AppStorage("app_currency") private var currency = "USD"
    
    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date, order: .reverse)],
        animation: .default
    )
    private var expenses: FetchedResults<ExpenseEntity>
    
    // MARK: - DATA
    
    var total: Double { expenses.reduce(0) { $0 + $1.amount } }
    
    var categorySummary: [(category: ExpenseCategory, total: Double)] {
        var totals: [ExpenseCategory: Double] = [:]
        
        for e in expenses {
            let cat = ExpenseCategory.from(e.category ?? "Other")
            totals[cat, default: 0] += e.amount
        }
        
        return totals
            .map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 }
    }
    
    var weeklyTotal: Double {
        let now = Date()
        return expenses.filter {
            guard let d = $0.date else { return false }
            return d >= Calendar.current.date(byAdding: .day, value: -7, to: now)!
        }
        .reduce(0) { $0 + $1.amount }
    }
    
    // MARK: - BODY
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    
                    // SAVING
                    if saving > 0 {
                        VStack(alignment: .leading, spacing: 10) {
                            
                            Label("Tiết kiệm", systemImage: "banknote.fill")
                                .font(.subheadline.weight(.semibold))
                            
                            Text(saving.formatted(currency: currency))
                                .font(.title2.weight(.bold))
                            
                        }
                        .modernCard()
                        .padding(.horizontal)
                    }
                    
                    // MONTHLY BUDGET
                    if monthlyBudget > 0 {
                        BudgetCard(
                            title: "Ngân sách tháng",
                            spent: total,
                            budget: monthlyBudget,
                            currency: currency
                        )
                    }
                    
                    
                    // WEEKLY BUDGET
                    if weeklyBudget > 0 {
                        BudgetCard(
                            title: "Ngân sách tuần",
                            spent: weeklyTotal,
                            budget: weeklyBudget,
                            currency: currency
                        )
                    }
                    
                    // SUMMARY
                    HStack(spacing: 12) {
                        SummaryCard(
                            title: "Tổng chi tiêu",
                            value: total.shortFormatted(currency: currency),
                            icon: "creditcard.fill",
                            color: .red
                        )
                        
                        SummaryCard(
                            title: "Giao dịch",
                            value: "\(expenses.count)",
                            icon: "list.bullet",
                            color: .blue
                        )
                    }
                    .padding(.horizontal)
                    
                    // CHART
                    VStack(alignment: .leading, spacing: 12) {
                        
                        Label("Chi tiêu theo danh mục", systemImage: "chart.pie.fill")
                            .font(.subheadline.weight(.semibold))
                        
                        Chart(categorySummary, id: \.category) { item in
                            SectorMark(
                                angle: .value("Total", item.total),
                                innerRadius: .ratio(0.6),
                                angularInset: 2
                            )
                            .foregroundStyle(item.category.color)
                        }
                        .frame(height: 180)
                        
                        // Legend
                        ForEach(categorySummary, id: \.category) { item in
                            HStack {
                                Circle()
                                    .fill(item.category.color)
                                    .frame(width: 10, height: 10)
                                
                                Text(item.category.rawValue)
                                
                                Spacer()
                                
                                Text(item.total.shortFormatted(currency: currency))
                            }
                            .font(.caption)
                        }
                        
                    }
                    .modernCard()
                    .padding(.horizontal)
                    
                    // TOP EXPENSE
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Chi tiêu lớn", systemImage: "arrow.up.circle.fill")
                            .font(.subheadline.weight(.semibold))
                        
                        ForEach(expenses.sorted { $0.amount > $1.amount }.prefix(5)) { expense in
                            ExpenseRow(expense: expense)
                        }
                    }
                    .modernCard()
                    .padding(.horizontal)
                    
                    Spacer(minLength: 20)
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Dashboard")
        }
    }
    
    
    // MARK: - Summary card
    
    private struct SummaryCard: View {
        let title: String
        let value: String
        let icon: String
        let color: Color
        
        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.title3)
                
                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .modernCard()
        }
    }
    
    // MARK: - Category row
    
    private struct CategoryRow: View {
        let item: (category: ExpenseCategory, total: Double)
        let total: Double
        let currency: String
        
        var fraction: Double { total > 0 ? item.total / total : 0 }
        
        var body: some View {
            VStack(spacing: 6) {
                
                HStack {
                    Label(item.category.rawValue, systemImage: item.category.icon)
                        .font(.subheadline)
                        .foregroundStyle(item.category.color)
                    
                    Spacer()
                    
                    Text(item.total.shortFormatted(currency: currency))
                        .font(.subheadline.weight(.semibold))
                    
                    Text("\(Int(fraction * 100))%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 32, alignment: .trailing)
                }
                
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(item.category.lightBackground)
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(item.category.color)
                            .frame(width: geo.size.width * fraction)
                    }
                }
                .frame(height: 6)
            }
        }
    }
    
    struct BudgetCard: View {
        let title: String
        let spent: Double
        let budget: Double
        let currency: String
        
        var progress: Double {
            min(spent / budget, 1)
        }
        
        var color: Color {
            switch progress {
            case 0..<0.5: return .green
            case 0.5..<0.8: return .orange
            default: return .red
            }
        }
        
        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                
                HStack {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .foregroundStyle(color)
                }
                
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.gray.opacity(0.2))
                        
                        RoundedRectangle(cornerRadius: 6)
                            .fill(color)
                            .frame(width: geo.size.width * progress)
                    }
                }
                .frame(height: 8)
                
                HStack {
                    Text("Đã dùng: \(spent.formatted(currency: currency))")
                    Spacer()
                    Text("Còn: \((budget - spent).formatted(currency: currency))")
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
            }
            .modernCard()
            .padding(.horizontal)
        }
    }
}
