import SwiftUI
import AVFoundation
#if canImport(VisionKit)
import VisionKit
#endif

enum TorchController {
    static func setRearTorch(enabled: Bool) -> Bool {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return false }
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            if enabled {
                try device.setTorchModeOn(level: 0.35)
                return true
            } else {
                device.torchMode = .off
                return false
            }
        } catch {
            return false
        }
    }
}

struct BarcodeScannerContainerView: View {
    let palette: OkliaPalette
    let onCodeScanned: (String) -> Void

    var body: some View {
        Group {
            if Self.isCameraScanningAvailable {
                AVMetadataBarcodePreview(onCodeScanned: onCodeScanned)
            } else {
                VStack(spacing: OkliaSpacing.sm) {
                    Image(systemName: "barcode.viewfinder")
                        .font(.largeTitle)
                        .foregroundStyle(palette.primaryInk)
                        .accessibilityHidden(true)
                    Text(L10n.ringCameraFallbackHint)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(palette.secondaryInk)
                        .padding(.horizontal, OkliaSpacing.md)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
            }
        }
    }

    static var isCameraScanningAvailable: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return AVCaptureDevice.default(for: .video) != nil
        #endif
    }
}

struct AVMetadataBarcodePreview: UIViewControllerRepresentable {
    let onCodeScanned: (String) -> Void

    func makeUIViewController(context: Context) -> BarcodeCaptureViewController {
        let vc = BarcodeCaptureViewController()
        vc.onCodeDetected = onCodeScanned
        return vc
    }

    func updateUIViewController(_ uiViewController: BarcodeCaptureViewController, context: Context) {}
}

final class BarcodeCaptureViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCodeDetected: ((String) -> Void)?

    private let captureSession = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var lastEmitDate: Date = .distantPast

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureSession()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [captureSession] in
                captureSession.startRunning()
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        _ = TorchController.setRearTorch(enabled: false)
        if captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [captureSession] in
                captureSession.stopRunning()
            }
        }
    }

    private func configureSession() {
        guard let videoDevice = AVCaptureDevice.default(for: .video),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              captureSession.canAddInput(videoInput) else { return }

        captureSession.addInput(videoInput)

        let metadataOutput = AVCaptureMetadataOutput()
        guard captureSession.canAddOutput(metadataOutput) else { return }
        captureSession.addOutput(metadataOutput)
        metadataOutput.setMetadataObjectsDelegate(self, queue: .main)

        let desiredTypes: [AVMetadataObject.ObjectType] = [
            .ean13, .ean8, .upce, .code128, .code39, .qr, .dataMatrix
        ]
        metadataOutput.metadataObjectTypes = desiredTypes.filter {
            metadataOutput.availableMetadataObjectTypes.contains($0)
        }

        let layer = AVCaptureVideoPreviewLayer(session: captureSession)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        previewLayer = layer
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        let now = Date()
        guard now.timeIntervalSince(lastEmitDate) > 1.1 else { return }
        guard let readable = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let stringValue = readable.stringValue,
              !stringValue.isEmpty else { return }

        lastEmitDate = now
        onCodeDetected?(stringValue)
    }
}
