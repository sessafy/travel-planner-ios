//
//  FontRegistrar.swift
//  DesignSystem
//

import CoreText
import Foundation

/// DesignSystem 번들에 든 폰트를 프로세스에 등록한다.
///
/// `UIAppFonts`는 메인 번들의 폰트만 읽으므로 모듈 번들의 폰트는 CoreText로 직접 등록해야 한다.
/// 등록하지 않으면 `Font.custom`이 경고 없이 시스템 폰트로 대체된다.
/// 앱 시작, 각 데모 앱 진입점, 스냅샷 테스트 준비에서 한 번씩 부른다. 여러 번 불러도 안전하다.
public enum FontRegistrar {
    /// 번들 폰트의 PostScript 이름.
    ///
    /// 문자열 상수라 격리가 필요 없다. 모듈 기본 격리(MainActor)를 풀어 두어야 테스트 인자처럼
    /// nonisolated 문맥에서도 읽을 수 있다.
    public enum PostScriptName {
        public nonisolated static let regular = "NotoSansKR-Regular"
        public nonisolated static let bold = "NotoSansKR-Bold"
    }

    public enum RegistrationError: Error, Equatable {
        /// 번들에서 폰트 파일을 찾지 못했다. 리소스 설정이나 파일 이름을 확인한다.
        case fontFileNotFound(String)
        /// CoreText가 등록을 거부했다.
        case registrationFailed(fileName: String, code: Int)
    }

    private static let fileNames = [PostScriptName.regular, PostScriptName.bold]
    private static let fileExtension = "otf"

    /// 번들 폰트를 모두 등록한다.
    ///
    /// - Throws: 처음 실패한 파일의 `RegistrationError`.
    public static func registerBundledFonts() throws {
        try registerFonts(named: fileNames, in: Bundle.module)
    }

    static func registerFonts(named names: [String], in bundle: Bundle) throws {
        for name in names {
            guard let url = bundle.url(forResource: name, withExtension: fileExtension) else {
                throw RegistrationError.fontFileNotFound(name)
            }
            try register(url: url, fileName: name)
        }
    }

    private static func register(url: URL, fileName: String) throws {
        var unmanagedError: Unmanaged<CFError>?
        guard !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &unmanagedError) else { return }

        let error = unmanagedError?.takeRetainedValue()
        let code = error.map(CFErrorGetCode) ?? 0
        // 이미 등록된 폰트는 다시 등록할 필요가 없으므로 성공으로 본다. 앱과 테스트가 각각 부를 수 있다.
        if code == CTFontManagerError.alreadyRegistered.rawValue {
            return
        }
        throw RegistrationError.registrationFailed(fileName: fileName, code: code)
    }
}
