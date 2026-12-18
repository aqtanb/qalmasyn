import Foundation


struct ImpactStats {

    // MARK: - Constants

    private enum Constants {
        
        static let kilogramsPerPortion = 0.5
        
        static let co2PerKilogram = 2.5
    }

    // MARK: - Values

    let portions: Int
    let savedTenge: Int
    let firstRescueDate: Date?
    let weekStreak: Int

    var foodKilograms: Double {
        Double(portions) * Constants.kilogramsPerPortion
    }

    var co2Kilograms: Double {
        foodKilograms * Constants.co2PerKilogram
    }

    // MARK: - Init

    init(items: [OrderItem], now: Date = Date(), calendar: Calendar = .current) {
        let rescued = items.filter { $0.order.status == .pickedUp }
        portions = rescued.reduce(0) { $0 + $1.order.quantity }
        savedTenge = rescued.reduce(0) { total, item in
            total + max(0, item.listing.startPrice - item.order.price) * item.order.quantity
        }
        firstRescueDate = rescued.map(\.order.createdAt).min()
        weekStreak = Self.weekStreak(
            dates: rescued.map(\.order.createdAt),
            now: now,
            calendar: calendar
        )
    }

    // MARK: - Texts

    var foodText: String {
        "\(Self.format(foodKilograms)) kg"
    }

    var foodDetailText: String {
        portions > 0
            ? "of food rescued — like \(portions) \(portions == 1 ? "meal" : "meals")"
            : "Rescue your first meal to see your impact"
    }

    var savedText: String {
        Theme.Format.price(savedTenge)
    }

    var co2Text: String {
        "\(Self.format(co2Kilograms)) kg"
    }

    var sinceText: String {
        guard let firstRescueDate else { return "No rescues yet" }
        return "Saver since \(Self.monthFormatter.string(from: firstRescueDate))"
    }

    var streakTitle: String {
        weekStreak > 0 ? "\(weekStreak)-week streak" : "Start your streak"
    }

    var streakDetail: String {
        weekStreak > 0 ? "Rescue once a week to keep it" : "Rescue food this week to begin"
    }

    var shareText: String {
        "I've rescued \(foodText) of food with Qalmasyn and avoided \(co2Text) of CO₂e."
    }

    // MARK: - Private

    private static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMM yyyy"
        return formatter
    }()

    /// 34.0 → «34», 12.5 → «12.5».
    private static func format(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
    }

    
    private static func weekStreak(dates: [Date], now: Date, calendar: Calendar) -> Int {
        let weeks = Set(dates.compactMap { calendar.dateInterval(of: .weekOfYear, for: $0)?.start })
        guard var week = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return 0 }

        if !weeks.contains(week) {
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: week) else { return 0 }
            week = previous
        }

        var streak = 0
        while weeks.contains(week) {
            streak += 1
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: week) else { break }
            week = previous
        }
        return streak
    }
}
