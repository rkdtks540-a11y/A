import SwiftUI

struct ContentView: View {
    @StateObject private var manager = BlockerManager()
    @Environment(\.scenePhase) private var scenePhase

    @State private var allowList: [String] = SharedSettings.allowList
    @State private var newDomain = ""
    @State private var inputError: String?

    var body: some View {
        NavigationStack {
            List {
                statusSection
                if !manager.allEnabled { setupSection }
                allowListSection
                actionSection
            }
            .navigationTitle("광고 차단")
            .onAppear { manager.refreshStates() }
            .onChange(of: scenePhase) { phase in
                if phase == .active { manager.refreshStates() }
            }
        }
    }

    // MARK: - 상태

    private var statusSection: some View {
        Section {
            ForEach(BlockerManager.blockers) { blocker in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: manager.enabled[blocker.id] == true ? "checkmark.shield.fill" : "shield.slash")
                        .font(.title2)
                        .foregroundStyle(manager.enabled[blocker.id] == true ? .green : .secondary)
                        .frame(width: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(blocker.title).font(.headline)
                        Text(blocker.detail).font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(manager.enabled[blocker.id] == true ? "켜짐" : "꺼짐")
                        .font(.subheadline.bold())
                        .foregroundStyle(manager.enabled[blocker.id] == true ? .green : .orange)
                }
                .padding(.vertical, 4)
            }
        } header: {
            Text("차단 상태")
        }
    }

    // MARK: - 켜는 방법

    private var setupSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label("설정 앱을 엽니다", systemImage: "1.circle")
                Label("앱 → Safari → 확장 프로그램", systemImage: "2.circle")
                Label("‘팝업 차단’, ‘광고 차단’, ‘유해 사이트 차단’을 모두 켭니다", systemImage: "3.circle")
                Label("이 앱으로 돌아오면 상태가 자동으로 바뀝니다", systemImage: "4.circle")
                Text("iOS 17 이하는 설정 → Safari → 확장 프로그램(또는 ‘콘텐츠 차단기’)")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        } header: {
            Text("Safari에서 켜기")
        }
    }

    // MARK: - 허용 목록

    private var allowListSection: some View {
        Section {
            HStack {
                TextField("예: example.com", text: $newDomain)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .onSubmit(addDomain)
                Button("추가", action: addDomain)
                    .disabled(newDomain.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if let inputError {
                Text(inputError).font(.footnote).foregroundStyle(.red)
            }
            ForEach(allowList, id: \.self) { domain in
                Text(domain)
            }
            .onDelete { offsets in
                allowList.remove(atOffsets: offsets)
                saveAllowList()
            }
        } header: {
            Text("차단하지 않을 사이트")
        } footer: {
            Text("광고 차단 때문에 사이트가 제대로 안 될 때 추가하세요. 하위 도메인도 함께 허용됩니다. 유해 사이트 차단은 계속 적용돼요.")
        }
    }

    private func addDomain() {
        guard let domain = SharedSettings.normalize(newDomain) else {
            inputError = "올바른 사이트 주소가 아니에요. (영문 도메인만 가능)"
            return
        }
        inputError = nil
        newDomain = ""
        if !allowList.contains(domain) {
            allowList.append(domain)
            allowList.sort()
            saveAllowList()
        }
    }

    private func saveAllowList() {
        SharedSettings.allowList = allowList
        Task { await manager.reload(onlyAllowListUsers: true) }
    }

    // MARK: - 새로고침

    private var actionSection: some View {
        Section {
            Button {
                Task { await manager.reload() }
            } label: {
                HStack {
                    Text("차단 규칙 다시 적용")
                    Spacer()
                    if manager.reloading { ProgressView() }
                }
            }
            .disabled(manager.reloading)
            if let message = manager.lastMessage {
                Text(message).font(.footnote).foregroundStyle(.secondary)
            }
        } footer: {
            Text("처음 켤 때는 규칙이 많아 Safari가 적용하는 데 몇십 초 걸릴 수 있어요.")
        }
    }
}
