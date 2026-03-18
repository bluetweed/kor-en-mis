import Cocoa
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    let monitor = KeyboardMonitor()
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // 상태 표시줄 항목 생성
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            button.title = "T" // 간단한 텍스트 제목 (대안: button.image = NSImage(...) 사용 가능)
        }
        
        // 메뉴 설정
        let menu = NSMenu()
        menu.addItem(withTitle: "Typo Fixer (Cmd x2)", action: nil, keyEquivalent: "")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        
        statusItem.menu = menu
        
        // 접근성 권한 확인
        checkAccessibility()
        
        // 키보드 모니터링 시작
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

// 앱 진입점
@main
struct TypoFixerApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        
        // 백그라운드 앱(UIElement)으로 실행하여 Dock 아이콘 скры기
        app.setActivationPolicy(.accessory)
        
        app.run()
    }
}
