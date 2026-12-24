import AVFoundation
import SwiftUI

/// Reads the prayer with the Hebrew voice that is built into the phone.
final class Speaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var isReading = false
    @Published private(set) var finished = false
    @Published var noVoice = false

    private let synth = AVSpeechSynthesizer()
    private var last: AVSpeechUtterance?

    override init() {
        super.init()
        synth.delegate = self
    }

    func read(_ parts: [String]) {
        stop()
        guard let voice = AVSpeechSynthesisVoice(language: "he-IL") else {
            noVoice = true
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
        let queue = parts.map { part in
            let utterance = AVSpeechUtterance(string: part)
            utterance.voice = voice
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
            utterance.postUtteranceDelay = 0.4
            return utterance
        }
        last = queue.last
        isReading = true
        finished = false
        queue.forEach(synth.speak)
    }

    func stop() {
        last = nil
        isReading = false
        synth.stopSpeaking(at: .immediate)
        release()
    }

    private func release() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            guard utterance === self.last else { return }
            self.isReading = false
            self.finished = true
            self.release()
        }
    }
}
