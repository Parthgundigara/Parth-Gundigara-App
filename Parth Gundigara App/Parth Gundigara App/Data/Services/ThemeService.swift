//
//  ThemeService.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import Foundation
import Combine

/// Service responsible for managing theme preferences and schedules
protocol ThemeServiceProtocol {
    var isDarkModeEnabled: Bool { get }
    var themeSchedule: ThemeSchedule? { get set }
    var currentColorScheme: ColorSchemeType { get }

    func enableDarkMode()
    func disableDarkMode()
    func toggleDarkMode()
    func setThemeSchedule(_ schedule: ThemeSchedule?)
    func shouldActivateDarkMode() -> Bool
    func checkAndApplyScheduledTheme()
}

enum ColorSchemeType {
    case light
    case dark
    case system
}

class ThemeService: ObservableObject, ThemeServiceProtocol {


    private let userDefaults = UserDefaults.standard
    private let darkModeKey = "isDarkModeEnabled"
    private let scheduleKey = "themeSchedule"
    
    @Published private(set) var isDarkModeEnabled: Bool = false
    @Published var themeSchedule: ThemeSchedule?

    private var scheduleTimer: Timer?
    private var previousSecond: Int?
    
    var currentColorScheme: ColorSchemeType {
        if isDarkModeEnabled || shouldActivateDarkMode() {
            return .dark
        }
        return .light
    }
    
    init() {
        loadSavedState()
        // Set up a timer to check schedule periodically
        if themeSchedule?.isEnabled == true {
            setupScheduleTimer()
        }
    }
    
    func enableDarkMode() {
        isDarkModeEnabled = true
        saveState()
    }
    
    func disableDarkMode() {
        isDarkModeEnabled = false
        saveState()
    }
    
    func toggleDarkMode() {
        isDarkModeEnabled.toggle()
        saveState()
    }
    
    func setThemeSchedule(_ schedule: ThemeSchedule?) {
        let wasEnabled = themeSchedule?.isEnabled == true
        themeSchedule = schedule
        let isEnabled = schedule?.isEnabled == true
        saveSchedule()
        // Check immediately if theme should change
        if isEnabled && !wasEnabled {
            // Schedule was just enabled - start timer
            setupScheduleTimer()
        } else if !isEnabled && wasEnabled {
            // Schedule was just disabled - stop timer
            stopScheduleTimer()
        }

        // Always check and apply theme changes when schedule is updated
        if isEnabled {
            checkAndApplyScheduledTheme()
        }
    }
    
    func shouldActivateDarkMode() -> Bool {
        guard let schedule = themeSchedule else { return false }
        return schedule.isCurrentTimeInSchedule()
    }
    
    
    private func loadSavedState() {
        isDarkModeEnabled = userDefaults.bool(forKey: darkModeKey)
        
        if let scheduleData = userDefaults.data(forKey: scheduleKey),
           let schedule = try? JSONDecoder().decode(ThemeSchedule.self, from: scheduleData) {
            themeSchedule = schedule
        }
    }
    
    private func saveState() {
        userDefaults.set(isDarkModeEnabled, forKey: darkModeKey)
    }
    
    private func saveSchedule() {
        if let schedule = themeSchedule,
           let data = try? JSONEncoder().encode(schedule) {
            userDefaults.set(data, forKey: scheduleKey)
        } else {
            userDefaults.removeObject(forKey: scheduleKey)
        }
    }
    
    func setupScheduleTimer() {
        // Check schedule at the start of each minute (when seconds transition from 59 to 00)
        let now = Date()
        let calendar = Calendar.current

        // Calculate the time until the next minute starts (seconds = 0)
        let currentSeconds = calendar.component(.second, from: now)
        let secondsUntilNextMinute = 60 - currentSeconds

        // Create date for the start of the next minute
        let nextMinuteStart = now.addingTimeInterval(TimeInterval(secondsUntilNextMinute))

        scheduleTimer = Timer(fireAt: nextMinuteStart,
                      interval: 60,  // Repeat every 60 seconds (every minute)
                      target: self,
                      selector: #selector(checkAndApplyScheduledTheme),
                      userInfo: nil,
                      repeats: true)

        // Keep timer alive
        RunLoop.current.add(scheduleTimer!, forMode: .common)
        print("🌙 Schedule timer started - checking at minute boundaries (when seconds = 0)")
    }
    
    @objc func checkAndApplyScheduledTheme() {
        guard let schedule = themeSchedule, schedule.isEnabled else { return }
        
        let shouldBeDark = shouldActivateDarkMode()
        
        if !isDarkModeEnabled && shouldBeDark {
            // Activate scheduled dark mode
            isDarkModeEnabled = true
            saveState()
            print("🌙 Scheduled dark mode activated")
        } else if isDarkModeEnabled && !shouldBeDark {
            // Deactivate scheduled dark mode
            isDarkModeEnabled = false
            saveState()
            print("☀️ Scheduled dark mode deactivated")
        }
    }
    
    private func stopScheduleTimer() {
        scheduleTimer?.invalidate()
        scheduleTimer = nil
        print("🌙 Schedule timer stopped")
    }
}
