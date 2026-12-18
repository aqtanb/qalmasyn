import AVFoundation


final class BarcodeScanner: NSObject {

    // MARK: - Errors

    enum ScannerError: LocalizedError {
        case cameraUnavailable

        var errorDescription: String? {
            "The camera can't be used on this device. Enter the barcode manually."
        }
    }

    // MARK: - Properties

    let session = AVCaptureSession()
    var onBarcode: ((String) -> Void)?

    private let sessionQueue = DispatchQueue(label: "qalmasyn.barcode-scanner")
    private let metadataOutput = AVCaptureMetadataOutput()
    private var isConfigured = false

    private var device: AVCaptureDevice? {
        AVCaptureDevice.default(for: .video)
    }

    
    var hasCamera: Bool {
        device != nil
    }

    var hasTorch: Bool {
        device?.hasTorch ?? false
    }

    // MARK: - Permission

    func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }

    // MARK: - Session

    func configure() throws {
        guard !isConfigured else { return }
        guard let device else { throw ScannerError.cameraUnavailable }

        let input = try AVCaptureDeviceInput(device: device)
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        guard session.canAddInput(input), session.canAddOutput(metadataOutput) else {
            throw ScannerError.cameraUnavailable
        }
        session.addInput(input)
        session.addOutput(metadataOutput)

        
        metadataOutput.setMetadataObjectsDelegate(self, queue: .main)
        let wanted: [AVMetadataObject.ObjectType] = [.ean13, .ean8, .upce]
        metadataOutput.metadataObjectTypes = wanted.filter {
            metadataOutput.availableMetadataObjectTypes.contains($0)
        }
        isConfigured = true
    }

    
    func start() {
        guard isConfigured else { return }
        sessionQueue.async { [session] in
            if !session.isRunning {
                session.startRunning()
            }
        }
    }

    func stop() {
        sessionQueue.async { [session] in
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    // MARK: - Torch

   
    func toggleTorch() -> Bool {
        guard let device, device.hasTorch else { return false }
        do {
            try device.lockForConfiguration()
            device.torchMode = device.torchMode == .on ? .off : .on
            device.unlockForConfiguration()
        } catch {
            return false
        }
        return device.torchMode == .on
    }
}

// MARK: - AVCaptureMetadataOutputObjectsDelegate

extension BarcodeScanner: AVCaptureMetadataOutputObjectsDelegate {

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        let code = metadataObjects
            .compactMap { $0 as? AVMetadataMachineReadableCodeObject }
            .first?
            .stringValue
        guard let code else { return }
        onBarcode?(code)
    }
}
