import UIKit

final class ItemDetailViewController: UIViewController {
    private static let storyboardName = "Discover"
    private static let storyboardID = "ItemDetailViewController"

    static func make(listing: Listing) -> ItemDetailViewController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        return storyboard.instantiateViewController(identifier: storyboardID) { coder in
            ItemDetailViewController(coder: coder, listing: listing)
        }
    }

    let listing: Listing

    init?(coder: NSCoder, listing: Listing) {
        self.listing = listing
        super.init(coder: coder)
    }

    @available(*, unavailable, message: "Use ItemDetailViewController.make(listing:)")
    required init?(coder: NSCoder) {
        fatalError("Use ItemDetailViewController.make(listing:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = listing.title
    }
}
