import Cocoa
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    let monitor = KeyboardMonitor()
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // Create Status Bar Item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            button.title = "T" // Simple text title, alternatively use button.image = NSImage(...)
        }
        
        // Setup menu
        let menu = NSMenu()
        menu.addItem(withTitle: "Typo Fixer (Cmd x2)", action: nil, keyEquivalent: "")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        
        statusItem.menu = menu
        
        // Check Accessibility Permissions
        checkAccessibility()
        
        // Start monitoring keyboard
        monitor.start()
        print("TypoFixer started.")
    }
    
    func applicationWillTerminate(_ aNotification: Notification) {
        monitor.stop()
    }
    
    @objc func quitApp() {
        NSApplication.shared.terminate(self)
    }
    
    func checkAccessibility() {
        let checkOptPrompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as NSString
        let options = [checkOptPrompt: true] as CFDictionary
        let accessEnabled = AXIsProcessTrustedWithOptions(options)
        
        if !accessEnabled {
            print("WARNING: Accessibility permissions are not enabled. The app cannot read keystrokes or simulate events.")
        }
    }
}

// App Entry Point
@main
struct TypoFixerApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        
        // Run as a background app (UIElement), preventing dock icon
        app.setActivationPolicy(.accessory)
        
        app.run()
    }
}
