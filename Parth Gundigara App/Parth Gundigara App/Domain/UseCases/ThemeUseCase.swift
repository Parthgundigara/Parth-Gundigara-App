//
//  ThemeUseCase.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import Foundation
import Combine

protocol ThemeUseCaseProtocol {
    var isDarkModeEnabled: Bool { get }
    var themeSchedule: ThemeSchedule? { get }
    var currentColorScheme: ColorSchemeType { get }

    func toggleDarkMode()
    func setThemeSchedule(startTime: Date, endTime: Date, enabled: Bool)
    func disableThemeSchedule()
    func checkAndApplyScheduledTheme()
}

class ThemeUseCase: ThemeUseCaseProtocol {
    private let themeService: ThemeServiceProtocol

    var isDarkModeEnabled: Bool { themeService.isDarkModeEnabled }
    var themeSchedule: ThemeSchedule? { themeService.themeSchedule }
    var currentColorScheme: ColorSchemeType { themeService.currentColorScheme }

    init(themeService: ThemeServiceProtocol) {
        self.themeService = themeService
    }

    func toggleDarkMode() {
        themeService.toggleDarkMode()
    }

    func setThemeSchedule(startTime: Date, endTime: Date, enabled: Bool) {
        let schedule = ThemeSchedule(startTime: startTime, endTime: endTime, isEnabled: enabled)
        themeService.setThemeSchedule(schedule)
    }

    func disableThemeSchedule() {
        themeService.setThemeSchedule(nil)
    }

    func checkAndApplyScheduledTheme() {
        // This would typically be called periodically (e.g., every minute)
        // to check if dark mode should be activated based on schedule
        if themeService.shouldActivateDarkMode() && !themeService.isDarkModeEnabled {
            themeService.enableDarkMode()
        } else if !themeService.shouldActivateDarkMode() && themeService.isDarkModeEnabled && themeSchedule != nil {
            // Only disable if we're in scheduled mode and outside schedule time
            themeService.disableDarkMode()
        }
    }
}
