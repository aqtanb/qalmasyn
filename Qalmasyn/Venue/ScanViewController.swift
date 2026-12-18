import UIKit


final class ScanViewController: UIViewController {

    // MARK: - Factory

    private static let storyboardName = "Venue"
    private static let storyboardID = "ScanViewController"

    
    static func make(onPublished: ((Listing) -> Void)? = nil) -> UINavigationController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        let scan = storyboard.instantiateViewController(identifier: storyboardID) { coder in
            ScanViewController(coder: coder, onPublished: onPublished)
        }
        let navigation = UINavigationController(rootViewController: scan)
        navigation.modalPresentationStyle = .fullScreen
        return navigation
    }

    // MARK: - Constants

    private enum Constants {
        static let validNutriScores: Set<String> = ["a", "b", "c", "d", "e"]
        static let barcodePlaceholder = "3017620422003"
    }

    // MARK: - Outlets

    @IBOutlet private weak var previewView: CameraPreviewView!
    @IBOutlet private weak var torchButton: UIButton!
    @IBOutlet private weak var frameView: UIView!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var lookupSpinner: UIActivityIndicatorView!
    @IBOutlet private weak var resultCard: UIView!
    @IBOutlet private weak var productImageView: UIImageView!
    @IBOutlet private weak var productNameLabel: UILabel!
    @IBOutlet private weak var productDetailLabel: UILabel!
    @IBOutlet private weak var nutriLabel: UILabel!

    // MARK: - Data

    private let scanner = BarcodeScanner()
    private let onPublished: ((Listing) -> Void)?
    private var foundProduct: Product?
    private var lastBarcode: String?
    private var lookupTask: Task<Void, Never>?

    // MARK: - Init

    init?(coder: NSCoder, onPublished: ((Listing) -> Void)?) {
        self.onPublished = onPublished
        super.init(coder: coder)
    }

    @available(*, unavailable, message: "Use ScanViewController.make(onPublished:)")
    required init?(coder: NSCoder) {
        fatalError("Use ScanViewController.make(onPublished:)")
    }

    deinit {
        lookupTask?.cancel()
        scanner.stop()
    }

    // MARK: - Lifecycle

    override var preferredStatusBarStyle: UIStatusBarStyle {
        .lightContent
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        frameView.layer.borderColor = UIColor.white.cgColor
        previewView.session = scanner.session
        scanner.onBarcode = { [weak self] code in
            self?.handleScanned(code)
        }
        showStatus(nil)
        startCamera()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        scanner.start()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        scanner.stop()
    }

    // MARK: - Actions

    @IBAction private func closeTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction private func torchTapped(_ sender: UIButton) {
        let isOn = scanner.toggleTorch()
        sender.configuration?.baseForegroundColor = isOn ? Theme.Colors.accent : .white
    }

    @IBAction private func manualTapped(_ sender: UIButton) {
        let alert = UIAlertController(
            title: "Enter barcode",
            message: "The 8 or 13 digits under the stripes",
            preferredStyle: .alert
        )
        alert.addTextField { field in
            field.keyboardType = .numberPad
            field.placeholder = Constants.barcodePlaceholder
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Find", style: .default) { [weak self, weak alert] _ in
            let code = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespaces) ?? ""
            guard !code.isEmpty else { return }
            self?.lookUp(barcode: code)
        })
        present(alert, animated: true)
    }

    @IBAction private func useTapped(_ sender: UIButton) {
        guard let foundProduct else { return }
        let post = PostListingViewController.make(product: foundProduct, onPublished: onPublished)
        navigationController?.pushViewController(post, animated: true)
    }

    // MARK: - Camera

    private func startCamera() {
        guard scanner.hasCamera else {
            torchButton.isHidden = true
            showStatus(BarcodeScanner.ScannerError.cameraUnavailable.localizedDescription)
            return
        }

        Task { @MainActor [weak self] in
            guard let self else { return }
            guard await scanner.requestAccess() else {
                torchButton.isHidden = true
                showStatus("Camera access is off. Allow it in Settings or enter the barcode manually.")
                return
            }
            do {
                try scanner.configure()
                torchButton.isHidden = !scanner.hasTorch
                scanner.start()
            } catch {
                torchButton.isHidden = true
                showStatus(error.localizedDescription)
            }
        }
    }

    // MARK: - Lookup

    
    private func handleScanned(_ code: String) {
        guard code != lastBarcode else { return }
        lookUp(barcode: code)
    }

    private func lookUp(barcode: String) {
        lastBarcode = barcode
        lookupTask?.cancel()
        foundProduct = nil
        resultCard.isHidden = true
        showStatus("Looking up \(barcode)…")
        lookupSpinner.startAnimating()

        lookupTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let product = try await OpenFoodFactsService.shared.lookup(barcode: barcode)
                guard !Task.isCancelled else { return }
                lookupSpinner.stopAnimating()
                if let product {
                    show(product)
                } else {
                    showStatus("No product with barcode \(barcode) in Open Food Facts. Try another one.")
                }
            } catch {
                guard !Task.isCancelled else { return }
                lookupSpinner.stopAnimating()
                showStatus("Couldn't look up the barcode. \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Rendering

    private func show(_ product: Product) {
        foundProduct = product
        showStatus(nil)

        productNameLabel.text = product.displayName
        productDetailLabel.text = [product.brand, product.barcode]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")

        let grade = product.nutriScore?.lowercased() ?? ""
        let hasGrade = Constants.validNutriScores.contains(grade)
        nutriLabel.text = hasGrade ? "Nutri-Score \(grade.uppercased())" : nil
        nutriLabel.isHidden = !hasGrade

        productImageView.loadImage(from: product.imageLink)
        resultCard.isHidden = false
    }

    private func showStatus(_ text: String?) {
        statusLabel.text = text
        statusLabel.isHidden = text == nil
    }
}
