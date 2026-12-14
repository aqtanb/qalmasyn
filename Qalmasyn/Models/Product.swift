import Foundation

struct ProductSearch: Codable {
    let products: [Product]
}

struct ProductLookup: Codable {
    let status: Int?
    let product: Product?
}

struct Product: Codable, Hashable {
    let barcode: String
    let name: String?
    let brand: String?
    let imageLink: String?
    let nutriScore: String?

    enum CodingKeys: String, CodingKey {
        case barcode = "code"
        case name = "product_name"
        case brand = "brands"
        case imageLink = "image_front_url"
        case nutriScore = "nutriscore_grade"
    }

    var displayName: String {
        if let name, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return name
        }
        return barcode
    }
}
