import UIKit

class TargetPriceViewController: UIViewController {
    let listing: Listing
    let currentTarget: Int?
    let onSave: (Int) -> Void

    init(listing: Listing, currentTarget: Int?, onSave: @escaping (Int) -> Void) {
        self.listing = listing
        self.currentTarget = currentTarget
        self.onSave = onSave
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.Colors.background
        title = "Target Price"
    }
}
