import CoreLocation
import UIKit

enum ListingSortOption: Int, CaseIterable {
    case nextDrop
    case price
    case distance

    var title: String {
        switch self {
        case .nextDrop: return "Next drop"
        case .price: return "Price"
        case .distance: return "Distance"
        }
    }
}

struct DiscoverFilter: Equatable {
    static let minDistanceKm: Double = 0.5
    static let maxDistanceLimitKm: Double = 10.0
    static let defaultDistanceKm: Double = 5.0

    static let minPriceLimit: Int = 500
    static let maxPriceLimit: Int = 5000
    static let defaultMaxPrice: Int = 5000

    var sortBy: ListingSortOption = .nextDrop
    var selectedCategories: Set<Category> = []
    var maxDistanceKm: Double = DiscoverFilter.defaultDistanceKm
    var maxPrice: Int = DiscoverFilter.defaultMaxPrice
    var pickupNowOnly: Bool = false
    var droppingOnly: Bool = false
    var favoritesOnly: Bool = false

    static let `default` = DiscoverFilter()

    var isDefault: Bool {
        self == .default
    }

    var activeFilterCount: Int {
        var count = 0
        if sortBy != .nextDrop { count += 1 }
        if !selectedCategories.isEmpty { count += 1 }
        if maxDistanceKm < Self.defaultDistanceKm { count += 1 }
        if maxPrice < Self.defaultMaxPrice { count += 1 }
        if pickupNowOnly { count += 1 }
        if droppingOnly { count += 1 }
        if favoritesOnly { count += 1 }
        return count
    }

    func apply(
        to listings: [Listing],
        searchText: String,
        referenceLocation: CLLocation = DiscoverLocation.bostandyk,
        favorites: Set<UUID> = LocalStore.shared.favoriteListingIDs,
        now: Date = Date()
    ) -> [Listing] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = listings.filter { listing in
            if !query.isEmpty {
                let matchesTitle = listing.title.lowercased().contains(query)
                let matchesVenue = listing.venueName.lowercased().contains(query)
                let matchesCategory = listing.category.displayName.lowercased().contains(query)
                guard matchesTitle || matchesVenue || matchesCategory else { return false }
            }

            if !selectedCategories.isEmpty && !selectedCategories.contains(listing.category) {
                return false
            }

            let distanceKm = listing.distanceKm(from: referenceLocation)
            if distanceKm > maxDistanceKm {
                return false
            }

            if listing.price(at: now) > maxPrice {
                return false
            }

            if pickupNowOnly && (listing.quantity <= 0 || listing.pickupUntil <= now) {
                return false
            }

            if droppingOnly && listing.nextDropDate(from: now) == nil {
                return false
            }

            if favoritesOnly && !favorites.contains(listing.id) {
                return false
            }

            return true
        }

        return filtered.sorted { lhs, rhs in
            switch sortBy {
            case .nextDrop:
                let lhsDate = lhs.nextDropDate(from: now) ?? .distantFuture
                let rhsDate = rhs.nextDropDate(from: now) ?? .distantFuture
                if lhsDate != rhsDate {
                    return lhsDate < rhsDate
                }
                return lhs.price(at: now) < rhs.price(at: now)
            case .price:
                let lhsPrice = lhs.price(at: now)
                let rhsPrice = rhs.price(at: now)
                if lhsPrice != rhsPrice {
                    return lhsPrice < rhsPrice
                }
                return lhs.discountPercent > rhs.discountPercent
            case .distance:
                let lhsDistance = lhs.distanceKm(from: referenceLocation)
                let rhsDistance = rhs.distanceKm(from: referenceLocation)
                if lhsDistance != rhsDistance {
                    return lhsDistance < rhsDistance
                }
                return lhs.price(at: now) < rhs.price(at: now)
            }
        }
    }
}

enum DiscoverLocation {
    static let displayName = "Bostandyk, Almaty"
    /// Central Bostandyk reference coordinate used for distance calculations.
    static let bostandyk = CLLocation(latitude: 43.2389, longitude: 76.9457)
}

extension Listing {
    func distanceKm(from location: CLLocation = DiscoverLocation.bostandyk) -> Double {
        let listingLocation = CLLocation(latitude: latitude, longitude: longitude)
        return listingLocation.distance(from: location) / 1000.0
    }

    func formattedDistance(from location: CLLocation = DiscoverLocation.bostandyk) -> String {
        let km = distanceKm(from: location)
        if km < 0.1 {
            return "100 m"
        }
        return String(format: "%.1f km", km)
    }
}

extension Category {
    var symbolName: String {
        switch self {
        case .bakery: return "birthday.cake.fill"
        case .meals: return "fork.knife"
        case .grocery: return "basket.fill"
        }
    }

    var tintBackground: UIColor {
        switch self {
        case .bakery: return UIColor(hex: 0xFBE9D7)
        case .meals: return UIColor(hex: 0xE7F1E9)
        case .grocery: return UIColor(hex: 0xE6EEF8)
        }
    }

    var tintForeground: UIColor {
        switch self {
        case .bakery: return UIColor(hex: 0xB85C24)
        case .meals: return Theme.Colors.primary
        case .grocery: return UIColor(hex: 0x3A6296)
        }
    }
}
