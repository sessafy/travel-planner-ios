//
//  ServiceTermsViewModelTests.swift
//  LoginTests
//

import Domain
import DomainTesting
import Foundation
@testable import Login
import Testing

@MainActor
@Suite("서비스 이용약관 시트")
struct ServiceTermsViewModelTests {
    @Test
    func load_서비스약관있음_제목과주소() async throws {
        let viewModel = ServiceTermsViewModel(termsRepository: StubTermsRepository())
        let service = try #require(Terms.samples.first { $0.kind == .service })
        let url = try #require(service.contentURL)

        await viewModel.load()

        #expect(viewModel.phase == .loaded(title: service.title, url: url))
    }

    @Test
    func load_목록실패_실패() async {
        let viewModel = ServiceTermsViewModel(termsRepository: StubTermsRepository(fetchTermsResult: .failure(.unavailable)))

        await viewModel.load()

        #expect(viewModel.phase == .failed)
    }

    /// 서비스 이용약관이 없으면 볼 내용이 없으니 실패로 본다.
    @Test
    func load_서비스약관없음_실패() async {
        let others = Terms.samples.filter { $0.kind != .service }
        let viewModel = ServiceTermsViewModel(termsRepository: StubTermsRepository(fetchTermsResult: .success(others)))

        await viewModel.load()

        #expect(viewModel.phase == .failed)
    }

    @Test
    func load_본문주소없음_실패() async {
        let service = Terms(id: 1, kind: .service, title: "서비스 이용약관", version: 1, isRequired: true, contentURL: nil)
        let viewModel = ServiceTermsViewModel(termsRepository: StubTermsRepository(fetchTermsResult: .success([service])))

        await viewModel.load()

        #expect(viewModel.phase == .failed)
    }
}
