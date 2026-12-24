import AVFoundation
import AVKit
import CoreImage.CIFilterBuiltins
import SwiftUI

/// The phone's camera, standing in for the one a player had.
@MainActor
final class PhoneCamera {
    static let shared = PhoneCamera()
    /// Told what keeps the camera from working, or nil when nothing does.
    var report: @MainActor (String?) -> Void = { _ in }
    /// Shows the live picture.
    let layer = CALayer()
    private let engine = Engine()
    private var setting: Lens.Setting?
    /// Shown where there is no camera, as in the Simulator.
    private var scene: Task<Void, Never>?

    private init() {
        layer.contentsGravity = .resizeAspectFill
        layer.masksToBounds = true
        layer.actions = ["contents": NSNull(), "bounds": NSNull(), "position": NSNull()]
        layer.backgroundColor = UIColor.black.cgColor
        engine.show = { [weak self] picture in
            DispatchQueue.main.async { if self?.setting != nil { self?.layer.contents = picture } }
        }
        engine.report = { [weak self] words in
            DispatchQueue.main.async { self?.report(words) }
        }
    }

    /// Sets the camera, or turns it off.
    func set(_ new: Lens.Setting?) {
        let old = setting
        setting = new
        #if targetEnvironment(simulator)
        scene?.cancel()
        guard let new, let picture = Self.scene(new.size) else { return }
        scene = Task {
            while !Task.isCancelled {
                layer.contents = engine.darkroom.develop(picture, new, onDisplay: true)
                try? await Task.sleep(for: .seconds(1 / min(new.eye.rate, 12)))
            }
        }
        #else
        guard new != nil else {
            layer.contents = nil
            return engine.set(nil)
        }
        if old?.isFront != new?.isFront { layer.contents = nil }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: engine.set(new)
        case .notDetermined:
            // While it asks, the setting may change, or the camera be closed.
            guard old == nil else { return }
            Task {
                let isAllowed = await AVCaptureDevice.requestAccess(for: .video)
                isAllowed ? engine.set(setting) : report(Self.refused)
            }
        default: report(Self.refused)
        }
        #endif
    }

    private static let refused = "To take photos, let Clickabilly use the camera in Settings."

    /// Takes the light and the focus from a place in the live picture, given in shares of it.
    func aim(_ spot: CGPoint) { engine.aim(spot) }

    func take() async -> Lens.Photo? {
        guard let setting else { return nil }
        #if targetEnvironment(simulator)
        guard let raw = Self.scene(setting.size) else { return nil }
        #else
        guard let raw = await engine.take() else { return nil }
        #endif
        let darkroom = engine.darkroom, date = Date()
        let made = await Task.detached(priority: .userInitiated) { () -> (Data, CGImage)? in
            guard let picture = darkroom.develop(raw, setting, onDisplay: false), let file = darkroom.file(picture, setting, date: date),
                  let small = darkroom.small(picture, setting) else { return nil }
            return (file, small)
        }.value
        guard let (file, small) = made else { return nil }
        let photo = Album.shared.keep(file, small: small)
        // The camera may have been closed meanwhile.
        if self.setting == nil { Task { await Album.shared.handOver() } }
        return photo
    }

    #if targetEnvironment(simulator)
    private static func scene(_ size: Lens.Size) -> CIImage? {
        let shape = CGRect(x: 0, y: 0, width: size.isUpright ? 480 : 640, height: size.isUpright ? 640 : 480)
        let renderer = ImageRenderer(content: Canvas { context, _ in Painter(scale: 1).draw(Lens.scene(shape), in: context) }.frame(width: shape.width, height: shape.height))
        renderer.scale = 2
        return renderer.cgImage.map { CIImage(cgImage: $0) }
    }
    #endif
}

/// Where the live picture is seen, under what the player draws over it.
struct FinderView: UIViewRepresentable {
    final class Pane: UIView {
        override func layoutSubviews() {
            super.layoutSubviews()
            PhoneCamera.shared.layer.frame = bounds
        }
    }

    /// Whether the phone's volume buttons take pictures as well.
    var volumeKeysShoot = false
    let shoot: () -> Void

    func makeUIView(context: Context) -> Pane {
        let pane = Pane()
        if volumeKeysShoot, #available(iOS 17.2, *) {
            pane.addInteraction(AVCaptureEventInteraction { event in if event.phase == .ended { shoot() } })
        }
        pane.layer.addSublayer(PhoneCamera.shared.layer)
        return pane
    }

    func updateUIView(_ pane: Pane, context: Context) {}
}

/// Runs the phone's camera. All of it happens on queues of its own, because starting it takes a while.
private final class Engine: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    let darkroom = Darkroom()
    /// Set once, before anything runs.
    var show: (CGImage) -> Void = { _ in }
    var report: (String?) -> Void = { _ in }

    private let queue = DispatchQueue(label: "camera", qos: .userInitiated), frames = DispatchQueue(label: "camera.frames", qos: .userInitiated)
    private let session = AVCaptureSession(), live = AVCaptureVideoDataOutput(), stills = AVCapturePhotoOutput()
    // These belong to `queue`.
    private var device: AVCaptureDevice?
    private var level: AVCaptureDevice.RotationCoordinator?
    private var isReady = false
    private var waiting: (id: Int64, answer: CheckedContinuation<CIImage?, Never>)?
    // And these are shared with `frames`.
    private let lock = NSLock()
    private var setting: Lens.Setting?
    private var size = CGSize(width: 3, height: 4)
    private var last = 0.0

    private var current: Lens.Setting? { lock.withLock { setting } }

    func set(_ new: Lens.Setting?) {
        lock.withLock { setting = new }
        queue.async { [self] in
            // Only the latest counts.
            guard let setting = current else {
                if session.isRunning { session.stopRunning() }
                return
            }
            prepare()
            let place: AVCaptureDevice.Position = setting.isFront ? .front : .back
            if device?.position != place { use(place) }
            guard device != nil else { return report("The camera can't be used right now.") }
            if !session.isRunning { session.startRunning() }
        }
    }

    private func prepare() {
        guard !isReady else { return }
        isReady = true
        // Music goes on playing.
        session.automaticallyConfiguresApplicationAudioSession = false
        session.automaticallyConfiguresCaptureDeviceForWideColor = false
        session.beginConfiguration()
        session.sessionPreset = .photo
        live.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        live.alwaysDiscardsLateVideoFrames = true
        live.setSampleBufferDelegate(self, queue: frames)
        if session.canAddOutput(live) { session.addOutput(live) }
        if session.canAddOutput(stills) { session.addOutput(stills) }
        session.commitConfiguration()
        let news = NotificationCenter.default
        news.addObserver(self, selector: #selector(wasInterrupted), name: .AVCaptureSessionWasInterrupted, object: session)
        news.addObserver(self, selector: #selector(wentOn), name: .AVCaptureSessionInterruptionEnded, object: session)
        news.addObserver(self, selector: #selector(failed), name: .AVCaptureSessionRuntimeError, object: session)
    }

    private func use(_ place: AVCaptureDevice.Position) {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.inputs.forEach(session.removeInput)
        device = nil
        guard let found = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: place),
              let input = try? AVCaptureDeviceInput(device: found), session.canAddInput(input) else { return }
        session.addInput(input)
        device = found
        level = AVCaptureDevice.RotationCoordinator(device: found, previewLayer: nil)
        if let connection = live.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = place == .front
            }
        }
        adjust { device in
            // A new camera starts out looking at everything.
            if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
            if device.isExposureModeSupported(.continuousAutoExposure) { device.exposureMode = .continuousAutoExposure }
        }
    }

    private func adjust(_ change: (AVCaptureDevice) -> Void) {
        guard let device, (try? device.lockForConfiguration()) != nil else { return }
        change(device)
        device.unlockForConfiguration()
    }

    @objc private func wasInterrupted(_ note: Notification) {
        let reason = (note.userInfo?[AVCaptureSessionInterruptionReasonKey] as? Int).flatMap { AVCaptureSession.InterruptionReason(rawValue: $0) }
        // Leaving the app isn't worth a word.
        if reason != .videoDeviceNotAvailableInBackground { report("The camera is busy elsewhere.") }
    }

    @objc private func wentOn() { report(nil) }

    @objc private func failed() {
        queue.async { [self] in if current != nil, !session.isRunning { session.startRunning() } }
    }

    func aim(_ spot: CGPoint) {
        queue.async { [self] in
            guard let setting = current else { return }
            let area = setting.area(in: lock.withLock { size }, onDisplay: true)
            let x = area.minX + area.width * spot.x, y = area.minY + area.height * spot.y
            // The camera itself lies on its side, and the front one shows as in a mirror.
            let point = CGPoint(x: y, y: setting.isFront ? x : 1 - x)
            adjust { device in
                if device.isFocusPointOfInterestSupported, device.isFocusModeSupported(.continuousAutoFocus) {
                    device.focusPointOfInterest = point
                    device.focusMode = .continuousAutoFocus
                }
                if device.isExposurePointOfInterestSupported, device.isExposureModeSupported(.continuousAutoExposure) {
                    device.exposurePointOfInterest = point
                    device.exposureMode = .continuousAutoExposure
                }
            }
        }
    }

    // MARK: Pictures

    func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let setting = current, let pixels = CMSampleBufferGetImageBuffer(buffer) else { return }
        let time = CMSampleBufferGetPresentationTimeStamp(buffer).seconds
        guard time - last > 1 / setting.eye.rate - 0.012 else { return }
        last = time
        autoreleasepool {
            let picture = CIImage(cvPixelBuffer: pixels)
            lock.withLock { size = picture.extent.size }
            if let done = darkroom.develop(picture, setting, onDisplay: true) { show(done) }
        }
    }

    func take() async -> CIImage? {
        await withCheckedContinuation { answer in
            queue.async { [self] in
                guard let setting = current, waiting == nil, session.isRunning, let connection = stills.connection(with: .video), connection.isActive, connection.isEnabled else { return answer.resume(returning: nil) }
                // Upright ones also took pictures lying down.
                let angle = setting.size.isUpright ? level?.videoRotationAngleForHorizonLevelCapture ?? 90 : 90
                if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
                let order = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
                order.photoQualityPrioritization = .speed
                let flash: AVCaptureDevice.FlashMode = switch setting.flash {
                case .auto: .auto
                case .on: .on
                case .off, nil: .off
                }
                if stills.supportedFlashModes.contains(flash) { order.flashMode = flash }
                let id = order.uniqueID
                waiting = (id, answer)
                stills.capturePhoto(with: order, delegate: self)
                queue.asyncAfter(deadline: .now() + 8) { [self] in finish(id, nil) }
            }
        }
    }

    private func finish(_ id: Int64, _ picture: CIImage?) {
        guard let waiting, waiting.id == id else { return }
        self.waiting = nil
        waiting.answer.resume(returning: picture)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let id = photo.resolvedSettings.uniqueID
        let picture = photo.fileDataRepresentation().flatMap { CIImage(data: $0, options: [.applyOrientationProperty: true]) }
        queue.async { [self] in finish(id, picture) }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor settings: AVCaptureResolvedPhotoSettings, error: Error?) {
        let id = settings.uniqueID
        if error != nil { queue.async { [self] in finish(id, nil) } }
    }
}

/// Makes a picture look as though the player's own camera had taken it.
final class Darkroom: @unchecked Sendable {
    private static let space = CGColorSpace(name: CGColorSpace.sRGB)!
    private let context = CIContext(options: [.workingColorSpace: Darkroom.space, .cacheIntermediates: false])
    private let noise = CIFilter.randomGenerator().outputImage

    /// Live pictures come out at the size of the player's display, and others at that of its photos.
    func develop(_ picture: CIImage, _ setting: Lens.Setting, onDisplay: Bool) -> CGImage? {
        let eye = setting.eye, all = picture.extent, area = setting.area(in: all.size, onDisplay: onDisplay)
        var size = onDisplay ? setting.finder : CGSize(width: setting.size.width, height: setting.size.height)
        if !onDisplay, setting.size.isUpright, all.width > all.height { size = CGSize(width: size.height, height: size.width) }
        // Core Image counts from the bottom.
        let part = CGRect(x: all.minX + all.width * area.minX, y: all.minY + all.height * (1 - area.maxY), width: all.width * area.width, height: all.height * area.height)
        // First only as much as it could make out.
        // Zooming in only took a smaller part of that.
        let edge = min(size.width, size.height), sharp = min(Double(min(setting.size.width, setting.size.height)) / setting.magnification, edge) * eye.detail
        let width = (size.width * sharp / edge).rounded()
        let small = CGRect(x: 0, y: 0, width: width, height: (width * size.height / size.width).rounded())
        let scale = small.height / part.height
        let shrink = CIFilter.lanczosScaleTransform()
        shrink.inputImage = picture.cropped(to: part).transformed(by: .init(translationX: -part.minX, y: -part.minY)).clampedToExtent()
        shrink.scale = Float(scale)
        shrink.aspectRatio = Float(small.width / part.width / scale)
        guard var image = shrink.outputImage?.cropped(to: small) else { return nil }

        let tone = CIFilter.colorControls()
        tone.inputImage = image
        tone.saturation = Float(eye.colour)
        tone.contrast = Float(eye.contrast)
        image = tone.outputImage ?? image
        if eye.warmth != 0 {
            let cast = CIFilter.colorMatrix()
            cast.inputImage = image
            cast.rVector = CIVector(x: 1 + eye.warmth * 0.4, y: 0, z: 0, w: 0)
            cast.bVector = CIVector(x: 0, y: 0, z: 1 - eye.warmth * 0.4, w: 0)
            image = cast.outputImage ?? image
        }
        if eye.shading > 0 {
            let fall = CIFilter.radialGradient(), dark = 1 - eye.shading, reach = hypot(small.width, small.height) / 2
            fall.center = CGPoint(x: small.midX, y: small.midY)
            fall.radius0 = Float(reach * 0.4)
            fall.radius1 = Float(reach * 1.04)
            fall.color0 = CIColor.white
            fall.color1 = CIColor(red: dark, green: dark, blue: dark)
            let shade = CIFilter.multiplyBlendMode()
            shade.inputImage = fall.outputImage?.cropped(to: small)
            shade.backgroundImage = image
            image = shade.outputImage ?? image
        }
        if eye.grain > 0, let noise {
            // Dots that differ from one picture to the next, around a middle grey that changes nothing.
            let grain = CIFilter.colorMatrix(), much = eye.grain * 0.42, rest = 0.5 - much / 2
            grain.inputImage = noise.transformed(by: .init(translationX: -Double(Int.random(in: 0..<2000)), y: -Double(Int.random(in: 0..<2000)))).cropped(to: small).settingAlphaOne(in: small)
            grain.rVector = CIVector(x: much * 0.7, y: much * 0.15, z: much * 0.15, w: 0)
            grain.gVector = CIVector(x: much * 0.15, y: much * 0.7, z: much * 0.15, w: 0)
            grain.bVector = CIVector(x: much * 0.15, y: much * 0.15, z: much * 0.7, w: 0)
            grain.biasVector = CIVector(x: rest, y: rest, z: rest, w: 0)
            let mix = CIFilter.softLightBlendMode()
            mix.inputImage = grain.outputImage?.cropped(to: small)
            mix.backgroundImage = image
            image = mix.outputImage ?? image
        }
        image = image.clampedToExtent().transformed(by: .init(scaleX: size.width / small.width, y: size.height / small.height)).cropped(to: CGRect(origin: .zero, size: size))
        if onDisplay { image = coarse(image, eye) }
        return context.createCGImage(image, from: CGRect(origin: .zero, size: size), format: .RGBA8, colorSpace: Self.space)
    }

    /// As a display with few colours shows it.
    private func coarse(_ image: CIImage, _ eye: Lens.Eye) -> CIImage {
        guard let shades = eye.shades else { return image }
        let steps = CIFilter.colorPosterize()
        steps.inputImage = image
        steps.levels = Float(shades)
        return steps.outputImage ?? image
    }

    /// A copy to look at on the player.
    func small(_ picture: CGImage, _ setting: Lens.Setting) -> CGImage? {
        let scale = min(640 / Double(max(picture.width, picture.height)), 1)
        let size = CGRect(x: 0, y: 0, width: (Double(picture.width) * scale).rounded(), height: (Double(picture.height) * scale).rounded())
        let image = coarse(CIImage(cgImage: picture).transformed(by: .init(scaleX: size.width / Double(picture.width), y: size.height / Double(picture.height)), highQualityDownsample: true), setting.eye)
        return context.createCGImage(image, from: size, format: .RGBA8, colorSpace: Self.space)
    }

    /// Squeezed as hard as the player did.
    func file(_ picture: CGImage, _ setting: Lens.Setting, date: Date) -> Data? {
        guard setting.stamp else { return UIImage(cgImage: picture).jpegData(compressionQuality: setting.eye.quality) }
        let size = CGSize(width: picture.width, height: picture.height), format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: setting.eye.quality) { _ in
            UIImage(cgImage: picture).draw(at: .zero)
            let shadow = NSShadow()
            shadow.shadowColor = UIColor.black.withAlphaComponent(0.7)
            shadow.shadowOffset = CGSize(width: 1, height: 1)
            let look: [NSAttributedString.Key: Any] = [.font: UIFont.monospacedDigitSystemFont(ofSize: size.height * 0.042, weight: .semibold), .foregroundColor: UIColor(red: 1, green: 0.72, blue: 0.24, alpha: 1), .shadow: shadow]
            let words = date.formatted(date: .numeric, time: .omitted) as NSString, room = words.size(withAttributes: look)
            words.draw(at: CGPoint(x: size.width * 0.965 - room.width, y: size.height * 0.955 - room.height), withAttributes: look)
        }
    }
}
