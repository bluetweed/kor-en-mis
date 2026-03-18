import XCTest
@testable import TypoFixer

final class TypoFixerTests: XCTestCase {
    
    func testKorToEng() {
        XCTAssertEqual(Converter.korToEng("가나다"), "rkskek")
        XCTAssertEqual(Converter.korToEng("한글"), "gksrmf")
        XCTAssertEqual(Converter.korToEng("테스트"), "xptmxm")
        XCTAssertEqual(Converter.korToEng("맥북"), "aorqnr")
        XCTAssertEqual(Converter.korToEng("ㄲ"), "R")
        XCTAssertEqual(Converter.korToEng("닭"), "ekfr")
        XCTAssertEqual(Converter.korToEng("안녕하세요!!"), "dkssudgktpdy!!")
    }
    
    func testEngToKor() {
        XCTAssertEqual(Converter.engToKor("rkskek"), "가나다")
        XCTAssertEqual(Converter.engToKor("gksrmf"), "한글")
        XCTAssertEqual(Converter.engToKor("xptmxm"), "테스트")
        XCTAssertEqual(Converter.engToKor("aorqnr"), "맥북")
        XCTAssertEqual(Converter.engToKor("R"), "ㄲ")
        XCTAssertEqual(Converter.engToKor("ekfr"), "닭")
        XCTAssertEqual(Converter.engToKor("dkssudgktpdy!!"), "안녕하세요!!")
        XCTAssertEqual(Converter.engToKor("hello"), "ㅗ디ㅣㅐ")
        XCTAssertEqual(Converter.engToKor("world"), "재깅")
    }
    
    func testConvertHeuristic() {
        let (res1, lang1) = Converter.convert("rkskek")
        XCTAssertEqual(res1, "가나다")
        XCTAssertEqual(lang1, .korean)
        
        let (res2, lang2) = Converter.convert("가나다")
        XCTAssertEqual(res2, "rkskek")
        XCTAssertEqual(lang2, .english)
    }
}
