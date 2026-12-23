import AVFoundation
import MediaPlayer
import SwiftUI

/// Reads and changes the phone's own volume. iOS only offers this through its volume slider, so a hidden one is used.
@MainActor
final class PhoneVolume {
    static let shared = PhoneVolume()

    fileprivate let view = MPVolumeView(frame: CGRect(x: 0, y: 0, width: 200, height: 40))
    private var observation: NSKeyValueObservation?

    var level: Double { Double(AVAudioSession.sharedInstance().outputVolume) }

    /// Follows changes made elsewhere, such as with the side buttons.
    func start(onChange: @escaping @MainActor (Double) -> Void) {
        let session = AVAudioSession.sharedInstance()
        // The volume is only kept up to date for an active session. This kind never interrupts the music.
        do {
            try session.setCategory(.ambient)
            try session.setActive(true)
        } catch {} // Never activate the default kind, which would stop the music.
        guard observation == nil else { return }
        observation = session.observe(\.outputVolume, options: .new) { _, change in
            guard let level = change.newValue else { return }
            Task { @MainActor in onChange(Double(level)) }
        }
    }

    func set(_ level: Double) -> Bool {
        guard let slider = view.subviews.lazy.compactMap({ $0 as? UISlider }).first else { return false }
        slider.setValue(Float(level), animated: false)
        slider.sendActions(for: .valueChanged)
        slider.sendActions(for: .touchUpInside)
        return true
    }
}

/// Keeps the slider on screen but out of sight. While it is there, iOS leaves its own volume pop-up out.
struct HiddenVolumeSlider: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let holder = UIView()
        let slider = PhoneVolume.shared.view
        slider.alpha = 0.0001
        slider.isUserInteractionEnabled = false
        slider.accessibilityElementsHidden = true
        holder.addSubview(slider)
        return holder
    }

    func updateUIView(_ view: UIView, context: Context) {}
}
