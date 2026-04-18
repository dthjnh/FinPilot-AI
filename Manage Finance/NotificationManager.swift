//
//  NotificationManager.swift
//  Manage Finance
//
//  Created by Admin on 18/4/26.
//

import UserNotifications
import CoreData

final class NotificationManager {
    
    static let shared = NotificationManager()
    
    func requestPermission() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                print("Permission:", granted)
            }
    }

    func send(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }
    
    func scheduleWeeklyNotification(context: NSManagedObjectContext, currency: String) {

        let request = NSFetchRequest<ExpenseEntity>(entityName: "ExpenseEntity")
        let expenses = (try? context.fetch(request)) ?? []

        let weeklyBudget = UserDefaults.standard.double(forKey: "weekly_budget")
        let remaining = calculateRemaining(expenses: expenses, budget: weeklyBudget, days: 7)

        let content = UNMutableNotificationContent()
        content.title = "📊 Báo cáo tuần"
        content.body = "Tuần này bạn còn \(remaining.formatted(currency: currency)) 🎯"

        // 🔥 after 7 days (end of week)
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: 7 * 24 * 60 * 60,
            repeats: false
        )

        let req = UNNotificationRequest(
            identifier: "weekly_summary",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(req)
    }
    
    func scheduleMonthlyNotification(context: NSManagedObjectContext, currency: String) {

        let request = NSFetchRequest<ExpenseEntity>(entityName: "ExpenseEntity")
        let expenses = (try? context.fetch(request)) ?? []

        let monthlyBudget = UserDefaults.standard.double(forKey: "monthly_budget")
        let remaining = calculateRemaining(expenses: expenses, budget: monthlyBudget, days: 30)

        let content = UNMutableNotificationContent()
        content.title = "📅 Báo cáo tháng"
        content.body = "Tháng này bạn còn \(remaining.formatted(currency: currency)) 🎯"

        // 🔥 find last day of month
        let calendar = Calendar.current
        let now = Date()

        let range = calendar.range(of: .day, in: .month, for: now)!
        let lastDay = range.count

        var date = calendar.dateComponents([.year, .month], from: now)
        date.day = lastDay
        date.hour = 21

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: date,
            repeats: false
        )

        let req = UNNotificationRequest(
            identifier: "monthly_summary",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(req)
    }
    
    func scheduleDailyAINotification() {
        
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["daily_ai"])
        
        var date = DateComponents()
        date.hour = 22

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: date,
            repeats: true
        )

        let content = UNMutableNotificationContent()
        content.title = "💡 Gợi ý hôm nay"
        content.body = "Mở app để xem phân tích chi tiêu của bạn"

        let req = UNNotificationRequest(
            identifier: "daily_ai",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(req)
    }
    
    
    func calculateRemaining(
        expenses: [ExpenseEntity],
        budget: Double,
        days: Int
    ) -> Double {
        
        let now = Date()
        let total = expenses.filter {
            guard let d = $0.date else { return false }
            return d >= Calendar.current.date(byAdding: .day, value: -days, to: now)!
        }
        .reduce(0) { $0 + $1.amount }

        return max(budget - total, 0)
    }
}
