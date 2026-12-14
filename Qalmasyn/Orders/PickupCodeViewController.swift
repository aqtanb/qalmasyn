import UIKit

class PickupCodeViewController: UIViewController {
    let order: Order
    let listing: Listing?

    init(order: Order, listing: Listing? = nil) {
        self.order = order
        self.listing = listing
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.Colors.background
        title = "Your order"
    }
}
