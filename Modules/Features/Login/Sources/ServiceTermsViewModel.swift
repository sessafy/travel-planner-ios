//
//  ServiceTermsViewModel.swift
//  Login
//

import Domain
import Foundation
import Observation

/// 서비스 이용약관 시트의 상태. 약관 목록을 불러와 서비스 이용약관(`TermsKind.service`)의 주소를 고른다.
///
/// 본문 주소는 서버가 약관 목록으로만 알려 주므로, 약관 동의 화면과 같은 목록 API 를 쓴다.
@MainActor
@Observable
public final class ServiceTermsViewModel {
    enum Phase: Equatable {
        case loading
        /// 서비스 이용약관의 제목과 본문 주소.
        case loaded(title: String, url: URL)
        case failed
    }

    public init(termsRepository: any TermsRepository) {
        self.termsRepository = termsRepository
    }

    private(set) var phase: Phase = .loading

    @ObservationIgnored private let termsRepository: any TermsRepository

    /// 목록을 다시 불러온다. 서비스 이용약관이 없거나 본문 주소가 없으면 실패로 본다(볼 내용이 없다).
    func load() async {
        phase = .loading
        do {
            let terms = try await termsRepository.fetchTerms()
            guard let service = terms.first(where: { $0.kind == .service }), let url = service.contentURL else {
                phase = .failed
                return
            }
            phase = .loaded(title: service.title, url: url)
        } catch {
            // 어떤 이유든 시트에서 할 수 있는 일은 다시 불러오기뿐이다.
            phase = .failed
        }
    }
}
