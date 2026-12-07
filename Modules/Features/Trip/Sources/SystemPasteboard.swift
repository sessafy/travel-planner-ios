//
//  SystemPasteboard.swift
//  Trip
//

import UIKit

/// `UIPasteboard.general` 에 쓰는 기본 클립보드.
struct SystemPasteboard: TripPasteboard {
    func copy(_ text: String) {
        UIPasteboard.general.string = text
    }
}
