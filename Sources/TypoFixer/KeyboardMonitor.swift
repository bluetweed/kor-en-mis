import Cocoa
import CoreGraphics

public class KeyboardMonitor {
    
    private var tapEventPort: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    
    // State Tracking
    private var lastCommandTapTime: TimeInterval = 0
    private var commandTapCount: Int = 0
    
    // Constants
    private let doubleTapThreshold: TimeInterval = 0.5
    private let commandKeyCode: UInt16 = 55 // Left Command (Right command is 54)
    private let commandKeyCodeRight: UInt16 = 54
    
    // Event callback
    private let eventCallback: CGEventTapCallBack = { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
        guard type == .flagsChanged else { return Unmanaged.passRetained(event) }
        
        let monitor = Unmanaged<KeyboardMonitor>.fromOpaque(refcon!).takeUnretainedValue()
        monitor.handleFlagsChanged(event: event)
        
        return Unmanaged.passRetained(event)
    }
    
    public init() {}
    
    public func start() {
        let eventMask = (1 << CGEventType.flagsChanged.rawValue)
        
        guard let eventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: eventCallback,
            userInfo: UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        ) else {
            print("Failed to create event tap. Make sure to enable Accessibility permissions in System Preferences.")
            exit(1)
        }
        
        self.tapEventPort = eventTap
        self.runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: eventTap, enable: true)
    }
    
    public func stop() {
        if let eventTap = tapEventPort {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            CFMachPortInvalidate(eventTap)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
    }
    
    private func handleFlagsChanged(event: CGEvent) {
        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let flags = event.flags
        
        // We only care about Command key presses
        if keyCode == commandKeyCode || keyCode == commandKeyCodeRight {
            let isCommandPressed = flags.contains(.maskCommand)
            
            // We listen to KeyDown equivalent of flags (when the modifier is pressed)
            if isCommandPressed {
                let currentTime = Date().timeIntervalSince1970
                
                if currentTime - lastCommandTapTime < doubleTapThreshold {
                    commandTapCount += 1
                    
                    // Prevent this from triggering endlessly on holding command. Only trigger on specific repeated taps.
                    // But modifier keys don't repeat like normal keys, they trigger once purely on state change.
                    
                    // Trigger macro
                    triggerMacro()
                    
                } else {
                    commandTapCount = 1
                }
                
                lastCommandTapTime = currentTime
            }
        } else {
            // Reset if any other modifier is pressed to prevent accidental triggers (e.g. Cmd+C)
            // Note: This only resets when OTHER modifiers change state.
            // Actual normal keys (letters) do not trigger `.flagsChanged`, so tying `Cmd+C` prevention requires tracking actual keystrokes elsewhere.
            // But usually, Cmd+C means Cmd is held down, so the "double tap" timing is missed anyway if typed slowly.
            commandTapCount = 0
        }
    }
    
    private func triggerMacro() {
        // Here we define the logic for:
        // 2 taps -> 1 word
        // 3 taps -> 2 words
        // 4 taps -> 3 words
        // We can cap it at 3 words max.
        
        let wordsToSelect = min(commandTapCount - 1, 3)
        
        if wordsToSelect > 0 {
            print("Triggering conversion for \(wordsToSelect) word(s) backwards.")
            
            // Execute the action asynchronously so we don't block the CGEventTap
            DispatchQueue.global(qos: .userInitiated).async {
                MacroAction.executeConversion(wordCount: wordsToSelect)
            }
        }
    }
}
