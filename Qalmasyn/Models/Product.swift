import Foundation

struct ProductSearch: Codable {
    let products: [Product]
}

struct ProductLookup: Codable {
    let product: Product?
}

struct Product: Codable {
    let barcode: String
    let name: String?
    let brand: String?
    let imageLink: String?

    enum CodingKeys: String, CodingKey {
        case barcode = "code"
        case name = "product_name"
        case brand = "brands"
        case imageLink = "image_front_url"
    }
}
