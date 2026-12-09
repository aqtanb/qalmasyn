import Foundation

enum Category: String, Codable, CaseIterable {
    case bakery
    case meals
    case grocery
}

struct Listing: Codable {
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

    func price(at date: Date) -> Int {
        let minutes = max(0, Int(date.timeIntervalSince(createdAt) / 60))
        let drops = minutes / max(1, dropEveryMinutes)
        return max(minPrice, startPrice - drops * dropStep)
    }
}
