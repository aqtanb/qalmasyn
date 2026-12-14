import Foundation

final class LocalStore {
    static let shared = LocalStore()
    static let didChangeNotification = Notification.Name("LocalStoreDidChange")

    private enum Keys {
        static let hasSeenOnboarding = "qalmasyn.hasSeenOnboarding"
        static let favoriteListingIDs = "qalmasyn.favoriteListingIDs"
        static let targetPrices = "qalmasyn.targetPrices"
        static let isVenueMode = "qalmasyn.isVenueMode"
    }

    private let defaults = UserDefaults.standard

    private init() {}

    var hasSeenOnboarding: Bool {
        get { defaults.bool(forKey: Keys.hasSeenOnboarding) }
        set { defaults.set(newValue, forKey: Keys.hasSeenOnboarding) }
    }

    var isVenueMode: Bool {
        get { defaults.bool(forKey: Keys.isVenueMode) }
        set {
            defaults.set(newValue, forKey: Keys.isVenueMode)
            notifyChange()
        }
    }

    var favoriteListingIDs: Set<UUID> {
        let raw = defaults.stringArray(forKey: Keys.favoriteListingIDs) ?? []
        return Set(raw.compactMap(UUID.init(uuidString:)))
    }

    func isFavorite(_ listingId: UUID) -> Bool {
        favoriteListingIDs.contains(listingId)
    }

    @discardableResult
    func toggleFavorite(_ listingId: UUID) -> Bool {
        var ids = favoriteListingIDs
        let nowFavorite: Bool
        if ids.contains(listingId) {
            ids.remove(listingId)
            nowFavorite = false
        } else {
            ids.insert(listingId)
            nowFavorite = true
        }
        defaults.set(ids.map(\.uuidString), forKey: Keys.favoriteListingIDs)
        notifyChange()
        return nowFavorite
    }

    var targetPrices: [UUID: Int] {
        guard let raw = defaults.dictionary(forKey: Keys.targetPrices) as? [String: Int] else {
            return [:]
        }
        var result: [UUID: Int] = [:]
        for (key, value) in raw {
            if let uuid = UUID(uuidString: key) {
                result[uuid] = value
            }
        }
        return result
    }

    func targetPrice(for listingId: UUID) -> Int? {
        targetPrices[listingId]
    }

    func setTargetPrice(_ price: Int?, for listingId: UUID) {
        var raw = (defaults.dictionary(forKey: Keys.targetPrices) as? [String: Int]) ?? [:]
        if let price {
            raw[listingId.uuidString] = price
        } else {
            raw.removeValue(forKey: listingId.uuidString)
        }
        defaults.set(raw, forKey: Keys.targetPrices)
        notifyChange()
    }

    private func notifyChange() {
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }
}
