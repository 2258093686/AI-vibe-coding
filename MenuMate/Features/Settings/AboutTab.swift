import SwiftUI

struct AboutTab: View {
    @State private var checkResult: String?

    var body: some View {
        Form {
            HStack {
                Image(systemName: "speedometer").font(.system(size: 48)).foregroundStyle(.blue)
                VStack(alignment: .leading) {
                    Text("MenuMate").font(.title2).bold()
                    Text("版本 \(currentVersion())").font(.caption).foregroundStyle(.secondary)
                    Text("MIT License").font(.caption2).foregroundStyle(.tertiary)
                }
            }

            Section {
                Button("检查更新") {
                    Task { await checkUpdate() }
                }
                if let r = checkResult {
                    Text(r).font(.caption).foregroundStyle(.secondary)
                }
                Link("GitHub Releases",
                     destination: URL(string: "https://github.com/2258093686/AI-vibe-coding/releases")!)
            }
        }
        .formStyle(.grouped)
    }

    private func currentVersion() -> String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "dev"
    }

    private func checkUpdate() async {
        do {
            let r = try await UpdateChecker.shared.checkNow()
            await MainActor.run {
                checkResult = r.hasUpdate ? "发现新版本：\(r.latestTag)" : "已是最新版本"
            }
        } catch {
            await MainActor.run { checkResult = "检查失败" }
        }
    }
}
