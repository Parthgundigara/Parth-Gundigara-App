# Parth Gundigara App

A sophisticated iOS audio application built with SwiftUI and MVVM architecture, featuring advanced audio controls and automated theme management.

## Features

### 🎧 Raise to Listen
- **Proximity-based audio routing**: Automatically switches audio output between speaker and earpiece when you raise the device to your ear
- **Sample audio playback**: Plays bundled audio files with fallback to generated tones
- **Volume control**: Adjustable playback volume with real-time updates
- **Visual feedback**: Shows current output destination (Speaker/Earpiece)

### 🎙️ Pause Music While Recording
- **Intelligent music interruption**: Automatically pauses music from other apps (Apple Music, Spotify, etc.) when recording starts
- **Seamless resume**: Music automatically resumes when recording stops
- **Recording duration tracking**: Real-time display of recording time
- **Audio session management**: Proper AVAudioSession configuration for recording scenarios

### 🌙 Auto Night Mode (Time-Based Theme)
- **Scheduled theme switching**: Automatically switches between light and dark modes based on time schedules
- **Flexible scheduling**: Set custom start and end times for dark mode
- **Manual override**: Manual dark mode toggle independent of schedule
- **Persistent preferences**: User schedules saved to UserDefaults
- **Real-time updates**: Theme changes apply immediately when crossing schedule boundaries

## Architecture

The app follows **Clean Architecture** principles with clear separation of concerns:

```
Parth Gundigara App/
├── App/                    # Application entry point
├── Presentation/           # UI Layer (Views & ViewModels)
│   ├── Views/             # SwiftUI views
│   └── ViewModels/        # ViewModels with reactive state
├── Domain/                # Business Logic Layer
│   └── UseCases/          # Application-specific business rules
└── Data/                  # Data Access Layer
    └── Services/          # External service implementations
```

### Key Components

- **Services**: Handle external concerns (audio, themes, storage)
- **Use Cases**: Contain business logic and coordinate services
- **ViewModels**: Manage UI state and handle user interactions
- **Views**: Pure SwiftUI components reacting to ViewModel state

## Requirements

- **iOS**: 15.0+
- **Xcode**: 13.0+
- **Swift**: 5.5+

## Installation & Setup

1. **Clone the repository**:
   ```bash
   git clone https://github.com/yourusername/parth-gundigara-app.git
   cd parth-gundigara-app
   ```

2. **Open in Xcode**:
   ```bash
   open "Parth Gundigara App.xcodeproj"
   ```

3. **Add sample audio file** (optional):
   - Place `sample.mp3` in the app bundle for custom audio playback
   - If not provided, the app uses generated audio tones

4. **Build and run**:
   - Select a simulator or connected device
   - Press `Cmd + R` to build and run

## Usage

### Raise to Listen
1. Tap the play button to start audio playback
2. Raise your device to your ear - audio automatically switches to earpiece
3. Move device away from ear - audio returns to speaker
4. Use the volume slider to adjust playback level

### Pause Music While Recording
1. Tap the record button to start recording
2. Notice how music from other apps automatically pauses
3. Recording duration is displayed in real-time
4. Tap record again to stop - music resumes automatically

### Auto Night Mode
1. Toggle "Dark Mode" for manual control
2. Enable "Scheduled Dark Mode" for automatic switching
3. Set start and end times using the time pickers
4. The app automatically switches themes at scheduled times

## Technical Details

### Audio Implementation
- **AVFoundation**: Used for audio playback and recording
- **AVAudioSession**: Configured for mixed audio scenarios
- **Proximity Monitoring**: UIDevice proximity sensing for Raise to Listen
- **Audio Routing**: Dynamic output switching between speaker and earpiece

### Theme Management
- **UserDefaults**: Persistent storage of theme preferences and schedules
- **Timer-based scheduling**: Periodic checks for theme switching
- **SwiftUI Environment**: Global theme application via preferredColorScheme

### MVVM with Combine
- **Reactive Programming**: State changes propagate through Combine publishers
- **Dependency Injection**: Protocol-based services for testability
- **Memory Management**: Proper cancellable cleanup to prevent leaks

## Git Workflow

### Initial Setup
```bash
# Initialize Git repository
git init

# Add all files
git add .

# Initial commit
git commit -m "Initial commit: MVVM iOS audio app with proximity and theme features"

# Create and push to remote repository
git branch -M main
git remote add origin https://github.com/yourusername/parth-gundigara-app.git
git push -u origin main
```

### Development Workflow
```bash
# Create feature branch
git checkout -b feature/audio-playback-service

# Make changes and commit
git add .
git commit -m "feat: Implement AudioPlaybackService with proximity routing"

# Push feature branch
git push origin feature/audio-playback-service

# Create pull request for code review
# After approval, merge to main
```

### Commit Message Convention
```
feat: Add new feature
fix: Bug fix
docs: Documentation changes
style: Code style changes (formatting, etc.)
refactor: Code refactoring
test: Add tests
chore: Maintenance tasks
```

### Branch Naming
- `feature/feature-name`: New features
- `bugfix/bug-description`: Bug fixes
- `hotfix/critical-fix`: Critical production fixes
- `release/v1.0.0`: Release branches

## Testing

### Audio Features
- Test proximity sensor by covering/unconvering the front camera
- Verify audio routing switches correctly
- Test with different audio apps running in background

### Theme Features
- Set schedules and wait for automatic switching
- Test manual override functionality
- Verify persistence across app restarts

### Edge Cases
- Test with headphones connected
- Verify behavior when audio session is interrupted
- Test theme switching during audio playback

## Future Enhancements

- **Custom audio file selection**: Allow users to choose their own audio files
- **Advanced scheduling**: Multiple schedule slots, weekday/weekend schedules
- **Audio effects**: Equalizer, speed control, voice effects
- **Recording playback**: Play back recorded audio with the same proximity features
- **Haptic feedback**: Taptic feedback for audio routing changes

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes with proper commit messages
4. Add tests for new functionality
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Author

Parth Gundigara - iOS Developer specializing in audio applications and MVVM architecture