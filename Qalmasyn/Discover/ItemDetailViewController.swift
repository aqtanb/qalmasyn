import UIKit

class ItemDetailViewController: UIViewController {
    let listing: Listing

    init(listing: Listing) {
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
        title = listing.title
    }
}
