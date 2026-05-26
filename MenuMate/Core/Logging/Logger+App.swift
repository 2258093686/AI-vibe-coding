import Foundation
import os

public extension Logger {
    private static let subsystem = "io.github.2258093686.MenuMate"

    static let app       = Logger(subsystem: subsystem, category: "app")
    static let clipboard = Logger(subsystem: subsystem, category: "clipboard")
    static let network   = Logger(subsystem: subsystem, category: "network")
    static let db        = Logger(subsystem: subsystem, category: "db")
}
