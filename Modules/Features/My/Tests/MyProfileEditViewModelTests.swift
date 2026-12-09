//
//  MyProfileEditViewModelTests.swift
//  MyTests
//

import Domain
import DomainTesting
@testable import My
import Testing

/// 스파이를 멈춰 두고 `while await spy.held…Count == 0` 로 기다리는 테스트가 있다.
/// 조건이 끝내 충족되지 않으면 멈추지 않고 실패하도록 시간 제한을 둔다.
@MainActor
@Suite("프로필 변경 ViewModel", .timeLimit(.minutes(1)))
struct MyProfileEditViewModelTests {
    @Test
    func load_success_fillsNicknameAndAvatar() async {
        let repository = SpyMemberRepository(fetchMeResult: .success(Fixture.member))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}

        await viewModel.load()

        #expect(viewModel.phase == .loaded)
        #expect(viewModel.nickname == Fixture.member.nickname)
        #expect(viewModel.avatar == .character(.cap))
    }

    @Test
    func load_failure_isFailed() async {
        let repository = SpyMemberRepository(fetchMeResult: .failure(.unavailable))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}

        await viewModel.load()

        #expect(viewModel.phase == .failed)
        #expect(!viewModel.canSave)
    }

    /// 불러오기 중 화면이 사라져 `.task` 가 취소된다. "다시 시도" 상태로 바꾸지 않는다.
    @Test
    func load_cancelled_staysLoading() async {
        let repository = SpyMemberRepository(fetchMeResult: .failure(.unavailable))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}

        await repository.holdFetchMe()
        let loading = Task { await viewModel.load() }
        while await repository.heldFetchMeCount == 0 {
            await Task.yield()
        }
        loading.cancel()
        await repository.releaseFetchMe()
        await loading.value

        #expect(viewModel.phase == .loading)
    }

    @Test
    func canSave_invalidNickname_isFalse() async {
        let repository = SpyMemberRepository(fetchMeResult: .success(Fixture.member))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}
        await viewModel.load()

        viewModel.nickname = Fixture.invalidNickname

        #expect(!viewModel.canSave)
    }

    @Test
    func save_success_sendsNFCNicknameAndProfile_andCallsOnSaved() async {
        let repository = SpyMemberRepository(fetchMeResult: .success(Fixture.member))
        var savedCount = 0
        let viewModel = MyProfileEditViewModel(memberRepository: repository) { savedCount += 1 }
        await viewModel.load()

        viewModel.nickname = Fixture.decomposedNickname
        viewModel.avatar = .color(.green)
        await viewModel.save()

        let expected = SpyMemberRepository.ProfileUpdate(
            nickname: Fixture.precomposedNickname,
            profile: MemberProfile(color: "GREEN", character: nil)
        )
        #expect(await repository.profileUpdates == [expected])
        #expect(await repository.profileUpdates.first?.nickname.unicodeScalars.count == Fixture.precomposedScalarCount)
        #expect(savedCount == 1)
        #expect(!viewModel.isSaving)
    }

    /// 대응표에 없는 서버 값(MINT)이어도 아바타를 바꾸지 않으면 그대로 보낸다.
    @Test
    func save_avatarUnchanged_sendsCurrentProfileAsIs() async {
        let repository = SpyMemberRepository(fetchMeResult: .success(.sample))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}
        await viewModel.load()

        viewModel.nickname = Fixture.precomposedNickname
        await viewModel.save()

        #expect(await repository.profileUpdates.first?.profile == Member.sample.profile)
    }

    @Test
    func load_afterLoadedAndEdited_keepsInput() async {
        let repository = SpyMemberRepository(fetchMeResult: .success(Fixture.member))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}
        await viewModel.load()

        viewModel.nickname = Fixture.precomposedNickname
        viewModel.avatar = .color(.orange)
        await viewModel.load()

        #expect(viewModel.nickname == Fixture.precomposedNickname)
        #expect(viewModel.avatar == .color(.orange))
        #expect(await repository.fetchMeCount == 1)
    }

    /// 첫 저장을 저장소에서 멈춰 둔 채 두 번째 저장을 한다.
    @Test
    func save_whileSaving_isIgnored() async {
        let repository = SpyMemberRepository(fetchMeResult: .success(Fixture.member))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}
        await viewModel.load()

        await repository.hold()
        let first = Task { await viewModel.save() }
        while await repository.heldUpdateCount == 0 {
            await Task.yield()
        }
        #expect(viewModel.isSaving)
        await viewModel.save()
        await repository.release()
        await first.value

        #expect(await repository.profileUpdates.count == 1)
    }

    @Test
    func save_characterAvatar_keepsCurrentColor() async {
        let repository = SpyMemberRepository(fetchMeResult: .success(Fixture.member))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}
        await viewModel.load()

        viewModel.avatar = .character(.boba)
        await viewModel.save()

        let profile = await repository.profileUpdates.first?.profile
        #expect(profile == MemberProfile(color: Fixture.member.profile.color, character: "BOBA"))
    }

    @Test
    func save_colorAvatar_sendsNilCharacter() async {
        let repository = SpyMemberRepository(fetchMeResult: .success(Fixture.member))
        let viewModel = MyProfileEditViewModel(memberRepository: repository) {}
        await viewModel.load()

        viewModel.avatar = .color(.orange)
        await viewModel.save()

        let profile = await repository.profileUpdates.first?.profile
        #expect(profile == MemberProfile(color: "ORANGE", character: nil))
    }

    @Test
    func save_duplicateNickname_marksNicknameDuplicate() async {
        var savedCount = 0
        let viewModel = await Fixture.loadedViewModel(updateResult: .failure(.duplicateNickname)) { savedCount += 1 }

        await viewModel.save()

        #expect(viewModel.isNicknameDuplicate)
        #expect(viewModel.failure == nil)
        #expect(savedCount == 0)
    }

    @Test
    func editingNickname_clearsDuplicateMark() async {
        let viewModel = await Fixture.loadedViewModel(updateResult: .failure(.duplicateNickname)) {}
        await viewModel.save()

        viewModel.nickname = Fixture.precomposedNickname

        #expect(!viewModel.isNicknameDuplicate)
    }

    @Test
    func save_invalidProfile_setsInvalidProfileFailure() async {
        var savedCount = 0
        let viewModel = await Fixture.loadedViewModel(updateResult: .failure(.invalidProfile)) { savedCount += 1 }

        await viewModel.save()

        #expect(viewModel.failure == .invalidProfile)
        #expect(savedCount == 0)
    }

    @Test
    func save_unavailable_setsRetryableFailure() async {
        var savedCount = 0
        let viewModel = await Fixture.loadedViewModel(updateResult: .failure(.unavailable)) { savedCount += 1 }

        await viewModel.save()

        #expect(viewModel.failure == .retryable)
        #expect(!viewModel.isNicknameDuplicate)
        #expect(savedCount == 0)
        #expect(!viewModel.isSaving)
    }
}

private enum Fixture {
    static let member = Member(
        id: Member.sample.id,
        nickname: Member.sample.nickname,
        profile: MemberProfile(color: "BLUE", character: "CAP"),
        provider: .kakao,
        isMarketingAgreed: false
    )

    /// 규칙 위반(1자).
    static let invalidNickname = "가"
    /// "한글" 을 첫가끝 자모(NFD)로 쓴 값. 자모 6개다.
    static let decomposedNickname = "\u{1112}\u{1161}\u{11AB}\u{1100}\u{1173}\u{11AF}"
    static let precomposedNickname = "한글"
    static let precomposedScalarCount = 2

    @MainActor
    static func loadedViewModel(
        updateResult: Result<Member, MemberError>,
        onSaved: @escaping () -> Void
    ) async -> MyProfileEditViewModel {
        let repository = SpyMemberRepository(fetchMeResult: .success(member), updateProfileResult: updateResult)
        let viewModel = MyProfileEditViewModel(memberRepository: repository, onSaved: onSaved)
        await viewModel.load()
        return viewModel
    }
}
