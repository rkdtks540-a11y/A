import Foundation

/// 앱과 차단 확장들이 함께 쓰는 설정 (App Group 공유 저장소).
enum SharedSettings {
    private static let allowListKey = "allowList"

    static var appGroupID: String? {
        Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String
    }

    private static var defaults: UserDefaults? {
        guard let id = appGroupID, !id.isEmpty else { return nil }
        return UserDefaults(suiteName: id)
    }

    /// 광고·팝업 차단을 하지 않을 사이트(도메인) 목록.
    static var allowList: [String] {
        get { defaults?.stringArray(forKey: allowListKey) ?? [] }
        set { defaults?.set(Array(Set(newValue)).sorted(), forKey: allowListKey) }
    }

    /// "https://m.Example.com/path" → "example.com" 처럼 정리. 올바르지 않으면 nil.
    static func normalize(_ input: String) -> String? {
        var s = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !s.contains("://") { s = "https://" + s }
        guard var host = URLComponents(string: s)?.host, !host.isEmpty else { return nil }
        if host.hasPrefix("www.") { host.removeFirst(4) }
        if host.hasPrefix("m.") { host.removeFirst(2) }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789.-")
        guard host.contains("."),
              host.unicodeScalars.allSatisfy({ allowed.contains($0) }),
              !host.hasPrefix("."), !host.hasSuffix(".") else { return nil }
        return host
    }

    /// 허용 목록을 Safari 규칙 JSON 조각(대괄호 없이 객체 하나)으로 만든다. 목록이 비면 nil.
    static func allowListRuleJSON() -> String? {
        let domains = allowList.compactMap(normalize)
        guard !domains.isEmpty else { return nil }
        let rule: [String: Any] = [
            "trigger": ["url-filter": ".*", "if-domain": domains.map { "*" + $0 }],
            "action": ["type": "ignore-previous-rules"],
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: rule) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
