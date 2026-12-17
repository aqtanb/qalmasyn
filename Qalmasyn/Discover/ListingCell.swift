import UIKit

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

final class ListingCell: UITableViewCell {
    static let reuseIdentifier = "ListingCell"

    @IBOutlet private weak var cardView: UIView!
    @IBOutlet private weak var thumbnailContainer: UIView!
    @IBOutlet private weak var placeholderIconView: UIImageView!
    @IBOutlet private weak var productImageView: UIImageView!
    @IBOutlet private weak var quantityLabel: UILabel!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var favoriteButton: UIButton!
    @IBOutlet private weak var venueLabel: UILabel!
    @IBOutlet private weak var currentPriceLabel: UILabel!
    @IBOutlet private weak var originalPriceLabel: UILabel!
    @IBOutlet private weak var targetBadgeLabel: UILabel!
    @IBOutlet private weak var dropIconView: UIImageView!
    @IBOutlet private weak var dropLabel: UILabel!

    var onFavoriteTapped: (() -> Void)?

    private var representedListingID: UUID?
    private var imageTask: Task<Void, Never>?

    override func awakeFromNib() {
        super.awakeFromNib()
        cardView.layer.borderColor = Theme.Colors.border.cgColor
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageTask?.cancel()
        imageTask = nil
        representedListingID = nil
        productImageView.image = nil
        placeholderIconView.isHidden = false
        onFavoriteTapped = nil
    }

    func configure(
        with listing: Listing,
        isFavorite: Bool,
        targetPrice: Int?,
        now: Date = Date()
    ) {
        representedListingID = listing.id
        titleLabel.text = listing.title
        venueLabel.text = "\(listing.venueName) · \(listing.formattedDistance())"
        quantityLabel.text = "\(listing.quantity) left"

        let currentPrice = listing.price(at: now)
        currentPriceLabel.text = Theme.Format.price(currentPrice)

        originalPriceLabel.attributedText = NSAttributedString(
            string: Theme.Format.price(listing.startPrice),
            attributes: [
                .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                .foregroundColor: Theme.Colors.textSecondary
            ]
        )
        originalPriceLabel.isHidden = currentPrice >= listing.startPrice

        if let targetPrice {
            targetBadgeLabel.text = "  Target \(Theme.Format.price(targetPrice))  "
            targetBadgeLabel.isHidden = false
        } else {
            targetBadgeLabel.isHidden = true
        }

        if let nextDrop = listing.nextDropDate(from: now) {
            let nextPrice = Theme.Format.price(listing.nextPrice(from: now))
            let countdown = Theme.Format.countdown(until: nextDrop, from: now)
            dropIconView.image = UIImage(systemName: "flame.fill")
            dropIconView.tintColor = Theme.Colors.accent
            dropLabel.textColor = Theme.Colors.accent
            dropLabel.text = "\(nextPrice) in \(countdown)"
        } else {
            dropIconView.image = UIImage(systemName: "clock")
            dropIconView.tintColor = Theme.Colors.primary
            dropLabel.textColor = Theme.Colors.primary
            dropLabel.text = "Floor price · pickup until \(Theme.Format.time(listing.pickupUntil))"
        }

        let heartName = isFavorite ? "heart.fill" : "heart"
        favoriteButton.setImage(UIImage(systemName: heartName), for: .normal)
        favoriteButton.tintColor = isFavorite ? Theme.Colors.accent : Theme.Colors.textSecondary

        thumbnailContainer.backgroundColor = listing.category.tintBackground
        placeholderIconView.image = UIImage(systemName: listing.category.symbolName)
        placeholderIconView.tintColor = listing.category.tintForeground
        placeholderIconView.isHidden = false
        productImageView.image = nil

        imageTask?.cancel()
        imageTask = Task { @MainActor [weak self] in
            guard let urlString = await ListingImageResolver.shared.resolveURL(for: listing) else {
                return
            }
            guard let self, self.representedListingID == listing.id else { return }
            let image = await ImageLoader.shared.image(from: urlString)
            guard self.representedListingID == listing.id, let image else { return }
            self.productImageView.image = image
            self.placeholderIconView.isHidden = true
        }
    }

    @IBAction private func favoriteTapped(_ sender: UIButton) {
        UISelectionFeedbackGenerator().selectionChanged()
        onFavoriteTapped?()
    }
}
