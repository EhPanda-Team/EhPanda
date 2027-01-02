import Foundation
@testable import SettingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SettingsLocaleAndBidiTests {
    // MARK: - B4: Script & Region Preservation in Language Display Name

    @MainActor
    @Test
    func displayLanguageNamePreservesSimplifiedVsTraditionalChineseScript() throws {
        let enLocale = Locale(identifier: "en_US")
        let simplified = try #require(
            GeneralSettingView.displayLanguageName(preferredLocalizations: ["zh-Hans"], locale: enLocale)
        )
        let traditional = try #require(
            GeneralSettingView.displayLanguageName(preferredLocalizations: ["zh-Hant"], locale: enLocale)
        )

        #expect(!simplified.isEmpty)
        #expect(!traditional.isEmpty)
        #expect(simplified != traditional)
        #expect(simplified.localizedCaseInsensitiveContains("Simplified"))
        #expect(traditional.localizedCaseInsensitiveContains("Traditional"))
    }

    @MainActor
    @Test
    func displayLanguageNamePreservesBrazilianPortugueseRegionAndFallsBackToLocale() throws {
        let enLocale = Locale(identifier: "en_US")
        let ptBR = try #require(
            GeneralSettingView.displayLanguageName(preferredLocalizations: ["pt-BR"], locale: enLocale)
        )
        let ptGeneric = try #require(
            GeneralSettingView.displayLanguageName(preferredLocalizations: ["pt"], locale: enLocale)
        )
        let fallback = try #require(
            GeneralSettingView.displayLanguageName(preferredLocalizations: [], locale: enLocale)
        )

        #expect(!ptBR.isEmpty)
        #expect(ptBR != ptGeneric)
        #expect(ptBR.localizedCaseInsensitiveContains("Brazil"))
        #expect(!fallback.isEmpty)
    }

    // MARK: - B1 & T5 Source Invariants

    @Test
    func cookieRowIsolatesLTRAndSettingsRowsAdaptivelyStackInSource() throws {
        let sourcesRoot = try packageSourcesDirectory()

        let accountSetting = try String(
            contentsOf: sourcesRoot.appending(path: "SettingFeature/AccountSetting/AccountSettingView.swift"),
            encoding: .utf8
        )
        let cookieRowRange = try #require(accountSetting.range(of: "private struct CookieRow"))
        let cookieRowSection = String(accountSetting[cookieRowRange.lowerBound...])
        let ltrPins = cookieRowSection.components(separatedBy: ".environment(\\.layoutDirection, .leftToRight)")
        // 3 TextField variants (macOS, iOS <= .large, iOS > .large) + keyLabel = 4 pins.
        #expect(ltrPins.count >= 5)

        let generalSetting = try String(
            contentsOf: sourcesRoot.appending(path: "SettingFeature/GeneralSetting/GeneralSettingView.swift"),
            encoding: .utf8
        )
        let adaptiveStackMatches = generalSetting.components(separatedBy: "AdaptiveStack(hSpaceBetween: true)")
        #expect(adaptiveStackMatches.count >= 3)

        let ehSections3 = try String(
            contentsOf: sourcesRoot.appending(path: "SettingFeature/EhSetting/EhSettingView+Sections3.swift"),
            encoding: .utf8
        )
        #expect(ehSections3.contains("languageColumnWidthRatio"))
        #expect(ehSections3.contains(".fixedSize(horizontal: false, vertical: true)"))

        let readingSetting = try String(
            contentsOf: sourcesRoot.appending(path: "ReadingSettingFeature/ReadingSettingView.swift"),
            encoding: .utf8
        )
        #expect(readingSetting.contains("minWidth: 356"))
        #expect(readingSetting.contains(".fixedSize(horizontal: false, vertical: true)"))
    }

    private func packageSourcesDirectory(filePath: String = #filePath) throws -> URL {
        let packageRoot = URL(filePath: filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return packageRoot.appending(path: "Sources")
    }
}
