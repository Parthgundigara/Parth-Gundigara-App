//
//  ThemeViewModel.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import Foundation
import Combine
import SwiftUI

/// ViewModel responsible for theme management and scheduling
class ThemeViewModel: ObservableObject {
    @ObservedObject private var themeService: ThemeService

    @Published var isDarkModeEnabled: Bool = false

    var themeSchedule: ThemeSchedule? {
        themeService.themeSchedule
    }

    @Published var startTime: Date = ThemeSchedule.defaultEveningSchedule.startTime
    @Published var endTime: Date = ThemeSchedule.defaultEveningSchedule.endTime
    @Published var isScheduleEnabled: Bool = false

    private var cancellables = Set<AnyCancellable>()

    init(themeService: ThemeService) {
        self.themeService = themeService
        loadScheduleData()
        setupBindings()
        // Check theme on init
        checkAndApplyTheme()
    }

    private func setupBindings() {
        // Sync isDarkModeEnabled with the service
        themeService.$isDarkModeEnabled
            .assign(to: &$isDarkModeEnabled)

        // Update local properties when theme schedule changes
        themeService.$themeSchedule
            .sink { [weak self] schedule in
                if let schedule = schedule {
                    self?.startTime = schedule.startTime
                    self?.endTime = schedule.endTime
                    self?.isScheduleEnabled = schedule.isEnabled
                } else {
                    self?.isScheduleEnabled = false
                }
            }
            .store(in: &cancellables)
    }

    private func loadScheduleData() {
        if let schedule = themeService.themeSchedule {
            startTime = schedule.startTime
            endTime = schedule.endTime
            isScheduleEnabled = schedule.isEnabled
        } else {
            // Set default schedule but don't enable it
            startTime = ThemeSchedule.defaultEveningSchedule.startTime
            endTime = ThemeSchedule.defaultEveningSchedule.endTime
            isScheduleEnabled = false
        }
    }

    func toggleDarkMode() {
        themeService.toggleDarkMode()
    }

    func enableSchedule() {
        let schedule = ThemeSchedule(startTime: startTime, endTime: endTime, isEnabled: true)
        themeService.setThemeSchedule(schedule)
        checkAndApplyTheme()
    }

    func disableSchedule() {
        themeService.setThemeSchedule(nil)
        isScheduleEnabled = false
    }

    func updateScheduleStartTime(_ time: Date) {
        startTime = time
        if isScheduleEnabled {
            let schedule = ThemeSchedule(startTime: startTime, endTime: endTime, isEnabled: true)
            themeService.setThemeSchedule(schedule)
        }
    }

    func updateScheduleEndTime(_ time: Date) {
        endTime = time
        if isScheduleEnabled {
            let schedule = ThemeSchedule(startTime: startTime, endTime: endTime, isEnabled: true)
            themeService.setThemeSchedule(schedule)
        }
    }

    func toggleSchedule() {
        isScheduleEnabled.toggle()
        if isScheduleEnabled {
            enableSchedule()
        } else {
            disableSchedule()
        }
    }

    func checkAndApplyTheme() {
        themeService.checkAndApplyScheduledTheme()
    }

    // MARK: - Computed Properties

    var currentThemeDescription: String {
        if isDarkModeEnabled {
            return "Dark Mode (Manual)"
        } else if themeService.shouldActivateDarkMode() {
            return "Dark Mode (Scheduled)"
        } else {
            return "Light Mode"
        }
    }

    var scheduleDescription: String {
        if let schedule = themeSchedule, schedule.isEnabled {
            return "Scheduled: \(schedule.description)"
        } else {
            return "Schedule Disabled"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch themeService.currentColorScheme {
        case .dark:
            return .dark
        case .light:
            return .light
        case .system:
            return nil
        }
    }
}
