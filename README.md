# 🧠 Ainki

An Anki-compatible flashcard application built with Flutter, featuring AI-augmented learning and modern spaced repetition algorithms.

<div align="center">

[![Flutter](https://img.shields.io/badge/Flutter-3.8.1+-02569B?logo=flutter)](https://flutter.dev)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

</div>

---

## ✨ Features

### 🎯 Core Functionality
- **📦 APKG Import** - Import any standard Anki deck package (.apkg)
- **🔄 FSRS Scheduling** - Uses the modern [FSRS algorithm](https://github.com/open-spaced-repetition/fsrs4anki) for optimal spaced repetition
- **🃏 Multiple Note Types** - Supports Basic, Basic+Reversed, and Cloze deletion cards
- **📱 Cross-Platform** - Runs on iOS, Android, and desktop platforms
- **🎨 Rich Media** - Display images, play audio, and embed video in your flashcards
- **💾 Local-First** - All data stored locally using SQLite

### 🤖 AI Augmentation (Coming Soon)
- Smart card generation from text
- Context-aware hints and explanations
- Difficulty prediction and personalization
- Automated deck creation

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) (3.8.1 or higher)
- Dart SDK (included with Flutter)
- iOS Simulator / Android Emulator or physical device

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/JoshTheMenace/ainki.git
   cd ainki
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   # iOS
   flutter run -d ios
   
   # Android
   flutter run -d android
   
   # macOS
   flutter run -d macos
   ```

---

## 📖 How to Use

### Importing Decks

1. Tap the **Import** button (➕) on the home screen
2. Select an `.apkg` file from your device
3. Wait for the import to complete
4. Your deck will appear in the deck list with card counts

### Studying Cards

1. Tap on a deck to start studying
2. Read the question and try to recall the answer
3. Tap **Show Answer** to reveal the back of the card
4. Rate your recall:
   - **Again** (< 1 day) - Forgot the card
   - **Hard** (comfortable interval) - Difficult to recall
   - **Good** (standard interval) - Recalled successfully
   - **Easy** (much longer interval) - Very easy to recall

The FSRS algorithm will automatically schedule the next review time based on your ratings.

---

## 🏗️ Architecture

Ainki follows **Clean Architecture** principles with a modular, testable structure:

```
lib/
├── core/                      # Shared utilities, constants
├── database/                  # SQLite database layer
│   ├── daos/                 # Data access objects
│   └── database.dart         # Database setup
├── features/
│   ├── deck/                 # Deck management
│   ├── study/                # Study session logic
│   ├── import/               # APKG import
│   ├── renderer/             # HTML/template rendering
│   └── browse/               # Card browser
└── scheduler/                # FSRS scheduling wrapper
```

### Key Technologies

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **Framework** | Flutter | Cross-platform UI |
| **State Management** | Riverpod | Reactive state management |
| **Database** | SQLite (sqflite) | Local data persistence |
| **Spaced Repetition** | FSRS 2.0 | Modern scheduling algorithm |
| **HTML Rendering** | flutter_html | Display rich card content |
| **Media Playback** | audioplayers, video_player | Audio/video support |

---

## 🧪 Testing

Run the test suite:

```bash
# Run all tests
flutter test

# Run specific test suites
flutter test test/database/
flutter test test/scheduler/
flutter test test/features/import/

# Run with coverage
flutter test --coverage
```

---

## 📦 APKG Import Details

Ainki fully supports the Anki package format:

- ✅ Extracts and parses `.apkg` (ZIP) archives
- ✅ Reads `collection.anki2` SQLite database
- ✅ Imports note types (models) with templates
- ✅ Imports notes with field data
- ✅ Imports cards with scheduling reset
- ✅ Copies media files (images, audio, video)
- ✅ Preserves deck hierarchy
- ✅ Handles cloze deletions `{{c1::text::hint}}`

---

## 🎨 Template System

Ainki uses a template rendering system compatible with Anki:

- `{{FieldName}}` - Insert field content
- `{{FrontSide}}` - On answer templates, show the question
- `{{c1::text::hint}}` - Cloze deletions with optional hints
- Custom CSS styling per note type
- Media references: `<img src="image.jpg">`, `[sound:audio.mp3]`

---

## 🔄 FSRS Scheduling

Ainki implements the **Free Spaced Repetition Scheduler (FSRS)** algorithm, which:

- Uses a neural network-trained model for optimal review intervals
- Adapts to individual learning patterns
- Provides more accurate predictions than SM-2 (traditional Anki algorithm)
- Tracks card difficulty and stability

**Card States:**
- **New** - Never studied
- **Learning** - Initial learning phase with short intervals
- **Review** - Graduated cards with longer intervals
- **Relearning** - Lapsed cards being relearned

---

## 🛣️ Roadmap

### Phase 1: Core Features ✅
- [x] APKG import
- [x] FSRS scheduling
- [x] Study session flow
- [x] Basic, Reversed, and Cloze card types
- [x] Media support (images, audio, video)
- [x] HTML/CSS rendering

### Phase 2: AI Features 🚧
- [ ] AI-powered card generation
- [ ] Smart hints and explanations
- [ ] Context-aware difficulty adjustment
- [ ] Automated deck creation from documents

### Phase 3: Enhanced UX 📅
- [ ] Statistics and progress tracking
- [ ] Custom study modes (filtered decks)
- [ ] Dark mode
- [ ] Sync across devices
- [ ] Browser extension for quick card creation

### Phase 4: Advanced Features 🔮
- [ ] Image occlusion
- [ ] Type-in answers
- [ ] Custom plugins/add-ons
- [ ] Community deck sharing

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Development Guidelines

- Follow the existing architecture patterns
- Write tests for new features
- Update documentation as needed
- Use meaningful commit messages

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- **[Anki](https://apps.ankiweb.net/)** - The original inspiration and format compatibility
- **[FSRS](https://github.com/open-spaced-repetition/fsrs4anki)** - Modern spaced repetition algorithm
- **Flutter Community** - Amazing framework and ecosystem

---

## 📞 Contact

**Josh** - [@JoshTheMenace](https://github.com/JoshTheMenace)

Project Link: [https://github.com/JoshTheMenace/ainki](https://github.com/JoshTheMenace/ainki)

---

<div align="center">

**⭐ Star this repo if you find it useful!**

Made with ❤️ and ☕ by [Josh](https://github.com/JoshTheMenace)

</div>
