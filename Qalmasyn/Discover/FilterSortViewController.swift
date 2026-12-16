import UIKit

protocol FilterSortDelegate: AnyObject {
    func filterSortViewController(_ controller: FilterSortViewController, didApply filter: DiscoverFilter)
}

final class FilterSortViewController: UIViewController {
    weak var delegate: FilterSortDelegate?

    private var draftFilter: DiscoverFilter
    private let allListings: [Listing]
    private let searchText: String

    private var sortButtons: [UIButton] = []
    private var categoryButtons: [Category: UIButton] = [:]

    private let distanceValueLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        label.textColor = Theme.Colors.textPrimary
        return label
    }()

    private let distanceSlider: UISlider = {
        let slider = UISlider()
        slider.minimumValue = Float(DiscoverFilter.minDistanceKm)
        slider.maximumValue = Float(DiscoverFilter.maxDistanceLimitKm)
        slider.minimumTrackTintColor = Theme.Colors.primary
        slider.maximumTrackTintColor = Theme.Colors.border
        slider.translatesAutoresizingMaskIntoConstraints = false
        return slider
    }()

    private let priceValueLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        label.textColor = Theme.Colors.textPrimary
        return label
    }()

    private let priceSlider: UISlider = {
        let slider = UISlider()
        slider.minimumValue = Float(DiscoverFilter.minPriceLimit)
        slider.maximumValue = Float(DiscoverFilter.maxPriceLimit)
        slider.minimumTrackTintColor = Theme.Colors.primary
        slider.maximumTrackTintColor = Theme.Colors.border
        slider.translatesAutoresizingMaskIntoConstraints = false
        return slider
    }()

    private let pickupNowSwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.onTintColor = Theme.Colors.primary
        return toggle
    }()

    private let droppingOnlySwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.onTintColor = Theme.Colors.primary
        return toggle
    }()

    private let favoritesOnlySwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.onTintColor = Theme.Colors.primary
        return toggle
    }()

    private let applyButton: UIButton = {
        let button = UIButton(type: .system)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = Theme.Colors.primary
        button.layer.cornerRadius = Theme.Radius.medium
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    init(filter: DiscoverFilter, allListings: [Listing], searchText: String) {
        self.draftFilter = filter
        self.allListings = allListings
        self.searchText = searchText
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .pageSheet
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.Colors.background
        sheetPresentationController?.detents = [.large()]
        sheetPresentationController?.prefersGrabberVisible = true
        sheetPresentationController?.preferredCornerRadius = 24

        setupUI()
        syncControlsFromFilter()
    }

    // MARK: - Layout

    private func setupUI() {
        let headerView = buildHeader()

        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        let contentStack = UIStackView()
        contentStack.axis = .vertical
        contentStack.spacing = 22
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        contentStack.addArrangedSubview(buildSortSection())
        contentStack.addArrangedSubview(buildCategorySection())
        contentStack.addArrangedSubview(buildSliderSection(
            title: "Max distance",
            valueLabel: distanceValueLabel,
            slider: distanceSlider,
            action: #selector(distanceChanged(_:))
        ))
        contentStack.addArrangedSubview(buildSliderSection(
            title: "Max price",
            valueLabel: priceValueLabel,
            slider: priceSlider,
            action: #selector(priceChanged(_:))
        ))
        contentStack.addArrangedSubview(buildSwitchesCard())

        scrollView.addSubview(contentStack)

        let footerView = UIView()
        footerView.backgroundColor = Theme.Colors.background
        footerView.translatesAutoresizingMaskIntoConstraints = false

        let topHairline = UIView()
        topHairline.backgroundColor = Theme.Colors.border
        topHairline.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(topHairline)

        applyButton.addTarget(self, action: #selector(applyTapped), for: .touchUpInside)
        footerView.addSubview(applyButton)

        view.addSubview(headerView)
        view.addSubview(scrollView)
        view.addSubview(footerView)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            headerView.heightAnchor.constraint(equalToConstant: 44),

            scrollView.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 8),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: footerView.topAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),

            footerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footerView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topHairline.topAnchor.constraint(equalTo: footerView.topAnchor),
            topHairline.leadingAnchor.constraint(equalTo: footerView.leadingAnchor),
            topHairline.trailingAnchor.constraint(equalTo: footerView.trailingAnchor),
            topHairline.heightAnchor.constraint(equalToConstant: 1),

            applyButton.topAnchor.constraint(equalTo: footerView.topAnchor, constant: 12),
            applyButton.leadingAnchor.constraint(equalTo: footerView.leadingAnchor, constant: 20),
            applyButton.trailingAnchor.constraint(equalTo: footerView.trailingAnchor, constant: -20),
            applyButton.heightAnchor.constraint(equalToConstant: 52),
            applyButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12)
        ])
    }

    private func buildHeader() -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let closeButton = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: config), for: .normal)
        closeButton.tintColor = Theme.Colors.textPrimary
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        let titleLabel = UILabel()
        titleLabel.text = "Filter & sort"
        titleLabel.font = .systemFont(ofSize: 17, weight: .bold)
        titleLabel.textColor = Theme.Colors.textPrimary
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let resetButton = UIButton(type: .system)
        resetButton.setTitle("Reset", for: .normal)
        resetButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        resetButton.setTitleColor(Theme.Colors.textSecondary, for: .normal)
        resetButton.translatesAutoresizingMaskIntoConstraints = false
        resetButton.addTarget(self, action: #selector(resetTapped), for: .touchUpInside)

        container.addSubview(closeButton)
        container.addSubview(titleLabel)
        container.addSubview(resetButton)

        NSLayoutConstraint.activate([
            closeButton.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            closeButton.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 36),
            closeButton.heightAnchor.constraint(equalToConstant: 36),

            titleLabel.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: container.centerYAnchor),

            resetButton.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -4),
            resetButton.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])

        return container
    }

    private func buildSortSection() -> UIView {
        let titleLabel = makeSectionLabel("Sort by")

        let pillContainer = UIView()
        pillContainer.backgroundColor = Theme.Colors.surfaceSecondary
        pillContainer.layer.cornerRadius = Theme.Radius.medium
        pillContainer.translatesAutoresizingMaskIntoConstraints = false

        let buttonsStack = UIStackView()
        buttonsStack.axis = .horizontal
        buttonsStack.distribution = .fillEqually
        buttonsStack.spacing = 4
        buttonsStack.translatesAutoresizingMaskIntoConstraints = false

        for option in ListingSortOption.allCases {
            let button = UIButton(type: .system)
            button.tag = option.rawValue
            button.setTitle(option.title, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
            button.layer.cornerRadius = Theme.Radius.small
            button.addTarget(self, action: #selector(sortOptionTapped(_:)), for: .touchUpInside)
            sortButtons.append(button)
            buttonsStack.addArrangedSubview(button)
        }

        pillContainer.addSubview(buttonsStack)
        NSLayoutConstraint.activate([
            buttonsStack.topAnchor.constraint(equalTo: pillContainer.topAnchor, constant: 4),
            buttonsStack.leadingAnchor.constraint(equalTo: pillContainer.leadingAnchor, constant: 4),
            buttonsStack.trailingAnchor.constraint(equalTo: pillContainer.trailingAnchor, constant: -4),
            buttonsStack.bottomAnchor.constraint(equalTo: pillContainer.bottomAnchor, constant: -4),
            pillContainer.heightAnchor.constraint(equalToConstant: 44)
        ])

        let section = UIStackView(arrangedSubviews: [titleLabel, pillContainer])
        section.axis = .vertical
        section.spacing = 10
        return section
    }

    private func buildCategorySection() -> UIView {
        let titleLabel = makeSectionLabel("Category")

        let chipRow = UIStackView()
        chipRow.axis = .horizontal
        chipRow.spacing = 10
        chipRow.distribution = .fillProportionally

        for category in Category.allCases {
            var config = UIButton.Configuration.filled()
            config.title = category.displayName
            config.image = UIImage(systemName: category.symbolName)
            config.imagePadding = 6
            config.cornerStyle = .capsule
            config.contentInsets = NSDirectionalEdgeInsets(top: 9, leading: 14, bottom: 9, trailing: 14)
            config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)

            let button = UIButton(configuration: config)
            button.layer.borderWidth = 1
            button.layer.cornerRadius = 18
            button.addAction(UIAction { [weak self] _ in
                self?.toggleCategory(category)
            }, for: .touchUpInside)

            categoryButtons[category] = button
            chipRow.addArrangedSubview(button)
        }

        let scrollContainer = UIScrollView()
        scrollContainer.showsHorizontalScrollIndicator = false
        scrollContainer.translatesAutoresizingMaskIntoConstraints = false
        chipRow.translatesAutoresizingMaskIntoConstraints = false
        scrollContainer.addSubview(chipRow)

        NSLayoutConstraint.activate([
            chipRow.topAnchor.constraint(equalTo: scrollContainer.contentLayoutGuide.topAnchor),
            chipRow.leadingAnchor.constraint(equalTo: scrollContainer.contentLayoutGuide.leadingAnchor),
            chipRow.trailingAnchor.constraint(equalTo: scrollContainer.contentLayoutGuide.trailingAnchor),
            chipRow.bottomAnchor.constraint(equalTo: scrollContainer.contentLayoutGuide.bottomAnchor),
            chipRow.heightAnchor.constraint(equalTo: scrollContainer.frameLayoutGuide.heightAnchor),
            scrollContainer.heightAnchor.constraint(equalToConstant: 38)
        ])

        let section = UIStackView(arrangedSubviews: [titleLabel, scrollContainer])
        section.axis = .vertical
        section.spacing = 10
        return section
    }

    private func buildSliderSection(
        title: String,
        valueLabel: UILabel,
        slider: UISlider,
        action: Selector
    ) -> UIView {
        let titleLabel = makeSectionLabel(title)
        let headerRow = UIStackView(arrangedSubviews: [titleLabel, UIView(), valueLabel])
        headerRow.axis = .horizontal
        headerRow.alignment = .center

        slider.addTarget(self, action: action, for: .valueChanged)

        let section = UIStackView(arrangedSubviews: [headerRow, slider])
        section.axis = .vertical
        section.spacing = 8
        return section
    }

    private func buildSwitchesCard() -> UIView {
        let card = UIView()
        card.backgroundColor = Theme.Colors.surface
        card.layer.cornerRadius = Theme.Radius.large
        card.layer.borderWidth = 1
        card.layer.borderColor = Theme.Colors.border.cgColor

        pickupNowSwitch.addTarget(self, action: #selector(switchesChanged), for: .valueChanged)
        droppingOnlySwitch.addTarget(self, action: #selector(switchesChanged), for: .valueChanged)
        favoritesOnlySwitch.addTarget(self, action: #selector(switchesChanged), for: .valueChanged)

        let stack = UIStackView(arrangedSubviews: [
            makeSwitchRow(title: "Pickup available now", toggle: pickupNowSwitch),
            makeDivider(),
            makeSwitchRow(title: "Still dropping in price", toggle: droppingOnlySwitch),
            makeDivider(),
            makeSwitchRow(title: "Favorites only", toggle: favoritesOnlySwitch)
        ])
        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 4),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -4)
        ])

        return card
    }

    private func makeSwitchRow(title: String, toggle: UISwitch) -> UIView {
        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = Theme.Colors.textPrimary

        let row = UIStackView(arrangedSubviews: [label, UIView(), toggle])
        row.axis = .horizontal
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        row.heightAnchor.constraint(equalToConstant: 52).isActive = true
        return row
    }

    private func makeDivider() -> UIView {
        let view = UIView()
        view.backgroundColor = Theme.Colors.border
        view.translatesAutoresizingMaskIntoConstraints = false
        view.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return view
    }

    private func makeSectionLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.textColor = Theme.Colors.textPrimary
        return label
    }

    // MARK: - State Sync

    private func syncControlsFromFilter() {
        for button in sortButtons {
            let isSelected = button.tag == draftFilter.sortBy.rawValue
            button.backgroundColor = isSelected ? Theme.Colors.surface : .clear
            button.setTitleColor(
                isSelected ? Theme.Colors.textPrimary : Theme.Colors.textSecondary,
                for: .normal
            )
        }

        for (category, button) in categoryButtons {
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
        applyButton.setTitle("Show \(count) \(noun)", for: .normal)
    }

    // MARK: - Actions

    @objc private func sortOptionTapped(_ sender: UIButton) {
        guard let option = ListingSortOption(rawValue: sender.tag) else { return }
        draftFilter.sortBy = option
        UISelectionFeedbackGenerator().selectionChanged()
        syncControlsFromFilter()
    }

    private func toggleCategory(_ category: Category) {
        if draftFilter.selectedCategories.contains(category) {
            draftFilter.selectedCategories.remove(category)
        } else {
            draftFilter.selectedCategories.insert(category)
        }
        UISelectionFeedbackGenerator().selectionChanged()
        syncControlsFromFilter()
    }

    @objc private func distanceChanged(_ sender: UISlider) {
        let stepped = (Double(sender.value) * 2).rounded() / 2
        draftFilter.maxDistanceKm = min(
            max(stepped, DiscoverFilter.minDistanceKm),
            DiscoverFilter.maxDistanceLimitKm
        )
        syncControlsFromFilter()
    }

    @objc private func priceChanged(_ sender: UISlider) {
        let stepped = Int((sender.value / 100).rounded()) * 100
        draftFilter.maxPrice = min(
            max(stepped, DiscoverFilter.minPriceLimit),
            DiscoverFilter.maxPriceLimit
        )
        syncControlsFromFilter()
    }

    @objc private func switchesChanged() {
        draftFilter.pickupNowOnly = pickupNowSwitch.isOn
        draftFilter.droppingOnly = droppingOnlySwitch.isOn
        draftFilter.favoritesOnly = favoritesOnlySwitch.isOn
        syncControlsFromFilter()
    }

    @objc private func resetTapped() {
        draftFilter = .default
        UISelectionFeedbackGenerator().selectionChanged()
        syncControlsFromFilter()
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    @objc private func applyTapped() {
        delegate?.filterSortViewController(self, didApply: draftFilter)
        dismiss(animated: true)
    }
}
