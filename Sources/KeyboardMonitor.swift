import Cocoa
import CoreGraphics

public class KeyboardMonitor {
    
    private var tapEventPort: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    
    // 상태 추적
    private var lastCommandTapTime: TimeInterval = 0
    private var commandTapCount: Int = 0
    
    // 상수
    private let doubleTapThreshold: TimeInterval = 0.5
    private let commandKeyCode: UInt16 = 55 // 왼쪽 Command 키 (오른쪽 Command는 54)
    private let commandKeyCodeRight: UInt16 = 54
    
    // 이벤트 콜백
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
        
        // Command 키 눌림 이벤트만 감지합니다
        if keyCode == commandKeyCode || keyCode == commandKeyCodeRight {
            let isCommandPressed = flags.contains(.maskCommand)
            
            // 수식어가 눌려 있는 플래그(Key Down에 해당하는 상태)를 감지합니다
            if isCommandPressed {
                let currentTime = Date().timeIntervalSince1970
                
                if currentTime - lastCommandTapTime < doubleTapThreshold {
                    commandTapCount += 1
                    
                    // Command 키를 누르고 있는 동안 무한 트리거되는 것을 방지합니다. 특정 반복 탭 시에만 트리거되게 합니다.
                    // (수식어 키는 일반 키처럼 반복 입력되지 않고 오직 상태 변화에만 반응합니다.)
                    
                    // 매크로 실행
                    triggerMacro()
                    
                } else {
                    commandTapCount = 1
                }
                
                lastCommandTapTime = currentTime
            }
        } else {
            // 실수로 켜지는 것을 막기 위해 다른 수식어 키가 눌리면 리셋합니다 (예: Cmd+C)
            // 참고: 이것은 다른 '수식어' 키의 상태가 변할 때만 리셋됩니다.
            // 일반 키(알파벳 등)는 `.flagsChanged` 이벤트를 발생시키지 않으므로 여기서 `Cmd+C` 등을 완전히 막으려면 실제 키보드 입력 이벤트를 함께 추적해야 합니다.
            // 그러나 보통 Cmd+C는 Cmd를 길게 누르고 있는 것이므로 탭 속도가 느려져 '더블 탭' 판정에서 제외됩니다.
            commandTapCount = 0
        }
    }
    
    private func triggerMacro() {
        // 여기서 처리할 로직:
        // 2번 탭 -> 1 단어
        // 3번 탭 -> 2 단어
        // 4번 탭 -> 3 단어
        // 최대 3단어까지만 허용토록 설정합니다.
        
        let wordsToSelect = min(commandTapCount - 1, 3)
        
        if wordsToSelect > 0 {
            print("Triggering conversion for \(wordsToSelect) word(s) backwards.")
            
            // CGEventTap을 블로킹하지 않도록 비동기적으로 동작을 실행합니다
            DispatchQueue.global(qos: .userInitiated).async {
                MacroAction.executeConversion(wordCount: wordsToSelect)
            }
        }
    }
}
