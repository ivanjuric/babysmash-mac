import Foundation

final class WordFinder {
    static let shared = WordFinder()

    private var loadedID: String?
    private var dictionary: Set<String> = []
    private var history = ""

    func addLetter(_ glyph: String, pack: LanguagePack) -> String? {
        if loadedID != pack.id {
            var words = pack.words ?? []
            if pack.id == "en", let url = Bundle.main.url(forResource: "Words", withExtension: "txt"),
               let text = try? String(contentsOf: url, encoding: .utf8) {
                words += text.components(separatedBy: .newlines)
            }
            dictionary = Set(words.map { $0.trimmingCharacters(in: .whitespaces).lowercased(with: pack.locale) })
            loadedID = pack.id
            reset()
        }
        history = String((history + glyph.lowercased(with: pack.locale)).suffix(20))
        for index in history.indices {
            let suffix = String(history[index...])
            if suffix.count >= 2 && dictionary.contains(suffix) {
                reset()
                return suffix
            }
        }
        return nil
    }

    func reset() { history = "" }
}
