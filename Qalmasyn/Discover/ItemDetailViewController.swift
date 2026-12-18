import UIKit

final class ItemDetailViewController: UIViewController {

    // MARK: - Factory

    private static let storyboardName = "Discover"
    private static let storyboardID = "ItemDetailViewController"

    static func make(listing: Listing) -> ItemDetailViewController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        return storyboard.instantiateViewController(identifier: storyboardID) { coder in
            ItemDetailViewController(coder: coder, listing: listing)
        }
    }

    // MARK: - Outlets

    @IBOutlet private weak var heroContainerView: UIView!
    @IBOutlet private weak var heroPlaceholderView: UIImageView!
    @IBOutlet private weak var heroImageView: UIImageView!
    @IBOutlet private weak var sheetView: UIView!
    @IBOutlet private weak var favoriteButton: UIButton!
    @IBOutlet private weak var availabilityLabel: UILabel!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var venueLabel: UILabel!
    @IBOutlet private weak var currentPriceLabel: UILabel!
    @IBOutlet private weak var originalPriceLabel: UILabel!
    @IBOutlet private weak var discountBadgeLabel: UILabel!
    @IBOutlet private weak var scheduleCardView: UIView!
    @IBOutlet private weak var countdownLabel: UILabel!
    @IBOutlet private var schedulePriceLabels: [UILabel]!
    @IBOutlet private var scheduleBarViews: [UIView]!
    @IBOutlet private var scheduleBarHeights: [NSLayoutConstraint]!
    @IBOutlet private var scheduleTimeLabels: [UILabel]!
    @IBOutlet private weak var donationLabel: UILabel!
    @IBOutlet private weak var targetButton: UIButton!
    @IBOutlet private weak var buyButton: UIButton!

    // MARK: - Properties

    let listing: Listing
    private var refreshTimer: Timer?
    private var imageTask: Task<Void, Never>?

    // MARK: - Init

    init?(coder: NSCoder, listing: Listing) {
        self.listing = listing
        super.init(coder: coder)
    }

    @available(*, unavailable, message: "Use ItemDetailViewController.make(listing:)")
    required init?(coder: NSCoder) {
        fatalError("Use ItemDetailViewController.make(listing:)")
    }

    deinit {
        refreshTimer?.invalidate()
        imageTask?.cancel()
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
        configureStaticUI()
        loadHeroImage()
        refreshDynamicUI()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(localStoreDidChange),
            name: LocalStore.didChangeNotification,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        refreshDynamicUI()
        startTimer()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    // MARK: - Private

    private func configureStaticUI() {
        sheetView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        scheduleCardView.layer.borderColor = Theme.Colors.border.cgColor
        targetButton.layer.borderColor = Theme.Colors.border.cgColor

        heroContainerView.backgroundColor = listing.category.tintBackground
        heroPlaceholderView.image = UIImage(systemName: listing.category.symbolName)
        heroPlaceholderView.tintColor = listing.category.tintForeground

        titleLabel.text = listing.title
        venueLabel.text = "\(listing.venueName) · \(listing.formattedDistance())"
        availabilityLabel.text = "\(listing.quantity) left · pickup until \(Theme.Format.time(listing.pickupUntil))"
        donationLabel.text = "Not sold by \(Theme.Format.time(listing.pickupUntil))? It's donated to Food Bank Almaty"
    }

    private func loadHeroImage() {
        imageTask?.cancel()
        imageTask = Task { @MainActor [weak self] in
            guard let self else { return }
            guard let urlString = await ListingImageResolver.shared.resolveURL(for: listing),
                  let image = await ImageLoader.shared.image(from: urlString) else {
                return
            }
            heroImageView.image = image
            heroPlaceholderView.isHidden = true
        }
    }

    private func refreshDynamicUI(now: Date = Date()) {
        let currentPrice = listing.price(at: now)
        let discount = listing.discountPercent(for: currentPrice)

        currentPriceLabel.text = Theme.Format.price(currentPrice)
        originalPriceLabel.attributedText = NSAttributedString(
            string: Theme.Format.price(listing.startPrice),
            attributes: [
                .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                .foregroundColor: Theme.Colors.textSecondary
            ]
        )
        originalPriceLabel.isHidden = currentPrice >= listing.startPrice
        discountBadgeLabel.text = " −\(discount)% "
        discountBadgeLabel.isHidden = discount <= 0

        if let nextDrop = listing.nextDropDate(from: now) {
            countdownLabel.text = " next drop in \(Theme.Format.countdown(until: nextDrop, from: now)) "
            countdownLabel.backgroundColor = Theme.Colors.accentSoft
            countdownLabel.textColor = Theme.Colors.accent
        } else {
            countdownLabel.text = " lowest price "
            countdownLabel.backgroundColor = Theme.Colors.primarySoft
            countdownLabel.textColor = Theme.Colors.primary
        }

        updatePriceSchedule(now: now)
        updateFavoriteButton()
        updateTargetButton()
        updateBuyButton(currentPrice: currentPrice)
    }

    private func updatePriceSchedule(now: Date) {
        let schedule = listing.priceSchedule(from: now, steps: scheduleBarViews.count)
        let maxPrice = max(listing.startPrice, 1)
        let minPrice = listing.minPrice
        let targetPrice = LocalStore.shared.targetPrice(for: listing.id)

        for index in schedule.indices {
            guard index < scheduleBarViews.count,
                  index < scheduleBarHeights.count,
                  index < schedulePriceLabels.count,
                  index < scheduleTimeLabels.count else { continue }

            let point = schedule[index]
            let ratio = maxPrice > minPrice
                ? Double(point.price - minPrice) / Double(maxPrice - minPrice)
                : 0.5
            scheduleBarHeights[index].constant = CGFloat(18 + ratio * 46)

            let isNow = index == 0
            let hitsTarget = targetPrice != nil && point.price <= (targetPrice ?? 0)
            scheduleBarViews[index].backgroundColor = isNow
                ? Theme.Colors.accent
                : (hitsTarget ? Theme.Colors.primary : Theme.Colors.surfaceSecondary)

            schedulePriceLabels[index].text = isNow ? "now" : "\(point.price)"
            schedulePriceLabels[index].textColor = isNow
                ? Theme.Colors.accent
                : (hitsTarget ? Theme.Colors.primary : Theme.Colors.textSecondary)
            scheduleTimeLabels[index].text = Theme.Format.time(point.date)
        }
    }

    private func updateFavoriteButton() {
        let isFav = LocalStore.shared.isFavorite(listing.id)
        favoriteButton.setImage(UIImage(systemName: isFav ? "heart.fill" : "heart"), for: .normal)
        favoriteButton.tintColor = isFav ? Theme.Colors.accent : Theme.Colors.textPrimary
    }

    private func updateTargetButton() {
        var config = targetButton.configuration
        if let target = LocalStore.shared.targetPrice(for: listing.id) {
            config?.title = Theme.Format.price(target)
            config?.image = UIImage(systemName: "bell.fill")
            config?.baseBackgroundColor = Theme.Colors.primarySoft
            config?.baseForegroundColor = Theme.Colors.primary
            targetButton.layer.borderColor = Theme.Colors.primary.cgColor
        } else {
            config?.title = "Target"
            config?.image = UIImage(systemName: "bell")
            config?.baseBackgroundColor = Theme.Colors.surface
            config?.baseForegroundColor = Theme.Colors.textPrimary
            targetButton.layer.borderColor = Theme.Colors.border.cgColor
        }
        targetButton.configuration = config
    }

    private func updateBuyButton(currentPrice: Int) {
        let available = listing.quantity > 0
        buyButton.isEnabled = available
        buyButton.configuration?.title = available
            ? "Buy for \(Theme.Format.price(currentPrice))"
            : "Sold out"
    }

    private func startTimer() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refreshDynamicUI()
        }
    }

    // MARK: - Actions

    @objc private func localStoreDidChange() {
        refreshDynamicUI()
    }

    @IBAction private func backTapped(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction private func favoriteTapped(_ sender: UIButton) {
        UISelectionFeedbackGenerator().selectionChanged()
        LocalStore.shared.toggleFavorite(listing.id)
        updateFavoriteButton()
    }

    @IBAction private func shareTapped(_ sender: UIButton) {
        let text = "\(listing.title) at \(listing.venueName) — now \(Theme.Format.price(listing.currentPrice)) (−\(listing.discountPercent)%) on Qalmasyn!"
        let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        present(sheet, animated: true)
    }

    @IBAction private func targetTapped(_ sender: UIButton) {
        let currentTarget = LocalStore.shared.targetPrice(for: listing.id)
        let targetVC = TargetPriceViewController.make(listing: listing, currentTarget: currentTarget) { [weak self] _ in
            self?.refreshDynamicUI()
        }
        present(targetVC, animated: true)
    }

    @IBAction private func buyTapped(_ sender: UIButton) {
        let checkout = CheckoutViewController.make(listing: listing, lockedPrice: listing.currentPrice)
        present(checkout, animated: true)
    }
}
