import Carbon
import Foundation

public struct InputSourceManager {
    
    /// macOS 입력 소스를 원하는 대상 언어로 전환합니다.
    public static func switchInputSource(to language: Converter.TargetLanguage) {
        let inputSourceID: String
        switch language {
        case .english:
            // 주로 영어에 해당하는 "com.apple.keylayout.ABC" 또는 유사한 값
            inputSourceID = "com.apple.keylayout.ABC"
        case .korean:
            // 두벌식 한국어에 해당하는 "com.apple.inputmethod.Korean.2SetKorean"
            inputSourceID = "com.apple.inputmethod.Korean.2SetKorean"
        }
        
        let filter = [kTISPropertyInputSourceID: inputSourceID] as CFDictionary
        guard let sources = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource],
              let targetSource = sources.first else {
            print("Failed to find input source for ID: \(inputSourceID)")
            return
        }
        
        let status = TISSelectInputSource(targetSource)
        if status != noErr {
            print("Failed to set input source for ID: \(inputSourceID)")
        } else {
            print("Input source switched to: \(inputSourceID)")
        }
    }
    
    /// 현재 입력 소스를 확인하여, 영어면 한국어로, 한국어면 영어로 반전 토글합니다.
    public static func toggleInputSource() {
        let currentSource = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        
        guard let sourceIDPtr = TISGetInputSourceProperty(currentSource, kTISPropertyInputSourceID) else {
            return
        }
        
        let sourceID = Unmanaged<CFString>.fromOpaque(sourceIDPtr).takeUnretainedValue() as String
        print("Current input source ID: \(sourceID)")
        
        // 영어가 켜져 있으면 한국어로 토글, 한국어이거나 그 외면 영어로 토글
        if sourceID.contains("ABC") || sourceID.contains("English") {
            switchInputSource(to: .korean)
        } else {
            switchInputSource(to: .english)
        }
    }
}
