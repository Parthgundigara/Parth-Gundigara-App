//
//  RecordingViewModel.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import Foundation
import Combine
import AVFoundation
import SwiftUI

class RecordingViewModel: ObservableObject {
    @ObservedObject private var audioRecordingService: AudioRecordingService

    var isRecording: Bool {
        audioRecordingService.isRecording
    }

    var recordingVolume: Float = 1.0

    @Published var isLoading: Bool = false

    var recordingDuration: TimeInterval {
        audioRecordingService.recordingDuration
    }
    @Published var errorMessage: String?

    private var cancellables = Set<AnyCancellable>()

    init(audioRecordingService: AudioRecordingService) {
        self.audioRecordingService = audioRecordingService
        setupBindings()
    }

    private func setupBindings() {
        // Observe service changes
        audioRecordingService.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    func toggleRecording() {
        // Clear any previous error message
        errorMessage = nil
        isLoading = true

        audioRecordingService.toggleRecording()
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    print("Recording error: \(error)")
                    self?.errorMessage = error.localizedDescription
                }
            } receiveValue: { [weak self] _ in
                self?.isLoading = false
                self?.errorMessage = nil
            }
            .store(in: &cancellables)
    }

    func startRecording() {
        isLoading = true
        audioRecordingService.startRecording()
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    print("Recording error: \(error)")
                }
            } receiveValue: { [weak self] _ in
                self?.isLoading = false
            }
            .store(in: &cancellables)
    }

    func stopRecording() {
        audioRecordingService.stopRecording()
            .sink { completion in
                if case .failure(let error) = completion {
                    print("Stop recording error: \(error)")
                }
            } receiveValue: { _ in
                // Successfully stopped
            }
            .store(in: &cancellables)
    }

    func updateVolume(_ volume: Float) {
        audioRecordingService.updateVolume(volume)
    }

    var recordingStatusText: String {
        if isRecording {
            let minutes = Int(recordingDuration) / 60
            let seconds = Int(recordingDuration) % 60
            return String(format: "Recording... %02d:%02d", minutes, seconds)
        } else {
            return "Ready to Record"
        }
    }

    var microphonePermissionStatus: String {
        switch AVAudioApplication.shared.recordPermission {
        case .undetermined:
            return "Microphone: Not Determined"
        case .denied:
            return "Microphone: Denied"
        case .granted:
            return "Microphone: Authorized"
        @unknown default:
            return "Microphone: Unknown"
        }
    }
}
