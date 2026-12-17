import UIKit
import CoreImage.CIFilterBuiltins


final class PickupCodeViewController: UIViewController {

    // MARK: - Factory

    private static let storyboardName = "Orders"
    private static let storyboardID = "PickupCodeViewController"

 
    static func make(
        order: Order,
        listing: Listing,
        showsDoneButton: Bool = false,
        onPickedUp: ((Order) -> Void)? = nil
    ) -> PickupCodeViewController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        return storyboard.instantiateViewController(identifier: storyboardID) { coder in
            PickupCodeViewController(
                coder: coder,
                order: order,
                listing: listing,
                showsDoneButton: showsDoneButton,
                onPickedUp: onPickedUp
            )
        }
    }

    // MARK: - Constants

    private enum Constants {
        static let confirmThreshold: Float = 0.95
        static let thumbSize: CGFloat = 48
        static let thumbArrowSize: CGFloat = 18
        static let qrScale: CGFloat = 10
        static let codeLetterSpacing: CGFloat = 8
        static let slideHint = "Slide when you got it"
        static let confirmingHint = "Confirming…"
    }

    // MARK: - Outlets

    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var qrImageView: UIImageView!
    @IBOutlet private weak var codeLabel: UILabel!
    @IBOutlet private weak var venueImageView: UIImageView!
    @IBOutlet private weak var venueNameLabel: UILabel!
    @IBOutlet private weak var venueDetailLabel: UILabel!
    @IBOutlet private weak var venueTimeLabel: UILabel!
    @IBOutlet private weak var slideTrackView: UIView!
    @IBOutlet private weak var slideLabel: UILabel!
    @IBOutlet private weak var slideSlider: UISlider!
    @IBOutlet private weak var pickedUpLabel: UILabel!

    // MARK: - Data

    private var order: Order
    private let listing: Listing
    private let showsDoneButton: Bool
    private let onPickedUp: ((Order) -> Void)?

    
    private var qrPayload: String {
        "qalmasyn:order:\(order.id.uuidString):\(order.pickupCode)"
    }

    private var statusText: String {
        switch order.status {
        case .pickedUp:
            return "Picked up"
        case .reserved:
            guard listing.pickupUntil > Date() else { return "Paid · pickup window closed" }
            return "Paid · pickup in \(Theme.Format.countdown(until: listing.pickupUntil))"
        }
    }

    // MARK: - Init

    init?(
        coder: NSCoder,
        order: Order,
        listing: Listing,
        showsDoneButton: Bool,
        onPickedUp: ((Order) -> Void)?
    ) {
        self.order = order
        self.listing = listing
        self.showsDoneButton = showsDoneButton
        self.onPickedUp = onPickedUp
        super.init(coder: coder)
    }

    @available(*, unavailable, message: "Use PickupCodeViewController.make(order:listing:showsDoneButton:onPickedUp:)")
    required init?(coder: NSCoder) {
        fatalError("Use PickupCodeViewController.make(order:listing:showsDoneButton:onPickedUp:)")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        configureNavigation()
        configureSlider()
        configureContent()
        applyStatus()
    }

    // MARK: - Actions

    @IBAction private func slideChanged(_ sender: UISlider) {
        // Надпись тает по мере того, как ползунок едет вправо
        slideLabel.alpha = CGFloat(1 - sender.value)
    }

    @IBAction private func slideEnded(_ sender: UISlider) {
        if sender.value >= Constants.confirmThreshold {
            sender.setValue(1, animated: true)
            confirmPickup()
        } else {
            resetSlider()
        }
    }

    @IBAction private func directionsTapped(_ sender: UIButton) {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "daddr", value: "\(listing.latitude),\(listing.longitude)"),
            URLQueryItem(name: "dirflg", value: "w")
        ]
        guard let url = components?.url else { return }
        UIApplication.shared.open(url)
    }

    @IBAction private func problemTapped(_ sender: UIButton) {
        showAlert(
            title: "Problem with the order?",
            message: "If the venue is closed or the food is gone, show this code to support and you get an instant refund."
        )
    }

    // MARK: - Setup

    private func configureNavigation() {
        title = "Your order"
        guard showsDoneButton else { return }
        navigationItem.hidesBackButton = true
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .done,
            primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) }
        )
    }

    private func configureSlider() {
        let thumb = Self.makeThumbImage()
        slideSlider.setThumbImage(thumb, for: .normal)
        slideSlider.setThumbImage(thumb, for: .highlighted)
        slideSlider.setMinimumTrackImage(UIImage(), for: .normal)
        slideSlider.setMaximumTrackImage(UIImage(), for: .normal)
        slideSlider.value = 0
    }

    private func configureContent() {
        codeLabel.attributedText = NSAttributedString(
            string: order.pickupCode,
            attributes: [.kern: Constants.codeLetterSpacing]
        )
        qrImageView.image = Self.makeQRImage(from: qrPayload)

        venueNameLabel.text = listing.venueName
        venueDetailLabel.text = "\(listing.title) ×\(order.quantity)"
        venueTimeLabel.text = "until \(Theme.Format.time(listing.pickupUntil))"
        venueImageView.loadImage(from: listing.imageLink)
    }

    // MARK: - Status

    private func applyStatus() {
        let isPickedUp = order.status == .pickedUp
        statusLabel.text = statusText
        slideTrackView.isHidden = isPickedUp
        pickedUpLabel.isHidden = !isPickedUp
    }

    // MARK: - Pickup confirmation

    private func confirmPickup() {
        setConfirming(true)

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let updated = try await OrderService.shared.markPickedUp(orderId: order.id)
                order = updated
                setConfirming(false)
                onPickedUp?(updated)
                applyStatus()
            } catch {
                setConfirming(false)
                resetSlider()
                showAlert(title: "Couldn't confirm pickup", message: error.localizedDescription)
            }
        }
    }

    private func setConfirming(_ isConfirming: Bool) {
        slideSlider.isEnabled = !isConfirming
        slideLabel.text = isConfirming ? Constants.confirmingHint : Constants.slideHint
        slideLabel.alpha = 1
        isModalInPresentation = isConfirming
        navigationItem.rightBarButtonItem?.isEnabled = !isConfirming
    }

    private func resetSlider() {
        slideSlider.setValue(0, animated: true)
        UIView.animate(withDuration: 0.25) {
            self.slideLabel.alpha = 1
        }
    }

    // MARK: - Alerts

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Drawing

    private static func makeQRImage(from text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }

        let scaled = output.transformed(by: CGAffineTransform(scaleX: Constants.qrScale, y: Constants.qrScale))
        guard let cgImage = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    private static func makeThumbImage() -> UIImage {
        let size = CGSize(width: Constants.thumbSize, height: Constants.thumbSize)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor.white.setFill()
            UIBezierPath(ovalIn: CGRect(origin: .zero, size: size)).fill()

            let configuration = UIImage.SymbolConfiguration(pointSize: Constants.thumbArrowSize, weight: .bold)
            guard let arrow = UIImage(systemName: "chevron.right", withConfiguration: configuration)?
                .withTintColor(Theme.Colors.primary, renderingMode: .alwaysOriginal) else { return }
            let origin = CGPoint(
                x: (size.width - arrow.size.width) / 2,
                y: (size.height - arrow.size.height) / 2
            )
            arrow.draw(at: origin)
        }
    }
}
