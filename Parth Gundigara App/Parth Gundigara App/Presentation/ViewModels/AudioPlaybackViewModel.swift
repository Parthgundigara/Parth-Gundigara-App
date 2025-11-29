//
//  AudioPlaybackViewModel.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import Foundation
import Combine
import SwiftUI

class AudioPlaybackViewModel: ObservableObject {
    @ObservedObject private var audioPlaybackService: AudioPlaybackService

    var isPlaying: Bool {
        audioPlaybackService.isPlaying
    }

    var playbackVolume: Float = 1.0

    var currentOutput: AudioOutput {
        audioPlaybackService.currentOutput
    }

    @Published var isLoading: Bool = false

    var proximityState: Bool {
        audioPlaybackService.isDeviceNearUser
    }

    private var cancellables = Set<AnyCancellable>()

    init(audioPlaybackService: AudioPlaybackService) {
        self.audioPlaybackService = audioPlaybackService
        setupBindings()
    }

    private func setupBindings() {
        // Observe service changes
        audioPlaybackService.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    func togglePlayback() {
        isLoading = true
        audioPlaybackService.togglePlayback()
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    print("Playback error: \(error)")
                }
            } receiveValue: { [weak self] _ in
                self?.isLoading = false
            }
            .store(in: &cancellables)
    }

    func startPlayback() {
        isLoading = true
        audioPlaybackService.startPlayback()
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    print("Playback error: \(error)")
                }
            } receiveValue: { [weak self] _ in
                self?.isLoading = false
            }
            .store(in: &cancellables)
    }

    func stopPlayback() {
        audioPlaybackService.stopPlayback()
            .sink { completion in
                if case .failure(let error) = completion {
                    print("Stop playback error: \(error)")
                }
            } receiveValue: { _ in
                // Successfully stopped
            }
            .store(in: &cancellables)
    }

    func updateVolume(_ volume: Float) {
        audioPlaybackService.updateVolume(volume)
    }

    func simulateProximityChange() {
        // For testing purposes - manually trigger proximity change
        let currentProximity = proximityState
        // This would normally be handled by the service's proximity monitoring
        // but we can force a change for testing
        print("🔊 Simulating proximity change from \(currentProximity) to \(!currentProximity)")
    }

    var outputDescription: String {
        switch currentOutput {
        case .speaker:
            return "Output: Speaker"
        case .earpiece:
            return "Output: Earpiece"
        }
    }

    var proximityDescription: String {
        return proximityState ? "Device near ear" : "Device away from ear"
    }
}
