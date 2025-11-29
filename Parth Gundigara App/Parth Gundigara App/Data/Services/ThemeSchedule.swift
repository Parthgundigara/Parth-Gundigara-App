//
//  ThemeSchedule.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import Foundation

/// Model representing a night mode schedule
struct ThemeSchedule: Codable, Equatable {
    /// Start time for night mode (e.g., 22:00)
    let startTime: Date
    /// End time for night mode (e.g., 07:00)
    let endTime: Date
    /// Whether the schedule is enabled
    let isEnabled: Bool

    /// Initialize with time components
    init(startHour: Int, startMinute: Int, endHour: Int, endMinute: Int, isEnabled: Bool = true) {
        let calendar = Calendar.current

        // Create start time
        var startComponents = DateComponents()
        startComponents.hour = startHour
        startComponents.minute = startMinute
        self.startTime = calendar.date(from: startComponents) ?? Date()

        // Create end time
        var endComponents = DateComponents()
        endComponents.hour = endHour
        endComponents.minute = endMinute
        self.endTime = calendar.date(from: endComponents) ?? Date()

        self.isEnabled = isEnabled
    }

    /// Initialize with Date objects
    init(startTime: Date, endTime: Date, isEnabled: Bool = true) {
        self.startTime = startTime
        self.endTime = endTime
        self.isEnabled = isEnabled
    }

    /// Check if current time is within the night mode schedule
    func isCurrentTimeInSchedule() -> Bool {
        guard isEnabled else { return false }

        let calendar = Calendar.current
        let now = Date()
        let currentTime = calendar.dateComponents([.hour, .minute], from: now)

        let startComponents = calendar.dateComponents([.hour, .minute], from: startTime)
        let endComponents = calendar.dateComponents([.hour, .minute], from: endTime)

        let currentMinutes = (currentTime.hour ?? 0) * 60 + (currentTime.minute ?? 0)
        let startMinutes = (startComponents.hour ?? 0) * 60 + (startComponents.minute ?? 0)
        let endMinutes = (endComponents.hour ?? 0) * 60 + (endComponents.minute ?? 0)

        if startMinutes <= endMinutes {
            // Same day schedule (e.g., 22:00 to 06:00)
            return currentMinutes >= startMinutes && currentMinutes <= endMinutes
        } else {
            // Overnight schedule (e.g., 22:00 to 06:00 next day)
            return currentMinutes >= startMinutes || currentMinutes <= endMinutes
        }
    }

    /// Get a human-readable description of the schedule
    var description: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none

        let start = formatter.string(from: startTime)
        let end = formatter.string(from: endTime)

        return "\(start) - \(end)"
    }
}

// MARK: - Default Schedules
extension ThemeSchedule {
    /// Default evening schedule (10:00 PM to 6:00 AM)
    static let defaultEveningSchedule = ThemeSchedule(
        startHour: 18, startMinute: 0,
        endHour: 8, endMinute: 0,
        isEnabled: false
    )

    /// Alternative schedule for early risers (11:00 PM to 5:00 AM)
    static let earlySchedule = ThemeSchedule(
        startHour: 23, startMinute: 0,
        endHour: 5, endMinute: 0,
        isEnabled: false
    )

    /// Alternative schedule for night owls (1:00 AM to 7:00 AM)
    static let lateSchedule = ThemeSchedule(
        startHour: 1, startMinute: 0,
        endHour: 7, endMinute: 0,
        isEnabled: false
    )
}
