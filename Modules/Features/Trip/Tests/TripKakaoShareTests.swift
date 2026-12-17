//
//  TripKakaoShareTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("카카오톡 공유 동작")
@MainActor
struct TripKakaoShareTests {
    private let message = TripShareMessage(text: "본문", buttonTitle: "버튼", link: "travelplanner://invite/K7Q2MX")

    @Test
    func share_메시지_공유기에넘김() async {
        let sharer = SpyKakaoSharer()
        let share = TripKakaoShare(sharer: sharer)

        await share.share(message)

        #expect(sharer.shared == [message])
    }

    @Test
    func share_성공_안내없음() async {
        let share = TripKakaoShare(sharer: SpyKakaoSharer())

        await share.share(message)

        #expect(share.failureMessage == nil)
        #expect(share.failureCount == 0)
    }

    @Test
    func share_실패_안내문구() async {
        let share = TripKakaoShare(sharer: SpyKakaoSharer(error: .failed))

        await share.share(message)

        #expect(share.failureMessage == "카카오톡으로 공유하지 못했어요. 링크 복사를 이용해 주세요.")
    }

    /// 같은 문구로 다시 실패해도 토스트·음성 안내가 다시 나야 한다.
    @Test
    func share_두번실패_실패횟수가두번오름() async {
        let share = TripKakaoShare(sharer: SpyKakaoSharer(error: .failed))

        await share.share(message)
        await share.share(message)

        #expect(share.failureCount == 2)
    }

    @Test
    func share_실패뒤성공_안내문구지움() async {
        let sharer = SpyKakaoSharer(error: .failed)
        let share = TripKakaoShare(sharer: sharer)
        await share.share(message)
        sharer.error = nil

        await share.share(message)

        #expect(share.failureMessage == nil)
    }

    @Test
    func share_SDK없음_준비중안내() async {
        let share = TripKakaoShare(sharer: UnavailableTripKakaoSharer())

        await share.share(message)

        #expect(share.failureMessage == "카카오톡 공유를 준비 중이에요. 링크 복사를 이용해 주세요.")
    }

    @Test
    func share_링크복사없는화면_SDK없음_링크복사를권하지않음() async {
        let share = TripKakaoShare(sharer: UnavailableTripKakaoSharer(), offersLinkCopy: false)

        await share.share(message)

        #expect(share.failureMessage == "카카오톡 공유를 준비 중이에요. 여행 상세의 동행자 초대에서 다시 시도해 주세요.")
    }

    @Test
    func share_링크복사없는화면_실패_다시시도안내() async {
        let share = TripKakaoShare(sharer: SpyKakaoSharer(error: .failed), offersLinkCopy: false)

        await share.share(message)

        #expect(share.failureMessage == "카카오톡으로 공유하지 못했어요. 잠시 후 다시 시도해 주세요.")
    }

    @Test
    func share_끝나면_다시누를수있음() async {
        let share = TripKakaoShare(sharer: SpyKakaoSharer(error: .failed))

        await share.share(message)

        #expect(!share.isSharing)
    }
}
