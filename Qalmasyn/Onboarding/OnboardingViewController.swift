import UIKit

final class OnboardingViewController: UIViewController {
    private struct Slide {
        let title: String
        let subtitle: String
        let badge: String
        let buttonTitle: String
    }

    // MARK: - Factory

    private static let storyboardName = "Onboarding"
    private static let storyboardID = "OnboardingViewController"

    static func make() -> OnboardingViewController {
        let storyboard = UIStoryboard(name: storyboardName, bundle: nil)
        return storyboard.instantiateViewController(identifier: storyboardID) { coder in
            OnboardingViewController(coder: coder)
        }
    }

    // MARK: - Outlets

    @IBOutlet private weak var bottomCardView: UIView!
    @IBOutlet private weak var badgeLabel: UILabel!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var pageControl: UIPageControl!
    @IBOutlet private weak var primaryButton: UIButton!

    // MARK: - Properties

    private let slides: [Slide] = [
        Slide(
            title: "Good food shouldn't end up in the bin",
            subtitle: "Prices drop every 30 minutes until pickup. Whatever is left goes free to people who need it.",
            badge: "  −60% now  ",
            buttonTitle: "Continue"
        ),
        Slide(
            title: "Catch surplus food at your price",
            subtitle: "Set a target price on any item and track the live drop schedule before it sells out.",
            badge: "  Target alerts  ",
            buttonTitle: "Continue"
        ),
        Slide(
            title: "Reserve and pick up in seconds",
            subtitle: "Lock your price, show your 4-digit code at the counter, and track how much food you rescue.",
            badge: "  Food Bank Almaty  ",
            buttonTitle: "Get started"
        )
    ]

    private var currentIndex = 0

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        bottomCardView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        pageControl.numberOfPages = slides.count
        applySlide(animated: false)
    }

    // MARK: - Private

    private func applySlide(animated: Bool) {
        let slide = slides[currentIndex]
        pageControl.currentPage = currentIndex

        let updates = {
            self.titleLabel.text = slide.title
            self.subtitleLabel.text = slide.subtitle
            self.badgeLabel.text = slide.badge
            self.primaryButton.configuration?.title = slide.buttonTitle
        }

        if animated {
            UIView.transition(
                with: view,
                duration: 0.22,
                options: .transitionCrossDissolve,
                animations: updates
            )
        } else {
            updates()
        }
    }

    private func finishOnboarding() {
        LocalStore.shared.hasSeenOnboarding = true
        let mainStoryboard = UIStoryboard(name: "Main", bundle: nil)
        guard let root = mainStoryboard.instantiateInitialViewController(),
              let window = view.window else {
            return
        }
        UIView.transition(
            with: window,
            duration: 0.3,
            options: .transitionCrossDissolve,
            animations: { window.rootViewController = root }
        )
    }

    // MARK: - Actions

    @IBAction private func primaryButtonTapped(_ sender: UIButton) {
        if currentIndex < slides.count - 1 {
            currentIndex += 1
            applySlide(animated: true)
        } else {
            finishOnboarding()
        }
    }

    @IBAction private func skipTapped(_ sender: UIButton) {
        finishOnboarding()
    }

    @IBAction private func pageControlChanged(_ sender: UIPageControl) {
        currentIndex = sender.currentPage
        applySlide(animated: true)
    }

    @IBAction private func swipedLeft(_ sender: UISwipeGestureRecognizer) {
        guard currentIndex < slides.count - 1 else { return }
        currentIndex += 1
        applySlide(animated: true)
    }

    @IBAction private func swipedRight(_ sender: UISwipeGestureRecognizer) {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
        applySlide(animated: true)
    }
}
