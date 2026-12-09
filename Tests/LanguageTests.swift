import AppKit
import Combine
import XCTest
@testable import BabySmash

@MainActor
final class LanguageTests: XCTestCase {
    func testBundledLanguagesAndCroatianGrammar() throws {
        let resources = try XCTUnwrap(Bundle.main.resourceURL)
        let packs = Languages.discover(in: [resources])
        XCTAssertEqual(packs.map(\.id), ["en", "hr"])
        let hr = try XCTUnwrap(packs.first { $0.id == "hr" })
        XCTAssertEqual(hr.letters.count, 30)
        for letter in ["Č", "Ć", "Đ", "DŽ", "LJ", "NJ", "Š", "Ž"] {
            XCTAssertTrue(hr.letters.contains(letter))
        }
        XCTAssertEqual(hr.pronunciation("dž"), "dže")
        XCTAssertEqual(hr.pronunciation("4"), "četiri")
        XCTAssertEqual(hr.phrase(shape: "star", color: "red"), "crvena zvijezda")
        XCTAssertEqual(hr.phrase(shape: "heart", color: "blue"), "plavo srce")
        XCTAssertEqual(hr.phrase(shape: "square", color: "green"), "zeleni kvadrat")
        for pack in packs {
            for shape in ShapeType.allCases {
                for color in pack.colors.keys {
                    XCTAssertNotEqual(pack.phrase(shape: shape.rawValue, color: color), pack.shapes[shape.rawValue]?.name)
                }
            }
        }
        for language in ["en", "hr"] {
            let path = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj"))
            XCTAssertEqual(Bundle(path: path)?.localizedString(forKey: "settings.title", value: nil, table: nil),
                           language == "en" ? "Settings" : "Postavke")
        }
    }

    func testCustomGlyphPackAndCommittedUnicode() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let family = "👨‍👩‍👧‍👦"
        let json = """
        {"id":"pictures","name":"Pictures","voice":"en-US","letters":["\(family)"],"digits":["0"],
         "keyMap":{"f":"\(family)"},"pronunciations":{"\(family)":"family"},"shapes":{},"colors":{},"shapePhrase":"{shape}"}
        """
        try Data(json.utf8).write(to: folder.appendingPathComponent("pictures.babysmash.json"))
        try Data("{}".utf8).write(to: folder.appendingPathComponent("broken.babysmash.json"))
        let pack = try XCTUnwrap(Languages.discover(in: [folder]).first)
        XCTAssertEqual(pack.input(for: "F", explore: false, uppercase: true), .letter(family))
        XCTAssertEqual(pack.input(for: "a", explore: true, uppercase: true), .letter(family))
        XCTAssertEqual(pack.pronunciation(family), "family")
        for (text, expected) in [("я", "Я"), ("c\u{30c}", "Č"), ("ß", "SS"), ("你好", "你好"), (family, family)] {
            XCTAssertEqual(pack.input(for: text, explore: false, uppercase: true), .letter(expected))
        }
        XCTAssertEqual(pack.input(for: "ć", explore: false, uppercase: false), .letter("ć"))
        XCTAssertEqual(pack.input(for: "7", explore: false, uppercase: true), .digit("7"))
        XCTAssertEqual(pack.input(for: " ", explore: false, uppercase: true), .shape)
    }

    func testWordHistoryIsScopedToPlayLanguage() {
        let finder = WordFinder()
        let hr = Languages.pack("hr"), en = Languages.pack("en")
        XCTAssertNil(finder.addLetter("D", pack: en))
        XCTAssertNil(finder.addLetter("Ž", pack: hr))
        XCTAssertNil(finder.addLetter("E", pack: hr))
        XCTAssertNil(finder.addLetter("P", pack: hr))
        XCTAssertNil(finder.addLetter("DŽ", pack: hr))
        XCTAssertNil(finder.addLetter("E", pack: hr))
        XCTAssertEqual(finder.addLetter("P", pack: hr), "džep")
    }

    func testKeyThroughRunningGameWindow() async throws {
        let window = try XCTUnwrap(NSApp.windows.compactMap { $0 as? KioskWindow }.first)
        let host = try XCTUnwrap(window.contentView as? StableHostingView<MainGameView>)
        let game = host.rootView.viewModel
        let oldSound = game.soundMode, oldExplore = game.exploreAlphabet, oldUpper = game.forceUppercase
        game.soundMode = .off
        game.exploreAlphabet = false
        game.forceUppercase = true
        defer {
            game.soundMode = oldSound
            game.exploreAlphabet = oldExplore
            game.forceUppercase = oldUpper
        }
        window.makeKeyAndOrderFront(nil)
        for (text, expected) in [("a", "A"), ("č", "Č"), (" ", nil)] as [(String, String?)] {
            let displayed = expectation(description: "Key press produces its figure")
            let observation = game.$figures.dropFirst().filter { figures in
                guard let last = figures.last else { return false }
                return expected == nil ? last.shapeType != nil : last.character == expected
            }.prefix(1).sink { _ in displayed.fulfill() }
            let key = try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: text, charactersIgnoringModifiers: text,
                isARepeat: false, keyCode: text == " " ? 49 : 0))
            NSApp.postEvent(key, atStart: false)
            await fulfillment(of: [displayed], timeout: 3)
            observation.cancel()
        }
    }

    func testParentQuitShortcutAsksForConfirmation() async throws {
        let window = try XCTUnwrap(NSApp.windows.compactMap { $0 as? KioskWindow }.first)
        window.makeKeyAndOrderFront(nil)
        let key = try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero,
            modifierFlags: [.option, .command], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, characters: "q",
            charactersIgnoringModifiers: "q", isARepeat: false, keyCode: 12))
        NSApp.postEvent(key, atStart: false)
        for _ in 0..<50 where window.attachedSheet == nil {
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        let confirmation = try XCTUnwrap(window.attachedSheet)
        window.endSheet(confirmation, returnCode: .cancel)
    }
}
