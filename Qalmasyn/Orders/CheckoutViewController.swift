import UIKit


final class CheckoutViewController: UIViewController {

    // MARK: - Factory

    private static let storyboardName = "Orders"
    private static let storyboardID = "CheckoutViewController"

   
    static func make(
        listing: Listing,
        lockedPrice: Int,
        onOrderCreated: ((Order) -> Void)? = nil
    ) -> UINavigationController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        let checkout = storyboard.instantiateViewController(identifier: storyboardID) { coder in
            CheckoutViewController(coder: coder, listing: listing, lockedPrice: lockedPrice, onOrderCreated: onOrderCreated)
        }
        let navigation = UINavigationController(rootViewController: checkout)
        navigation.modalPresentationStyle = .pageSheet
        return navigation
    }

    // MARK: - Constants

    private enum Constants {
        static let lockDuration: TimeInterval = 5 * 60
        static let serviceFee = 90
        static let donationStep = 100
    }

    // MARK: - Outlets

    @IBOutlet private weak var itemImageView: UIImageView!
    @IBOutlet private weak var itemTitleLabel: UILabel!
    @IBOutlet private weak var itemVenueLabel: UILabel!
    @IBOutlet private weak var quantityLabel: UILabel!
    @IBOutlet private weak var quantityStepper: UIStepper!
    @IBOutlet private weak var lockLabel: UILabel!
    @IBOutlet private weak var itemPriceValueLabel: UILabel!
    @IBOutlet private weak var feeValueLabel: UILabel!
    @IBOutlet private weak var savingsValueLabel: UILabel!
    @IBOutlet private weak var totalValueLabel: UILabel!
    @IBOutlet private weak var donationTitleLabel: UILabel!
    @IBOutlet private weak var donationSwitch: UISwitch!
    @IBOutlet private weak var payButton: UIButton!
    @IBOutlet private weak var paySpinner: UIActivityIndicatorView!

    // MARK: - Data

    private let listing: Listing
    private let onOrderCreated: ((Order) -> Void)?
    private var lockedPrice: Int
    private var lockExpiresAt = Date()
    private var lockTimer: Timer?

    private var quantity: Int { Int(quantityStepper.value) }
    private var subtotal: Int { lockedPrice * quantity }
    private var savings: Int { max(0, (listing.startPrice - lockedPrice) * quantity) }
    private var donationAmount: Int { Self.roundUpAmount(for: subtotal + Constants.serviceFee) }
    private var total: Int {
        subtotal + Constants.serviceFee + (donationSwitch.isOn ? donationAmount : 0)
    }

    // MARK: - Init

    init?(coder: NSCoder, listing: Listing, lockedPrice: Int, onOrderCreated: ((Order) -> Void)?) {
        self.listing = listing
        self.lockedPrice = lockedPrice
        self.onOrderCreated = onOrderCreated
        super.init(coder: coder)
    }

    @available(*, unavailable, message: "Use CheckoutViewController.make(listing:lockedPrice:onOrderCreated:)")
    required init?(coder: NSCoder) {
        fatalError("Use CheckoutViewController.make(listing:lockedPrice:onOrderCreated:)")
    }

    deinit {
        lockTimer?.invalidate()
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Checkout"
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .close,
            primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) }
        )

        configureItem()
        startPriceLock()
        updateSummary()
    }

    // MARK: - Actions

    @IBAction private func quantityChanged(_ sender: UIStepper) {
        updateSummary()
    }

    @IBAction private func donationChanged(_ sender: UISwitch) {
        updateSummary()
    }

    @IBAction private func payTapped(_ sender: UIButton) {
        setPaying(true)

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                
                let order = try await OrderService.shared.createOrder(
                    listingId: listing.id,
                    price: lockedPrice,
                    quantity: quantity
                )
                lockTimer?.invalidate()
                onOrderCreated?(order)
                showPickupCode(for: order)
            } catch {
                setPaying(false)
                showError(error)
            }
        }
    }

    // MARK: - Item

    private func configureItem() {
        itemTitleLabel.text = listing.title
        itemVenueLabel.text = "\(listing.venueName) · until \(Theme.Format.time(listing.pickupUntil))"
        itemImageView.loadImage(from: listing.imageLink)

        quantityStepper.minimumValue = 1
        quantityStepper.maximumValue = Double(max(1, listing.quantity))
        quantityStepper.value = 1
    }

    // MARK: - Price lock

    private func startPriceLock() {
        
        lockedPrice = min(lockedPrice, listing.currentPrice)
        lockExpiresAt = Date().addingTimeInterval(Constants.lockDuration)
        updateLockLabel()

        lockTimer?.invalidate()
        lockTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.lockTimerTicked()
        }
    }

    private func lockTimerTicked() {
        if Date() >= lockExpiresAt {
            startPriceLock()
            updateSummary()
        } else {
            updateLockLabel()
        }
    }

    private func updateLockLabel() {
        let secondsLeft = max(0, Int(lockExpiresAt.timeIntervalSinceNow.rounded()))
        let countdown = String(format: "%02d:%02d", secondsLeft / 60, secondsLeft % 60)
        lockLabel.text = "Price locked at \(Theme.Format.price(lockedPrice)) for \(countdown)"
    }

    // MARK: - Summary

    private func updateSummary() {
        quantityLabel.text = "×\(quantity)"
        itemPriceValueLabel.text = Theme.Format.price(subtotal)
        feeValueLabel.text = Theme.Format.price(Constants.serviceFee)
        savingsValueLabel.text = "−\(Theme.Format.price(savings))"
        totalValueLabel.text = Theme.Format.price(total)
        donationTitleLabel.text = "Round up \(Theme.Format.price(donationAmount)) for Food Bank"
        payButton.configuration?.title = "Pay \(Theme.Format.price(total))"
    }

    
    private static func roundUpAmount(for amount: Int) -> Int {
        let remainder = amount % Constants.donationStep
        return Constants.donationStep - remainder
    }

    // MARK: - Paying state

    private func setPaying(_ isPaying: Bool) {
        payButton.isEnabled = !isPaying
        payButton.configuration?.showsActivityIndicator = false
        payButton.configuration?.title = isPaying ? "" : "Pay \(Theme.Format.price(total))"
        isPaying ? paySpinner.startAnimating() : paySpinner.stopAnimating()

        
        isModalInPresentation = isPaying
        navigationItem.leftBarButtonItem?.isEnabled = !isPaying
        quantityStepper.isEnabled = !isPaying
        donationSwitch.isEnabled = !isPaying
    }

    private func showError(_ error: Error) {
        let alert = UIAlertController(
            title: "Couldn't place the order",
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Navigation

    private func showPickupCode(for order: Order) {
        let pickup = PickupCodeViewController.make(order: order, listing: listing, showsDoneButton: true)
        navigationController?.pushViewController(pickup, animated: true)
    }
}
