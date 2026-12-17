import UIKit


final class OrdersViewController: UIViewController {

    // MARK: - Types

    private enum Tab: Int {
        case active
        case history
    }

    private enum State {
        case loading
        case loaded
        case failed(String)
    }

    private enum Constants {
        static let discoverTabIndex = 0
    }

    // MARK: - Outlets

    @IBOutlet private weak var segmentControl: UISegmentedControl!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var loadingIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var messageStack: UIStackView!
    @IBOutlet private weak var messageTitleLabel: UILabel!
    @IBOutlet private weak var messageLabel: UILabel!
    @IBOutlet private weak var actionButton: UIButton!

    // MARK: - Data

    private var items: [OrderItem] = []
    private var visibleItems: [OrderItem] = []
    private var state: State = .loading
    private var loadTask: Task<Void, Never>?
    private let refreshControl = UIRefreshControl()

    private var currentTab: Tab {
        Tab(rawValue: segmentControl.selectedSegmentIndex) ?? .active
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        configureTable()
        loadOrders(showsLoading: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if case .loaded = state {
            loadOrders(showsLoading: false)
        }
    }

    deinit {
        loadTask?.cancel()
    }

    // MARK: - Actions

    @IBAction private func segmentChanged(_ sender: UISegmentedControl) {
        render()
    }

    @IBAction private func actionTapped(_ sender: UIButton) {
        if case .failed = state {
            loadOrders(showsLoading: true)
        } else {
            tabBarController?.selectedIndex = Constants.discoverTabIndex
        }
    }

    @objc private func refreshPulled() {
        loadOrders(showsLoading: false)
    }

    // MARK: - Setup

    private func configureTable() {
        tableView.dataSource = self
        tableView.delegate = self
        refreshControl.addTarget(self, action: #selector(refreshPulled), for: .valueChanged)
        tableView.refreshControl = refreshControl
    }

    // MARK: - Loading

    private func loadOrders(showsLoading: Bool) {
        loadTask?.cancel()
        if showsLoading {
            state = .loading
            render()
        }

        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                
                async let ordersRequest = OrderService.shared.fetchOrders()
                async let listingsRequest = ListingService.shared.fetchListings()
                let (orders, listings) = try await (ordersRequest, listingsRequest)

                guard !Task.isCancelled else { return }
                items = OrderItem.makeItems(orders: orders, listings: listings)
                state = .loaded
            } catch {
                guard !Task.isCancelled else { return }
                
                if showsLoading || items.isEmpty {
                    state = .failed(error.localizedDescription)
                }
            }
            refreshControl.endRefreshing()
            render()
        }
    }

    // MARK: - Rendering

    private func render() {
        switch state {
        case .loading:
            loadingIndicator.startAnimating()
            tableView.isHidden = true
            messageStack.isHidden = true

        case .failed(let message):
            loadingIndicator.stopAnimating()
            tableView.isHidden = true
            showMessage(title: "Couldn't load orders", text: message, action: "Try again")

        case .loaded:
            loadingIndicator.stopAnimating()
            tableView.isHidden = false
            visibleItems = items.filter { currentTab == .active ? $0.isActive : !$0.isActive }
            tableView.reloadData()

            if visibleItems.isEmpty {
                showEmptyMessage()
            } else {
                messageStack.isHidden = true
            }
        }
    }

    private func showEmptyMessage() {
        switch currentTab {
        case .active:
            showMessage(title: "No active orders", text: "Grab something before it's gone", action: "Browse offers")
        case .history:
            showMessage(title: "No past orders yet", text: "Orders you pick up will show here", action: "Browse offers")
        }
    }

    private func showMessage(title: String, text: String, action: String) {
        messageTitleLabel.text = title
        messageLabel.text = text
        actionButton.configuration?.title = action
        messageStack.isHidden = false
    }

    // MARK: - Navigation

    private func showPickupCode(for item: OrderItem) {
        let pickup = PickupCodeViewController.make(order: item.order, listing: item.listing) { [weak self] updated in
            self?.replaceOrder(with: updated)
        }
        pickup.navigationItem.largeTitleDisplayMode = .never
        navigationController?.pushViewController(pickup, animated: true)
    }

  
    private func replaceOrder(with order: Order) {
        guard let index = items.firstIndex(where: { $0.order.id == order.id }) else { return }
        items[index] = OrderItem(order: order, listing: items[index].listing)
        render()
    }
}

// MARK: - UITableViewDataSource

extension OrdersViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        visibleItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: OrderCell.reuseIdentifier,
            for: indexPath
        ) as! OrderCell
        cell.configure(with: visibleItems[indexPath.row])
        return cell
    }
}

// MARK: - UITableViewDelegate

extension OrdersViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        showPickupCode(for: visibleItems[indexPath.row])
    }
}
