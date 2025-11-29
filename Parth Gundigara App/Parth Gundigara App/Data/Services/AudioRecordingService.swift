//
//  AudioRecordingService.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import Foundation
import AVFoundation
import Combine

/// Service responsible for audio recording with music interruption handling
protocol AudioRecordingServiceProtocol {
    var isRecording: Bool { get }
    var recordingVolume: Float { get set }
    var recordingDuration: TimeInterval { get }
    
    func startRecording() -> AnyPublisher<Void, Error>
    func stopRecording() -> AnyPublisher<Void, Error>
    func toggleRecording() -> AnyPublisher<Void, Error>
    func updateVolume(_ volume: Float)
}

class AudioRecordingService: ObservableObject, AudioRecordingServiceProtocol {
    private var audioRecorder: AVAudioRecorder?
    private var audioSession: AVAudioSession
    private let audioPlaybackService: AudioPlaybackServiceProtocol
    
    @Published private(set) var isRecording: Bool = false
    var recordingVolume: Float = 1.0
    @Published private(set) var recordingDuration: TimeInterval = 0
    private var recordingStartTime: Date?
    
    private var recordingTimer: Timer?
    private var wasPlaybackActiveBeforeRecording = false
    
    private var cancellables = Set<AnyCancellable>()
    
    init(audioPlaybackService: AudioPlaybackServiceProtocol) {
        self.audioPlaybackService = audioPlaybackService
        self.audioSession = AVAudioSession.sharedInstance()
    }
    
    // MARK: - Public Methods
    
    func startRecording() -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { [weak self] promise in
            guard let self = self else { return }
            
            // Check microphone permission before proceeding
            switch AVAudioApplication.shared.recordPermission {
            case .granted:
                // Permission granted, proceed with recording
                DispatchQueue.global(qos: .userInitiated).async {
                    self.proceedWithRecording(promise: promise)
                }
                
            case .denied:
                // Permission denied by user
                let error = NSError(domain: "AudioRecordingService",
                                    code: -1,
                                    userInfo: [NSLocalizedDescriptionKey: "Microphone access denied. Please enable microphone permissions in Settings."])
                promise(.failure(error))
                
            case .undetermined:
                // Permission not determined, request it
                AVAudioApplication.requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        if granted {
                            DispatchQueue.global(qos: .userInitiated).async {
                                self.proceedWithRecording(promise: promise)
                            }
                        } else {
                            let error = NSError(domain: "AudioRecordingService",
                                                code: -2,
                                                userInfo: [NSLocalizedDescriptionKey: "Microphone access denied. Please enable microphone permissions in Settings."])
                            promise(.failure(error))
                        }
                    }
                }
                
            @unknown default:
                let error = NSError(domain: "AudioRecordingService",
                                    code: -3,
                                    userInfo: [NSLocalizedDescriptionKey: "Unknown microphone permission status."])
                promise(.failure(error))
            }
        }.eraseToAnyPublisher()
    }
    
    private func proceedWithRecording(promise: @escaping (Result<Void, Error>) -> Void) {
        // Remember if playback was active
        self.wasPlaybackActiveBeforeRecording = self.audioPlaybackService.isPlaying
        
        // Stop any current playback before starting recording
        if self.audioPlaybackService.isPlaying {
            // Stop playback asynchronously without blocking
            DispatchQueue.main.async {
                self.audioPlaybackService.stopPlayback()
                    .sink { completion in
                        // Always proceed with recording setup, regardless of stop result
                        DispatchQueue.global(qos: .userInitiated).async {
                            self.setupRecording(promise: promise)
                        }
                    } receiveValue: { _ in
                        // Completion handled in sink
                    }
                    .store(in: &self.cancellables)
            }
        } else {
            // No playback to stop, proceed immediately
            self.setupRecording(promise: promise)
        }
    }
    
    func stopRecording() -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { [weak self] promise in
            guard let self = self else { return }
            
            self.audioRecorder?.stop()
            self.isRecording = false
            self.stopRecordingTimer()
            
            // Restore playback session configuration and prepare for potential playback resume
            // Changing category from .record back to .playAndRecord allows other audio apps to resume
            print("🎙️ Recording stopped - restoring session configuration to allow other audio to resume")
            do {
                // First, deactivate the recording session
                try self.audioSession.setActive(false)
                print("🎙️ Recording session deactivated")

                // Then restore to playback category (this signals other apps they can resume)
                try self.audioSession.setCategory(
                    .playAndRecord,
                    mode: .default,
                    options: [
                        .defaultToSpeaker,
                        .allowBluetoothHFP,
                        .allowAirPlay
                    ]
                )
                print("🎙️ Session category restored to playAndRecord - other audio apps should now resume")

                // Only reactivate if we have local playback to resume
                if self.wasPlaybackActiveBeforeRecording {
                    try self.audioSession.setActive(true)
                    print("🎙️ Session reactivated for local playback resume")
                }
                // If no local playback, keep session inactive - other apps will handle resumption
            } catch {
                print("Failed to restore playback session configuration: \(error)")
            }

            // Resume local playback if it was active before recording
            if self.wasPlaybackActiveBeforeRecording {
                // Add a longer delay to ensure other audio apps have time to resume first
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.audioPlaybackService.startPlayback()
                        .sink { completion in
                            // Recording stop is successful regardless of playback resume
                            promise(.success(()))
                        } receiveValue: { _ in
                            promise(.success(()))
                        }
                        .store(in: &self.cancellables)
                }
            } else {
                // No local playback to resume, just complete the stop recording
                promise(.success(()))
            }
        }.eraseToAnyPublisher()
    }
    
    func toggleRecording() -> AnyPublisher<Void, Error> {
        if isRecording {
            return stopRecording()
        } else {
            return startRecording()
        }
    }
    
    func updateVolume(_ volume: Float) {
        recordingVolume = volume
    }
    
    // MARK: - Private Methods
    
    private func setupRecording(promise: @escaping (Result<Void, Error>) -> Void) {
        do {
            // First, deactivate any existing session to ensure clean configuration
//            if audioSession.isActive {
                try audioSession.setActive(false)
                print("🎙️ Deactivated existing session for recording setup")
//            }

            // Configure session for recording with interruption behavior
            // .interruptOthers completely stops other audio apps (Apple Music, Spotify, etc.) when recording starts
            // Using .record category which is more appropriate for recording-only scenarios
            print("🎙️ Setting up recording session with .record category and .interruptOthers")
            try audioSession.setCategory(
                .record,
                mode: .default,
                options: [.interruptSpokenAudioAndMixWithOthers] // This completely stops other audio apps when recording starts

            )

            // Activate audio session for recording with ducking
            try audioSession.setActive(true)
            print("🎙️ Activated recording session with ducking enabled")
            
            let recordingURL = getRecordingURL()
            
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            
            audioRecorder = try AVAudioRecorder(url: recordingURL, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.delegate = nil // We handle completion manually
            
            if audioRecorder?.record() == true {
                DispatchQueue.main.async {
                    self.isRecording = true
                    self.recordingStartTime = Date()
                    self.startRecordingTimer()
                    promise(.success(()))
                }
            } else {
                DispatchQueue.main.async {
                    promise(.failure(NSError(domain: "AudioRecordingService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to start recording"])))
                }
            }
        } catch {
            print("Audio recording setup error: \(error.localizedDescription)")
            DispatchQueue.main.async {
                promise(.failure(error))
            }
        }
    }
    
    private func startRecordingTimer() {
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let startTime = self.recordingStartTime else { return }
            self.recordingDuration = Date().timeIntervalSince(startTime)
        }
    }
    
    private func stopRecordingTimer() {
        recordingTimer?.invalidate()
        recordingTimer = nil
        recordingDuration = 0
        recordingStartTime = nil
    }
    
    private func getRecordingURL() -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let recordingName = "recording_\(Date().timeIntervalSince1970).m4a"
        return documentsPath.appendingPathComponent(recordingName)
    }
}
