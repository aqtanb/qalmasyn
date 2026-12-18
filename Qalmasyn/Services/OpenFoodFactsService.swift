import Foundation

enum OpenFoodFactsError: LocalizedError {
    case invalidURL
    case badResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid Open Food Facts request URL."
        case .badResponse:
            return "Failed to fetch product information."
        }
    }
}

final class OpenFoodFactsService {
    static let shared = OpenFoodFactsService()

    private let session: URLSession
    private let fields = "code,product_name,brands,image_front_url,nutriscore_grade"

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        self.session = URLSession(configuration: config)
    }

    func lookup(barcode: String) async throws -> Product? {
        let trimmed = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else {
            return nil
        }

        var components = URLComponents(string: "https://world.openfoodfacts.org/api/v2/product/\(encoded).json")
        components?.queryItems = [
            URLQueryItem(name: "fields", value: fields)
        ]

        guard let url = components?.url else {
            throw OpenFoodFactsError.invalidURL
        }

        let data = try await performRequest(url: url, acceptsNotFound: true)
        let response = try JSONDecoder().decode(ProductLookup.self, from: data)
        if response.status == 0 {
            return nil
        }
        return response.product
    }

    func search(query: String, limit: Int = 20) async throws -> [Product] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return []
        }

        var components = URLComponents(string: "https://world.openfoodfacts.org/cgi/search.pl")
        components?.queryItems = [
            URLQueryItem(name: "search_terms", value: trimmed),
            URLQueryItem(name: "search_simple", value: "1"),
            URLQueryItem(name: "action", value: "process"),
            URLQueryItem(name: "json", value: "1"),
            URLQueryItem(name: "page_size", value: String(limit)),
            URLQueryItem(name: "fields", value: fields)
        ]

        guard let url = components?.url else {
            throw OpenFoodFactsError.invalidURL
        }

        let data = try await performRequest(url: url)
        let response = try JSONDecoder().decode(ProductSearch.self, from: data)
        return response.products
    }

    private func performRequest(url: URL, acceptsNotFound: Bool = false) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue("Qalmasyn/1.0 (iOS)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw OpenFoodFactsError.badResponse
        }
        let isNotFound = acceptsNotFound && http.statusCode == 404
        guard (200...299).contains(http.statusCode) || isNotFound else {
            throw OpenFoodFactsError.badResponse
        }
        return data
    }
}
