import UIKit

final class DiscoverViewController: UIViewController {
    private enum ViewState { case loading, error(String), loaded }

    // MARK: - Outlets

    @IBOutlet private weak var greetingLabel: UILabel!
    @IBOutlet private weak var locationLabel: UILabel!
    @IBOutlet private weak var notificationButton: UIButton!
    @IBOutlet private weak var notificationDot: UIView!
    @IBOutlet private weak var searchContainerView: UIView!
    @IBOutlet private weak var searchField: UITextField!
    @IBOutlet private weak var filterBadgeLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var bannerSubtitleLabel: UILabel!
    @IBOutlet private var categoryButtons: [UIButton]!
    @IBOutlet private weak var sectionTitleLabel: UILabel!
    @IBOutlet private weak var sectionActionButton: UIButton!
    @IBOutlet private weak var loadingView: UIView!
    @IBOutlet private var skeletonViews: [UIView]!
    @IBOutlet private weak var loadingIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var errorView: UIView!
    @IBOutlet private weak var savedOffersButton: UIButton!
    @IBOutlet private weak var errorDetailLabel: UILabel!
    @IBOutlet private weak var emptyView: UIView!
    @IBOutlet private weak var emptySubtitleLabel: UILabel!
    @IBOutlet private weak var emptyPrimaryButton: UIButton!
    @IBOutlet private weak var widenRadiusButton: UIButton!

    // MARK: - Properties

    private var allListings: [Listing] = []
    private var visibleListings: [Listing] = []
    private var filter: DiscoverFilter = .default
    private var state: ViewState = .loading
    private var refreshTimer: Timer?
    private let refreshControl = UIRefreshControl()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        tabBarController?.tabBar.tintColor = Theme.Colors.primary
        locationLabel.text = DiscoverLocation.displayName
        [notificationButton, searchContainerView, savedOffersButton, widenRadiusButton].forEach {
            $0?.layer.borderColor = Theme.Colors.border.cgColor
        }
        tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0)
        refreshControl.tintColor = Theme.Colors.primary
        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl
        NotificationCenter.default.addObserver(self, selector: #selector(localStoreDidChange), name: LocalStore.didChangeNotification, object: nil)
        updateCategoryChips()
        updateHeaderChrome()
        loadListings(showSkeleton: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        updateHeaderChrome()
        startPriceTimer()
        if case .loaded = state { applyFilterAndReload() }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        refreshTimer?.invalidate()
        refreshTimer = nil
        if (navigationController?.viewControllers.count ?? 0) > 1 {
            navigationController?.setNavigationBarHidden(false, animated: animated)
        }
    }

    deinit { refreshTimer?.invalidate(); NotificationCenter.default.removeObserver(self) }

    // MARK: - Data Loading

    private func loadListings(showSkeleton: Bool) {
        if showSkeleton { setState(.loading) }
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                allListings = try await ListingService.shared.fetchListings()
                refreshControl.endRefreshing()
                setState(.loaded)
                bannerSubtitleLabel.text = filter.bannerSummary(for: allListings)
                applyFilterAndReload()
            } catch {
                refreshControl.endRefreshing()
                if allListings.isEmpty || showSkeleton { setState(.error(error.localizedDescription)) }
                else { presentAlert(title: "Couldn't refresh", message: error.localizedDescription) }
            }
        }
    }

    // MARK: - Private

    private func setState(_ newState: ViewState) {
        state = newState
        var isLoading = false
        var isError = false
        if case .loading = newState { isLoading = true }
        if case .error(let message) = newState {
            isError = true
            errorDetailLabel.text = "Error: \(message)"
            savedOffersButton.isHidden = allListings.isEmpty
        }
        loadingView.isHidden = !isLoading
        errorView.isHidden = !isError
        if isLoading || isError { emptyView.isHidden = true; tableView.isHidden = true }
        setSkeletonAnimating(isLoading)
    }

    private func setSkeletonAnimating(_ animating: Bool) {
        animating ? loadingIndicator.startAnimating() : loadingIndicator.stopAnimating()
        skeletonViews.forEach { view in
            view.layer.removeAllAnimations()
            view.alpha = 1
            guard animating else { return }
            UIView.animate(withDuration: 0.9, delay: 0, options: [.repeat, .autoreverse, .allowUserInteraction]) { view.alpha = 0.45 }
        }
    }

    private func applyFilterAndReload() {
        let query = searchField.text ?? ""
        visibleListings = filter.apply(to: allListings, searchText: query)
        updateCategoryChips()

        let activeCount = filter.activeFilterCount
        filterBadgeLabel.text = "\(activeCount)"
        filterBadgeLabel.isHidden = activeCount == 0
        sectionTitleLabel.text = filter.sortBy.sectionTitle

        let hasFilters = !filter.isDefault || !query.isEmpty
        sectionActionButton.setTitle(hasFilters ? "Reset (\(visibleListings.count))" : "\(visibleListings.count) active", for: .normal)
        sectionActionButton.isHidden = !hasFilters && visibleListings.isEmpty

        if case .loaded = state {
            let isEmpty = visibleListings.isEmpty
            emptyView.isHidden = !isEmpty
            tableView.isHidden = isEmpty
            if isEmpty {
                let copy = filter.emptyStateCopy(searchText: query)
                emptySubtitleLabel.text = copy.subtitle
                emptyPrimaryButton.setTitle(copy.primaryTitle, for: .normal)
                widenRadiusButton.isHidden = !copy.canWiden
                widenRadiusButton.setTitle("Widen radius to \(Int(DiscoverFilter.maxDistanceLimitKm)) km", for: .normal)
            }
        }
        tableView.reloadData()
    }

    private func updateHeaderChrome() {
        greetingLabel.text = DiscoverLocation.greeting()
        notificationDot.isHidden = LocalStore.shared.targetPrices.isEmpty
    }

    private func updateCategoryChips() {
        for button in categoryButtons {
            let isSelected = button.tag == -1
                ? filter.selectedCategories.isEmpty
                : Category.allCases.indices.contains(button.tag) && filter.selectedCategories.contains(Category.allCases[button.tag])
            var config = button.configuration
            config?.baseBackgroundColor = isSelected ? Theme.Colors.textPrimary : Theme.Colors.surface
            config?.baseForegroundColor = isSelected ? .white : Theme.Colors.textPrimary
            button.configuration = config
            button.layer.borderColor = (isSelected ? Theme.Colors.textPrimary : Theme.Colors.border).cgColor
        }
    }

    private func startPriceTimer() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self, case .loaded = self.state else { return }
            self.applyFilterAndReload()
        }
    }

    private func presentAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Actions

    @objc private func handlePullToRefresh() { loadListings(showSkeleton: false) }

    @objc private func localStoreDidChange() {
        updateHeaderChrome()
        if case .loaded = state { applyFilterAndReload() }
    }

    @IBAction private func searchTextChanged(_ sender: UITextField) {
        if case .loaded = state { applyFilterAndReload() }
    }

    @IBAction private func filterButtonTapped(_ sender: UIButton) {
        view.endEditing(true)
        present(FilterSortViewController.make(filter: filter, allListings: allListings, searchText: searchField.text ?? "", delegate: self), animated: true)
    }

    @IBAction private func categoryChipTapped(_ sender: UIButton) {
        UISelectionFeedbackGenerator().selectionChanged()
        if sender.tag == -1 {
            filter.selectedCategories.removeAll()
        } else if Category.allCases.indices.contains(sender.tag) {
            let category = Category.allCases[sender.tag]
            filter.selectedCategories = filter.selectedCategories == [category] ? [] : [category]
        }
        applyFilterAndReload()
    }

    @IBAction private func liveDropsTapped(_ sender: UIButton) {
        filter.sortBy = .nextDrop
        filter.droppingOnly = true
        applyFilterAndReload()
    }

    @IBAction private func sectionActionTapped(_ sender: UIButton) {
        guard !filter.isDefault || !(searchField.text ?? "").isEmpty else { return }
        searchField.text = nil
        filter = .default
        applyFilterAndReload()
    }

    @IBAction private func notificationsTapped(_ sender: UIButton) {
        let count = LocalStore.shared.targetPrices.count
        let message = count == 0
            ? "You have no target price alerts yet. Open any offer and tap Target to catch it when the price drops."
            : "You have \(count) active target price \(count == 1 ? "alert" : "alerts"). We will keep tracking drops for you."
        presentAlert(title: "Price alerts", message: message)
    }

    @IBAction private func retryTapped(_ sender: UIButton) { loadListings(showSkeleton: true) }

    @IBAction private func showSavedTapped(_ sender: UIButton) {
        guard !allListings.isEmpty else { return }
        setState(.loaded); applyFilterAndReload()
    }

    @IBAction private func emptyPrimaryTapped(_ sender: UIButton) {
        let hasQuery = !(searchField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if hasQuery || !filter.isDefault { searchField.text = nil; filter = .default; applyFilterAndReload() }
        else { loadListings(showSkeleton: true) }
    }

    @IBAction private func widenRadiusTapped(_ sender: UIButton) {
        filter.maxDistanceKm = DiscoverFilter.maxDistanceLimitKm
        bannerSubtitleLabel.text = filter.bannerSummary(for: allListings)
        applyFilterAndReload()
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension DiscoverViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { visibleListings.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: ListingCell.reuseIdentifier, for: indexPath) as? ListingCell else {
            return UITableViewCell()
        }
        let listing = visibleListings[indexPath.row]
        cell.configure(with: listing, isFavorite: LocalStore.shared.isFavorite(listing.id), targetPrice: LocalStore.shared.targetPrice(for: listing.id))
        cell.onFavoriteTapped = { [weak self] in
            LocalStore.shared.toggleFavorite(listing.id)
            self?.applyFilterAndReload()
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let detailVC = ItemDetailViewController.make(listing: visibleListings[indexPath.row])
        detailVC.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(detailVC, animated: true)
    }
}

// MARK: - FilterSortDelegate

extension DiscoverViewController: FilterSortDelegate {
    func filterSortViewController(_ controller: FilterSortViewController, didApply filter: DiscoverFilter) {
        self.filter = filter
        bannerSubtitleLabel.text = filter.bannerSummary(for: allListings)
        applyFilterAndReload()
    }
}

// MARK: - UITextFieldDelegate

extension DiscoverViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
