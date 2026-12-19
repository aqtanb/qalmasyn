import UIKit

extension UIImageView {

    // MARK: - Listing image

    
    @MainActor
    @discardableResult
    func showListingImage(_ listing: Listing) -> Task<Void, Never> {
        image = UIImage(systemName: listing.category.symbolName)
        tintColor = listing.category.tintForeground
        backgroundColor = listing.category.tintBackground
        preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 22, weight: .medium)
        contentMode = .center

        return Task { @MainActor [weak self] in
            guard let urlString = await ListingImageResolver.shared.resolveURL(for: listing),
                  let photo = await ImageLoader.shared.image(from: urlString),
                  !Task.isCancelled,
                  let self else { return }
            contentMode = .scaleAspectFill
            image = photo
        }
    }
}
