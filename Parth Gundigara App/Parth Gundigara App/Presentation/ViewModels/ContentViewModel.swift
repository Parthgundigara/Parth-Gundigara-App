//
//  ContentViewModel.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import Foundation
import Combine
import SwiftUI

class ContentViewModel: ObservableObject {
    // Services
    private let audioPlaybackService: AudioPlaybackService
    private let audioRecordingService: AudioRecordingService
    private let themeService: ThemeService

    // Child view models
    let audioPlaybackViewModel: AudioPlaybackViewModel
    let recordingViewModel: RecordingViewModel
    let themeViewModel: ThemeViewModel

    private var cancellables = Set<AnyCancellable>()

    init() {
        // Initialize services
        self.audioPlaybackService = AudioPlaybackService()
        self.audioRecordingService = AudioRecordingService(audioPlaybackService: audioPlaybackService)
        self.themeService = ThemeService()

        // Initialize child view models
        self.audioPlaybackViewModel = AudioPlaybackViewModel(audioPlaybackService: audioPlaybackService)
        self.recordingViewModel = RecordingViewModel(audioRecordingService: audioRecordingService)
        self.themeViewModel = ThemeViewModel(themeService: themeService)

        setupBindings()
    }

    private func setupBindings() {
        // Child view models handle their own bindings
        // This ContentViewModel primarily serves as a container for child view models
    }
}

// Extension to make AudioPlaybackService observable
extension AudioPlaybackServiceProtocol {
    func publisher<T>(for keyPath: KeyPath<AudioPlaybackServiceProtocol, T>) -> AnyPublisher<T, Never> {
        Just(self[keyPath: keyPath]).eraseToAnyPublisher()
    }
}

// Extension to make AudioRecordingService observable
extension AudioRecordingServiceProtocol {
    func publisher<T>(for keyPath: KeyPath<AudioRecordingServiceProtocol, T>) -> AnyPublisher<T, Never> {
        Just(self[keyPath: keyPath]).eraseToAnyPublisher()
    }
}

// Extension to make ThemeService observable
extension ThemeServiceProtocol {
    func publisher<T>(for keyPath: KeyPath<ThemeServiceProtocol, T>) -> AnyPublisher<T, Never> {
        Just(self[keyPath: keyPath]).eraseToAnyPublisher()
    }
}

// Extension to make ThemeUseCase observable (deprecated - kept for compatibility)
extension ThemeUseCaseProtocol {
    func publisher<T>(for keyPath: KeyPath<ThemeUseCaseProtocol, T>) -> AnyPublisher<T, Never> {
        Just(self[keyPath: keyPath]).eraseToAnyPublisher()
    }
}
