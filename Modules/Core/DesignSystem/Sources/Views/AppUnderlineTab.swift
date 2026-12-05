//
//  AppUnderlineTab.swift
//  DesignSystem
//

/// `AppUnderlineTabs`의 탭 하나.
public struct AppUnderlineTab<Value: Hashable>: Identifiable {
    public init(value: Value, title: String) {
        self.value = value
        self.title = title
    }

    public let value: Value
    public let title: String

    public var id: Value {
        value
    }
}
