//
//  WidgetLogger.swift
//  LoveNote
//
//  Centralized logging for widget operations using OSLog
//

import Foundation
import OSLog

/// Centralized logging for widget operations
struct WidgetLogger {
    static let subsystem = "com.zack.lovebird"
    static let category = "widget"

    static let logger = Logger(subsystem: subsystem, category: category)

    static func logFileWrite(fileName: String, size: Int) {
        logger.info("Widget: Writing file '\(fileName)' (\(size) bytes)")
    }

    static func logFileSync(fileName: String) {
        logger.info("Widget: Syncing file '\(fileName)' to disk")
    }

    static func logWidgetRefresh() {
        logger.info("Widget: Requesting timeline reload")
    }

    static func logTimelineEntry(hasDoodle: Bool, senderName: String) {
        logger.info("Widget: Timeline entry loaded - hasDoodle: \(hasDoodle), sender: \(senderName)")
    }

    static func logError(_ message: String) {
        logger.error("Widget Error: \(message)")
    }
}
