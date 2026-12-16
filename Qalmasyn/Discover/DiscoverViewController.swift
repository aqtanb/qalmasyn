import UIKit

final class DiscoverViewController: UIViewController {
    private enum ViewState {
        case loading
        case error(String)
        case loaded
    }

    private var allListings: [Listing] = []
    private var visibleListings: [Listing] = []
    private var filter: DiscoverFilter = .default
    private var state: ViewState = .loading

    private var refreshTimer: Timer?
    private var categoryButtons: [UIButton] = []

    // MARK: - Top Chrome

    private let greetingLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = Theme.Colors.textSecondary
        return label
    }()

    private let locationLabel: UILabel = {
        let label = UILabel()
        label.text = DiscoverLocation.displayName
        label.font = .systemFont(ofSize: 17, weight: .bold)
        label.textColor = Theme.Colors.textPrimary
        return label
    }()

    private let notificationButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
        button.setImage(UIImage(systemName: "bell", withConfiguration: config), for: .normal)
        button.tintColor = Theme.Colors.textPrimary
        button.backgroundColor = Theme.Colors.surface
        button.layer.cornerRadius = 20
        button.layer.borderWidth = 1
        button.layer.borderColor = Theme.Colors.border.cgColor
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let notificationDot: UIView = {
        let view = UIView()
        view.backgroundColor = Theme.Colors.accent
        view.layer.cornerRadius = 4
        view.isHidden = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let searchField: UITextField = {
        let field = UITextField()
        field.placeholder = "Search food or venue"
        field.font = .systemFont(ofSize: 15, weight: .regular)
        field.textColor = Theme.Colors.textPrimary
        field.backgroundColor = Theme.Colors.surface
        field.layer.cornerRadius = Theme.Radius.medium
        field.layer.borderWidth = 1
        field.layer.borderColor = Theme.Colors.border.cgColor
        field.clearButtonMode = .whileEditing
        field.returnKeyType = .search
        field.autocorrectionType = .no
        field.translatesAutoresizingMaskIntoConstraints = false

        let iconContainer = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 44))
        let iconView = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        iconView.tintColor = Theme.Colors.textSecondary
        iconView.frame = CGRect(x: 12, y: 13, width: 18, height: 18)
        iconView.contentMode = .scaleAspectFit
        iconContainer.addSubview(iconView)
        field.leftView = iconContainer
        field.leftViewMode = .always
        return field
    }()

    private let filterButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        button.setImage(UIImage(systemName: "slider.horizontal.3", withConfiguration: config), for: .normal)
        button.tintColor = .white
        button.backgroundColor = Theme.Colors.primary
        button.layer.cornerRadius = Theme.Radius.medium
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let filterBadgeLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 10, weight: .bold)
        label.textColor = .white
        label.backgroundColor = Theme.Colors.accent
        label.textAlignment = .center
        label.layer.cornerRadius = 9
        label.clipsToBounds = true
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // MARK: - Table & Header Components

    private let tableView: UITableView = {
        let table = UITableView(frame: .zero, style: .plain)
        table.backgroundColor = .clear
        table.separatorStyle = .none
        table.showsVerticalScrollIndicator = false
        table.keyboardDismissMode = .onDrag
        table.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0)
        table.translatesAutoresizingMaskIntoConstraints = false
        return table
    }()

    private let refreshControl = UIRefreshControl()

    private let bannerSubtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = UIColor.white.withAlphaComponent(0.85)
        label.numberOfLines = 2
        return label
    }()

    private let sectionTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Dropping soon"
        label.font = .systemFont(ofSize: 18, weight: .bold)
        label.textColor = Theme.Colors.textPrimary
        return label
    }()

    private let sectionActionButton: UIButton = {
        let button = UIButton(type: .system)
        button.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        button.setTitleColor(Theme.Colors.primary, for: .normal)
        return button
    }()

    // MARK: - State Views (F13-F15)

    private let loadingView: DiscoverLoadingView = {
        let view = DiscoverLoadingView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let errorView: DiscoverErrorView = {
        let view = DiscoverErrorView()
        view.isHidden = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let emptyView: DiscoverEmptyView = {
        let view = DiscoverEmptyView()
        view.isHidden = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private var tableHeaderContainer: UIView?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.Colors.background
        tabBarController?.tabBar.tintColor = Theme.Colors.primary

        setupUI()
        setupObservers()
        updateGreeting()
        updateNotificationBadge()
        loadListings(showSkeleton: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        updateGreeting()
        updateNotificationBadge()
        startPriceTimer()
        if case .loaded = state {
            applyFilterAndReload()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopPriceTimer()
        if navigationController?.viewControllers.count ?? 0 > 1 {
            navigationController?.setNavigationBarHidden(false, animated: animated)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        sizeTableHeaderToFit()
    }

    deinit {
        stopPriceTimer()
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Setup

    private func setupUI() {
        let headerView = buildTopHeader()
        let searchRow = buildSearchRow()

        tableView.register(ListingCell.self, forCellReuseIdentifier: ListingCell.reuseIdentifier)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 122

        refreshControl.tintColor = Theme.Colors.primary
        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl

        let tableHeader = buildTableHeader()
        tableHeaderContainer = tableHeader
        tableView.tableHeaderView = tableHeader

        errorView.onRetry = { [weak self] in
            self?.loadListings(showSkeleton: true)
        }
        errorView.onShowSaved = { [weak self] in
            self?.showSavedOffersFallback()
        }

        emptyView.onPrimaryAction = { [weak self] in
            self?.handleEmptyPrimaryAction()
        }
        emptyView.onWidenRadius = { [weak self] in
            self?.handleWidenRadius()
        }

        view.addSubview(headerView)
        view.addSubview(searchRow)
        view.addSubview(tableView)
        view.addSubview(emptyView)
        view.addSubview(loadingView)
        view.addSubview(errorView)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 6),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            searchRow.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 12),
            searchRow.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            searchRow.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            searchRow.heightAnchor.constraint(equalToConstant: 46),

            tableView.topAnchor.constraint(equalTo: searchRow.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyView.topAnchor.constraint(equalTo: searchRow.bottomAnchor, constant: 12),
            emptyView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            emptyView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            emptyView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            loadingView.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 8),
            loadingView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            loadingView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            loadingView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            errorView.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 8),
            errorView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            errorView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            errorView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        updateCategoryChipsAppearance()
    }

    private func buildTopHeader() -> UIView {
        let pinIcon = UIImageView(image: UIImage(systemName: "mappin.and.ellipse"))
        pinIcon.tintColor = Theme.Colors.primary
        pinIcon.contentMode = .scaleAspectFit
        pinIcon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            pinIcon.widthAnchor.constraint(equalToConstant: 16),
            pinIcon.heightAnchor.constraint(equalToConstant: 16)
        ])

        let locationRow = UIStackView(arrangedSubviews: [pinIcon, locationLabel])
        locationRow.axis = .horizontal
        locationRow.alignment = .center
        locationRow.spacing = 6

        let leftStack = UIStackView(arrangedSubviews: [greetingLabel, locationRow])
        leftStack.axis = .vertical
        leftStack.spacing = 2

        notificationButton.addTarget(self, action: #selector(notificationsTapped), for: .touchUpInside)
        notificationButton.addSubview(notificationDot)

        let row = UIStackView(arrangedSubviews: [leftStack, UIView(), notificationButton])
        row.axis = .horizontal
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            notificationButton.widthAnchor.constraint(equalToConstant: 40),
            notificationButton.heightAnchor.constraint(equalToConstant: 40),

            notificationDot.topAnchor.constraint(equalTo: notificationButton.topAnchor, constant: 8),
            notificationDot.trailingAnchor.constraint(equalTo: notificationButton.trailingAnchor, constant: -9),
            notificationDot.widthAnchor.constraint(equalToConstant: 8),
            notificationDot.heightAnchor.constraint(equalToConstant: 8)
        ])

        return row
    }

    private func buildSearchRow() -> UIView {
        searchField.delegate = self
        searchField.addTarget(self, action: #selector(searchTextChanged), for: .editingChanged)

        filterButton.addTarget(self, action: #selector(filterButtonTapped), for: .touchUpInside)

        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(searchField)
        container.addSubview(filterButton)
        container.addSubview(filterBadgeLabel)

        NSLayoutConstraint.activate([
            searchField.topAnchor.constraint(equalTo: container.topAnchor),
            searchField.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            searchField.bottomAnchor.constraint(equalTo: container.bottomAnchor),

            filterButton.leadingAnchor.constraint(equalTo: searchField.trailingAnchor, constant: 10),
            filterButton.topAnchor.constraint(equalTo: container.topAnchor),
            filterButton.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            filterButton.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            filterButton.widthAnchor.constraint(equalToConstant: 46),

            filterBadgeLabel.topAnchor.constraint(equalTo: filterButton.topAnchor, constant: -5),
            filterBadgeLabel.trailingAnchor.constraint(equalTo: filterButton.trailingAnchor, constant: 5),
            filterBadgeLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 18),
            filterBadgeLabel.heightAnchor.constraint(equalToConstant: 18)
        ])

        return container
    }

    private func buildTableHeader() -> UIView {
        let container = UIView()
        container.backgroundColor = .clear

        let bannerCard = buildHeroBanner()
        let chipsBar = buildCategoryChipsBar()

        sectionActionButton.addTarget(self, action: #selector(sectionActionTapped), for: .touchUpInside)

        let sectionHeader = UIStackView(arrangedSubviews: [sectionTitleLabel, UIView(), sectionActionButton])
        sectionHeader.axis = .horizontal
        sectionHeader.alignment = .center

        let stack = UIStackView(arrangedSubviews: [bannerCard, chipsBar, sectionHeader])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -6)
        ])

        return container
    }

    private func buildHeroBanner() -> UIView {
        let card = UIView()
        card.backgroundColor = Theme.Colors.primary
        card.layer.cornerRadius = Theme.Radius.large
        card.clipsToBounds = true
        card.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()
        titleLabel.text = "Prices are dropping now"
        titleLabel.font = .systemFont(ofSize: 18, weight: .bold)
        titleLabel.textColor = .white

        bannerSubtitleLabel.text = "Fresh surplus offers nearby · prices drop every 30 min"

        var ctaConfig = UIButton.Configuration.filled()
        ctaConfig.title = "See live drops"
        ctaConfig.image = UIImage(systemName: "flame.fill")
        ctaConfig.imagePadding = 5
        ctaConfig.baseBackgroundColor = UIColor.white.withAlphaComponent(0.18)
        ctaConfig.baseForegroundColor = .white
        ctaConfig.cornerStyle = .capsule
        ctaConfig.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        ctaConfig.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)
        ctaConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 12, weight: .semibold)
            return outgoing
        }

        let liveDropsButton = UIButton(configuration: ctaConfig)
        liveDropsButton.addTarget(self, action: #selector(liveDropsTapped), for: .touchUpInside)

        let ctaWrapper = UIStackView(arrangedSubviews: [liveDropsButton, UIView()])
        ctaWrapper.axis = .horizontal

        let textStack = UIStackView(arrangedSubviews: [titleLabel, bannerSubtitleLabel, ctaWrapper])
        textStack.axis = .vertical
        textStack.spacing = 6
        textStack.setCustomSpacing(10, after: bannerSubtitleLabel)
        textStack.translatesAutoresizingMaskIntoConstraints = false

        let badgeTile = UIView()
        badgeTile.backgroundColor = UIColor(hex: 0xFBE9D7)
        badgeTile.layer.cornerRadius = 18
        badgeTile.translatesAutoresizingMaskIntoConstraints = false

        let badgeIcon = UIImageView(image: UIImage(systemName: "leaf.fill"))
        badgeIcon.tintColor = Theme.Colors.primary
        badgeIcon.contentMode = .scaleAspectFit
        badgeIcon.translatesAutoresizingMaskIntoConstraints = false
        badgeTile.addSubview(badgeIcon)

        card.addSubview(textStack)
        card.addSubview(badgeTile)

        NSLayoutConstraint.activate([
            textStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            textStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            textStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),

            badgeTile.leadingAnchor.constraint(equalTo: textStack.trailingAnchor, constant: 12),
            badgeTile.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            badgeTile.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            badgeTile.widthAnchor.constraint(equalToConstant: 60),
            badgeTile.heightAnchor.constraint(equalToConstant: 60),

            badgeIcon.centerXAnchor.constraint(equalTo: badgeTile.centerXAnchor),
            badgeIcon.centerYAnchor.constraint(equalTo: badgeTile.centerYAnchor),
            badgeIcon.widthAnchor.constraint(equalToConstant: 28),
            badgeIcon.heightAnchor.constraint(equalToConstant: 28)
        ])

        return card
    }

    private func buildCategoryChipsBar() -> UIView {
        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        let allButton = makeCategoryChip(title: "All", symbolName: nil, tag: -1)
        categoryButtons.append(allButton)
        stack.addArrangedSubview(allButton)

        for (index, category) in Category.allCases.enumerated() {
            let button = makeCategoryChip(
                title: category.displayName,
                symbolName: category.symbolName,
                tag: index
            )
            categoryButtons.append(button)
            stack.addArrangedSubview(button)
        }

        scrollView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor),
            scrollView.heightAnchor.constraint(equalToConstant: 36)
        ])

        return scrollView
    }

    private func makeCategoryChip(title: String, symbolName: String?, tag: Int) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = title
        if let symbolName {
            config.image = UIImage(systemName: symbolName)
            config.imagePadding = 5
            config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)
        }
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 7, leading: 14, bottom: 7, trailing: 14)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 13, weight: .semibold)
            return outgoing
        }

        let button = UIButton(configuration: config)
        button.tag = tag
        button.layer.borderWidth = 1
        button.layer.cornerRadius = 18
        button.addTarget(self, action: #selector(categoryChipTapped(_:)), for: .touchUpInside)
        return button
    }

    private func setupObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(localStoreDidChange),
            name: LocalStore.didChangeNotification,
            object: nil
        )
    }

    private func sizeTableHeaderToFit() {
        guard let header = tableHeaderContainer else { return }
        let targetWidth = tableView.bounds.width
        guard targetWidth > 0 else { return }
        let fittingSize = CGSize(width: targetWidth, height: UIView.layoutFittingCompressedSize.height)
        let height = header.systemLayoutSizeFitting(
            fittingSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        if abs(header.frame.height - height) > 0.5 || abs(header.frame.width - targetWidth) > 0.5 {
            header.frame = CGRect(x: 0, y: 0, width: targetWidth, height: height)
            tableView.tableHeaderView = header
        }
    }

    // MARK: - Data Loading

    private func loadListings(showSkeleton: Bool) {
        if showSkeleton {
            setState(.loading)
        }

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let fetched = try await ListingService.shared.fetchListings()
                self.allListings = fetched
                self.refreshControl.endRefreshing()
                self.setState(.loaded)
                self.updateBannerSummary()
                self.applyFilterAndReload()
            } catch {
                self.refreshControl.endRefreshing()
                if self.allListings.isEmpty || showSkeleton {
                    self.setState(.error(error.localizedDescription))
                } else {
                    self.presentRefreshErrorAlert(message: error.localizedDescription)
                }
            }
        }
    }

    private func setState(_ newState: ViewState) {
        state = newState

        switch newState {
        case .loading:
            loadingView.isHidden = false
            loadingView.startAnimating()
            errorView.isHidden = true
            emptyView.isHidden = true
            tableView.isHidden = true

        case .error(let message):
            loadingView.stopAnimating()
            loadingView.isHidden = true
            errorView.configure(errorMessage: message, hasSavedOffers: !allListings.isEmpty)
            errorView.isHidden = false
            emptyView.isHidden = true
            tableView.isHidden = true

        case .loaded:
            loadingView.stopAnimating()
            loadingView.isHidden = true
            errorView.isHidden = true
            tableView.isHidden = false
        }
    }

    private func applyFilterAndReload() {
        let query = searchField.text ?? ""
        visibleListings = filter.apply(to: allListings, searchText: query)

        updateCategoryChipsAppearance()
        updateFilterBadge()
        updateSectionHeader()

        let isEmpty = visibleListings.isEmpty
        if case .loaded = state {
            emptyView.isHidden = !isEmpty
            tableView.isHidden = isEmpty
            if isEmpty {
                emptyView.configure(searchText: query, filter: filter)
            }
        }

        tableView.reloadData()
    }

    // MARK: - UI Updates

    private func updateGreeting() {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:
            greetingLabel.text = "Good morning"
        case 12..<18:
            greetingLabel.text = "Good afternoon"
        default:
            greetingLabel.text = "Good evening"
        }
    }

    private func updateNotificationBadge() {
        notificationDot.isHidden = LocalStore.shared.targetPrices.isEmpty
    }

    private func updateBannerSummary() {
        let count = allListings.count
        let maxDiscount = allListings.map(\.discountPercent).max() ?? 0
        let noun = count == 1 ? "offer" : "offers"
        if count > 0, maxDiscount > 0 {
            bannerSubtitleLabel.text = "\(count) \(noun) within \(Int(filter.maxDistanceKm)) km · up to −\(maxDiscount)%"
        } else {
            bannerSubtitleLabel.text = "Fresh surplus offers nearby · prices drop every 30 min"
        }
        sizeTableHeaderToFit()
    }

    private func updateCategoryChipsAppearance() {
        for button in categoryButtons {
            let isSelected: Bool
            if button.tag == -1 {
                isSelected = filter.selectedCategories.isEmpty
            } else {
                let category = Category.allCases[button.tag]
                isSelected = filter.selectedCategories.contains(category)
            }

            var config = button.configuration
            config?.baseBackgroundColor = isSelected ? Theme.Colors.textPrimary : Theme.Colors.surface
            config?.baseForegroundColor = isSelected ? .white : Theme.Colors.textPrimary
            button.configuration = config
            button.layer.borderColor = (isSelected ? Theme.Colors.textPrimary : Theme.Colors.border).cgColor
        }
    }

    private func updateFilterBadge() {
        let activeCount = filter.activeFilterCount
        if activeCount > 0 {
            filterBadgeLabel.text = "\(activeCount)"
            filterBadgeLabel.isHidden = false
        } else {
            filterBadgeLabel.isHidden = true
        }
    }

    private func updateSectionHeader() {
        switch filter.sortBy {
        case .nextDrop:
            sectionTitleLabel.text = "Dropping soon"
        case .price:
            sectionTitleLabel.text = "Lowest price first"
        case .distance:
            sectionTitleLabel.text = "Nearest to you"
        }

        if !filter.isDefault || !(searchField.text ?? "").isEmpty {
            sectionActionButton.setTitle("Reset (\(visibleListings.count))", for: .normal)
            sectionActionButton.isHidden = false
        } else {
            sectionActionButton.setTitle("\(visibleListings.count) active", for: .normal)
            sectionActionButton.isHidden = visibleListings.isEmpty
        }
    }

    private func startPriceTimer() {
        stopPriceTimer()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self, case .loaded = self.state else { return }
            self.applyFilterAndReload()
        }
    }

    private func stopPriceTimer() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    // MARK: - Actions

    @objc private func handlePullToRefresh() {
        loadListings(showSkeleton: false)
    }

    @objc private func searchTextChanged() {
        if case .loaded = state {
            applyFilterAndReload()
        }
    }

    @objc private func filterButtonTapped() {
        view.endEditing(true)
        let filterVC = FilterSortViewController(
            filter: filter,
            allListings: allListings,
            searchText: searchField.text ?? ""
        )
        filterVC.delegate = self
        present(filterVC, animated: true)
    }

    @objc private func categoryChipTapped(_ sender: UIButton) {
        UISelectionFeedbackGenerator().selectionChanged()
        if sender.tag == -1 {
            filter.selectedCategories.removeAll()
        } else {
            let category = Category.allCases[sender.tag]
            if filter.selectedCategories == [category] {
                filter.selectedCategories.removeAll()
            } else {
                filter.selectedCategories = [category]
            }
        }
        applyFilterAndReload()
    }

    @objc private func liveDropsTapped() {
        filter.sortBy = .nextDrop
        filter.droppingOnly = true
        applyFilterAndReload()
    }

    @objc private func sectionActionTapped() {
        guard !filter.isDefault || !(searchField.text ?? "").isEmpty else { return }
        searchField.text = nil
        filter = .default
        applyFilterAndReload()
    }

    @objc private func notificationsTapped() {
        let targets = LocalStore.shared.targetPrices
        let message: String
        if targets.isEmpty {
            message = "You have no target price alerts yet. Open any offer and tap Target to catch it when the price drops."
        } else {
            let noun = targets.count == 1 ? "alert" : "alerts"
            message = "You have \(targets.count) active target price \(noun). We will keep tracking drops for you."
        }
        let alert = UIAlertController(title: "Price alerts", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    @objc private func localStoreDidChange() {
        updateNotificationBadge()
        if case .loaded = state {
            applyFilterAndReload()
        }
    }

    private func showSavedOffersFallback() {
        guard !allListings.isEmpty else { return }
        setState(.loaded)
        applyFilterAndReload()
    }

    private func handleEmptyPrimaryAction() {
        let hasQuery = !(searchField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if hasQuery || !filter.isDefault {
            searchField.text = nil
            filter = .default
            applyFilterAndReload()
        } else {
            loadListings(showSkeleton: true)
        }
    }

    private func handleWidenRadius() {
        filter.maxDistanceKm = DiscoverFilter.maxDistanceLimitKm
        updateBannerSummary()
        applyFilterAndReload()
    }

    private func presentRefreshErrorAlert(message: String) {
        let alert = UIAlertController(
            title: "Couldn't refresh",
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension DiscoverViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        visibleListings.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: ListingCell.reuseIdentifier,
            for: indexPath
        ) as? ListingCell else {
            return UITableViewCell()
        }

        let listing = visibleListings[indexPath.row]
        let isFavorite = LocalStore.shared.isFavorite(listing.id)
        let targetPrice = LocalStore.shared.targetPrice(for: listing.id)

        cell.configure(with: listing, isFavorite: isFavorite, targetPrice: targetPrice)
        cell.onFavoriteTapped = { [weak self] in
            LocalStore.shared.toggleFavorite(listing.id)
            self?.applyFilterAndReload()
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let listing = visibleListings[indexPath.row]
        let detailVC = ItemDetailViewController(listing: listing)
        detailVC.hidesBottomBarWhenPushed = true
        navigationController?.pushViewController(detailVC, animated: true)
    }
}

// MARK: - FilterSortDelegate

extension DiscoverViewController: FilterSortDelegate {
    func filterSortViewController(_ controller: FilterSortViewController, didApply filter: DiscoverFilter) {
        self.filter = filter
        updateBannerSummary()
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
