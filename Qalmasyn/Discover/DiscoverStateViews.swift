import UIKit

// MARK: - F13: Loading State (Skeleton Cards)

final class DiscoverLoadingView: UIView {
    private var skeletonViews: [UIView] = []
    private let activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.color = Theme.Colors.primary
        indicator.translatesAutoresizingMaskIntoConstraints = false
        return indicator
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func startAnimating() {
        activityIndicator.startAnimating()
        skeletonViews.forEach { view in
            view.layer.removeAllAnimations()
            view.alpha = 1.0
            UIView.animate(
                withDuration: 0.9,
                delay: 0,
                options: [.repeat, .autoreverse, .allowUserInteraction],
                animations: {
                    view.alpha = 0.45
                }
            )
        }
    }

    func stopAnimating() {
        activityIndicator.stopAnimating()
        skeletonViews.forEach { view in
            view.layer.removeAllAnimations()
            view.alpha = 1.0
        }
    }

    private func setupUI() {
        backgroundColor = Theme.Colors.background

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        let searchBarSkeleton = makeBlock(height: 44, cornerRadius: Theme.Radius.medium)
        stack.addArrangedSubview(searchBarSkeleton)

        let bannerSkeleton = makeBlock(height: 112, cornerRadius: Theme.Radius.large)
        stack.addArrangedSubview(bannerSkeleton)

        for _ in 0..<3 {
            stack.addArrangedSubview(makeCardSkeleton())
        }

        let statusLabel = UILabel()
        statusLabel.text = "Finding offers near you..."
        statusLabel.font = .systemFont(ofSize: 13, weight: .medium)
        statusLabel.textColor = Theme.Colors.textSecondary

        let statusRow = UIStackView(arrangedSubviews: [activityIndicator, statusLabel])
        statusRow.axis = .horizontal
        statusRow.alignment = .center
        statusRow.spacing = 8
        statusRow.translatesAutoresizingMaskIntoConstraints = false

        addSubview(stack)
        addSubview(statusRow)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),

            statusRow.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 24),
            statusRow.centerXAnchor.constraint(equalTo: centerXAnchor)
        ])
    }

    private func makeBlock(height: CGFloat, cornerRadius: CGFloat) -> UIView {
        let view = UIView()
        view.backgroundColor = Theme.Colors.surfaceSecondary
        view.layer.cornerRadius = cornerRadius
        view.translatesAutoresizingMaskIntoConstraints = false
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
        skeletonViews.append(view)
        return view
    }

    private func makeCardSkeleton() -> UIView {
        let card = UIView()
        card.backgroundColor = Theme.Colors.surface
        card.layer.cornerRadius = Theme.Radius.large
        card.layer.borderWidth = 1
        card.layer.borderColor = Theme.Colors.border.cgColor
        card.translatesAutoresizingMaskIntoConstraints = false

        let thumb = UIView()
        thumb.backgroundColor = Theme.Colors.surfaceSecondary
        thumb.layer.cornerRadius = Theme.Radius.medium
        thumb.translatesAutoresizingMaskIntoConstraints = false
        skeletonViews.append(thumb)

        let line1 = makeBar(widthMultiplier: 0.72, height: 14)
        let line2 = makeBar(widthMultiplier: 0.48, height: 11)
        let line3 = makeBar(widthMultiplier: 0.58, height: 16)

        let textContainer = UIView()
        textContainer.translatesAutoresizingMaskIntoConstraints = false
        textContainer.addSubview(line1)
        textContainer.addSubview(line2)
        textContainer.addSubview(line3)

        card.addSubview(thumb)
        card.addSubview(textContainer)

        NSLayoutConstraint.activate([
            thumb.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            thumb.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            thumb.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12),
            thumb.widthAnchor.constraint(equalToConstant: 80),
            thumb.heightAnchor.constraint(equalToConstant: 80),

            textContainer.leadingAnchor.constraint(equalTo: thumb.trailingAnchor, constant: 12),
            textContainer.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            textContainer.centerYAnchor.constraint(equalTo: thumb.centerYAnchor),

            line1.topAnchor.constraint(equalTo: textContainer.topAnchor),
            line1.leadingAnchor.constraint(equalTo: textContainer.leadingAnchor),
            line1.widthAnchor.constraint(equalTo: textContainer.widthAnchor, multiplier: 0.72),

            line2.topAnchor.constraint(equalTo: line1.bottomAnchor, constant: 10),
            line2.leadingAnchor.constraint(equalTo: textContainer.leadingAnchor),
            line2.widthAnchor.constraint(equalTo: textContainer.widthAnchor, multiplier: 0.48),

            line3.topAnchor.constraint(equalTo: line2.bottomAnchor, constant: 12),
            line3.leadingAnchor.constraint(equalTo: textContainer.leadingAnchor),
            line3.widthAnchor.constraint(equalTo: textContainer.widthAnchor, multiplier: 0.58),
            line3.bottomAnchor.constraint(equalTo: textContainer.bottomAnchor)
        ])

        return card
    }

    private func makeBar(widthMultiplier: CGFloat, height: CGFloat) -> UIView {
        let view = UIView()
        view.backgroundColor = Theme.Colors.surfaceSecondary
        view.layer.cornerRadius = height / 2
        view.translatesAutoresizingMaskIntoConstraints = false
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
        skeletonViews.append(view)
        return view
    }
}

// MARK: - F14: Error State (No Connection)

final class DiscoverErrorView: UIView {
    var onRetry: (() -> Void)?
    var onShowSaved: (() -> Void)?

    private let savedButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Show saved offers", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        button.setTitleColor(Theme.Colors.textPrimary, for: .normal)
        button.backgroundColor = Theme.Colors.surface
        button.layer.cornerRadius = Theme.Radius.medium
        button.layer.borderWidth = 1
        button.layer.borderColor = Theme.Colors.border.cgColor
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let detailLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = Theme.Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(errorMessage: String, hasSavedOffers: Bool) {
        detailLabel.text = "Error: \(errorMessage)"
        savedButton.isHidden = !hasSavedOffers
    }

    private func setupUI() {
        backgroundColor = Theme.Colors.background

        let iconCircle = UIView()
        iconCircle.backgroundColor = Theme.Colors.surfaceSecondary
        iconCircle.layer.cornerRadius = 46
        iconCircle.translatesAutoresizingMaskIntoConstraints = false

        let iconInner = UIView()
        iconInner.backgroundColor = Theme.Colors.surface
        iconInner.layer.cornerRadius = 30
        iconInner.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(systemName: "wifi.slash"))
        iconView.tintColor = Theme.Colors.accent
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        iconCircle.addSubview(iconInner)
        iconInner.addSubview(iconView)

        let titleLabel = UILabel()
        titleLabel.text = "No connection"
        titleLabel.font = .systemFont(ofSize: 22, weight: .bold)
        titleLabel.textColor = Theme.Colors.textPrimary
        titleLabel.textAlignment = .center

        let subtitleLabel = UILabel()
        subtitleLabel.text = "We couldn't load offers. Check your internet and try again — prices keep dropping meanwhile."
        subtitleLabel.font = .systemFont(ofSize: 14, weight: .regular)
        subtitleLabel.textColor = Theme.Colors.textSecondary
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        let retryButton = UIButton(type: .system)
        retryButton.setTitle("Try again", for: .normal)
        retryButton.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        retryButton.setTitleColor(.white, for: .normal)
        retryButton.backgroundColor = Theme.Colors.primary
        retryButton.layer.cornerRadius = Theme.Radius.medium
        retryButton.translatesAutoresizingMaskIntoConstraints = false
        retryButton.addTarget(self, action: #selector(handleRetry), for: .touchUpInside)

        savedButton.addTarget(self, action: #selector(handleShowSaved), for: .touchUpInside)

        let buttonStack = UIStackView(arrangedSubviews: [retryButton, savedButton])
        buttonStack.axis = .vertical
        buttonStack.spacing = 10
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        let contentStack = UIStackView(arrangedSubviews: [iconCircle, titleLabel, subtitleLabel, buttonStack, detailLabel])
        contentStack.axis = .vertical
        contentStack.alignment = .center
        contentStack.spacing = 12
        contentStack.setCustomSpacing(24, after: subtitleLabel)
        contentStack.setCustomSpacing(16, after: buttonStack)
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(contentStack)

        NSLayoutConstraint.activate([
            iconCircle.widthAnchor.constraint(equalToConstant: 92),
            iconCircle.heightAnchor.constraint(equalToConstant: 92),

            iconInner.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
            iconInner.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor),
            iconInner.widthAnchor.constraint(equalToConstant: 60),
            iconInner.heightAnchor.constraint(equalToConstant: 60),

            iconView.centerXAnchor.constraint(equalTo: iconInner.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconInner.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 26),
            iconView.heightAnchor.constraint(equalToConstant: 26),

            retryButton.heightAnchor.constraint(equalToConstant: 50),
            savedButton.heightAnchor.constraint(equalToConstant: 48),
            buttonStack.widthAnchor.constraint(equalTo: contentStack.widthAnchor),

            contentStack.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -24),
            contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 28),
            contentStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -28)
        ])
    }

    @objc private func handleRetry() {
        onRetry?()
    }

    @objc private func handleShowSaved() {
        onShowSaved?()
    }
}

// MARK: - F15: Empty State (Nothing Nearby Yet)

final class DiscoverEmptyView: UIView {
    var onPrimaryAction: (() -> Void)?
    var onWidenRadius: (() -> Void)?

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = Theme.Colors.textSecondary
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private let primaryButton: UIButton = {
        let button = UIButton(type: .system)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = Theme.Colors.accent
        button.layer.cornerRadius = Theme.Radius.medium
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let widenButton: UIButton = {
        let button = UIButton(type: .system)
        button.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        button.setTitleColor(Theme.Colors.textPrimary, for: .normal)
        button.backgroundColor = Theme.Colors.surface
        button.layer.cornerRadius = Theme.Radius.medium
        button.layer.borderWidth = 1
        button.layer.borderColor = Theme.Colors.border.cgColor
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(searchText: String, filter: DiscoverFilter) {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let distanceText = String(format: "%.0f km", filter.maxDistanceKm)

        if !trimmed.isEmpty {
            subtitleLabel.text = "No \"\(trimmed)\" offers within \(distanceText) right now. Clear your search or widen the radius to see more drops."
            primaryButton.setTitle("Clear search & filters", for: .normal)
        } else if !filter.isDefault {
            subtitleLabel.text = "No offers match your current filters within \(distanceText). Reset filters or widen your search area."
            primaryButton.setTitle("Reset all filters", for: .normal)
        } else {
            subtitleLabel.text = "No offers nearby right now. Venues post fresh leftovers every evening — pull to refresh soon."
            primaryButton.setTitle("Refresh offers", for: .normal)
        }

        let canWiden = filter.maxDistanceKm < DiscoverFilter.maxDistanceLimitKm
        widenButton.isHidden = !canWiden
        widenButton.setTitle("Widen radius to \(Int(DiscoverFilter.maxDistanceLimitKm)) km", for: .normal)
    }

    private func setupUI() {
        backgroundColor = .clear

        let iconCircle = UIView()
        iconCircle.backgroundColor = Theme.Colors.primarySoft
        iconCircle.layer.cornerRadius = 46
        iconCircle.translatesAutoresizingMaskIntoConstraints = false

        let iconInner = UIView()
        iconInner.backgroundColor = Theme.Colors.surface
        iconInner.layer.cornerRadius = 30
        iconInner.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(systemName: "bag"))
        iconView.tintColor = Theme.Colors.primary
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        iconCircle.addSubview(iconInner)
        iconInner.addSubview(iconView)

        let titleLabel = UILabel()
        titleLabel.text = "Nothing nearby yet"
        titleLabel.font = .systemFont(ofSize: 22, weight: .bold)
        titleLabel.textColor = Theme.Colors.textPrimary
        titleLabel.textAlignment = .center

        primaryButton.addTarget(self, action: #selector(handlePrimary), for: .touchUpInside)
        widenButton.addTarget(self, action: #selector(handleWiden), for: .touchUpInside)

        let buttonStack = UIStackView(arrangedSubviews: [primaryButton, widenButton])
        buttonStack.axis = .vertical
        buttonStack.spacing = 10
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        let contentStack = UIStackView(arrangedSubviews: [iconCircle, titleLabel, subtitleLabel, buttonStack])
        contentStack.axis = .vertical
        contentStack.alignment = .center
        contentStack.spacing = 12
        contentStack.setCustomSpacing(24, after: subtitleLabel)
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(contentStack)

        NSLayoutConstraint.activate([
            iconCircle.widthAnchor.constraint(equalToConstant: 92),
            iconCircle.heightAnchor.constraint(equalToConstant: 92),

            iconInner.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
            iconInner.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor),
            iconInner.widthAnchor.constraint(equalToConstant: 60),
            iconInner.heightAnchor.constraint(equalToConstant: 60),

            iconView.centerXAnchor.constraint(equalTo: iconInner.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconInner.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 26),
            iconView.heightAnchor.constraint(equalToConstant: 26),

            primaryButton.heightAnchor.constraint(equalToConstant: 50),
            widenButton.heightAnchor.constraint(equalToConstant: 48),
            buttonStack.widthAnchor.constraint(equalTo: contentStack.widthAnchor),

            contentStack.topAnchor.constraint(equalTo: topAnchor, constant: 32),
            contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            contentStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -24),
            contentStack.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -24)
        ])
    }

    @objc private func handlePrimary() {
        onPrimaryAction?()
    }

    @objc private func handleWiden() {
        onWidenRadius?()
    }
}
