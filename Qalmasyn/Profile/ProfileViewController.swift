import UIKit


final class ProfileViewController: UIViewController {

    // MARK: - Types

    private enum State {
        case loading
        case loaded(ImpactStats)
        case failed
    }

    private enum Constants {
        static let discoverTabIndex = 0
        static let placeholder = "…"
        static let emptyValue = "—"
    }

    // MARK: - Outlets

    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var sinceLabel: UILabel!
    @IBOutlet private weak var impactValueLabel: UILabel!
    @IBOutlet private weak var impactDetailLabel: UILabel!
    @IBOutlet private weak var savedValueLabel: UILabel!
    @IBOutlet private weak var co2ValueLabel: UILabel!
    @IBOutlet private weak var streakTitleLabel: UILabel!
    @IBOutlet private weak var streakDetailLabel: UILabel!
    @IBOutlet private weak var favoritesValueLabel: UILabel!
    @IBOutlet private weak var targetsValueLabel: UILabel!
    @IBOutlet private weak var languageValueLabel: UILabel!

    // MARK: - Data

    private var state: State = .loading
    private var loadTask: Task<Void, Never>?
    private let refreshControl = UIRefreshControl()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        refreshControl.addTarget(self, action: #selector(refreshPulled), for: .valueChanged)
        scrollView.refreshControl = refreshControl
        languageValueLabel.text = Self.appLanguageName
        loadStats(showsLoading: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        updateMenu()
        if case .loaded = state {
            loadStats(showsLoading: false)
        }
    }

    deinit {
        loadTask?.cancel()
    }

    // MARK: - Actions

    @IBAction private func shareTapped(_ sender: UIButton) {
        guard case .loaded(let stats) = state else { return }
        let sheet = UIActivityViewController(activityItems: [stats.shareText], applicationActivities: nil)
        present(sheet, animated: true)
    }

    @IBAction private func venueTapped(_ sender: UITapGestureRecognizer) {
       
        let scan = ScanViewController.make { [weak self] _ in
            self?.tabBarController?.selectedIndex = Constants.discoverTabIndex
        }
        present(scan, animated: true)
    }

    @IBAction private func languageTapped(_ sender: UITapGestureRecognizer) {
        let alert = UIAlertController(
            title: "Language",
            message: "Qalmasyn follows your iPhone's language. Right now the app is available in English.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { _ in
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        })
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func refreshPulled() {
        loadStats(showsLoading: false)
    }

    // MARK: - Loading

    private func loadStats(showsLoading: Bool) {
        loadTask?.cancel()
        if showsLoading {
            state = .loading
            render()
        }

        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let items = try await OrderItem.load()
                guard !Task.isCancelled else { return }
                state = .loaded(ImpactStats(items: items))
            } catch {
                guard !Task.isCancelled else { return }
                // При тихом обновлении оставляем уже показанные цифры
                if case .loaded = state, !showsLoading {
                    refreshControl.endRefreshing()
                    return
                }
                state = .failed
            }
            refreshControl.endRefreshing()
            render()
        }
    }

    // MARK: - Rendering

    private func render() {
        switch state {
        case .loading:
            showValues(placeholder: Constants.placeholder)
            sinceLabel.text = "Loading your impact…"

        case .failed:
            showValues(placeholder: Constants.emptyValue)
            sinceLabel.text = "Couldn't load your impact. Pull down to retry."

        case .loaded(let stats):
            sinceLabel.text = stats.sinceText
            impactValueLabel.text = stats.foodText
            impactDetailLabel.text = stats.foodDetailText
            savedValueLabel.text = stats.savedText
            co2ValueLabel.text = stats.co2Text
            streakTitleLabel.text = stats.streakTitle
            streakDetailLabel.text = stats.streakDetail
        }
    }

    private func showValues(placeholder: String) {
        impactValueLabel.text = placeholder
        impactDetailLabel.text = "of food rescued"
        savedValueLabel.text = placeholder
        co2ValueLabel.text = placeholder
        streakTitleLabel.text = placeholder
        streakDetailLabel.text = "Rescue once a week to keep it"
    }

    private func updateMenu() {
        let store = LocalStore.shared
        favoritesValueLabel.text = "\(store.favoriteListingIDs.count)"
        let targets = store.targetPrices.count
        targetsValueLabel.text = targets > 0 ? "\(targets) active" : "None"
    }

    // MARK: - Language

    
    private static var appLanguageName: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return Locale(identifier: "en").localizedString(forLanguageCode: code)?.capitalized ?? "English"
    }
}
