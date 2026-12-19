import UIKit


final class OrderCell: UITableViewCell {

    // MARK: - Reuse

    static let reuseIdentifier = "OrderCell"

    // MARK: - Outlets

    @IBOutlet private weak var itemImageView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var badgeView: UIView!
    @IBOutlet private weak var badgeLabel: UILabel!

    // MARK: - Data

    private var imageTask: Task<Void, Never>?

    // MARK: - Lifecycle

    override func prepareForReuse() {
        super.prepareForReuse()
        
        imageTask?.cancel()
        imageTask = nil
        itemImageView.image = nil
        titleLabel.text = nil
        subtitleLabel.text = nil
        badgeLabel.text = nil
    }

    // MARK: - Configure

    func configure(with item: OrderItem) {
        titleLabel.text = item.title
        subtitleLabel.text = item.subtitle
        badgeLabel.text = item.badgeText
        applyBadgeColors(for: item.badge)
        imageTask = itemImageView.showListingImage(item.listing)
    }

    // MARK: - Private

    private func applyBadgeColors(for badge: OrderItem.Badge) {
        switch badge {
        case .pickupSoon:
            badgeLabel.textColor = Theme.Colors.accent
            badgeView.backgroundColor = Theme.Colors.accentSoft
        case .pickedUp:
            badgeLabel.textColor = Theme.Colors.primary
            badgeView.backgroundColor = Theme.Colors.primarySoft
        case .missed:
            badgeLabel.textColor = Theme.Colors.textSecondary
            badgeView.backgroundColor = Theme.Colors.surfaceSecondary
        }
    }
}
