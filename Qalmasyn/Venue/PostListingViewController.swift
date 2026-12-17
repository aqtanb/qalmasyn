import UIKit


final class PostListingViewController: UIViewController {

    // MARK: - Factory

    private static let storyboardName = "Venue"
    private static let storyboardID = "PostListingViewController"

    static func make(product: Product, onPublished: ((Listing) -> Void)?) -> PostListingViewController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        return storyboard.instantiateViewController(identifier: storyboardID) { coder in
            PostListingViewController(coder: coder, product: product, onPublished: onPublished)
        }
    }

    // MARK: - Constants

    private enum Constants {
        static let defaultPickupHours: TimeInterval = 3
        static let minimumPickupMinutes: TimeInterval = 30
        static let defaultQuantity = "1"
        static let publishTitle = "Publish offer"
    }

    // MARK: - Outlets

    @IBOutlet private weak var productImageView: UIImageView!
    @IBOutlet private weak var productNameLabel: UILabel!
    @IBOutlet private weak var productBrandLabel: UILabel!
    @IBOutlet private weak var priceField: UITextField!
    @IBOutlet private weak var quantityField: UITextField!
    @IBOutlet private weak var categoryControl: UISegmentedControl!
    @IBOutlet private weak var discountControl: UISegmentedControl!
    @IBOutlet private weak var pickupPicker: UIDatePicker!
    @IBOutlet private weak var previewPriceLabel: UILabel!
    @IBOutlet private weak var previewDetailLabel: UILabel!
    @IBOutlet private weak var publishButton: UIButton!
    @IBOutlet private weak var publishSpinner: UIActivityIndicatorView!

    // MARK: - Data

    private let product: Product
    private let onPublished: ((Listing) -> Void)?

    private var draft: ListingDraft {
        let categories = Category.allCases
        let categoryIndex = categoryControl.selectedSegmentIndex
        let category = categories.indices.contains(categoryIndex) ? categories[categoryIndex] : .grocery

        return ListingDraft(
            product: product,
            startPrice: Int(priceField.text ?? "") ?? 0,
            quantity: Int(quantityField.text ?? "") ?? 0,
            category: category,
            discount: ListingDraft.Discount(rawValue: discountControl.selectedSegmentIndex) ?? .fifty,
            pickupUntil: pickupPicker.date
        )
    }

    // MARK: - Init

    init?(coder: NSCoder, product: Product, onPublished: ((Listing) -> Void)?) {
        self.product = product
        self.onPublished = onPublished
        super.init(coder: coder)
    }

    @available(*, unavailable, message: "Use PostListingViewController.make(product:onPublished:)")
    required init?(coder: NSCoder) {
        fatalError("Use PostListingViewController.make(product:onPublished:)")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Post surplus"
        configureProduct()
        configureForm()
        updatePreview()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    // MARK: - Actions

    @IBAction private func fieldChanged(_ sender: UITextField) {
        updatePreview()
    }

    @IBAction private func optionChanged(_ sender: UIControl) {
        updatePreview()
    }

    @IBAction private func publishTapped(_ sender: UIButton) {
        let draft = self.draft
        guard draft.isValid else { return }
        view.endEditing(true)
        setPublishing(true)

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let listing = try await ListingService.shared.createListing(draft.makeNewListing())
                onPublished?(listing)
                showPublished(listing)
            } catch {
                setPublishing(false)
                showAlert(title: "Couldn't publish the offer", message: error.localizedDescription)
            }
        }
    }

    // MARK: - Setup

    private func configureProduct() {
        productNameLabel.text = product.displayName
        productBrandLabel.text = product.brand ?? product.barcode
        productImageView.loadImage(from: product.imageLink)
    }

    private func configureForm() {
        quantityField.text = Constants.defaultQuantity
        let now = Date()
        pickupPicker.minimumDate = now.addingTimeInterval(Constants.minimumPickupMinutes * 60)
        pickupPicker.date = now.addingTimeInterval(Constants.defaultPickupHours * 60 * 60)
    }

    // MARK: - Preview

    private func updatePreview() {
        let draft = self.draft
        publishButton.isEnabled = draft.isValid

        guard draft.startPrice > 0 else {
            previewPriceLabel.text = "—"
            previewDetailLabel.text = "Enter the original price"
            return
        }

        let start = Theme.Format.price(draft.startPrice)
        let lowest = Theme.Format.price(draft.minPrice)
        let step = Theme.Format.price(draft.dropStep)
        let until = Theme.Format.time(draft.pickupUntil)

        previewPriceLabel.text = "\(start) → \(lowest)"
        previewDetailLabel.text = "−\(step) every \(ListingDraft.dropEveryMinutes) min until \(until)"
    }

    // MARK: - Publishing

    private func setPublishing(_ isPublishing: Bool) {
        publishButton.isEnabled = !isPublishing
        publishButton.configuration?.title = isPublishing ? "" : Constants.publishTitle
        isPublishing ? publishSpinner.startAnimating() : publishSpinner.stopAnimating()

        
        isModalInPresentation = isPublishing
        navigationItem.hidesBackButton = isPublishing
    }

    private func showPublished(_ listing: Listing) {
        let alert = UIAlertController(
            title: "Live in Discover",
            message: "\(listing.title) is now visible to buyers.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Done", style: .default) { [weak self] _ in
            self?.navigationController?.dismiss(animated: true)
        })
        present(alert, animated: true)
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
