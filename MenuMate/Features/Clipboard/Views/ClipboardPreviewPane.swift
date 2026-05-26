import SwiftUI
import AppKit

struct ClipboardPreviewPane: View {
    let item: ClipboardItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                switch item.type {
                case .text, .richText:
                    Text(item.fullText ?? item.previewText ?? "")
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)
                case .image:
                    if let rel = item.imagePath {
                        let url = AppPaths.imagesDirectory.appendingPathComponent(rel)
                        if let nsImg = NSImage(contentsOf: url) {
                            Image(nsImage: nsImg)
                                .resizable()
                                .scaledToFit()
                        } else {
                            Text("原图丢失").foregroundStyle(.secondary)
                        }
                    }
                case .file:
                    VStack(alignment: .leading) {
                        Text(item.fileName ?? "")
                        Text(item.filePath ?? "").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(8)
        }
    }
}
