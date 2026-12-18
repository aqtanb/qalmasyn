import MapKit


struct MapVenue {

    // MARK: - Data

    let name: String
    let coordinate: CLLocationCoordinate2D
    let listings: [Listing]
    let cheapest: Listing

    // MARK: - Texts

    var priceText: String {
        Theme.Format.price(cheapest.currentPrice)
    }

    var distanceText: String {
        "\(cheapest.formattedDistance()) away"
    }

    var offersText: String {
        let items = listings.count == 1 ? "1 item" : "\(listings.count) items"
        return "\(items) · from \(priceText)"
    }

   
    var bestDiscount: Int {
        listings.map(\.discountPercent).max() ?? 0
    }

    // MARK: - Building

    
    static func makeVenues(from listings: [Listing], now: Date = Date()) -> [MapVenue] {
        let available = listings.filter { $0.pickupUntil > now && $0.quantity > 0 }
        let groups = Dictionary(grouping: available) { listing in
            "\(listing.venueName)|\(listing.latitude)|\(listing.longitude)"
        }

        return groups.values.compactMap { group in
            let sorted = group.sorted { $0.currentPrice < $1.currentPrice }
            guard let cheapest = sorted.first else { return nil }
            return MapVenue(
                name: cheapest.venueName,
                coordinate: CLLocationCoordinate2D(latitude: cheapest.latitude, longitude: cheapest.longitude),
                listings: sorted,
                cheapest: cheapest
            )
        }
    }
}


final class VenueAnnotation: NSObject, MKAnnotation {

    let venue: MapVenue

    var coordinate: CLLocationCoordinate2D {
        venue.coordinate
    }

    
    var title: String? {
        venue.priceText
    }

    var subtitle: String? {
        venue.name
    }

    init(venue: MapVenue) {
        self.venue = venue
    }
}
