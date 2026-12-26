//
//  ForceUpdateView.swift
//  Login
//

import DesignSystem
import Foundation
import SwiftUI

/// 쓸 수 있는 최소 빌드보다 낮은 앱을 켰을 때 앱 전체를 대신하는 화면. 닫을 수 없고 앱스토어로만 보낸다.
///
/// 시안을 받지 못해 공통 완료·오류 틀(`AppCompletionLayout`)로 그렸고 문구와 그림도 임시다. 시안이 오면 맞춘다.
/// 언제 띄울지는 App 이 정한다.
public struct ForceUpdateView: View {
    /// - Parameter appStoreURL: 앱스토어의 앱 페이지. App 이 정한다.
    public init(appStoreURL: URL) {
        self.appStoreURL = appStoreURL
    }

    private let appStoreURL: URL

    @Environment(\.openURL) private var openURL

    public var body: some View {
        AppCompletionLayout(
            title: String(localized: "업데이트가 필요해요", bundle: .module),
            subtitle: String(localized: "지금 버전은 더 이상 쓸 수 없어요.\n새 버전으로 업데이트해 주세요.", bundle: .module),
            onClose: nil
        ) {
            AppIllustrationImage(.traveler)
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
        } actions: {
            Button(String(localized: "업데이트하기", bundle: .module)) { openURL(appStoreURL) }
                .buttonStyle(.appPrimary(size: .large))
        }
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 150
        static let illustrationHeight: CGFloat = 141
    }
}

#Preview {
    ForceUpdateView(appStoreURL: URL(filePath: "/"))
        .theme(.standard)
}
