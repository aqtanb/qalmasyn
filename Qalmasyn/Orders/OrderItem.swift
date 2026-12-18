import Foundation


struct OrderItem {

    // MARK: - Badge

    enum Badge {
        case pickupSoon
        case pickedUp
        case missed
    }

    // MARK: - Data

    let order: Order
    let listing: Listing

    // MARK: - Status

    
    var isActive: Bool {
        order.status == .reserved && listing.pickupUntil > Date()
    }

    var badge: Badge {
        if order.status == .pickedUp { return .pickedUp }
        return isActive ? .pickupSoon : .missed
    }

    var badgeText: String {
        switch badge {
        case .pickupSoon:
            return "Pickup in \(Theme.Format.countdown(until: listing.pickupUntil))"
        case .pickedUp:
            return "Picked up"
        case .missed:
            return "Missed pickup"
        }
    }

    // MARK: - Texts

    var title: String {
        order.quantity > 1 ? "\(listing.title) ×\(order.quantity)" : listing.title
    }

    var subtitle: String {
        let day = Self.dayText(for: listing.pickupUntil)
        return "\(listing.venueName) · \(day) until \(Theme.Format.time(listing.pickupUntil))"
    }

    // MARK: - Loading

    
    static func load() async throws -> [OrderItem] {
        async let ordersRequest = OrderService.shared.fetchOrders()
        async let listingsRequest = ListingService.shared.fetchListings()
        let (orders, listings) = try await (ordersRequest, listingsRequest)
        return makeItems(orders: orders, listings: listings)
    }

    // MARK: - Building

    
    static func makeItems(orders: [Order], listings: [Listing]) -> [OrderItem] {
        let listingsByID = Dictionary(
            listings.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        return orders.compactMap { order in
            guard let listing = listingsByID[order.listingId] else { return nil }
            return OrderItem(order: order, listing: listing)
        }
    }

    // MARK: - Private

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM"
        return formatter
    }()

    private static func dayText(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "today" }
        if calendar.isDateInYesterday(date) { return "yesterday" }
        return dayFormatter.string(from: date)
    }
}
