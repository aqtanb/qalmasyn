import UIKit
import ObjectiveC

final class ImageLoader {
    static let shared = ImageLoader()

    private let cache = NSCache<NSURL, UIImage>()
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .returnCacheDataElseLoad
        self.session = URLSession(configuration: config)
    }

    func image(from urlString: String?) async -> UIImage? {
        guard let urlString, let url = URL(string: urlString) else {
            return nil
        }

        if let cached = cache.object(forKey: url as NSURL) {
            return cached
        }

        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let image = UIImage(data: data) else {
                return nil
            }
            cache.setObject(image, forKey: url as NSURL)
            return image
        } catch {
            return nil
        }
    }
}

private var imageURLKey: UInt8 = 0

extension UIImageView {
    private var currentImageURL: String? {
        get { objc_getAssociatedObject(self, &imageURLKey) as? String }
        set { objc_setAssociatedObject(self, &imageURLKey, newValue, .OBJC_ASSOCIATION_COPY_NONATOMIC) }
    }

    @MainActor
    func loadImage(from urlString: String?, placeholder: UIImage? = nil) {
        currentImageURL = urlString
        image = placeholder

        guard let urlString else { return }

        Task { [weak self] in
            let loaded = await ImageLoader.shared.image(from: urlString)
            guard let self, self.currentImageURL == urlString else { return }
            if let loaded {
                self.image = loaded
            }
        }
    }
}
