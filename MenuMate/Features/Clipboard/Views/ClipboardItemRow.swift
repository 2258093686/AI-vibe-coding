import SwiftUI
import AppKit

struct ClipboardItemRow: View {
    let item: ClipboardItem
    let index: Int   // 1-based 显示在前缀
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            // 序号
            Text(index <= 9 ? "\(index)" : " ")
                .frame(width: 14, alignment: .center)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.secondary)

            // 类型 icon
            iconView
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(displayTitle)
                    .lineLimit(2)
                    .font(.system(size: 12))
                if let app = item.sourceAppName {
                    Text(app).font(.caption2).foregroundStyle(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                if item.isPinned {
                    Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption2)
                }
                Text(RelativeDate.string(from: item.lastCopiedAt))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
        )
    }

    private var displayTitle: String {
        switch item.type {
        case .text, .richText:
            return item.previewText ?? ""
        case .image:
            return "[图片] \(ByteFormatter.total(bytes: item.byteSize, unit: .autoBytes))"
        case .file:
            return item.fileName ?? (item.filePath ?? "[文件]")
        }
    }

    @ViewBuilder
    private var iconView: some View {
        switch item.type {
        case .text, .richText:
            Image(systemName: "doc.text")
                .resizable().scaledToFit().padding(4)
                .background(Color.gray.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 4))
        case .image:
            if let blob = item.thumbnailBlob, let img = NSImage(data: blob) {
                Image(nsImage: img)
                    .resizable().scaledToFill()
                    .frame(width: 28, height: 28)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                Image(systemName: "photo")
                    .resizable().scaledToFit().padding(4)
                    .background(Color.gray.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        case .file:
            Image(systemName: "doc")
                .resizable().scaledToFit().padding(4)
                .background(Color.gray.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
    }
}
