import SwiftUI
import Charts

import SwiftUI
import Charts

struct DashboardView: View {
    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date, order: .reverse)],
        animation: .default
    )
    private var expenses: FetchedResults<ExpenseEntity>

    @State private var selectedPeriod: Period = .month

    enum Period: String, CaseIterable {
        case week = "7 ngày"
        case month = "Tháng này"
        case all = "Tất cả"
    }

    var filtered: [ExpenseEntity] {
        let now = Date()
        return expenses.filter { e in
            guard let d = e.date else { return false }
            switch selectedPeriod {
            case .week:  return d >= Calendar.current.date(byAdding: .day, value: -7, to: now)!
            case .month: return d >= Calendar.current.date(byAdding: .month, value: -1, to: now)!
            case .all:   return true
            }
        }
    }

    var total: Double { filtered.reduce(0) { $0 + $1.amount } }
    var count: Int { filtered.count }

    var primaryCurrency: String {
        let currencies = filtered.compactMap { $0.currency }
        let counts = Dictionary(grouping: currencies, by: { $0 }).mapValues { $0.count }
        return counts.max(by: { $0.value < $1.value })?.key ?? "USD"
    }

    var hasMixedCurrencies: Bool {
        Set(filtered.compactMap { $0.currency }).count > 1
    }

    var categorySummary: [(category: ExpenseCategory, total: Double)] {
        var totals: [ExpenseCategory: Double] = [:]
        for e in filtered {
            let cat = ExpenseCategory.from(e.category ?? "Other")
            totals[cat, default: 0] += e.amount
        }
        return totals.map { ($0.key, $0.value) }.sorted { $0.1 > $1.1 }
    }

    var dailyData: [(day: Date, total: Double)] {
        var dict: [Date: Double] = [:]
        let cal = Calendar.current
        for e in filtered {
            guard let d = e.date else { continue }
            dict[cal.startOfDay(for: d), default: 0] += e.amount
        }
        return dict.map { ($0.key, $0.value) }.sorted { $0.day < $1.day }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // MARK: Period Picker (cleaner)
                    Picker("Period", selection: $selectedPeriod) {
                        ForEach(Period.allCases, id: \.self) {
                            Text($0.rawValue).tag($0)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    HStack(spacing: 12) {
                        SummaryCard(
                            title: "Tổng chi tiêu",
                            value: hasMixedCurrencies
                                ? total.shortFormatted(currency: primaryCurrency) + " *"
                                : total.shortFormatted(currency: primaryCurrency),
                            icon: "creditcard.fill",
                            color: .red
                        )

                        SummaryCard(
                            title: "Giao dịch",
                            value: "\(count)",
                            icon: "list.bullet",
                            color: .blue
                        )
                    }
                    .padding(.horizontal)

                    if hasMixedCurrencies {
                        Text("* Nhiều loại tiền tệ")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                    }

                    if filtered.isEmpty {
                        ContentUnavailableView("Không có dữ liệu", systemImage: "chart.bar")
                            .padding(.vertical, 40)
                    } else {

                        // MARK: Daily Chart (✨ modern card)
                        if dailyData.count > 1 {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Chi tiêu theo ngày", systemImage: "chart.line.uptrend.xyaxis")
                                    .font(.subheadline.weight(.semibold))

                                Chart(dailyData, id: \.day) { item in
                                    BarMark(
                                        x: .value("Day", item.day, unit: .day),
                                        y: .value("Amount", item.total)
                                    )
                                    .foregroundStyle(.blue.gradient)
                                    .cornerRadius(4)
                                }
                                .frame(height: 180)
                            }
                            .modernCard()
                            .padding(.horizontal)
                        }

                        // MARK: Category Breakdown (✨ clean)
                        VStack(alignment: .leading, spacing: 14) {
                            Label("Theo danh mục", systemImage: "chart.pie.fill")
                                .font(.subheadline.weight(.semibold))

                            Chart(categorySummary, id: \.category) { item in
                                SectorMark(
                                    angle: .value("Total", item.total),
                                    innerRadius: .ratio(0.6)
                                )
                                .foregroundStyle(item.category.color)
                            }
                            .frame(height: 160)

                            Divider().opacity(0.3)

                            ForEach(categorySummary, id: \.category) { item in
                                CategoryRow(item: item, total: total, currency: primaryCurrency)
                            }
                        }
                        .modernCard()
                        .padding(.horizontal)

                        // MARK: Top Expenses (✨ clean list)
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Chi tiêu lớn", systemImage: "arrow.up.circle.fill")
                                .font(.subheadline.weight(.semibold))

                            ForEach(filtered.sorted { $0.amount > $1.amount }.prefix(5)) { expense in
                                ExpenseRow(expense: expense)
                            }
                        }
                        .modernCard()
                        .padding(.horizontal)
                    }

                    Spacer(minLength: 20)
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Dashboard")
        }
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
