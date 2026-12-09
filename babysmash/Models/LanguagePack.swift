import Foundation

struct LanguagePack: Decodable, Identifiable {
    let id: String
    let name: String
    let voice: String
    let letters: [String]
    let digits: [String]
    let pronunciations: [String: String]
    let keyMap: [String: String]?
    let words: [String]?
    let shapePhrase: String
    let shapes: [String: ShapeName]
    let colors: [String: [String: String]]

    struct ShapeName: Decodable {
        let name: String
        let form: String
    }

    var locale: Locale { Locale(identifier: voice) }

    func pronunciation(_ glyph: String) -> String {
        pronunciations[glyph] ?? pronunciations[glyph.uppercased(with: locale)] ?? glyph
    }

    func phrase(shape: String, color: String) -> String {
        guard let noun = shapes[shape] else { return shape }
        guard let adjective = colors[color]?[noun.form] else { return noun.name }
        return shapePhrase.replacingOccurrences(of: "{shape}", with: noun.name)
            .replacingOccurrences(of: "{color}", with: adjective)
    }

    enum Input: Equatable {
        case letter(String), digit(String), shape
    }

    func input(for text: String, explore: Bool, uppercase: Bool) -> Input {
        let normalized = text.precomposedStringWithCanonicalMapping
        guard !normalized.isEmpty else { return .shape }
        let mapped = keyMap?[normalized] ?? keyMap?[normalized.lowercased(with: locale)]
        let glyph = mapped ?? normalized
        if digits.contains(glyph) || glyph.allSatisfy(\.isNumber) { return .digit(glyph) }
        let isLetter = glyph.allSatisfy(\.isLetter)
        let isPicture = glyph.contains { $0.isEmojiPresentation || $0.unicodeScalars.contains { $0.properties.generalCategory == .otherSymbol } }
        guard mapped != nil || isLetter || letters.contains(glyph) || isPicture else { return .shape }
        if explore, let random = letters.randomElement() { return .letter(random) }
        return .letter(uppercase ? glyph.uppercased(with: locale) : glyph)
    }

    static func read(from url: URL) throws -> LanguagePack {
        let pack = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        guard !pack.id.isEmpty, !pack.name.isEmpty, !pack.voice.isEmpty,
              !pack.letters.isEmpty, !pack.digits.isEmpty,
              (pack.letters + pack.digits).allSatisfy({ !$0.isEmpty }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return pack
    }
}

private extension Character {
    var isEmojiPresentation: Bool {
        unicodeScalars.contains { $0.properties.isEmojiPresentation || $0.value == 0xFE0F }
    }
}

enum Languages {
    static let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("BabySmash/Languages", isDirectory: true)

    static func discover(in directories: [URL]) -> [LanguagePack] {
        var packs = [String: LanguagePack]()
        for folder in directories {
            let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for url in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
                where url.lastPathComponent.hasSuffix(".babysmash.json") {
                do {
                    let pack = try LanguagePack.read(from: url)
                    packs[pack.id] = pack
                } catch {
                    NSLog("BabySmash could not read %@: %@", url.lastPathComponent, error.localizedDescription)
                }
            }
        }
        return packs.values.sorted { $0.name < $1.name }
    }

    static let all = discover(in: [Bundle.main.resourceURL!, directory])
    static let preferredID = Bundle.preferredLocalizations(from: all.map(\.id)).first ?? "en"

    static func pack(_ id: String) -> LanguagePack {
        if let pack = all.first(where: { $0.id == id }) { return pack }
        guard let english = all.first(where: { $0.id == "en" }) else {
            preconditionFailure("Missing bundled English language pack")
        }
        return english
    }

    static var current: LanguagePack {
        pack(UserDefaults.standard.string(forKey: "speechLanguage") ?? preferredID)
    }
}
