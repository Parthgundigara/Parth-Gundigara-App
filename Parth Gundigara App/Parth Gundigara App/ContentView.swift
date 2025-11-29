//
//  ContentView.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ContentViewModel()
    @EnvironmentObject private var themeViewModel: ThemeViewModel

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Audio Playback Section
                    AudioPlaybackSection(viewModel: viewModel.audioPlaybackViewModel)
                        .padding(.horizontal)

                    // Recording Section
                    RecordingSection(viewModel: viewModel.recordingViewModel)
                        .padding(.horizontal)

                    // Theme Section (renamed from Night Mode)
                    ThemeSection(viewModel: themeViewModel)
                        .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Parth Gundigara App")
        }
    }
}

// Audio Playback Section
struct AudioPlaybackSection: View {
    @ObservedObject var viewModel: AudioPlaybackViewModel

    var body: some View {
        VStack(alignment: .center, spacing: 16) {
            HStack {
                Spacer()
                Image(systemName: "waveform")
                    .font(.title2)
                    .foregroundColor(.blue)
                Text("Raise to Listen")
                    .font(.headline)
                Spacer()
            }

            VStack(alignment: .center, spacing: 12) {
                Button(action: {
                    viewModel.togglePlayback()
                }) {
                    HStack {
                        Image(systemName: viewModel.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 44))
                        Text(viewModel.isPlaying ? "Pause Audio" : "Play Audio")
                            .font(.body)
                    }
                    .foregroundColor(viewModel.isPlaying ? .red : .green)
                }
                .disabled(viewModel.isLoading)

                if viewModel.isLoading {
                    ProgressView()
                }

                // Output and proximity indicators
                VStack(alignment: .center, spacing: 4) {
                    Text(viewModel.outputDescription)
                        .multilineTextAlignment(.center)
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text(viewModel.proximityDescription)
                        .font(.caption)
                        .foregroundColor(viewModel.proximityState ? .green : .secondary)
                        .multilineTextAlignment(.center)
                }
//                .padding(.vertical, 4)
            }
            Text("Raise device to ear to switch to earpiece, move away to return to speaker")
                .font(.caption)
                .foregroundColor(.secondary)
//                .padding(.vertical, 4)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

// Recording Section
struct RecordingSection: View {
    @ObservedObject var viewModel: RecordingViewModel

    var body: some View {
        VStack(alignment: .center, spacing: 16) {
            HStack {
                Spacer()
                Image(systemName: "mic.circle")
                    .font(.title2)
                    .foregroundColor(.red)
                Text("Pause Music While Recording")
                    .font(.headline)
                Spacer()
            }

            VStack(alignment: .center, spacing: 12) {
                Button(action: {
                    viewModel.toggleRecording()
                }) {
                    HStack {
                        Image(systemName: viewModel.isRecording ? "stop.circle.fill" : "record.circle.fill")
                            .font(.system(size: 44))
                        Text(viewModel.isRecording ? "Stop Recording" : "Start Recording")
                            .font(.body)
                    }
                    .foregroundColor(viewModel.isRecording ? .red : .orange)
                }
                .disabled(viewModel.isLoading)

                // Recording status
                Text(viewModel.recordingStatusText)
                    .font(.subheadline)
                    .foregroundColor(viewModel.isRecording ? .red : .secondary)

                // Error message
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 4)
                }

                if viewModel.isLoading {
                    ProgressView()
                }
            }

            // Permission status
            Text(viewModel.microphonePermissionStatus)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 4)

            Text("Music from other apps automatically pauses during recording and resumes when stopped")
                .multilineTextAlignment(.center)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

// Theme Section
struct ThemeSection: View {
    @ObservedObject var viewModel: ThemeViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: viewModel.isDarkModeEnabled ? "moon.fill" : "sun.max")
                    .font(.title2)
                    .foregroundColor(.purple)
                Text("Auto Night Mode")
                    .font(.headline)
                Spacer()
                Text(viewModel.currentThemeDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            VStack(spacing: 12) {
                Toggle("Dark Mode", isOn: Binding(
                    get: { viewModel.isDarkModeEnabled },
                    set: { _ in viewModel.toggleDarkMode() }
                ))
                    

                VStack(alignment: .leading, spacing: 12) {
                    Toggle("Scheduled Dark Mode", isOn: $viewModel.isScheduleEnabled)
                        .onChange(of: viewModel.isScheduleEnabled) { oldValue, newValue in
                            viewModel.toggleSchedule()
                        }

                    if viewModel.isScheduleEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            DatePicker("Start Time", selection: $viewModel.startTime, displayedComponents: .hourAndMinute)
                                .onChange(of: viewModel.startTime) { oldValue, newValue in
                                    viewModel.updateScheduleStartTime(newValue)
                                }

                            DatePicker("End Time", selection: $viewModel.endTime, displayedComponents: .hourAndMinute)
                                .onChange(of: viewModel.endTime) { oldValue, newValue in
                                    viewModel.updateScheduleEndTime(newValue)
                                }
                        }
                        .datePickerStyle(.compact)

                        Text(viewModel.scheduleDescription)
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }

            Text("Automatically switches to dark mode during scheduled hours")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    ContentView()
}
