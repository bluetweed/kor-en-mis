import Foundation
import CoreGraphics
import AppKit

public struct MacroAction {
    
    // Virtual key codes:
    // https://eastmanreference.com/complete-list-of-applescript-key-codes
    private static let keyLeftArrow: CGKeyCode = 123
    private static let keyRightArrow: CGKeyCode = 124
    private static let keyX: CGKeyCode = 7
    private static let keyV: CGKeyCode = 9
    
    /// Simulates pressing and releasing a key with specific modifiers.
    private static func pressKey(virtualKey: CGKeyCode, modifiers: CGEventFlags) {
        let source = CGEventSource(stateID: .hidSystemState)
        
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: false) else { return }
        
        keyDown.flags = modifiers
        keyUp.flags = modifiers
        
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }
    
    /// Executes the conversion sequence:
    /// - Selects `wordCount` previous words
    /// - Copies them to clipboard
    /// - Modifies the text (Hangul <-> English)
    /// - Pastes back
    /// - Modifies cursor position if wordCount > 1
    public static func executeConversion(wordCount: Int) {
        // 1. Select the words backwards (Option + Shift + Left arrow)
        for _ in 0..<wordCount {
            pressKey(virtualKey: keyLeftArrow, modifiers: [.maskShift, .maskAlternate])
            Thread.sleep(forTimeInterval: 0.01)
        }
        
        // 2. Cut to clipboard (Command + X)
        pressKey(virtualKey: keyX, modifiers: .maskCommand)
        
        // Give the OS time to cut and update clipboard
        Thread.sleep(forTimeInterval: 0.05)
        
        // 3. Process Clipboard
        guard let clipboardText = NSPasteboard.general.string(forType: .string) else { return }
        
        // Because Option+Shift+Left Arrow might select preceding whitespace, we trim and process only the word.
        // Actually, it's safer to just convert what we got and preserve surrounding whitespaces if any.
        // Option+Shift+Left usually captures " word" or "word".
        
        // A simple approach: split text, convert the first/last word depending on selection logic,
        // but given our standard shortcut captures one specific chunk including leading spaces:
        // Let's just convert the whole chunk.
        
        let convertedText = Converter.convert(clipboardText)
        
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(convertedText, forType: .string)
        
        // Give OS time to update clipboard content before pasting
        Thread.sleep(forTimeInterval: 0.05)
        
        // 4. Paste (Command + V)
        pressKey(virtualKey: keyV, modifiers: .maskCommand)
        
        // Restore cursor position if needed: we pasted and cursor is at the right end of the replaced text.
        // If we replaced the 2nd word, we want the cursor to move 1 word right.
        if wordCount > 1 {
            Thread.sleep(forTimeInterval: 0.01)
            for _ in 0..<(wordCount - 1) {
                pressKey(virtualKey: keyRightArrow, modifiers: .maskAlternate)
                Thread.sleep(forTimeInterval: 0.01)
            }
        }
    }
}
