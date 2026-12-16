import UIKit

/// Resolves listing photos from `imageLink` or via Open Food Facts barcode lookup with in-memory caching.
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

    var onFavoriteTapped: (() -> Void)?

    private var representedListingID: UUID?
    private var imageTask: Task<Void, Never>?

    private let cardView: UIView = {
        let view = UIView()
        view.backgroundColor = Theme.Colors.surface
        view.layer.cornerRadius = Theme.Radius.large
        view.layer.borderWidth = 1
        view.layer.borderColor = Theme.Colors.border.cgColor
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let thumbnailContainer: UIView = {
        let view = UIView()
        view.layer.cornerRadius = Theme.Radius.medium
        view.clipsToBounds = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let placeholderIconView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let productImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let quantityPill: UIView = {
        let view = UIView()
        view.backgroundColor = UIColor.white.withAlphaComponent(0.92)
        view.layer.cornerRadius = 8
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let quantityLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 10, weight: .semibold)
        label.textColor = Theme.Colors.textPrimary
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = Theme.Colors.textPrimary
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let favoriteButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return button
    }()

    private let venueIconView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "storefront"))
        imageView.tintColor = Theme.Colors.textSecondary
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let venueLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = Theme.Colors.textSecondary
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let currentPriceLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .bold)
        label.textColor = Theme.Colors.textPrimary
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let originalPriceLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = Theme.Colors.textSecondary
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let targetBadgeLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 11, weight: .semibold)
        label.textColor = Theme.Colors.primary
        label.backgroundColor = Theme.Colors.primarySoft
        label.layer.cornerRadius = 6
        label.clipsToBounds = true
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let dropIconView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "flame.fill"))
        imageView.tintColor = Theme.Colors.accent
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let dropLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 12, weight: .semibold)
        label.textColor = Theme.Colors.accent
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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

        let strikethrough = NSAttributedString(
            string: Theme.Format.price(listing.startPrice),
            attributes: [
                .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                .foregroundColor: Theme.Colors.textSecondary
            ]
        )
        originalPriceLabel.attributedText = strikethrough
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
        let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        favoriteButton.setImage(UIImage(systemName: heartName, withConfiguration: config), for: .normal)
        favoriteButton.tintColor = isFavorite ? Theme.Colors.accent : Theme.Colors.textSecondary

        thumbnailContainer.backgroundColor = listing.category.tintBackground
        let iconConfig = UIImage.SymbolConfiguration(pointSize: 26, weight: .medium)
        placeholderIconView.image = UIImage(systemName: listing.category.symbolName, withConfiguration: iconConfig)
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

    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        favoriteButton.addTarget(self, action: #selector(handleFavoriteTap), for: .touchUpInside)

        contentView.addSubview(cardView)
        cardView.addSubview(thumbnailContainer)
        thumbnailContainer.addSubview(placeholderIconView)
        thumbnailContainer.addSubview(productImageView)
        thumbnailContainer.addSubview(quantityPill)
        quantityPill.addSubview(quantityLabel)

        let titleRow = UIStackView(arrangedSubviews: [titleLabel, favoriteButton])
        titleRow.axis = .horizontal
        titleRow.alignment = .center
        titleRow.spacing = 8

        let venueRow = UIStackView(arrangedSubviews: [venueIconView, venueLabel])
        venueRow.axis = .horizontal
        venueRow.alignment = .center
        venueRow.spacing = 5

        let priceRow = UIStackView(arrangedSubviews: [currentPriceLabel, originalPriceLabel, targetBadgeLabel, UIView()])
        priceRow.axis = .horizontal
        priceRow.alignment = .firstBaseline
        priceRow.spacing = 6

        let dropRow = UIStackView(arrangedSubviews: [dropIconView, dropLabel, UIView()])
        dropRow.axis = .horizontal
        dropRow.alignment = .center
        dropRow.spacing = 4

        let infoStack = UIStackView(arrangedSubviews: [titleRow, venueRow, priceRow, dropRow])
        infoStack.axis = .vertical
        infoStack.spacing = 4
        infoStack.setCustomSpacing(6, after: venueRow)
        infoStack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(infoStack)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),

            thumbnailContainer.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 12),
            thumbnailContainer.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            thumbnailContainer.bottomAnchor.constraint(lessThanOrEqualTo: cardView.bottomAnchor, constant: -12),
            thumbnailContainer.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            thumbnailContainer.widthAnchor.constraint(equalToConstant: 86),
            thumbnailContainer.heightAnchor.constraint(equalToConstant: 86),

            placeholderIconView.centerXAnchor.constraint(equalTo: thumbnailContainer.centerXAnchor),
            placeholderIconView.centerYAnchor.constraint(equalTo: thumbnailContainer.centerYAnchor),
            placeholderIconView.widthAnchor.constraint(equalToConstant: 32),
            placeholderIconView.heightAnchor.constraint(equalToConstant: 32),

            productImageView.topAnchor.constraint(equalTo: thumbnailContainer.topAnchor),
            productImageView.leadingAnchor.constraint(equalTo: thumbnailContainer.leadingAnchor),
            productImageView.trailingAnchor.constraint(equalTo: thumbnailContainer.trailingAnchor),
            productImageView.bottomAnchor.constraint(equalTo: thumbnailContainer.bottomAnchor),

            quantityPill.topAnchor.constraint(equalTo: thumbnailContainer.topAnchor, constant: 6),
            quantityPill.leadingAnchor.constraint(equalTo: thumbnailContainer.leadingAnchor, constant: 6),

            quantityLabel.topAnchor.constraint(equalTo: quantityPill.topAnchor, constant: 3),
            quantityLabel.bottomAnchor.constraint(equalTo: quantityPill.bottomAnchor, constant: -3),
            quantityLabel.leadingAnchor.constraint(equalTo: quantityPill.leadingAnchor, constant: 6),
            quantityLabel.trailingAnchor.constraint(equalTo: quantityPill.trailingAnchor, constant: -6),

            venueIconView.widthAnchor.constraint(equalToConstant: 13),
            venueIconView.heightAnchor.constraint(equalToConstant: 13),

            dropIconView.widthAnchor.constraint(equalToConstant: 12),
            dropIconView.heightAnchor.constraint(equalToConstant: 12),

            favoriteButton.widthAnchor.constraint(equalToConstant: 28),
            favoriteButton.heightAnchor.constraint(equalToConstant: 28),

            infoStack.leadingAnchor.constraint(equalTo: thumbnailContainer.trailingAnchor, constant: 12),
            infoStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            infoStack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            infoStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12)
        ])
    }

    @objc private func handleFavoriteTap() {
        UISelectionFeedbackGenerator().selectionChanged()
        onFavoriteTapped?()
    }
}
