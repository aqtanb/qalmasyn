import MapKit
import UIKit

final class MapViewController: UIViewController {

    // MARK: - Constants

    private enum Constants {
        static let markerReuseID = "VenueMarker"
        static let regionMeters: CLLocationDistance = 4_000
        static let strongDiscount = 50
    }

    // MARK: - Outlets

    @IBOutlet private weak var mapView: MKMapView!
    @IBOutlet private weak var loadingIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var venueCard: UIView!
    @IBOutlet private weak var venueImageView: UIImageView!
    @IBOutlet private weak var venueNameLabel: UILabel!
    @IBOutlet private weak var venueDistanceLabel: UILabel!
    @IBOutlet private weak var venueOffersLabel: UILabel!

    // MARK: - Data

    private var venues: [MapVenue] = []
    private var selectedVenue: MapVenue?
    private var didLoadOnce = false
    private var loadTask: Task<Void, Never>?
    private var imageTask: Task<Void, Never>?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        mapView.delegate = self
        mapView.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: Constants.markerReuseID)
        recenter(animated: false)
        loadVenues(showsLoading: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        if didLoadOnce {
            loadVenues(showsLoading: false)
        }
    }

    deinit {
        loadTask?.cancel()
        imageTask?.cancel()
    }

    // MARK: - Actions

    @IBAction private func recenterTapped(_ sender: UIButton) {
        recenter(animated: true)
    }

    @IBAction private func closeCardTapped(_ sender: UIButton) {
        mapView.selectedAnnotations.forEach { mapView.deselectAnnotation($0, animated: true) }
        hideVenueCard()
    }

    @IBAction private func offersTapped(_ sender: UIButton) {
        guard let venue = selectedVenue else { return }
        if venue.listings.count == 1 {
            openDetail(for: venue.cheapest)
        } else {
            showOffersList(for: venue, from: sender)
        }
    }

    // MARK: - Map

    private func recenter(animated: Bool) {
        let region = MKCoordinateRegion(
            center: DiscoverLocation.bostandyk.coordinate,
            latitudinalMeters: Constants.regionMeters,
            longitudinalMeters: Constants.regionMeters
        )
        mapView.setRegion(region, animated: animated)
    }

    private func showAnnotations() {
        mapView.removeAnnotations(mapView.annotations)
        mapView.addAnnotations(venues.map(VenueAnnotation.init))
        hideVenueCard()
    }

    // MARK: - Loading

    private func loadVenues(showsLoading: Bool) {
        loadTask?.cancel()
        if showsLoading {
            loadingIndicator.startAnimating()
        }

        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let listings = try await ListingService.shared.fetchListings()
                guard !Task.isCancelled else { return }
                venues = MapVenue.makeVenues(from: listings)
                didLoadOnce = true
                loadingIndicator.stopAnimating()
                showAnnotations()
                if venues.isEmpty && showsLoading {
                    showAlert(title: "No offers nearby", message: "Venues haven't posted anything yet. Check back a bit later.")
                }
            } catch {
                guard !Task.isCancelled else { return }
                loadingIndicator.stopAnimating()
                // При тихом обновлении оставляем уже показанные метки
                if showsLoading || venues.isEmpty {
                    showLoadError(error)
                }
            }
        }
    }

    // MARK: - Venue card

    private func showVenueCard(for venue: MapVenue) {
        selectedVenue = venue
        venueNameLabel.text = venue.name
        venueDistanceLabel.text = venue.distanceText
        venueOffersLabel.text = venue.offersText
        loadImage(for: venue.cheapest)
        venueCard.isHidden = false
    }

    private func hideVenueCard() {
        selectedVenue = nil
        imageTask?.cancel()
        venueCard.isHidden = true
    }

    private func loadImage(for listing: Listing) {
        imageTask?.cancel()
        venueImageView.image = UIImage(systemName: listing.category.symbolName)
        venueImageView.tintColor = listing.category.tintForeground
        venueImageView.backgroundColor = listing.category.tintBackground

        imageTask = Task { @MainActor [weak self] in
            guard let urlString = await ListingImageResolver.shared.resolveURL(for: listing),
                  let image = await ImageLoader.shared.image(from: urlString),
                  !Task.isCancelled,
                  let self else { return }
            venueImageView.image = image
        }
    }

    // MARK: - Navigation

    private func showOffersList(for venue: MapVenue, from sender: UIButton) {
        let sheet = UIAlertController(title: venue.name, message: "Choose an offer", preferredStyle: .actionSheet)
        for listing in venue.listings {
            let title = "\(listing.title) — \(Theme.Format.price(listing.currentPrice))"
            sheet.addAction(UIAlertAction(title: title, style: .default) { [weak self] _ in
                self?.openDetail(for: listing)
            })
        }
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        sheet.popoverPresentationController?.sourceView = sender
        present(sheet, animated: true)
    }

    private func openDetail(for listing: Listing) {
        let detail = ItemDetailViewController.make(listing: listing)
        navigationController?.pushViewController(detail, animated: true)
    }

    // MARK: - Alerts

    private func showLoadError(_ error: Error) {
        let alert = UIAlertController(
            title: "Couldn't load the map",
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Try again", style: .default) { [weak self] _ in
            self?.loadVenues(showsLoading: true)
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - MKMapViewDelegate

extension MapViewController: MKMapViewDelegate {

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard let annotation = annotation as? VenueAnnotation else { return nil }
        let view = mapView.dequeueReusableAnnotationView(
            withIdentifier: Constants.markerReuseID,
            for: annotation
        ) as? MKMarkerAnnotationView

        let venue = annotation.venue
        view?.markerTintColor = venue.bestDiscount >= Constants.strongDiscount
            ? Theme.Colors.accent
            : Theme.Colors.primary
        view?.glyphImage = UIImage(systemName: venue.cheapest.category.symbolName)
        view?.titleVisibility = .visible
        view?.displayPriority = .required
        return view
    }

    func mapView(_ mapView: MKMapView, didSelect annotation: MKAnnotation) {
        guard let annotation = annotation as? VenueAnnotation else { return }
        showVenueCard(for: annotation.venue)
        mapView.setCenter(annotation.coordinate, animated: true)
    }

    func mapView(_ mapView: MKMapView, didDeselect annotation: MKAnnotation) {
        hideVenueCard()
    }
}
