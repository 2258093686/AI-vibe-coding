import Foundation

public enum RelativeDate {
    nonisolated(unsafe) private static let formatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.unitsStyle = .short
        return f
    }()

    public static func string(from date: Date, relativeTo reference: Date = .now) -> String {
        formatter.localizedString(for: date, relativeTo: reference)
    }
}
