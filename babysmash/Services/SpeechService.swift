import AVFoundation
import SwiftUI

final class SpeechService {
    static let shared = SpeechService()
    private let synthesizer = AVSpeechSynthesizer()
    private var lastLanguage: String?

    private var nextLanguage: LanguagePack {
        let primary = Languages.current
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "alternateSpeechLanguages"), lastLanguage == primary.id,
           let id = defaults.string(forKey: "secondaryLanguage"),
           let secondary = Languages.all.first(where: { $0.id == id && id != primary.id })
                ?? Languages.all.first(where: { $0.id != primary.id }) {
            return secondary
        }
        return primary
    }

    static func voice(for pack: LanguagePack) -> AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice(language: pack.voice)
    }

    private func speak(_ text: String, in pack: LanguagePack) {
        lastLanguage = pack.id
        synthesizer.stopSpeaking(at: .immediate)
        guard let voice = Self.voice(for: pack) else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = 0.4
        utterance.pitchMultiplier = 1.1
        synthesizer.speak(utterance)
    }

    func speakGlyph(_ glyph: String) {
        let pack = nextLanguage
        speak(pack.pronunciation(glyph), in: pack)
    }

    func speakShape(_ shape: ShapeType, color: Color) -> String {
        let pack = nextLanguage
        let phrase = pack.phrase(shape: shape.rawValue, color: color.speechColorKey)
        speak(phrase, in: pack)
        return phrase
    }

    func speakWord(_ word: String) {
        speak(word, in: Languages.current)
    }
}
