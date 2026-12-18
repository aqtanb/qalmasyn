import AVFoundation
import UIKit

final class CameraPreviewView: UIView {

    // MARK: - Layer

    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    private var previewLayer: AVCaptureVideoPreviewLayer? {
        layer as? AVCaptureVideoPreviewLayer
    }

    // MARK: - Session

    var session: AVCaptureSession? {
        get { previewLayer?.session }
        set {
            previewLayer?.session = newValue
            previewLayer?.videoGravity = .resizeAspectFill
        }
    }
}
