import SwiftUI
import GRDB

struct BlacklistEditor: View {
    @State private var entries: [String] = []
    @State private var newId: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                TextField("bundle identifier，例：com.apple.Safari", text: $newId)
                    .textFieldStyle(.roundedBorder)
                Button("添加") { add() }.disabled(newId.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if entries.isEmpty {
                Text("默认已忽略密码管理器等敏感来源")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                List {
                    ForEach(entries, id: \.self) { bid in
                        HStack {
                            Text(bid)
                            Spacer()
                            Button {
                                remove(bid)
                            } label: { Image(systemName: "trash") }
                            .buttonStyle(.borderless)
                        }
                    }
                }
                .frame(minHeight: 100)
            }
        }
        .onAppear { reload() }
    }

    private func reload() {
        entries = (try? AppDatabase.shared.writer.read { conn in
            try String.fetchAll(conn, sql: "SELECT bundle_id FROM app_blacklist ORDER BY added_at DESC")
        }) ?? []
    }

    private func add() {
        let bid = newId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !bid.isEmpty else { return }
        try? AppDatabase.shared.writer.write { conn in
            try conn.execute(
                sql: "INSERT OR IGNORE INTO app_blacklist (bundle_id, added_at) VALUES (?, ?)",
                arguments: [bid, Date()]
            )
        }
        newId = ""
        reload()
    }

    private func remove(_ bid: String) {
        try? AppDatabase.shared.writer.write { conn in
            try conn.execute(sql: "DELETE FROM app_blacklist WHERE bundle_id = ?", arguments: [bid])
        }
        reload()
    }
}
