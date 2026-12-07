@testable import AppModels
import Foundation
import Testing

struct GreetingContentTests {
    @Test
    func twoRewardsJoinWithAnd() {
        let greeting = Greeting(gainedEXP: 10, gainedCredits: 500)

        #expect(greeting.gainContent == "You gain 10 EXP and 500 Credits!")
    }

    @Test
    func manyRewardsJoinTheLastWithAnd() {
        let greeting = Greeting(gainedEXP: 10, gainedCredits: 500, gainedGP: 200, gainedHath: 1)

        #expect(greeting.gainContent == "You gain 10 EXP, 500 Credits, 200 GP and 1 Hath!")
    }

    @Test
    func aSingleRewardStandsAlone() {
        let greeting = Greeting(gainedHath: 1)

        #expect(greeting.gainContent == "You gain 1 Hath!")
    }

    @Test
    func noRewardsHaveNoContent() {
        #expect(Greeting().gainContent == nil)
    }

    @Test(arguments: [
        ("en", "You gain 10 EXP!"),
        ("de", "Du erhältst 10 EXP!"),
        ("ja", "10 EXPを手に入れた！"),
        ("ko", "10 EXP 획득!"),
        ("zh-Hans", "你获得了 10 EXP！"),
        ("zh-Hant", "你獲得了 10 EXP！")
    ])
    func theSentenceIsOneFormatPerLanguageAroundTheRewardList(language: String, sentence: String) {
        var resource = LocalizedStringResource.greetingGainContent("10 EXP")
        resource.locale = Locale(identifier: language)

        #expect(String(localized: resource) == sentence)
    }
}
