import UIKit

protocol FilterSortDelegate: AnyObject {
    func filterSortViewController(_ controller: FilterSortViewController, didApply filter: DiscoverFilter)
}

final class FilterSortViewController: UIViewController {

    // MARK: - Factory

    private static let storyboardName = "Discover"
    private static let storyboardID = "FilterSortViewController"

    static func make(
        filter: DiscoverFilter,
        allListings: [Listing],
        searchText: String,
        delegate: FilterSortDelegate?
    ) -> FilterSortViewController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        let controller = storyboard.instantiateViewController(identifier: storyboardID) { coder in
            FilterSortViewController(
                coder: coder,
                filter: filter,
                allListings: allListings,
                searchText: searchText
            )
        }
        controller.delegate = delegate
        controller.modalPresentationStyle = .pageSheet
        return controller
    }

    // MARK: - Outlets

    @IBOutlet private weak var sortSegmentedControl: UISegmentedControl!
    @IBOutlet private var categoryButtons: [UIButton]!
    @IBOutlet private weak var distanceValueLabel: UILabel!
    @IBOutlet private weak var distanceSlider: UISlider!
    @IBOutlet private weak var priceValueLabel: UILabel!
    @IBOutlet private weak var priceSlider: UISlider!
    @IBOutlet private weak var switchesCardView: UIView!
    @IBOutlet private weak var pickupNowSwitch: UISwitch!
    @IBOutlet private weak var droppingOnlySwitch: UISwitch!
    @IBOutlet private weak var favoritesOnlySwitch: UISwitch!
    @IBOutlet private weak var applyButton: UIButton!

    // MARK: - Properties

    weak var delegate: FilterSortDelegate?

    private var draftFilter: DiscoverFilter
    private let allListings: [Listing]
    private let searchText: String

    // MARK: - Init

    init?(
        coder: NSCoder,
        filter: DiscoverFilter,
        allListings: [Listing],
        searchText: String
    ) {
        self.draftFilter = filter
        self.allListings = allListings
        self.searchText = searchText
        super.init(coder: coder)
    }

    @available(*, unavailable, message: "Use FilterSortViewController.make(filter:allListings:searchText:delegate:)")
    required init?(coder: NSCoder) {
        fatalError("Use FilterSortViewController.make(filter:allListings:searchText:delegate:)")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        sheetPresentationController?.detents = [.large()]
        sheetPresentationController?.prefersGrabberVisible = true
        sheetPresentationController?.preferredCornerRadius = 24

        switchesCardView.layer.borderColor = Theme.Colors.border.cgColor
        distanceSlider.minimumValue = Float(DiscoverFilter.minDistanceKm)
        distanceSlider.maximumValue = Float(DiscoverFilter.maxDistanceLimitKm)
        priceSlider.minimumValue = Float(DiscoverFilter.minPriceLimit)
        priceSlider.maximumValue = Float(DiscoverFilter.maxPriceLimit)

        syncControlsFromFilter()
    }

    // MARK: - Private

    private func syncControlsFromFilter() {
        sortSegmentedControl.selectedSegmentIndex = draftFilter.sortBy.rawValue

        for button in categoryButtons {
            guard Category.allCases.indices.contains(button.tag) else { continue }
            let category = Category.allCases[button.tag]
            let isSelected = draftFilter.selectedCategories.contains(category)
            var config = button.configuration
            config?.baseBackgroundColor = isSelected ? Theme.Colors.primary : Theme.Colors.surface
            config?.baseForegroundColor = isSelected ? .white : Theme.Colors.textPrimary
            button.configuration = config
            button.layer.borderColor = (isSelected ? Theme.Colors.primary : Theme.Colors.border).cgColor
        }

        distanceSlider.value = Float(draftFilter.maxDistanceKm)
        distanceValueLabel.text = String(format: "%.1f km", draftFilter.maxDistanceKm)

        priceSlider.value = Float(draftFilter.maxPrice)
        priceValueLabel.text = draftFilter.maxPrice >= DiscoverFilter.maxPriceLimit
            ? "Any"
            : Theme.Format.price(draftFilter.maxPrice)

        pickupNowSwitch.isOn = draftFilter.pickupNowOnly
        droppingOnlySwitch.isOn = draftFilter.droppingOnly
        favoritesOnlySwitch.isOn = draftFilter.favoritesOnly

        let count = draftFilter.apply(to: allListings, searchText: searchText).count
        let noun = count == 1 ? "result" : "results"
        applyButton.configuration?.title = "Show \(count) \(noun)"
    }

    // MARK: - Actions

    @IBAction private func sortChanged(_ sender: UISegmentedControl) {
        guard let option = ListingSortOption(rawValue: sender.selectedSegmentIndex) else { return }
        draftFilter.sortBy = option
        UISelectionFeedbackGenerator().selectionChanged()
        syncControlsFromFilter()
    }

    @IBAction private func categoryTapped(_ sender: UIButton) {
        guard Category.allCases.indices.contains(sender.tag) else { return }
        let category = Category.allCases[sender.tag]
        if draftFilter.selectedCategories.contains(category) {
            draftFilter.selectedCategories.remove(category)
        } else {
            draftFilter.selectedCategories.insert(category)
        }
        UISelectionFeedbackGenerator().selectionChanged()
        syncControlsFromFilter()
    }

    @IBAction private func distanceChanged(_ sender: UISlider) {
        let stepped = (Double(sender.value) * 2).rounded() / 2
        draftFilter.maxDistanceKm = min(
            max(stepped, DiscoverFilter.minDistanceKm),
            DiscoverFilter.maxDistanceLimitKm
        )
        syncControlsFromFilter()
    }

    @IBAction private func priceChanged(_ sender: UISlider) {
        let stepped = Int((sender.value / 100).rounded()) * 100
        draftFilter.maxPrice = min(
            max(stepped, DiscoverFilter.minPriceLimit),
            DiscoverFilter.maxPriceLimit
        )
        syncControlsFromFilter()
    }

    @IBAction private func switchesChanged(_ sender: UISwitch) {
        draftFilter.pickupNowOnly = pickupNowSwitch.isOn
        draftFilter.droppingOnly = droppingOnlySwitch.isOn
        draftFilter.favoritesOnly = favoritesOnlySwitch.isOn
        syncControlsFromFilter()
    }

    @IBAction private func resetTapped(_ sender: UIButton) {
        draftFilter = .default
        UISelectionFeedbackGenerator().selectionChanged()
        syncControlsFromFilter()
    }

    @IBAction private func closeTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction private func applyTapped(_ sender: UIButton) {
        delegate?.filterSortViewController(self, didApply: draftFilter)
        dismiss(animated: true)
    }
}
