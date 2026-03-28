// AppSettingsTests.swift
// AppSettings 모델 테스트 — 기본값, 상수, Codable

import XCTest
@testable import PriceTracker

final class AppSettingsTests: XCTestCase {

    // MARK: - νₑ 정상 경로 (Happy Path)

    func test_init_defaults() {
        let settings = AppSettings()

        XCTAssertFalse(settings.isPremium)
        XCTAssertTrue(settings.notificationsEnabled)
        XCTAssertEqual(settings.checkIntervalHours, 24)
        XCTAssertTrue(settings.forceDarkMode)
    }

    func test_staticConstants_correct() {
        XCTAssertEqual(AppSettings.freeProductLimit, 5)
        XCTAssertEqual(AppSettings.freeCheckIntervalHours, 24)
        XCTAssertEqual(AppSettings.premiumCheckIntervalHours, 1)
        XCTAssertEqual(AppSettings.premiumMonthlyPrice, "$1.99")
    }

    func test_codable_roundTrip() throws {
        let settings = AppSettings(isPremium: true, notificationsEnabled: false, checkIntervalHours: 1)
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(AppSettings.self, from: data)

        XCTAssertEqual(decoded.isPremium, true)
        XCTAssertEqual(decoded.notificationsEnabled, false)
        XCTAssertEqual(decoded.checkIntervalHours, 1)
    }

    // MARK: - ντ 경계 경로 (Edge Case)

    func test_init_customValues() {
        let settings = AppSettings(
            isPremium: true,
            notificationsEnabled: false,
            checkIntervalHours: 12,
            forceDarkMode: false
        )

        XCTAssertTrue(settings.isPremium)
        XCTAssertFalse(settings.notificationsEnabled)
        XCTAssertEqual(settings.checkIntervalHours, 12)
        XCTAssertFalse(settings.forceDarkMode)
    }
}
