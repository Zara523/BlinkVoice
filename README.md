# BlinkVoice 
### Offline-First Eye Blink Based Communication & Speech Assistance App

BlinkVoice is a Flutter-based Android application designed to help people with limited or no ability to speak communicate through eye-blink interactions.

The application allows users to compose messages, select quick phrases, and convert text into speech using a scanning keyboard and text-to-speech functionality.

Its main goal is to provide an accessible, user-friendly, and privacy-conscious communication solution with offline-first functionality.

---

## ✨ Key Features

- **Eye Blink Detection:** Uses the front camera and Google ML Kit Face Detection to detect eye movements.
- **Blink-Based Interaction:** Supports blink-based selection and navigation.
- **Scanning Keyboard:** Allows users to compose messages using an automatically scanning keyboard.
- **Text-to-Speech:** Converts written messages into spoken audio.
- **Quick Phrases:** Provides commonly used communication phrases.
- **Word Suggestions:** Helps users compose messages more efficiently.
- **Emergency Assistance:** Provides access to an emergency screen.
- **User Authentication:** Supports Firebase Authentication.
- **Guest Mode:** Allows users to access the application without creating an account.
- **Settings:** Provides controls for blink detection, speech rate, language, and other preferences.
- **Offline-First Design:** Core communication features are intended to work without an internet connection.

---

## 🛠️ Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform application framework |
| Dart | Programming language |
| Firebase Authentication | User authentication |
| Firebase Core | Firebase integration |
| Google ML Kit | Face and eye detection |
| Camera Package | Front-camera access |
| Flutter TTS | Text-to-speech functionality |
| SharedPreferences | Local settings storage |
| Android Studio | Development environment |

---

## 📱 Application Modules

1. **Splash Screen** – Displays the application branding.
2. **Authentication** – Login, signup, and guest access.
3. **Home Screen** – Provides access to the main communication features.
4. **Eye Detection** – Detects eye movements through the front camera.
5. **Typing Screen** – Allows users to compose messages using blink-based scanning.
6. **Quick Phrases** – Provides ready-made communication sentences.
7. **Text-to-Speech** – Speaks the composed message.
8. **Emergency Screen** – Provides quick access to emergency communication.
9. **Settings Screen** – Allows users to customize application preferences.

---

## ⚙️ Requirements

Before running the project, install:

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- A physical Android device or emulator
- Internet connection for initial dependency installation and Firebase authentication

---

## 🚀 Installation & Setup

### 1. Clone the Repository

```bash
git clone https://github.com/YOUR-USERNAME/BlinkVoice.git
```

### 2. Open the Project

```bash
cd BlinkVoice
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Configure Firebase

This project uses Firebase Authentication.

To configure your own Firebase project:

1. Create a project in the Firebase Console.
2. Register your Android application.
3. Use the FlutterFire CLI to configure Firebase.
4. Generate the required `firebase_options.dart` file.

**Note:** Do not upload private credentials or sensitive configuration files to a public repository.

### 5. Run the Application

```bash
flutter run
```

---

## 📂 Project Structure

```text
blinkvoice/
│
├── android/
├── assets/
│   └── models/
│
├── lib/
│   ├── main.dart
│   ├── auth_ui.dart
│   ├── bv.dart
│   ├── core.dart
│   ├── extras.dart
│   └── typing.dart
│
├── test/
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

---

## 🔐 Privacy & Offline Support

BlinkVoice follows an offline-first design approach.

- Core communication functionality is designed to work locally.
- Camera-based eye detection is processed on the device.
- User preferences are stored locally.
- Firebase authentication requires an internet connection.
- Some device text-to-speech voices may require an initial download or internet connection.

---

## 🎯 Project Objectives

- Develop an alternative communication method for people with speech difficulties.
- Make communication easier through eye-blink interaction.
- Reduce dependence on physical keyboard input.
- Provide speech output from typed messages.
- Build an accessible and simple Android application.
- Support offline communication wherever possible.

---

## 🔮 Future Improvements

- Improved blink detection accuracy.
- Personalized eye-blink calibration.
- AI-based blink recognition.
- Additional languages and voice options.
- More customizable communication phrases.
- Improved accessibility and user interface.
- Advanced emergency communication options.

---

## 🖼️ Screenshots

Add your actual application screenshots here:

| Splash Screen | Home Screen |
|---|---|
| Add screenshot | Add screenshot |

| Typing Screen | Quick Phrases |
|---|---|
| Add screenshot | Add screenshot |

---

## ⚠️ Disclaimer

BlinkVoice is an academic software project and a communication assistance prototype. It is not a certified medical device and should not be relied upon as the sole method for emergency communication.

---

## 👨‍💻 Developer

**Project Name:** BlinkVoice  
**Platform:** Android  
**Framework:** Flutter  
**Language:** Dart  
**Project Type:** Academic Semester Project

---

### ⭐ Support

If you find this project interesting, consider giving the repository a star on GitHub!

**BlinkVoice – Giving Communication a New Way.**
