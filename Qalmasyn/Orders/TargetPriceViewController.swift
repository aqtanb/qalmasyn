import UIKit


final class TargetPriceViewController: UIViewController {

    // MARK: - Factory

    private static let storyboardName = "Orders"
    private static let storyboardID = "TargetPriceViewController"

    /// Создаёт экран из Orders.storyboard и передаёт данные в init.
    /// Пример с экрана Detail:
    /// ```
    /// let controller = TargetPriceViewController.make(listing: listing, currentTarget: target) { price in
    ///     // обновить кнопку Target на Detail
    /// }
    /// present(controller, animated: true)
    /// ```
    static func make(
        listing: Listing,
        currentTarget: Int?,
        onSave: @escaping (Int) -> Void
    ) -> TargetPriceViewController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        let controller = storyboard.instantiateViewController(identifier: storyboardID) { coder in
            TargetPriceViewController(coder: coder, listing: listing, currentTarget: currentTarget, onSave: onSave)
        }
        controller.modalPresentationStyle = .pageSheet
        return controller
    }

    // MARK: - Outlets

    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var priceCardView: UIView!
    @IBOutlet private weak var targetPriceLabel: UILabel!
    @IBOutlet private weak var discountLabel: UILabel!
    @IBOutlet private weak var priceSlider: UISlider!
    @IBOutlet private weak var minPriceLabel: UILabel!
    @IBOutlet private weak var maxPriceLabel: UILabel!
    @IBOutlet private weak var expectedLabel: UILabel!

    // MARK: - Data

    private let listing: Listing
    private let currentTarget: Int?
    private let onSave: (Int) -> Void

    
    private lazy var prices: [Int] = listing.reachablePrices.reversed()
    private var selectedPrice = 0

    // MARK: - Init

    init?(coder: NSCoder, listing: Listing, currentTarget: Int?, onSave: @escaping (Int) -> Void) {
        self.listing = listing
        self.currentTarget = currentTarget
        self.onSave = onSave
        super.init(coder: coder)
    }

    @available(*, unavailable, message: "Use TargetPriceViewController.make(listing:currentTarget:onSave:)")
    required init?(coder: NSCoder) {
        fatalError("Use TargetPriceViewController.make(listing:currentTarget:onSave:)")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        sheetPresentationController?.prefersGrabberVisible = true
        priceCardView.layer.borderColor = Theme.Colors.primary.cgColor

        subtitleLabel.text = "\(listing.title) · now \(Theme.Format.price(listing.currentPrice))"
        minPriceLabel.text = "\(Theme.Format.price(listing.minPrice)) floor"
        maxPriceLabel.text = "\(Theme.Format.price(listing.currentPrice)) now"

        configureSlider()
    }

    // MARK: - Actions

    @IBAction private func sliderChanged(_ sender: UISlider) {
        let index = Int(sender.value.rounded())
        sender.value = Float(index)
        guard prices.indices.contains(index), prices[index] != selectedPrice else { return }

        select(index: index)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    @IBAction private func saveTapped(_ sender: UIButton) {
        LocalStore.shared.setTargetPrice(selectedPrice, for: listing.id)
        onSave(selectedPrice)
        dismiss(animated: true)
    }

    // MARK: - Slider

    private func configureSlider() {
        priceSlider.minimumValue = 0
        priceSlider.maximumValue = Float(max(0, prices.count - 1))
        priceSlider.isEnabled = prices.count > 1

        let initialPrice = currentTarget ?? listing.nextPrice()
        let initialIndex = prices.firstIndex { $0 >= initialPrice } ?? prices.count - 1
        select(index: initialIndex)
    }

    private func select(index: Int) {
        guard prices.indices.contains(index) else { return }

        selectedPrice = prices[index]
        priceSlider.value = Float(index)
        targetPriceLabel.text = Theme.Format.price(selectedPrice)
        discountLabel.text = "−\(listing.discountPercent(for: selectedPrice))% from original"
        expectedLabel.text = expectedText(for: selectedPrice)
    }

    private func expectedText(for price: Int) -> String {
        if price >= listing.currentPrice {
            return "That's the price right now. You can buy it already"
        }
        guard let date = listing.dateWhenPrice(reaches: price) else {
            return "Pickup ends at \(Theme.Format.time(listing.pickupUntil)). The price may not drop this low"
        }
        return "Expected around \(Theme.Format.time(date)) by the schedule"
    }
}
