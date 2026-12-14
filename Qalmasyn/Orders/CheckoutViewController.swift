import UIKit

class CheckoutViewController: UIViewController {
    let listing: Listing
    let lockedPrice: Int
    let onOrderCreated: ((Order) -> Void)?

    init(listing: Listing, lockedPrice: Int, onOrderCreated: ((Order) -> Void)? = nil) {
        self.listing = listing
        self.lockedPrice = lockedPrice
        self.onOrderCreated = onOrderCreated
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.Colors.background
        title = "Checkout"
    }
}
