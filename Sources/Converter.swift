import Foundation

public struct Converter {
    
    // MARK: - 상수
    private static let hangulBase: UInt32 = 0xAC00
    private static let hangulEnd: UInt32 = 0xD7A3
    
    private static let choBase: UInt32 = 0x1100
    private static let jungBase: UInt32 = 0x1161
    private static let jongBase: UInt32 = 0x11A7
    
    private static let chosung = ["ㄱ", "ㄲ", "ㄴ", "ㄷ", "ㄸ", "ㄹ", "ㅁ", "ㅂ", "ㅃ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅉ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]
    private static let jungsung = ["ㅏ", "ㅐ", "ㅑ", "ㅒ", "ㅓ", "ㅔ", "ㅕ", "ㅖ", "ㅗ", "ㅘ", "ㅙ", "ㅚ", "ㅛ", "ㅜ", "ㅝ", "ㅞ", "ㅟ", "ㅠ", "ㅡ", "ㅢ", "ㅣ"]
    private static let jongsung = ["", "ㄱ", "ㄲ", "ㄳ", "ㄴ", "ㄵ", "ㄶ", "ㄷ", "ㄹ", "ㄺ", "ㄻ", "ㄼ", "ㄽ", "ㄾ", "ㄿ", "ㅀ", "ㅁ", "ㅂ", "ㅄ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]
    
    // 참조 매핑: 영타 -> 한타 매핑
    private static let engToHan: [Character: String] = [
        "q": "ㅂ", "w": "ㅈ", "e": "ㄷ", "r": "ㄱ", "t": "ㅅ", "y": "ㅛ", "u": "ㅕ", "i": "ㅑ", "o": "ㅐ", "p": "ㅔ",
        "a": "ㅁ", "s": "ㄴ", "d": "ㅇ", "f": "ㄹ", "g": "ㅎ", "h": "ㅗ", "j": "ㅓ", "k": "ㅏ", "l": "ㅣ",
        "z": "ㅋ", "x": "ㅌ", "c": "ㅊ", "v": "ㅍ", "b": "ㅠ", "n": "ㅜ", "m": "ㅡ",
        "Q": "ㅃ", "W": "ㅉ", "E": "ㄸ", "R": "ㄲ", "T": "ㅆ", "O": "ㅒ", "P": "ㅖ"
    ]
    
    // 참조 매핑: 한타 -> 영타 매핑
    private static let hanToEng: [String: String] = {
        var map = [String: String]()
        for (k, v) in engToHan {
            map[v] = String(k)
        }
        // 쌍자음 등 직접 키보드 매핑에 없지만 겹쳐서 조합되는 문자를 추가합니다
        map["ㄳ"] = "rt"; map["ㄵ"] = "sw"; map["ㄶ"] = "sg"; map["ㄺ"] = "fr"; map["ㄻ"] = "fa";
        map["ㄼ"] = "fq"; map["ㄽ"] = "ft"; map["ㄾ"] = "fx"; map["ㄿ"] = "fv"; map["ㅀ"] = "fg"; map["ㅄ"] = "qt";
        map["ㅘ"] = "hk"; map["ㅙ"] = "ho"; map["ㅚ"] = "hl"; map["ㅝ"] = "nj"; map["ㅞ"] = "np"; map["ㅟ"] = "nl"; map["ㅢ"] = "ml";
        return map
    }()
    
    // MARK: - 언어 감지
    public static func isEnglishString(_ str: String) -> Bool {
        return str.allSatisfy { char in
            char.isASCII && char.isLetter
        }
    }
    
    public static func isKoreanString(_ str: String) -> Bool {
        return str.allSatisfy { char in
            guard let scalar = char.unicodeScalars.first?.value else { return false }
            return (scalar >= hangulBase && scalar <= hangulEnd) || chosung.contains(String(char)) || jungsung.contains(String(char)) || jongsung.contains(String(char))
        }
    }
    
    // MARK: - 공개 메서드
    
    public enum TargetLanguage {
        case korean
        case english
    }

    public static func convert(_ text: String) -> (String, TargetLanguage) {
        // 간단한 휴리스틱 기법: 구두점/숫자를 무시하고 영어 알파벳 개수와 한글 글자 수를 계산합니다.
        let asciiCount = text.filter { $0.isASCII && $0.isLetter }.count
        let hangulCount = text.filter {
            guard let s = $0.unicodeScalars.first?.value else { return false }
            return (s >= hangulBase && s <= hangulEnd) || chosung.contains(String($0)) || jungsung.contains(String($0)) || jongsung.contains(String($0))
        }.count
        
        let hasKoreanKeyboardPunctuation = text.contains { engToHan.keys.contains(Character($0.lowercased())) && $0.isPunctuation == false }
        
        // 주로 영어가 쓰였거나, 영어가 구두점과 섞인 내용이지만 그게 한글을 치려던 오타(한타 대응)인 경우:
        if asciiCount > hangulCount {
            return (engToKor(text), .korean)
        } else if hangulCount > asciiCount {
            return (korToEng(text), .english)
        } else {
            // 글자 수가 똑같거나 영어/한글 어느 쪽도 뚜렷하지 않은 경우 (예: "..." 등 문자만 있거나 수가 같을 때) -> 가장 흔한 형태인 영어 기반 오타로 가정하고 한국어로 변환합니다.
            return (engToKor(text), .korean)
        }
    }
    
    // MARK: - 한영 변환 (한타로 잘못 친 것을 영한 키보드 입력으로 변환)
    public static func korToEng(_ text: String) -> String {
        var result = ""
        for char in text {
            guard let scalar = char.unicodeScalars.first?.value else {
                result.append(char)
                continue
            }
            
            if scalar >= hangulBase && scalar <= hangulEnd {
                let index = scalar - hangulBase
                let choIdx = Int(index / (21 * 28))
                let jungIdx = Int((index % (21 * 28)) / 28)
                let jongIdx = Int(index % 28)
                
                result.append(hanToEng[chosung[choIdx]] ?? chosung[choIdx])
                result.append(hanToEng[jungsung[jungIdx]] ?? jungsung[jungIdx])
                if jongIdx > 0 {
                    result.append(hanToEng[jongsung[jongIdx]] ?? jongsung[jongIdx])
                }
            } else if let eng = hanToEng[String(char)] {
                result.append(eng)
            } else {
                result.append(char)
            }
        }
        return result
    }
    
    // MARK: - 영한 변환 (영타로 잘못 친 것을 한국어 입력으로 변환)
    // 한국어 문자 결합을 위한 간단한 상태 머신(오토마타)입니다.
    public static func engToKor(_ text: String) -> String {
        var result = ""
        var cho: Int? = nil
        var jung: Int? = nil
        var jong: Int? = nil
        
        func flush() {
            if let c = cho, let ju = jung {
                let charVal = hangulBase + UInt32((c * 21 * 28) + (ju * 28) + (jong ?? 0))
                if let scalar = UnicodeScalar(charVal) {
                    result.append(Character(scalar))
                }
            } else if let c = cho {
                result.append(chosung[c])
            } else if let ju = jung {
                result.append(jungsung[ju])
            }
            cho = nil
            jung = nil
            jong = nil
        }
        
        var iter = text.makeIterator()
        var peek: Character? = iter.next()
        
        while let current = peek {
            peek = iter.next()
            
            // 영어 알파벳 문자가 아닐 경우 병합된 문자를 플러시(출력)하고 해당 문자를 그대로 추가합니다.
            guard current.isLetter, let han = engToHan[current] else {
                flush()
                result.append(current)
                continue
            }
            
            let isCurrentCon = chosung.contains(han)
            lazy var isNextVow: Bool = {
                guard let n = peek, let nHan = engToHan[n] else { return false }
                return jungsung.contains(nHan)
            }()
            
            if isCurrentCon {
                if cho == nil {
                    // 음절의 시작 (단독 자음이거나 초성일 수 있음)
                    if jung != nil {
                        // 이 새 자음 이전에 모음이 존재했던 경우 -> 강제로 새 음절을 시작해야 합니다.
                        // (단독 초성을 플러시하지 않고 기존 중성 뒤에 직접 붙이는 것을 허용하지 않음)
                        flush()
                    }
                    cho = chosung.firstIndex(of: han)
                } else if jung == nil {
                    // 초성의 쌍자음은 Shift 키를 사용하지 않는 한 두 번의 키 입력으로 존재할 수 없습니다.
                    // Shift 키가 사용된 경우 하나의 키처럼 평가됩니다.
                    flush()
                    cho = chosung.firstIndex(of: han)
                } else if jong == nil {
                    // 초성과 중성이 있습니다... 종성이 올 수 있는지 확인합니다.
                    if isNextVow {
                        // 다음 글자가 모음 -> 현재 자음은 다음 음절의 초성이 됩니다.
                        flush()
                        cho = chosung.firstIndex(of: han)
                    } else {
                        // 다음 글자가 자음이거나 끝임 -> 현재 자음은 종성이 됩니다.
                        jong = jongsung.firstIndex(of: han)
                        if jong == nil {
                            // 자음이 종성이 될 수 없는 경우 (예: ㄸ, ㅉ, ㅃ), 다음 음절의 초성으로 넘깁니다.
                            flush()
                            cho = chosung.firstIndex(of: han)
                        }
                    }
                } else {
                    // 초, 중, 종성이 모두 존재합니다... 이것이 이중 종성(겹받침)일까요?
                    // 이중 종성을 형성할 수 있는지 확인해봅시다.
                    let currentJongStr = jongsung[jong!]
                    if let combinedJong = getDoubleJong(currentJongStr, han) {
                        if isNextVow {
                            // 이중 종성의 두 번째 부분은 다음 음절의 초성으로 넘어갑니다.
                            // 현재 글자는 이중 종성의 첫 번째 부분까지만 취합하여 플러시합니다.
                            flush()
                            cho = chosung.firstIndex(of: han)
                        } else {
                            jong = jongsung.firstIndex(of: combinedJong)
                        }
                    } else {
                        // 플러시하고 현재 문자는 초성이 됩니다.
                        flush()
                        cho = chosung.firstIndex(of: han)
                    }
                }
            } else {
                // 모음인 경우
                if cho == nil {
                    if jung == nil {
                        jung = jungsung.firstIndex(of: han)
                    } else {
                         // 초성이 없는 이중 모음? 가능한 경우 결합합니다.
                         let currentJungStr = jungsung[jung!]
                         if let combined = getDoubleJung(currentJungStr, han) {
                             jung = jungsung.firstIndex(of: combined)
                         } else {
                             flush()
                             jung = jungsung.firstIndex(of: han)
                         }
                    }
                } else if jung == nil {
                    jung = jungsung.firstIndex(of: han)
                } else if jong == nil {
                    // 이미 초성과 중성이 존재함... 중성을 합칠까요?
                    let currentJungStr = jungsung[jung!]
                    if let combined = getDoubleJung(currentJungStr, han) {
                        jung = jungsung.firstIndex(of: combined)
                    } else {
                        flush()
                        jung = jungsung.firstIndex(of: han) // 단일 모음
                    }
                } else {
                    // 초, 중, 종성이 존재하는데, 모음이 또 들어왔다??
                    // 이것은 이전 종성이 실제로 현재 문자의 초성이 되어야 함을 의미합니다.
                    let prevJongStr = jongsung[jong!]
                    // 이중 종성이었다면 분리해봅니다.
                    if let (j1, j2) = splitDoubleJong(prevJongStr) {
                         jong = jongsung.firstIndex(of: j1)
                         flush()
                         cho = chosung.firstIndex(of: j2)
                         jung = jungsung.firstIndex(of: han)
                    } else {
                         let tempCho = chosung.firstIndex(of: prevJongStr)
                         jong = nil
                         flush()
                         cho = tempCho
                         jung = jungsung.firstIndex(of: han)
                    }
                }
            }
        }
        flush()
        return result
    }
    
    // MARK: - 이중 자모 처리를 위한 헬퍼 메서드
    
    private static func getDoubleJong(_ j1: String, _ j2: String) -> String? {
        let comb = j1 + j2
        let map: [String: String] = [
            "ㄱㅅ": "ㄳ", "ㄴㅈ": "ㄵ", "ㄴㅎ": "ㄶ", "ㄹㄱ": "ㄺ", "ㄹㅁ": "ㄻ",
            "ㄹㅂ": "ㄼ", "ㄹㅅ": "ㄽ", "ㄹㅌ": "ㄾ", "ㄹㅍ": "ㄿ", "ㄹㅎ": "ㅀ", "ㅂㅅ": "ㅄ"
        ]
        return map[comb]
    }
    
    private static func getDoubleJung(_ j1: String, _ j2: String) -> String? {
        let comb = j1 + j2
        let map: [String: String] = [
            "ㅗㅏ": "ㅘ", "ㅗㅐ": "ㅙ", "ㅗㅣ": "ㅚ", "ㅜㅓ": "ㅝ", "ㅜㅔ": "ㅞ", "ㅜㅣ": "ㅟ", "ㅡㅣ": "ㅢ"
        ]
        return map[comb]
    }
    
    private static func splitDoubleJong(_ j: String) -> (String, String)? {
        let map: [String: (String, String)] = [
            "ㄳ": ("ㄱ", "ㅅ"), "ㄵ": ("ㄴ", "ㅈ"), "ㄶ": ("ㄴ", "ㅎ"), "ㄺ": ("ㄹ", "ㄱ"), "ㄻ": ("ㄹ", "ㅁ"),
            "ㄼ": ("ㄹ", "ㅂ"), "ㄽ": ("ㄹ", "ㅅ"), "ㄾ": ("ㄹ", "ㅌ"), "ㄿ": ("ㄹ", "ㅍ"), "ㅀ": ("ㄹ", "ㅎ"), "ㅄ": ("ㅂ", "ㅅ")
        ]
        return map[j]
    }
}
