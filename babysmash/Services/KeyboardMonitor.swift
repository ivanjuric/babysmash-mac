//
//  KeyboardMonitor.swift
//  babysmash
//
//  Created by James Montemagno on 1/4/26.
//

import AppKit
import Combine

class KeyboardMonitor: ObservableObject {
    @Published var lastKeyPressed: String?
    
    private var localMonitor: Any?
    
    // Emergency exit: track rapid period key presses
    private var periodPressCount = 0
    private var periodPressStartTime: Date?
    private let periodPressThreshold = 20
    private let periodPressTimeWindow: TimeInterval = 10.0 // Must press 20 times within 10 seconds
    
    // Prevent multiple exit dialogs
    private var isShowingExitDialog = false
    
    private lazy var textInput = GameTextInput { [weak self] text in
        self?.lastKeyPressed = text
    }

    func startMonitoring() {
        guard localMonitor == nil else { return }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let window = (event.window ?? NSApp.keyWindow) as? KioskWindow,
                  window.attachedSheet == nil else { return event }
            self.handleKeyEvent(event, in: window)
            return nil
        }
    }

    func stopMonitoring() {
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
    }
    
    private func handleKeyEvent(_ event: NSEvent, in window: NSWindow) {
        // Check for settings shortcut: Option + S
        if event.modifierFlags.contains(.option) && (event.keyCode == 1 || event.charactersIgnoringModifiers == "s") {
            NotificationCenter.default.post(name: .showSettings, object: nil)
            return
        }
        
        // Check for quit shortcut: Option + Command + Q
        if event.modifierFlags.contains([.option, .command]) && (event.keyCode == 12 || event.charactersIgnoringModifiers?.lowercased() == "q") {
            showExitConfirmation(in: window)
            return
        }
        
        // Check for emergency exit: rapid period key presses
        if event.charactersIgnoringModifiers == "." {
            if !event.isARepeat { handlePeriodPress(in: window) }
        } else {
            resetPeriodCounter()
        }

        // Command/control chords are play events. Never dispatch their editing commands.
        if event.modifierFlags.intersection([.command, .control]).isEmpty {
            if textInput.context.handleEvent(event) { return }
        }
        lastKeyPressed = event.characters ?? ""
    }

    // MARK: - Emergency Exit (Rapid Period Presses)
    
    private func handlePeriodPress(in window: NSWindow) {
        let now = Date()
        
        // Check if we're within the time window
        if let startTime = periodPressStartTime {
            if now.timeIntervalSince(startTime) > periodPressTimeWindow {
                // Time window expired, restart counting
                resetPeriodCounter()
            }
        }
        
        // Start tracking if this is the first press
        if periodPressStartTime == nil {
            periodPressStartTime = now
        }
        
        periodPressCount += 1
        
        // Check if threshold reached
        if periodPressCount >= periodPressThreshold {
            resetPeriodCounter()
            showExitConfirmation(in: window)
        }
    }
    
    private func resetPeriodCounter() {
        periodPressCount = 0
        periodPressStartTime = nil
    }
    
    // MARK: - Exit Confirmation Dialog
    
    private func showExitConfirmation(in window: NSWindow) {
        guard !isShowingExitDialog else { return }
        isShowingExitDialog = true

        let alert = NSAlert()
        alert.messageText = String(localized: "Exit BabySmash?")
        alert.informativeText = String(localized: "Are you sure you want to quit BabySmash?")
        alert.alertStyle = .warning
        alert.addButton(withTitle: String(localized: "Cancel"))
        alert.addButton(withTitle: String(localized: "Quit"))
        alert.beginSheetModal(for: window) { [weak self] response in
            self?.isShowingExitDialog = false
            if response == .alertSecondButtonReturn {
                NSApplication.shared.terminate(nil)
            }
        }
    }

    deinit {
        stopMonitoring()
    }
}

extension Notification.Name {
    static let showSettings = Notification.Name("showSettings")
}

/// Receives committed text from the active macOS input method. Intermediate
/// composition stays here, so one composed character produces one play event.
private final class GameTextInput: NSResponder, NSTextInputClient {
    let commit: (String) -> Void
    private var marked = ""
    lazy var context = NSTextInputContext(client: self)

    init(commit: @escaping (String) -> Void) {
        self.commit = commit
        super.init()
    }

    required init?(coder: NSCoder) { nil }

    private func plain(_ value: Any) -> String {
        (value as? NSAttributedString)?.string ?? (value as? String ?? "")
    }

    func insertText(_ string: Any, replacementRange: NSRange) {
        unmarkText()
        let text = plain(string)
        if !text.isEmpty { commit(text) }
    }

    override func doCommand(by selector: Selector) { commit("") }
    func hasMarkedText() -> Bool { !marked.isEmpty }
    func markedRange() -> NSRange {
        marked.isEmpty ? NSRange(location: NSNotFound, length: 0) : NSRange(location: 0, length: marked.utf16.count)
    }
    func selectedRange() -> NSRange { NSRange(location: marked.utf16.count, length: 0) }
    func setMarkedText(_ string: Any, selectedRange: NSRange, replacementRange: NSRange) { marked = plain(string) }
    func unmarkText() { marked = "" }
    func validAttributesForMarkedText() -> [NSAttributedString.Key] { [] }
    func attributedSubstring(forProposedRange range: NSRange, actualRange: NSRangePointer?) -> NSAttributedString? { nil }
    func characterIndex(for point: NSPoint) -> Int { NSNotFound }
    func firstRect(forCharacterRange range: NSRange, actualRange: NSRangePointer?) -> NSRect {
        guard let frame = NSApp.keyWindow?.frame else { return .zero }
        return NSRect(x: frame.midX, y: frame.midY, width: 1, height: 24)
    }
}
