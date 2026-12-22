
# BlinkVoice
### Eye Blink Based Communication and Speech Assistance Application

BlinkVoice is a Flutter-based Android application designed to help people with speech difficulties communicate using eye-blink interactions.

The application provides a blink-based typing system, quick communication phrases, word suggestions, and text-to-speech functionality.

BlinkVoice aims to make digital communication more accessible through a simple and user-friendly interface.

## 📱 Application Splash Screen

![BlinkVoice Splash Screen](assets/images/splash_screen.png)

## ✨ Features

- **Eye Blink Detection:** Uses the front camera to detect eye movements.
- **Blink-Based Typing:** Allows users to interact with a scanning keyboard.
- **AI Model Integration:** Includes a TensorFlow Lite model asset for blink-related processing.
- **Text-to-Speech:** Converts composed text into spoken words.
- **Quick Phrases:** Provides ready-made communication sentences.
- **Word Suggestions:** Helps users compose messages.
- **Firebase Authentication:** Supports user authentication.
- **Firestore Service:** Provides Firebase Firestore integration.
- **Guest Mode:** Allows access without creating an account.
- **Emergency Screen:** Provides access to emergency communication.
- **Customizable Settings:** Includes language, speech, and blink-related settings.
- **Custom Splash Screen:** Displays the BlinkVoice branding when the application starts.
- **Offline-First Approach:** Designed to support core communication functionality locally.

## 🛠️ Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Android application development |
| Dart | Programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Cloud data storage |
| Google ML Kit | Face detection |
| Camera Package | Front-camera access |
| TensorFlow Lite | On-device machine learning model |
| Flutter TTS | Text-to-speech |
| SharedPreferences | Local settings storage |
| Android Studio | Development environment |

## 📂 Project Structure

```text
BlinkVoice/
│
├── android/
│
├── assets/
│   ├── images/
│   │   ├── logo.png
│   │   └── splash_screen.png
│   │
│   └── models/
│       └── blinkvoice_final.tflite
│
├── lib/
│   ├── auth_service.dart
│   ├── auth_ui.dart
│   ├── bv.dart
│   ├── core.dart
│   ├── extras.dart
│   ├── eye_model_service.dart
│   ├── firebase_options.dart
│   ├── firestore_service.dart
│   ├── main.dart
│   ├── splash_screen.dart
│   └── typing.dart
│
├── test/
│
├── .gitignore
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

## 📱 Main Application Modules

1. **Authentication Module:** Handles login, signup, and guest access.
2. **Home Screen:** Provides access to the main application features.
3. **Eye Detection Module:** Processes camera input and detects eye movements.
4. **Eye Model Service:** Handles the TensorFlow Lite model integration.
5. **Typing Module:** Provides a scanning keyboard for message composition.
6. **Quick Phrases:** Provides frequently used communication sentences.
7. **Speech Module:** Converts text into spoken audio.
8. **Firestore Service:** Handles Firestore-related operations.
9. **Settings Module:** Manages user preferences and application settings.
10. **Emergency Module:** Provides emergency communication access.
11. **Splash Screen Module:** Displays the custom BlinkVoice startup screen.

## ⚙️ Requirements

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- Android phone or emulator
- Internet connection for initial setup and Firebase services

## 🚀 Installation

### 1. Clone Repository

```bash
git clone https://github.com/Zara523/BlinkVoice.git
```

### 2. Open Project Folder

```bash
cd BlinkVoice
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Firebase Configuration

BlinkVoice uses Firebase services.

To configure Firebase for your own environment:

1. Create a Firebase project.
2. Register your Android application.
3. Configure Firebase using FlutterFire CLI.
4. Generate your own Firebase configuration.

Do not publish private credentials or sensitive configuration files.

### 5. Run Application

```bash
flutter run
```

## 🔐 Privacy and Offline Support

BlinkVoice follows an offline-first approach.

- Camera-based processing is intended to run on the device.
- User preferences are stored locally.
- Firebase authentication and cloud services require internet access.
- Availability of offline speech voices depends on the Android device and installed language packs.

## 🎯 Project Objectives

- Provide an alternative communication method for people with speech difficulties.
- Enable communication through eye-blink interaction.
- Reduce dependency on physical keyboard input.
- Convert written messages into speech.
- Improve accessibility through a simple Android interface.

## 🔮 Future Improvements

- Improved blink detection accuracy.
- Personalized eye-blink calibration.
- Support for additional languages.
- More communication phrases.
- Improved machine learning model.
- Enhanced accessibility features.

## ⚠️ Disclaimer

BlinkVoice is an academic project and communication assistance prototype. It is not a certified medical device and should not be used as the sole method for emergency communication.

## 👨‍💻 Project Information

- **Project:** BlinkVoice
- **Platform:** Android
- **Framework:** Flutter
- **Language:** Dart
- **Project Type:** Academic Semester Project

---

### BlinkVoice
**Giving Communication a New Way.**
