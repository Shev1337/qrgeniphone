import AVFoundation
import CoreImage
import ImageIO
import SwiftUI
import Vision
import VisionKit

struct ScannerSheet: View {
    var onScan: (ScanReading) -> Void
    var onError: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var detected: ScanReading?
    @State private var torchOn = false
    @State private var finished = false
    private let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)

    var body: some View {
        ZStack {
            SilentQRScannerView(
                onDetected: { detected = $0 },
                onScan: finish,
                onError: { message in
                    guard !finished else { return }
                    finished = true
                    onError(message)
                }
            )
            .ignoresSafeArea()

            ScannerChrome(
                detected: detected,
                torchOn: torchOn,
                hasTorch: camera?.hasTorch == true,
                onClose: { dismiss() },
                onTorch: { setTorch(!torchOn) },
                onManualEntry: {
                    if let detected { finish(detected) }
                }
            )
        }
        .background(Color.black)
        .ignoresSafeArea()
        .onDisappear {
            if torchOn { setTorch(false) }
        }
    }

    private func finish(_ reading: ScanReading) {
        guard !finished else { return }
        finished = true
        onScan(reading)
    }

    private func setTorch(_ enabled: Bool) {
        guard let camera, camera.hasTorch, camera.isTorchAvailable || !enabled else { return }
        let mode: AVCaptureDevice.TorchMode = enabled ? .on : .off
        guard camera.isTorchModeSupported(mode) else { return }
        do {
            try camera.lockForConfiguration()
            defer { camera.unlockForConfiguration() }
            camera.torchMode = mode
            torchOn = enabled
        } catch {
            torchOn = camera.isTorchActive
        }
    }
}

private struct ScannerChrome: View {
    let detected: ScanReading?
    let torchOn: Bool
    let hasTorch: Bool
    let onClose: () -> Void
    let onTorch: () -> Void
    let onManualEntry: () -> Void

    private let coral = Color(hex: "FF725D")

    var body: some View {
        GeometryReader { proxy in
            let frame = viewfinderFrame(in: proxy)

            ZStack {
                ScannerMask(cutout: frame)

                ScannerCornerBrackets()
                    .stroke(
                        coral,
                        style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                    )
                    .frame(width: frame.width, height: frame.height)
                    .position(x: frame.midX, y: frame.midY)

                VStack(spacing: 0) {
                    header(safeTop: proxy.safeAreaInsets.top)

                    Spacer(minLength: 12)

                    if let detected {
                        Button {
                            onManualEntry()
                        } label: {
                            Label(
                                detected.candidates.isEmpty ? "QR найден — продолжить" : "Ввести номер вручную",
                                systemImage: "arrow.forward.circle.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.black.opacity(0.48), in: Capsule())
                        }
                        .accessibilityIdentifier("scan.manual")
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else {
                        Text("Наведите камеру на QR‑код")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white.opacity(0.94))
                            .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
                    }

                    Spacer(minLength: 18)

                    if hasTorch {
                        Button(action: onTorch) {
                            Image(systemName: torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(.black.opacity(0.82))
                                .frame(width: 52, height: 52)
                                .background(.white.opacity(0.94), in: Circle())
                                .shadow(color: .black.opacity(0.24), radius: 12, y: 5)
                        }
                        .accessibilityLabel(torchOn ? "Выключить фонарик" : "Включить фонарик")
                        .accessibilityIdentifier("scan.torch")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, proxy.safeAreaInsets.bottom + 22)
            }
            .animation(.easeOut(duration: 0.2), value: detected?.payload)
        }
    }

    private func header(safeTop: CGFloat) -> some View {
        ZStack {
            Text("Сканируйте QR‑код")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
                .frame(maxWidth: .infinity)

            HStack {
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(.black.opacity(0.32), in: Circle())
                }
                .accessibilityLabel("Закрыть сканер")
                .accessibilityIdentifier("scan.close")
            }
        }
        .padding(.top, safeTop + 10)
    }

    private func viewfinderFrame(in proxy: GeometryProxy) -> CGRect {
        let width = min(proxy.size.width - 72, 320)
        let safeTop = proxy.safeAreaInsets.top
        let safeBottom = proxy.safeAreaInsets.bottom
        let availableHeight = max(240, proxy.size.height - safeTop - safeBottom)
        let height = min(width * 0.92, availableHeight * 0.47)
        let y = max(safeTop + 92, proxy.size.height * 0.18)
        return CGRect(x: (proxy.size.width - width) / 2, y: y, width: width, height: height)
    }
}

private struct ScannerMask: View {
    let cutout: CGRect

    var body: some View {
        ScannerMaskShape(cutout: cutout)
            .fill(.black.opacity(0.42), style: FillStyle(eoFill: true))
            .allowsHitTesting(false)
    }
}

private struct ScannerMaskShape: Shape {
    let cutout: CGRect

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        path.addRoundedRect(
            in: cutout,
            cornerSize: CGSize(width: 16, height: 16),
            style: .continuous
        )
        return path
    }
}

private struct ScannerCornerBrackets: Shape {
    func path(in rect: CGRect) -> Path {
        let length = min(46, min(rect.width, rect.height) * 0.22)
        var path = Path()

        path.move(to: CGPoint(x: rect.minX + length, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + length))

        path.move(to: CGPoint(x: rect.maxX - length, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + length))

        path.move(to: CGPoint(x: rect.minX, y: rect.maxY - length))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + length, y: rect.maxY))

        path.move(to: CGPoint(x: rect.maxX - length, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - length))

        return path
    }
}

private struct SilentQRScannerView: UIViewControllerRepresentable {
    var onDetected: (ScanReading) -> Void
    var onScan: (ScanReading) -> Void
    var onError: (String) -> Void

    func makeUIViewController(context: Context) -> SilentQRScannerViewController {
        SilentQRScannerViewController(
            onDetected: onDetected,
            onScan: onScan,
            onError: onError
        )
    }

    func updateUIViewController(_ viewController: SilentQRScannerViewController, context: Context) {
        viewController.onDetected = onDetected
        viewController.onScan = onScan
        viewController.onError = onError
    }

    static func dismantleUIViewController(
        _ viewController: SilentQRScannerViewController,
        coordinator: ()
    ) {
        viewController.stop()
    }
}

private final class SilentQRScannerViewController: UIViewController,
    AVCaptureVideoDataOutputSampleBufferDelegate,
    AVCapturePhotoCaptureDelegate {
    var onDetected: (ScanReading) -> Void
    var onScan: (ScanReading) -> Void
    var onError: (String) -> Void

    private let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let photoOutput = AVCapturePhotoOutput()
    private let visionQueue = DispatchQueue(
        label: "com.qrarest.silent-scanner.vision",
        qos: .userInitiated
    )
    private let ciContext = CIContext()
    private let visionHandler = VNSequenceRequestHandler()
    private let barcodeRequest: VNDetectBarcodesRequest = {
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]
        return request
    }()
    private let textRequest: VNRecognizeTextRequest = {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        request.minimumTextHeight = 0.015
        return request
    }()
    private var camera: AVCaptureDevice?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var didFinish = false
    private var lastVisionTime: TimeInterval = 0
    private var nextZoomTime: TimeInterval = 0
    private var nextPhotoTime: TimeInterval = 0
    private var targetSince: TimeInterval = 0
    private var targetLastSeen: TimeInterval = 0
    private var targetPayload: String?
    private var recoveredNumber: String?
    private var recoveredAt: TimeInterval = 0
    private var recoveryAttempts = 0
    private var photoInFlight = false
    private var pendingPhotoPayload: String?
    private var activeTextRegion: CGRect?
    private var latestFrame: CGImage?
    private var latestFrameTime: TimeInterval = 0
    private var consensus = ScanNumberConsensus()
    private var previousReading: ScanReading?

    init(
        onDetected: @escaping (ScanReading) -> Void,
        onScan: @escaping (ScanReading) -> Void,
        onError: @escaping (String) -> Void
    ) {
        self.onDetected = onDetected
        self.onScan = onScan
        self.onError = onError
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureSession()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        start()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        stop()
    }

    func stop() {
        guard !didFinish else { return }
        didFinish = true
        visionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    private func configureSession() {
        guard let camera = AVCaptureDevice.default(
            .builtInWideAngleCamera,
            for: .video,
            position: .back
        ), let input = try? AVCaptureDeviceInput(device: camera) else {
            fail("Не удалось получить доступ к камере. Проверьте разрешение в настройках.")
            return
        }

        self.camera = camera
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = session.canSetSessionPreset(.high) ? .high : .photo

        guard session.canAddInput(input) else {
            fail("Не удалось запустить камеру на этом устройстве.")
            return
        }
        session.addInput(input)

        videoOutput.alwaysDiscardsLateVideoFrames = true
        guard session.canAddOutput(videoOutput) else {
            fail("Не удалось запустить видеопоток камеры.")
            return
        }
        session.addOutput(videoOutput)
        let preferredPixelFormats: [OSType] = [
            kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
            kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
            kCVPixelFormatType_32BGRA
        ]
        let pixelFormat = preferredPixelFormats.first {
            videoOutput.availableVideoPixelFormatTypes.contains($0)
        } ?? kCVPixelFormatType_32BGRA
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: Int(pixelFormat)
        ]
        videoOutput.setSampleBufferDelegate(self, queue: visionQueue)

        guard session.canAddOutput(photoOutput) else {
            fail("Не удалось подготовить бесшумный кадр камеры.")
            return
        }
        session.addOutput(photoOutput)
        photoOutput.isHighResolutionCaptureEnabled = true

        if let videoConnection = videoOutput.connection(with: .video),
           videoConnection.isVideoOrientationSupported {
            videoConnection.videoOrientation = .portrait
        }
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer?.videoGravity = .resizeAspectFill
        if let previewLayer {
            view.layer.insertSublayer(previewLayer, at: 0)
        }
    }

    private func start() {
        guard !didFinish else { return }
        visionQueue.async { [weak self] in
            guard let self, !self.didFinish, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard output === videoOutput, !didFinish,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastVisionTime >= 0.11 else { return }
        lastVisionTime = now

        let requests: [VNRequest]
        if let activeTextRegion {
            textRequest.regionOfInterest = activeTextRegion
            requests = [barcodeRequest, textRequest]
        } else {
            requests = [barcodeRequest]
        }
        do {
            try visionHandler.perform(requests, on: pixelBuffer, orientation: .right)
        } catch {
            return
        }

        var codes: [(payload: String, bounds: CGRect)] = []
        for observation in barcodeRequest.results ?? [] {
            guard let payload = observation.payloadStringValue,
                  !payload.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                continue
            }
            codes.append((payload, scannerRect(observation.boundingBox)))
        }

        let ordered = codes.sorted { $0.bounds.area > $1.bounds.area }
        guard let largest = ordered.first else {
            activeTextRegion = nil
            return
        }

        if !supportsSilentPhoto,
           now - latestFrameTime >= 0.35 {
            let image = CIImage(cvPixelBuffer: pixelBuffer)
            latestFrame = ciContext.createCGImage(image, from: image.extent)
            latestFrameTime = now
        }

        let shouldReadText = ordered.contains { code in
            findBusNumber(in: code.payload.removingPercentEncoding ?? code.payload) == nil
        }
        activeTextRegion = shouldReadText ? textRegion(below: ordered) : nil

        var labels: [(number: String, bounds: CGRect)] = []
        if requests.count > 1 {
            for observation in textRequest.results ?? [] {
                guard let transcript = observation.topCandidates(1).first?.string,
                      let number = findBusNumber(in: transcript) else { continue }
                labels.append((number, scannerRect(observation.boundingBox)))
            }
        }

        let paired = ordered.lazy.map { code in
            (code, numbersBelow(code.bounds, labels: labels))
        }.first { !$0.1.isEmpty }
        let code = paired?.0 ?? largest
        let candidates = paired?.1 ?? []
        let qrNumber = findBusNumber(in: code.payload.removingPercentEncoding ?? code.payload)
        let detected = ScanReading(payload: code.payload, number: nil, candidates: candidates)
        if previousReading?.payload != detected.payload || previousReading?.candidates != candidates {
            previousReading = detected
            let callback = onDetected
            DispatchQueue.main.async { [weak self] in
                guard let self, !self.didFinish else { return }
                callback(detected)
            }
        }

        if targetPayload != code.payload || now - targetLastSeen > 3 {
            targetPayload = code.payload
            targetSince = now
            recoveryAttempts = 0
            recoveredNumber = nil
        }
        targetLastSeen = now

        if let number = candidates.first ?? qrNumber {
            if candidates.isEmpty || consensus.isStable(payload: code.payload, number: number, now: now) {
                finish(payload: code.payload, number: number, candidates: candidates)
            }
            return
        }

        if now >= nextZoomTime, adjustZoom(for: code.bounds) {
            nextZoomTime = now + 0.65
            nextPhotoTime = max(nextPhotoTime, now + 0.35)
        }
        if !photoInFlight, recoveryAttempts < 6,
           now >= nextPhotoTime, now - targetSince >= 0.45 {
            captureSilentPhoto(payload: code.payload, now: now)
        }
    }

    private func textRegion(below codes: [(payload: String, bounds: CGRect)]) -> CGRect? {
        let imageBounds = CGRect(x: 0, y: 0, width: 1, height: 1)
        let regions = codes.map { code in
            let qr = code.bounds
            let visionQR = CGRect(
                x: qr.minX,
                y: 1 - qr.maxY,
                width: qr.width,
                height: qr.height
            )
            // Vision coordinates grow upward, so a label below the QR has a lower minY.
            return CGRect(
                x: visionQR.minX - visionQR.width * 0.70,
                y: visionQR.minY - visionQR.height * 2.25,
                width: visionQR.width * 2.40,
                height: visionQR.height * 2.25
            )
            .intersection(imageBounds)
        }
        let validRegions = regions.filter { !$0.isNull && $0.width > 0 && $0.height > 0 }
        guard let first = validRegions.first else { return nil }
        return validRegions.dropFirst().reduce(first) { $0.union($1) }
    }

    private func captureSilentPhoto(payload: String, now: TimeInterval) {
        recoveryAttempts += 1
        nextPhotoTime = now + 0.9

        guard supportsSilentPhoto else {
            recoverFromLatestFrame(payload: payload, now: now)
            return
        }

        photoInFlight = true
        pendingPhotoPayload = payload
        let settings = AVCapturePhotoSettings()
        settings.flashMode = .off
        settings.isHighResolutionPhotoEnabled = true
        if #available(iOS 18.0, *) {
            settings.isShutterSoundSuppressionEnabled = true
            photoOutput.capturePhoto(with: settings, delegate: self)
        } else {
            photoInFlight = false
            recoverFromLatestFrame(payload: payload, now: now)
        }
    }

    private var supportsSilentPhoto: Bool {
        if #available(iOS 18.0, *) {
            return photoOutput.isShutterSoundSuppressionSupported
        }
        return false
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        guard output === photoOutput else { return }
        let image = photo.cgImageRepresentation()
        let payload = pendingPhotoPayload
        visionQueue.async { [weak self] in
            guard let self else { return }
            self.photoInFlight = false
            guard error == nil, let image, let payload else { return }
            let number = ScanPhotoRecovery.busNumber(
                in: image,
                orientation: .right,
                matching: payload
            )
            self.handleRecovered(number, payload: payload)
        }
    }

    private func recoverFromLatestFrame(payload: String, now: TimeInterval) {
        guard let latestFrame else { return }
        let number = ScanPhotoRecovery.busNumber(
            in: latestFrame,
            orientation: .right,
            matching: payload
        )
        handleRecovered(number, payload: payload, now: now)
    }

    private func handleRecovered(
        _ number: String?,
        payload: String,
        now: TimeInterval? = nil
    ) {
        let completedAt = now ?? ProcessInfo.processInfo.systemUptime
        guard !didFinish, targetPayload == payload,
              completedAt - targetLastSeen < 3, let number else { return }
        if recoveredNumber == number, completedAt - recoveredAt < 6 {
            finish(payload: payload, number: number, candidates: [number])
        } else {
            recoveredNumber = number
            recoveredAt = completedAt
        }
    }

    private func adjustZoom(for qr: CGRect) -> Bool {
        guard let camera else { return false }
        let qrSize = max(qr.width, qr.height)
        guard qrSize > 0 else { return false }

        let horizontalExtent = abs(qr.midX - 0.5) + qrSize * 0.8
        let verticalExtent = max(abs(qr.minY - 0.5), abs(qr.maxY + qrSize - 0.5))
        let zoomLimit = min(camera.maxAvailableVideoZoomFactor, 3.2)
        let sizeStep = 0.42 / qrSize
        let safeStep = min(
            0.50 / max(horizontalExtent, 0.01),
            0.50 / max(verticalExtent, 0.01)
        )
        let current = camera.videoZoomFactor
        let step = sizeStep >= 1
            ? min(sizeStep, safeStep, zoomLimit / current)
            : max(sizeStep, camera.minAvailableVideoZoomFactor / current)
        guard abs(step - 1) >= 0.08 else { return false }

        do {
            try camera.lockForConfiguration()
            defer { camera.unlockForConfiguration() }
            camera.videoZoomFactor = min(zoomLimit, max(camera.minAvailableVideoZoomFactor, current * step))
            return true
        } catch {
            return false
        }
    }

    private func finish(payload: String, number: String, candidates: [String]) {
        guard !didFinish else { return }
        didFinish = true
        if session.isRunning { session.stopRunning() }
        let reading = ScanReading(payload: payload, number: number, candidates: candidates)
        let callback = onScan
        DispatchQueue.main.async { callback(reading) }
    }

    private func fail(_ message: String) {
        guard !didFinish else { return }
        didFinish = true
        let callback = onError
        DispatchQueue.main.async { callback(message) }
    }
}

private func scannerRect(_ normalized: CGRect) -> CGRect {
    CGRect(
        x: normalized.minX,
        y: 1 - normalized.maxY,
        width: normalized.width,
        height: normalized.height
    )
}

struct QRScannerView: UIViewControllerRepresentable {
    var onDetected: (ScanReading) -> Void
    var onScan: (ScanReading) -> Void
    var onError: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr]), .text(languages: ["en-US"])],
            qualityLevel: .accurate,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: true,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: false,
            isHighlightingEnabled: false
        )
        let coordinator = context.coordinator
        scanner.delegate = coordinator
        DispatchQueue.main.async { [weak scanner, weak coordinator] in
            guard let scanner, let coordinator, !coordinator.didFinish else { return }
            do {
                try scanner.startScanning()
            } catch {
                coordinator.fail()
            }
        }
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        context.coordinator.view = self
    }

    func makeCoordinator() -> Coordinator { Coordinator(view: self) }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.delegate = nil
        coordinator.stop(scanner)
    }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var view: QRScannerView
        var didFinish = false
        private var consensus = ScanNumberConsensus()
        private var previousReading: ScanReading?
        private var nextZoomTime: TimeInterval = 0

        init(view: QRScannerView) { self.view = view }

        func dataScanner(_ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            analyze(allItems, scanner: scanner)
        }

        func dataScanner(_ scanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            analyze(allItems, scanner: scanner)
        }

        func dataScanner(_ scanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            analyze(allItems, scanner: scanner)
        }

        func dataScanner(_ scanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            fail()
        }

        func fail() {
            guard !didFinish else { return }
            didFinish = true
            view.onError("Не удалось запустить сканер. Проверьте доступ к камере в настройках.")
        }

        func stop(_ scanner: DataScannerViewController) {
            didFinish = true
            scanner.stopScanning()
        }

        private func finish(_ scanner: DataScannerViewController, payload: String, number: String, candidates: [String]) {
            guard !didFinish else { return }
            stop(scanner)
            view.onScan(ScanReading(payload: payload, number: number, candidates: candidates))
        }

        private func analyze(_ items: [RecognizedItem], scanner: DataScannerViewController) {
            guard !didFinish else { return }
            var codes: [(payload: String, bounds: CGRect)] = []
            var labels: [(number: String, bounds: CGRect)] = []
            for item in items {
                switch item {
                case .barcode(let code):
                    if let payload = code.payloadStringValue,
                       !payload.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        let bounds = boundingRect(code.bounds)
                        if bounds.width > 0, bounds.height > 0 { codes.append((payload, bounds)) }
                    }
                case .text(let text):
                    if let number = findBusNumber(in: text.transcript) {
                        labels.append((number, boundingRect(text.bounds)))
                    }
                @unknown default:
                    break
                }
            }

            let ordered = codes.sorted { $0.bounds.area > $1.bounds.area }
            guard let largest = ordered.first else { return }
            let paired = ordered.lazy.map { code in
                (code, numbersBelow(code.bounds, labels: labels))
            }.first { !$0.1.isEmpty }
            let code = paired?.0 ?? largest
            let candidates = paired?.1 ?? []
            let qrNumber = findBusNumber(in: code.payload.removingPercentEncoding ?? code.payload)
            let detected = ScanReading(payload: code.payload, number: nil, candidates: candidates)
            if previousReading?.payload != detected.payload || previousReading?.candidates != candidates {
                previousReading = detected
                view.onDetected(detected)
            }

            let now = ProcessInfo.processInfo.systemUptime
            if let number = candidates.first ?? qrNumber {
                if candidates.isEmpty || consensus.isStable(payload: code.payload, number: number, now: now) {
                    finish(scanner, payload: code.payload, number: number, candidates: candidates)
                }
                return
            }

            if now >= nextZoomTime, adjustZoomForQR(code.bounds, scanner: scanner) {
                nextZoomTime = now + 0.65
            }
        }

        private func adjustZoomForQR(_ qr: CGRect, scanner: DataScannerViewController) -> Bool {
            let viewfinder = scanner.view.bounds
            let qrSize = max(qr.width, qr.height)
            guard viewfinder.width > 0, viewfinder.height > 0, qrSize > 0 else { return false }

            // Keep the area where the number should appear below the QR in frame.
            let horizontalExtent = abs(qr.midX - viewfinder.midX) + qrSize * 0.8
            let verticalExtent = max(abs(qr.minY - viewfinder.midY), abs(qr.maxY + qrSize - viewfinder.midY))
            let zoomLimit = min(scanner.maxZoomFactor, scanner.minZoomFactor * 3.2)
            let sizeStep = min(viewfinder.width, viewfinder.height) * 0.42 / qrSize
            let safeStep = min(
                viewfinder.width * 0.50 / horizontalExtent,
                viewfinder.height * 0.50 / verticalExtent
            )
            let step = sizeStep >= 1
                ? min(sizeStep, safeStep, zoomLimit / scanner.zoomFactor)
                : max(sizeStep, scanner.minZoomFactor / scanner.zoomFactor)
            guard abs(step - 1) >= 0.08 else { return false }
            scanner.zoomFactor = min(zoomLimit, max(scanner.minZoomFactor, scanner.zoomFactor * step))
            return true
        }
    }
}

private func boundingRect(_ bounds: RecognizedItem.Bounds) -> CGRect {
    let corners = [bounds.topLeft, bounds.topRight, bounds.bottomRight, bounds.bottomLeft]
    let xs = corners.map(\.x)
    let ys = corners.map(\.y)
    let x = xs.min() ?? 0
    let y = ys.min() ?? 0
    return CGRect(x: x, y: y, width: (xs.max() ?? x) - x, height: (ys.max() ?? y) - y)
}

private func numbersBelow(_ qr: CGRect, labels: [(number: String, bounds: CGRect)]) -> [String] {
    let ranked: [(number: String, distance: CGFloat)] = labels.compactMap { label in
        let down = label.bounds.midY - qr.maxY
        let across = abs(label.bounds.midX - qr.midX)
        guard down > 0, down <= qr.height * 2.20, across <= qr.width * 1.20 else { return nil }
        return (label.number, down + across)
    }
    var seen = Set<String>()
    return ranked.sorted { $0.distance < $1.distance }.compactMap { candidate in
        seen.insert(candidate.number).inserted ? candidate.number : nil
    }
}

private extension CGRect {
    var area: CGFloat { width * height }
}
