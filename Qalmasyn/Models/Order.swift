import Foundation

enum OrderStatus: String, Codable {
    case reserved
    case pickedUp = "picked_up"
}

struct Order: Codable {
    let id: UUID
    let listingId: UUID
    let price: Int
    let quantity: Int
    let pickupCode: String
    let status: OrderStatus
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, price, quantity, status
        case listingId = "listing_id"
        case pickupCode = "pickup_code"
        case createdAt = "created_at"
    }

    var total: Int {
        price * quantity
    }
}
