import Foundation

/// Safari가 차단 규칙을 요청하면 번들에 든 JSON을 넘겨준다.
/// Info.plist의 RulesFile 로 파일 이름을, ApplyAllowList 로 허용 목록 적용 여부를 정한다.
final class ContentBlockerRequestHandler: NSObject, NSExtensionRequestHandling {

    func beginRequest(with context: NSExtensionContext) {
        let info = Bundle.main.infoDictionary ?? [:]
        let name = info["RulesFile"] as? String ?? "rules"
        let applyAllowList = info["ApplyAllowList"] as? Bool ?? false

        guard let bundled = Bundle.main.url(forResource: name, withExtension: "json") else {
            context.cancelRequest(withError: NSError(domain: "ContentBlocker", code: 1))
            return
        }

        var rulesURL = bundled
        if applyAllowList, let extra = SharedSettings.allowListRuleJSON(),
           let merged = Self.append(rule: extra, to: bundled, name: name) {
            rulesURL = merged
        }

        guard let attachment = NSItemProvider(contentsOf: rulesURL) else {
            context.cancelRequest(withError: NSError(domain: "ContentBlocker", code: 2))
            return
        }
        let item = NSExtensionItem()
        item.attachments = [attachment]
        context.completeRequest(returningItems: [item], completionHandler: nil)
    }

    /// 큰 JSON을 파싱하지 않고 끝의 ']' 앞에 규칙 하나를 덧붙여 임시 파일로 쓴다 (메모리 절약).
    private static func append(rule: String, to url: URL, name: String) -> URL? {
        guard var data = try? Data(contentsOf: url) else { return nil }
        let whitespace: Set<UInt8> = [0x20, 0x0A, 0x0D, 0x09]
        while let last = data.last, whitespace.contains(last) { data.removeLast() }
        guard data.last == UInt8(ascii: "]") else { return nil }
        data.removeLast()
        while let last = data.last, whitespace.contains(last) { data.removeLast() }
        let isEmpty = data.last == UInt8(ascii: "[")
        data.append(contentsOf: Array(((isEmpty ? "" : ",") + rule + "]").utf8))

        let out = FileManager.default.temporaryDirectory.appendingPathComponent("\(name)-merged.json")
        do {
            try data.write(to: out, options: .atomic)
            return out
        } catch {
            return nil
        }
    }
}
