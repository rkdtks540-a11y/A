import Foundation
import SafariServices

/// 차단 확장 세 개의 상태 확인과 규칙 새로고침.
@MainActor
final class BlockerManager: ObservableObject {

    struct Blocker: Identifiable {
        let suffix: String
        let title: String
        let detail: String
        let usesAllowList: Bool
        var id: String { suffix }
        var identifier: String { (Bundle.main.bundleIdentifier ?? "") + "." + suffix }
    }

    static let blockers: [Blocker] = [
        Blocker(suffix: "PopupBlocker", title: "팝업 차단",
                detail: "다른 사이트로 뜨는 팝업 창, 팝언더 광고, 광고 자리 숨김", usesAllowList: true),
        Blocker(suffix: "AdBlocker", title: "광고 차단",
                detail: "광고·추적기 도메인 약 9만 개", usesAllowList: true),
        Blocker(suffix: "ThreatBlocker", title: "유해 사이트 차단",
                detail: "악성코드·피싱·사기 도메인 약 12만 개 (허용 목록과 무관하게 항상 동작)", usesAllowList: false),
    ]

    @Published var enabled: [String: Bool] = [:]
    @Published var reloading = false
    @Published var lastMessage: String?

    var allEnabled: Bool {
        Self.blockers.allSatisfy { enabled[$0.id] == true }
    }

    func refreshStates() {
        for blocker in Self.blockers {
            SFContentBlockerManager.getStateOfContentBlocker(withIdentifier: blocker.identifier) { state, _ in
                Task { @MainActor in
                    self.enabled[blocker.id] = state?.isEnabled ?? false
                }
            }
        }
    }

    /// onlyAllowListUsers: 허용 목록이 바뀌었을 때는 그 목록을 쓰는 확장만 다시 불러온다.
    func reload(onlyAllowListUsers: Bool = false) async {
        reloading = true
        defer { reloading = false }
        var failures: [String] = []
        for blocker in Self.blockers where !onlyAllowListUsers || blocker.usesAllowList {
            if enabled[blocker.id] == false { continue } // 꺼진 확장은 Safari가 거부함
            do {
                try await SFContentBlockerManager.reloadContentBlocker(withIdentifier: blocker.identifier)
            } catch {
                failures.append("\(blocker.title): \(error.localizedDescription)")
            }
        }
        lastMessage = failures.isEmpty ? "규칙을 적용했어요." : "일부 실패\n" + failures.joined(separator: "\n")
        refreshStates()
    }
}
