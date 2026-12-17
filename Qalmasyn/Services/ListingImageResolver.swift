import Foundation

final class ListingImageResolver {
    static let shared = ListingImageResolver()

    private var barcodeURLCache: [String: String] = [:]
    private var missingBarcodes: Set<String> = []
    private var inFlightTasks: [String: Task<String?, Never>] = [:]

    private init() {}

    @MainActor
    func resolveURL(for listing: Listing) async -> String? {
        if let link = listing.imageLink, !link.isEmpty {
            return link
        }
        guard let barcode = listing.barcode?.trimmingCharacters(in: .whitespacesAndNewlines),
              !barcode.isEmpty else {
            return nil
        }

        if let cached = barcodeURLCache[barcode] {
            return cached
        }
        if missingBarcodes.contains(barcode) {
            return nil
        }
        if let existing = inFlightTasks[barcode] {
            return await existing.value
        }

        let task = Task<String?, Never> {
            let product = try? await OpenFoodFactsService.shared.lookup(barcode: barcode)
            return product?.imageLink
        }
        inFlightTasks[barcode] = task
        let resolved = await task.value
        inFlightTasks[barcode] = nil

        if let resolved, !resolved.isEmpty {
            barcodeURLCache[barcode] = resolved
            return resolved
        } else {
            missingBarcodes.insert(barcode)
            return nil
        }
    }
}
