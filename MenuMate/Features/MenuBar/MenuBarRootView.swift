import SwiftUI
import Combine

struct MenuBarRootView: View {
    @StateObject private var clipboardVM = ClipboardViewModel()
    @State private var showUpdate: UpdateChecker.Result?
    @State private var updateSub: AnyCancellable?
    @State private var showNetwork: Bool = true
    @State private var showClipboard: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            if let result = showUpdate {
                UpdateBanner(result: result, onDismiss: dismissUpdate)
                Divider()
            }
            DisclosureGroup(isExpanded: $showNetwork) {
                NetworkDetailView()
            } label: {
                Text("网速详情").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)

            Divider().padding(.vertical, 4)

            DisclosureGroup(isExpanded: $showClipboard) {
                ClipboardListView(vm: clipboardVM, showSearch: true, onPick: nil)
                    .frame(height: 360)
            } label: {
                Text("剪贴板历史").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 4)
        }
        .frame(width: 360)
        .onAppear {
            updateSub = UpdateChecker.shared.resultPublisher
                .receive(on: DispatchQueue.main)
                .sink { result in
                    if let r = result, r.hasUpdate {
                        showUpdate = r
                    } else {
                        showUpdate = nil
                    }
                }
        }
        .onDisappear { updateSub?.cancel() }
    }

    private func dismissUpdate() {
        if let tag = showUpdate?.latestTag {
            Defaults_setDismissedTag(tag)
        }
        showUpdate = nil
    }
}

import Defaults
private func Defaults_setDismissedTag(_ tag: String) {
    Defaults[.dismissedUpdateTag] = tag
}
