import Foundation
import CoreGraphics
import AppKit

public struct MacroAction {
    
    // 가상 키 코드:
    // https://eastmanreference.com/complete-list-of-applescript-key-codes
    private static let keyLeftArrow: CGKeyCode = 123
    private static let keyRightArrow: CGKeyCode = 124
    private static let keyX: CGKeyCode = 7
    private static let keyV: CGKeyCode = 9
    
    /// 특정 수식어 키와 함께 키보드 키를 누르고 떼는 동작을 시뮬레이션합니다.
    private static func pressKey(virtualKey: CGKeyCode, modifiers: CGEventFlags) {
        let source = CGEventSource(stateID: .hidSystemState)
        
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: false) else { return }
        
        keyDown.flags = modifiers
        keyUp.flags = modifiers
        
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }
    
    /// 변환 시퀀스를 실행합니다:
    /// - 한글 음절과 자모가 쪼개져 인식되는 문제를 피하기 위해 충분한 길이(`wordCount * 5 + 10`)의 텍스트를 선택
    /// - 클립보드로 복사 후 공백(띄어쓰기)을 기준으로 정확히 `wordCount`만큼의 단어 식별
    /// - 식별된 단어만 변환하고 전체 텍스트를 재구성하여 붙여넣기
    public static func executeConversion(wordCount: Int) {
        // macOS의 Option+Left는 영문/한글 음절/자소 단위로 쪼개져서 이동하므로
        // 단어 수 1개를 보장하려면 이동 횟수를 아주 넉넉하게 잡아야 합니다.
        let selectionRepeats = wordCount * 5 + 10
        
        // 1. 단어를 뒤로 가며 크게 선택 (Option + Shift + 왼쪽 화살표)
        for _ in 0..<selectionRepeats {
            pressKey(virtualKey: keyLeftArrow, modifiers: [.maskShift, .maskAlternate])
            Thread.sleep(forTimeInterval: 0.005)
        }
        
        // 2. 클립보드로 복사 (잘라내지 않고 복사만 함) - Cmd + C
        // 이유: 전체를 다 잘라내서 붙여넣으면 문맥 외의 다른 문장 포맷팅이 날아가거나 되돌리기(Cmd+Z)가 복잡해질 수 있음
        let keyC: CGKeyCode = 8
        pressKey(virtualKey: keyC, modifiers: .maskCommand)
        
        // OS가 복사할 시간을 줍니다.
        Thread.sleep(forTimeInterval: 0.05)
        
        // 3. 텍스트 분석 및 치환할 단어 길이 계산
        guard let clipboardText = NSPasteboard.general.string(forType: .string), !clipboardText.isEmpty else {
            // 텍스트 필드가 아예 비어있거나, 복사를 할 수 없는 경우 (아무것도 없는 빈 공간)
            // 원래 위치로 복귀(1회 우방향키) 후 언어 변경 토글만 수행
            pressKey(virtualKey: keyRightArrow, modifiers: [])
            InputSourceManager.toggleInputSource()
            return
        }
        
        // 정규식으로 '공백이 아닌 문자열' 단위로 단어를 나눕니다.
        // 역방향으로 탐색하여 마지막 wordCount 개의 단어를 찾습니다.
        let pattern = "[^\\s]+"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return }
        
        // string의 전체 범위
        let nsString = clipboardText as NSString
        let matches = regex.matches(in: clipboardText, options: [], range: NSRange(location: 0, length: nsString.length))
        
        if matches.isEmpty {
            // 문자열이 복사되긴 했으나 공백(Space)뿐인 빈 여백일 경우
            pressKey(virtualKey: keyRightArrow, modifiers: [])
            InputSourceManager.toggleInputSource()
            return
        }
        
        // 변경해야 할 타겟 단어들의 매치 인덱스 (뒤에서부터 wordCount 만큼)
        // 만약 전체 단어가 wordCount보다 적다면 있는 만큼만 처리
        let targetMatchIndices = matches.suffix(wordCount)
        guard let firstTargetMatch = targetMatchIndices.first else {
            pressKey(virtualKey: keyRightArrow, modifiers: [])
            return
        }
        
        // 타겟 단어의 전체 범위 구하기
        // 첫 번째 타겟 단어의 시작부터 마지막 타겟 단어의 끝까지가 우리가 '잘라내고' 교체할 범위입니다.
        // 하지만 우린 이미 텍스트 전체 길이를 압니다.
        // 현재 커서는 원래 텍스트의 "오른쪽 끝"에 있었고, 넉넉하게 선택하면서 앞으로 온 상태입니다.
        // 따라서 교체해야 할 스트링의 길이(문자 수 기준)는:
        // (clipboardText 길이) - (첫 번째 타겟 타겟 단어의 시작 인덱스)
        
        let replaceStartIndex = firstTargetMatch.range.location
        let replaceLength = nsString.length - replaceStartIndex
        
        // 이제 클립보드에 있던 원래의 넉넉한 선택을 취소하고,
        // 정확히 replaceLength 만큼만 다시 선택해서 교체하도록 만듭니다.
        
        // 일단 모든 선택 상태를 풀기 위해 원래 위치(오른쪽)로 커서를 이동:
        pressKey(virtualKey: keyRightArrow, modifiers: [])
        Thread.sleep(forTimeInterval: 0.01)
        
        // 그리고 정확한 문자 개수만큼만 Shift + Left로 뒤로 선택합니다.
        for _ in 0..<replaceLength {
            pressKey(virtualKey: keyLeftArrow, modifiers: [.maskShift])
            Thread.sleep(forTimeInterval: 0.005)
        }
        
        // 추출해낸, 정확히 교체해야 할 부분 문자열 (단어 + 사이사이 공백 포함)
        let chunkToReplace = nsString.substring(with: NSRange(location: replaceStartIndex, length: replaceLength))
        
        // 해당 청크를 변환합니다. (공백이 포함되어 있어도 변환기가 대응하도록 로직 구현이 되어 있음)
        let (convertedText, targetLanguage) = Converter.convert(chunkToReplace)
        
        // 변환된 텍스트를 클립보드에 넣고
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(convertedText, forType: .string)
        
        // OS 딜레이
        Thread.sleep(forTimeInterval: 0.05)
        
        // 붙여넣어 선택된 타겟 텍스트를 덮어씁니다 (Command + V)
        pressKey(virtualKey: keyV, modifiers: .maskCommand)
        Thread.sleep(forTimeInterval: 0.05)
        
        // 5. 입력 소스(한/영 키보드 상태) 전환
        InputSourceManager.switchInputSource(to: targetLanguage)
    }
}
