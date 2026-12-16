import Foundation

enum Category: String, Codable, CaseIterable {
    case bakery
    case meals
    case grocery

    var displayName: String {
        switch self {
        case .bakery: return "Bakery"
        case .meals: return "Meals"
        case .grocery: return "Grocery"
        }
    }
}

struct Listing: Codable, Hashable, Identifiable {
    let id: UUID
    let barcode: String?
    let title: String
    let venueName: String
    let category: Category
    let imageLink: String?
    let startPrice: Int
    let minPrice: Int
    let dropStep: Int
    let dropEveryMinutes: Int
    let quantity: Int
    let createdAt: Date
    let pickupUntil: Date
    let latitude: Double
    let longitude: Double

    enum CodingKeys: String, CodingKey {
        case id, barcode, title, category, quantity, latitude, longitude
        case venueName = "venue_name"
        case imageLink = "image_link"
        case startPrice = "start_price"
        case minPrice = "min_price"
        case dropStep = "drop_step"
        case dropEveryMinutes = "drop_every_minutes"
        case createdAt = "created_at"
        case pickupUntil = "pickup_until"
    }

    var currentPrice: Int {
        price(at: Date())
    }

    var discountPercent: Int {
        discountPercent(for: currentPrice)
    }

    /// Скидка в процентах от исходной цены для любой цены, не только текущей.
    func discountPercent(for price: Int) -> Int {
        guard startPrice > 0 else { return 0 }
        let ratio = Double(startPrice - price) / Double(startPrice)
        return max(0, Int((ratio * 100).rounded()))
    }

    func price(at date: Date) -> Int {
        let minutes = max(0, Int(date.timeIntervalSince(createdAt) / 60))
        let drops = minutes / max(1, dropEveryMinutes)
        return max(minPrice, startPrice - drops * dropStep)
    }

    func nextDropDate(from date: Date = Date()) -> Date? {
        guard price(at: date) > minPrice else { return nil }
        let interval = max(1, dropEveryMinutes)
        let elapsedMinutes = max(0, Int(date.timeIntervalSince(createdAt) / 60))
        let nextDropIndex = (elapsedMinutes / interval) + 1
        let candidate = createdAt.addingTimeInterval(TimeInterval(nextDropIndex * interval * 60))
        return candidate <= pickupUntil ? candidate : nil
    }

    func nextPrice(from date: Date = Date()) -> Int {
        max(minPrice, price(at: date) - dropStep)
    }

    func priceSchedule(from startDate: Date = Date(), steps: Int = 6) -> [(date: Date, price: Int)] {
        let interval = TimeInterval(max(1, dropEveryMinutes) * 60)
        return (0..<steps).map { index in
            let point = startDate.addingTimeInterval(interval * Double(index))
            return (point, price(at: point))
        }
    }
}

struct NewListing: Encodable {
    let barcode: String?
    let title: String
    let venueName: String
    let category: Category
    let imageLink: String?
    let startPrice: Int
    let minPrice: Int
    let dropStep: Int
    let dropEveryMinutes: Int
    let quantity: Int
    let pickupUntil: Date
    let latitude: Double
    let longitude: Double

    enum CodingKeys: String, CodingKey {
        case barcode, title, category, quantity, latitude, longitude
        case venueName = "venue_name"
        case imageLink = "image_link"
        case startPrice = "start_price"
        case minPrice = "min_price"
        case dropStep = "drop_step"
        case dropEveryMinutes = "drop_every_minutes"
        case pickupUntil = "pickup_until"
    }
}
