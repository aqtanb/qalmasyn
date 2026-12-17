import Foundation


enum DemoVenue {
    static let name = "Qalmasyn Market"
    static let latitude = 43.2380
    static let longitude = 76.9450
}


struct ListingDraft {

    // MARK: - Discount

    
    enum Discount: Int {
        case thirty
        case fifty
        case seventy

        var percent: Int {
            switch self {
            case .thirty: return 30
            case .fifty: return 50
            case .seventy: return 70
            }
        }
    }

    // MARK: - Constants

    static let dropEveryMinutes = 30

    // MARK: - Data

    let product: Product
    let startPrice: Int
    let quantity: Int
    let category: Category
    let discount: Discount
    let pickupUntil: Date

    // MARK: - Prices

    
    var minPrice: Int {
        startPrice * (100 - discount.percent) / 100
    }

   
    var dropCount: Int {
        let minutesLeft = Int(pickupUntil.timeIntervalSinceNow / 60)
        return max(1, minutesLeft / Self.dropEveryMinutes)
    }

    
    var dropStep: Int {
        let difference = Double(startPrice - minPrice)
        return max(1, Int((difference / Double(dropCount)).rounded(.up)))
    }

    var isValid: Bool {
        startPrice > 0 && quantity > 0 && pickupUntil > Date()
    }

    // MARK: - Building

    func makeNewListing() -> NewListing {
        NewListing(
            barcode: product.barcode,
            title: product.displayName,
            venueName: DemoVenue.name,
            category: category,
            imageLink: product.imageLink,
            startPrice: startPrice,
            minPrice: minPrice,
            dropStep: dropStep,
            dropEveryMinutes: Self.dropEveryMinutes,
            quantity: quantity,
            pickupUntil: pickupUntil,
            latitude: DemoVenue.latitude,
            longitude: DemoVenue.longitude
        )
    }
}
