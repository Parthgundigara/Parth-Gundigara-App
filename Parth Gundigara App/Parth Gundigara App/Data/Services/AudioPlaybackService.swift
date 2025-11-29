//
//  AudioPlaybackService.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//
//  AudioPlaybackService is responsible for managing audio playback with advanced features:
//  - Proximity-based audio routing (Raise to Listen functionality)
//  - AVAudioPlayer management for sample audio playback
//  - Automatic switching between speaker and earpiece based on device proximity
//  - Proper AVAudioSession configuration for mixed audio scenarios
//
//  Key Features:
//  - Uses UIDevice proximity monitoring to detect when device is near ear
//  - Automatically switches audio output between speaker and earpiece
//  - Handles bundled audio file playback with fallback to generated audio
//  - Configures audio session for both playback and potential recording scenarios
//
//  Architecture Notes:
//  - Follows Service layer pattern in Clean Architecture
//  - Uses Combine for reactive programming and error handling
//  - Implements AudioPlaybackServiceProtocol for testability and dependency injection

import Foundation
import AVFoundation
import Combine
import UIKit

/// Protocol defining the interface for audio playback services
/// Enables dependency injection and testability
protocol AudioPlaybackServiceProtocol {
    /// Indicates whether audio is currently playing
    var isPlaying: Bool { get }

    /// Current audio output destination (speaker or earpiece)
    var currentOutput: AudioOutput { get }

    /// Current proximity state (true when device is near user)
    var isDeviceNearUser: Bool { get }

    /// Playback volume level (0.0 to 1.0)
    var playbackVolume: Float { get set }

    /// Starts audio playback
    /// - Returns: Publisher that completes when playback starts or fails
    func startPlayback() -> AnyPublisher<Void, Error>

    /// Stops audio playback
    /// - Returns: Publisher that completes when playback stops
    func stopPlayback() -> AnyPublisher<Void, Error>

    /// Toggles between play and pause states
    /// - Returns: Publisher that completes when toggle operation finishes
    func togglePlayback() -> AnyPublisher<Void, Error>

    /// Updates the playback volume
    /// - Parameter volume: New volume level (0.0 to 1.0)
    func updateVolume(_ volume: Float)
}

/// Represents the possible audio output destinations
enum AudioOutput {
    /// Audio plays through the device speaker
    case speaker

    /// Audio plays through the earpiece/receiver (for calls)
    case earpiece
}

/// Concrete implementation of AudioPlaybackServiceProtocol
/// Manages AVAudioPlayer instance and proximity-based audio routing
class AudioPlaybackService: ObservableObject, AudioPlaybackServiceProtocol {
    /// The underlying AVAudioPlayer for audio playback
    private var audioPlayer: AVAudioPlayer?

    /// The shared AVAudioSession instance
    private var audioSession: AVAudioSession

    /// Observer for UIDevice proximity state changes
    private var proximityObserver: NSObjectProtocol?

    /// Timer for debouncing proximity changes
    private var proximityDebounceTimer: Timer?

    /// Current playback state
    @Published private(set) var isPlaying: Bool = false

    /// Current audio output destination
    @Published var currentOutput: AudioOutput = .speaker

    /// Current proximity state (true when device is near user)
    @Published var isDeviceNearUser: Bool = false

    /// Playback volume (automatically applied to audioPlayer when changed)
    var playbackVolume: Float = 1.0 {
        didSet {
            audioPlayer?.volume = playbackVolume
        }
    }

    /// Storage for Combine cancellables to prevent memory leaks
    private var cancellables = Set<AnyCancellable>()

    /// Initializes the service and sets up audio session, proximity monitoring, and sample audio
    init() {
        audioSession = AVAudioSession.sharedInstance()
        setupAudioSession()
        setupProximityMonitoring()
        loadSampleAudio()
    }

    /// Cleans up proximity monitoring when the service is deallocated
    deinit {
        proximityDebounceTimer?.invalidate()
        stopProximityMonitoring()
    }

    // MARK: - Public Methods

    func startPlayback() -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { [weak self] promise in
            guard let self = self else { return }

            // Move audio operations to background thread to prevent UI hangs
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    // Activate audio session for playback
                    try self.audioSession.setActive(true)

                    if let player = self.audioPlayer {
                        player.play()
                        DispatchQueue.main.async {
                            self.isPlaying = true
                            self.updateAudioRoute()
                            promise(.success(()))
                        }
                    } else {
                        // Try to load sample audio if not already loaded
                        self.loadSampleAudio()
                        if let player = self.audioPlayer {
                            player.play()
                            DispatchQueue.main.async {
                                self.isPlaying = true
                                self.updateAudioRoute()
                                promise(.success(()))
                            }
                        } else {
                            DispatchQueue.main.async {
                                promise(.failure(NSError(domain: "AudioPlaybackService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to load audio file"])))
                            }
                        }
                    }
                } catch {
                    print("Audio playback start error: \(error.localizedDescription)")
                    DispatchQueue.main.async {
                        promise(.failure(error))
                    }
                }
            }
        }.eraseToAnyPublisher()
    }

    func stopPlayback() -> AnyPublisher<Void, Error> {
        return Future<Void, Error> { [weak self] promise in
            guard let self = self else { return }

            self.audioPlayer?.stop()
            self.isPlaying = false

            // Note: We don't deactivate the audio session here to avoid conflicts
            // with recording. The recording service manages session lifecycle.
            // The session will be deactivated when recording stops.

            promise(.success(()))
        }.eraseToAnyPublisher()
    }

    func togglePlayback() -> AnyPublisher<Void, Error> {
        if isPlaying {
            return stopPlayback()
        } else {
            return startPlayback()
        }
    }

    func updateVolume(_ volume: Float) {
        playbackVolume = volume
    }

    // MARK: - Private Methods

    private func setupAudioSession() {
        do {
            // Configure for both playback and recording, allowing Bluetooth and speaker
            // Note: We don't activate the session here - it will be activated when needed
            try audioSession.setCategory(
                .playAndRecord,
                mode: .default,
                options: [
                    .defaultToSpeaker,
                    .allowBluetoothHFP,
                    .allowAirPlay
                ]
            )
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }

    private func setupProximityMonitoring() {
        // Check if device has proximity sensor
        if UIDevice.current.isProximityMonitoringEnabled == false {
            // Enable proximity monitoring
            UIDevice.current.isProximityMonitoringEnabled = true
            print("🔊 Proximity monitoring ENABLED: \(UIDevice.current.isProximityMonitoringEnabled)")
        } else {
            print("🔊 Proximity monitoring was already enabled")
        }

        // Always register for proximity changes, even if sensor might not be available
        // The system will handle whether the sensor is actually present
        proximityObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.proximityStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleProximityChange()
        }
        print("🔊 Proximity observer registered - sensor enabled: \(UIDevice.current.isProximityMonitoringEnabled)")
    }

    private func stopProximityMonitoring() {
        UIDevice.current.isProximityMonitoringEnabled = false
        if let observer = proximityObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    private func handleProximityChange() {
        let rawProximityState = UIDevice.current.proximityState
        print("🔊 Raw proximity state: \(rawProximityState)")

        // Debounce proximity changes to prevent excessive updates
        proximityDebounceTimer?.invalidate()

        proximityDebounceTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: false) { [weak self] _ in
            guard let self = self else { return }

            let isNear = UIDevice.current.proximityState
            let previousNearState = self.isDeviceNearUser

            print("🔊 Debounced proximity check - isNear: \(isNear), previous: \(previousNearState), changed: \(isNear != previousNearState)")

            // Only update if the state actually changed
            if isNear != previousNearState {
                self.isDeviceNearUser = isNear
                self.currentOutput = isNear ? .earpiece : .speaker

                print("🔊 Proximity state CHANGED - isNear: \(isNear), currentOutput: \(self.currentOutput), isPlaying: \(self.isPlaying)")

                if self.isPlaying {
                    // Update audio route on background thread to prevent UI hangs
                    DispatchQueue.global(qos: .userInitiated).async {
                        self.updateAudioRoute()
                        DispatchQueue.main.async {
                            print("🔊 Proximity routing updated to: \(self.currentOutput)")
                        }
                    }
                } else {
                    print("🔊 Proximity changed but not playing audio")
                }
            } else {
                print("🔊 Proximity state unchanged, ignoring")
            }
        }
    }

    private func updateAudioRoute() {
        print("🔊 Current session state - active: , category: \(audioSession.category), mode: \(audioSession.mode)")

        do {
            // Ensure session is active before trying to override output
//            if !audioSession.isActive {
                try audioSession.setActive(true)
                print("🔊 Activated session for output routing")
//            }

            switch currentOutput {
            case .speaker:
                // Override to speaker output
                try audioSession.setMode(.default)
                try audioSession.overrideOutputAudioPort(.speaker)
                print("🔊 Output port overridden to SPEAKER")
            case .earpiece:
                // Override to default output (should be earpiece with proximity)
                try audioSession.setMode(.voiceChat)
                try audioSession.overrideOutputAudioPort(.none)
                print("🔊 Output port overridden to NONE (earpiece)")
            }

            print("🔊 Final session state: active=, mode=\(audioSession.mode)")
        } catch {
            print("❌ Failed to update audio route: \(error.localizedDescription)")
        }
    }

    private func loadSampleAudio() {
        // Try to load bundled sample audio file
        if let audioURL = Bundle.main.url(forResource: "sample", withExtension: "mp3") {
            do {
                audioPlayer = try AVAudioPlayer(contentsOf: audioURL)
                audioPlayer?.volume = playbackVolume
                audioPlayer?.numberOfLoops = -1 // Loop indefinitely
                audioPlayer?.prepareToPlay()
            } catch {
                print("Failed to load sample audio file: \(error)")
                createFallbackAudioPlayer()
            }
        } else {
            print("Sample audio file not found, using fallback")
            createFallbackAudioPlayer()
        }
    }

    private func createFallbackAudioPlayer() {
        // Create a simple sine wave as fallback
        let sampleRate: Float = 44100
        let duration: Float = 2.0
        let frequency: Float = 440 // A4 note

        let frameCount = Int(sampleRate * duration)
        var samples = [Float]()

        for i in 0..<frameCount {
            let time = Float(i) / sampleRate
            let sample = sin(2 * .pi * frequency * time) * 0.3
            samples.append(sample)
        }

        let data = Data(bytes: samples, count: samples.count * MemoryLayout<Float>.size)

        do {
            audioPlayer = try AVAudioPlayer(data: data, fileTypeHint: AVFileType.wav.rawValue)
            audioPlayer?.volume = playbackVolume
            audioPlayer?.numberOfLoops = -1
            audioPlayer?.prepareToPlay()
        } catch {
            print("Failed to create fallback audio player: \(error)")
        }
    }
}
