import Foundation

public struct Converter {
    
    // MARK: - Constants
    private static let hangulBase: UInt32 = 0xAC00
    private static let hangulEnd: UInt32 = 0xD7A3
    
    private static let choBase: UInt32 = 0x1100
    private static let jungBase: UInt32 = 0x1161
    private static let jongBase: UInt32 = 0x11A7
    
    private static let chosung = ["ㄱ", "ㄲ", "ㄴ", "ㄷ", "ㄸ", "ㄹ", "ㅁ", "ㅂ", "ㅃ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅉ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]
    private static let jungsung = ["ㅏ", "ㅐ", "ㅑ", "ㅒ", "ㅓ", "ㅔ", "ㅕ", "ㅖ", "ㅗ", "ㅘ", "ㅙ", "ㅚ", "ㅛ", "ㅜ", "ㅝ", "ㅞ", "ㅟ", "ㅠ", "ㅡ", "ㅢ", "ㅣ"]
    private static let jongsung = ["", "ㄱ", "ㄲ", "ㄳ", "ㄴ", "ㄵ", "ㄶ", "ㄷ", "ㄹ", "ㄺ", "ㄻ", "ㄼ", "ㄽ", "ㄾ", "ㄿ", "ㅀ", "ㅁ", "ㅂ", "ㅄ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]
    
    // Reference mapping: 영타 -> 한타 매핑
    private static let engToHan: [Character: String] = [
        "q": "ㅂ", "w": "ㅈ", "e": "ㄷ", "r": "ㄱ", "t": "ㅅ", "y": "ㅛ", "u": "ㅕ", "i": "ㅑ", "o": "ㅐ", "p": "ㅔ",
        "a": "ㅁ", "s": "ㄴ", "d": "ㅇ", "f": "ㄹ", "g": "ㅎ", "h": "ㅗ", "j": "ㅓ", "k": "ㅏ", "l": "ㅣ",
        "z": "ㅋ", "x": "ㅌ", "c": "ㅊ", "v": "ㅍ", "b": "ㅠ", "n": "ㅜ", "m": "ㅡ",
        "Q": "ㅃ", "W": "ㅉ", "E": "ㄸ", "R": "ㄲ", "T": "ㅆ", "O": "ㅒ", "P": "ㅖ"
    ]
    
    // Reference mapping: 한타 -> 영타 매핑
    private static let hanToEng: [String: String] = {
        var map = [String: String]()
        for (k, v) in engToHan {
            map[v] = String(k)
        }
        // Add double consonants that might not be directly in the shift map but formed
        map["ㄳ"] = "rt"; map["ㄵ"] = "sw"; map["ㄶ"] = "sg"; map["ㄺ"] = "fr"; map["ㄻ"] = "fa";
        map["ㄼ"] = "fq"; map["ㄽ"] = "ft"; map["ㄾ"] = "fx"; map["ㄿ"] = "fv"; map["ㅀ"] = "fg"; map["ㅄ"] = "qt";
        map["ㅘ"] = "hk"; map["ㅙ"] = "ho"; map["ㅚ"] = "hl"; map["ㅝ"] = "nj"; map["ㅞ"] = "np"; map["ㅟ"] = "nl"; map["ㅢ"] = "ml";
        return map
    }()
    
    // MARK: - Detect Language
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
    
    // MARK: - Public Methods
    
    public static func convert(_ text: String) -> String {
        // Simple heuristic: Count English alphabets vs Hangul characters, ignoring punctuation/numbers
        let asciiCount = text.filter { $0.isASCII && $0.isLetter }.count
        let hangulCount = text.filter {
            guard let s = $0.unicodeScalars.first?.value else { return false }
            return (s >= hangulBase && s <= hangulEnd) || chosung.contains(String($0)) || jungsung.contains(String($0)) || jongsung.contains(String($0))
        }.count
        
        let hasKoreanKeyboardPunctuation = text.contains { engToHan.keys.contains(Character($0.lowercased())) && $0.isPunctuation == false }
        
        // If there's primarily English, or if it's mixed with punctuation but has strictly english characters typing korean:
        if asciiCount > hangulCount {
            return engToKor(text)
        } else if hangulCount > asciiCount {
            return korToEng(text)
        } else {
            // Tie breaker (e.g. only punctuation like "...", or exact match) -> fallback to english as most common typo is english instead of korean
            return engToKor(text)
        }
    }
    
    // MARK: - Korean to English (한영 변환 - typo to english)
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
    
    // MARK: - English to Korean Automata (영한 변환 - typo to korean)
    // A simplified state machine for Korean character assembly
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
            
            // It's not an English alphabet char, we flush and output it directly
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
                    // start of syllable (could be standalone consonant, or cho)
                    if jung != nil {
                        // Vowel existed before this new consonant -> MUST start new syllable 
                        // as we don't allow jung then independent cho directly without flushing
                        flush()
                    }
                    cho = chosung.firstIndex(of: han)
                } else if jung == nil {
                    // Double consonant as chosung doesn't exist via two key presses unless SHIFT is used.
                    // If SHIFT is used, it's evaluated as one key.
                    flush()
                    cho = chosung.firstIndex(of: han)
                } else if jong == nil {
                    // we have cho and jung... check if jong is possible
                    if isNextVow {
                        // next is vowel -> current consonant is cho for next syllable
                        flush()
                        cho = chosung.firstIndex(of: han)
                    } else {
                        // next is consonant or nil -> current consonant is jong
                        jong = jongsung.firstIndex(of: han)
                        if jong == nil {
                            // consonant cannot be a jongsung (e.g., ㄸ, ㅉ, ㅃ), push to next syllable cho
                            flush()
                            cho = chosung.firstIndex(of: han)
                        }
                    }
                } else {
                    // Cho, jung, and jong exist... could this be a double jong? 
                    // Let's see if we can form double jong
                    let currentJongStr = jongsung[jong!]
                    if let combinedJong = getDoubleJong(currentJongStr, han) {
                        if isNextVow {
                            // the second part of double jong goes to next syllable cho
                            // flush current with first part of double jong
                            flush()
                            cho = chosung.firstIndex(of: han)
                        } else {
                            jong = jongsung.firstIndex(of: combinedJong)
                        }
                    } else {
                        // flush and current becomes cho
                        flush()
                        cho = chosung.firstIndex(of: han)
                    }
                }
            } else {
                // it's a vowel
                if cho == nil {
                    if jung == nil {
                        jung = jungsung.firstIndex(of: han)
                    } else {
                         // Double vowel without cho? Combine if possible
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
                    // already have cho and jung... combine jung?
                    let currentJungStr = jungsung[jung!]
                    if let combined = getDoubleJung(currentJungStr, han) {
                        jung = jungsung.firstIndex(of: combined)
                    } else {
                        flush()
                        jung = jungsung.firstIndex(of: han) // vowel alone
                    }
                } else {
                    // Cho, jung, jong exist, and now a vowel??
                    // This means the previous jong should actually be the cho of the current character.
                    let prevJongStr = jongsung[jong!]
                    // Try breaking double jong if it was one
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
    
    // MARK: - Helpers for double Jamo
    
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
