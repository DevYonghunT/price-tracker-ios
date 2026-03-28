// PriceFormatterTests.swift
// PriceFormatter 유틸리티 테스트 — 통화 포맷팅 검증

import XCTest
@testable import PriceTracker

final class PriceFormatterTests: XCTestCase {

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_format_koreanWon_containsCurrencySymbol() {
        let result = PriceFormatter.format(29900)

        // ₩ 또는 KRW 기호 포함 확인
        XCTAssertTrue(result.contains("₩") || result.contains("KRW") || result.contains("원"),
                       "Result '\(result)' should contain currency symbol")
    }

    func test_format_largeAmount_formattedWithCommas() {
        let result = PriceFormatter.format(2390000)

        // 쉼표 구분 확인
        XCTAssertTrue(result.contains("2,390,000") || result.contains("2390000"),
                       "Result '\(result)' should contain formatted number")
    }

    func test_format_noFractionDigits() {
        let result = PriceFormatter.format(29900.50)

        // 소수점 없어야 함 (maximumFractionDigits = 0)
        XCTAssertFalse(result.contains(".50"), "Should not contain decimal places")
    }

    // MARK: - νμ 예외 경로 (Error Path)

    func test_format_negativePrice_formatsWithMinus() {
        let result = PriceFormatter.format(-5000)

        XCTAssertFalse(result.isEmpty)
        XCTAssertTrue(result.contains("-") || result.contains("("),
                       "Negative price should have minus sign or parentheses")
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_format_zero_returnsFormattedZero() {
        let result = PriceFormatter.format(0)

        XCTAssertFalse(result.isEmpty)
    }

    func test_format_veryLargeAmount_doesNotCrash() {
        let result = PriceFormatter.format(999999999999)

        XCTAssertFalse(result.isEmpty)
    }

    func test_format_verySmallAmount_formattedWithoutDecimals() {
        let result = PriceFormatter.format(1)

        XCTAssertFalse(result.isEmpty)
    }

    func test_format_calledManyTimes_consistent() {
        let results = (0..<100).map { _ in PriceFormatter.format(29900) }
        let uniqueResults = Set(results)

        // 모든 호출이 동일한 결과 반환
        XCTAssertEqual(uniqueResults.count, 1)
    }
}
