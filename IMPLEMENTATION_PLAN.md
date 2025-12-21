# Ainki Implementation Plan

## Overview

A modular, testable Anki-clone built with Flutter using FSRS for spaced repetition.

## Technology Stack

| Component | Choice | Rationale |
|-----------|--------|-----------|
| State Management | Riverpod | Testable, compile-safe, great DX |
| Database | Drift | Type-safe, migrations, excellent testing support |
| Spaced Repetition | fsrs ^2.0.0 | Modern FSRS algorithm |
| File Picking | file_picker | Cross-platform file selection |
| Archive Extraction | archive | For .apkg (ZIP) extraction |
| Path Provider | path_provider | App directory access |
| Media Playback | audioplayers / video_player | Audio and video support |

---

## Architecture

```
lib/
├── core/                      # Shared utilities, constants, extensions
│   ├── constants/
│   ├── extensions/
│   ├── errors/
│   └── utils/
│
├── features/
│   ├── deck/                  # Deck management feature
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   └── repositories/
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   ├── repositories/
│   │   │   └── usecases/
│   │   └── presentation/
│   │       ├── providers/
│   │       ├── screens/
│   │       └── widgets/
│   │
│   ├── study/                 # Study session feature
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   ├── import/                # APKG import feature
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   └── browse/                # Card browser feature
│       ├── data/
│       ├── domain/
│       └── presentation/
│
├── database/                  # Drift database layer
│   ├── database.dart
│   ├── tables/
│   ├── daos/
│   └── converters/
│
├── scheduler/                 # FSRS wrapper module
│   ├── scheduler_service.dart
│   └── scheduler_service_test.dart
│
└── main.dart
```

---

## Module Breakdown

### Module 1: Core Domain Entities

Pure Dart classes representing the core data model.

**Entities:**
- `Deck` - id, name, description, parentId (for hierarchy)
- `NoteType` - id, name, fields[], cardTemplates[], css
- `Field` - name, ordinal, fontSize, fontFamily
- `CardTemplate` - name, ordinal, questionFormat, answerFormat
- `Note` - id, noteTypeId, fields (Map<String, String>), tags[]
- `Card` - id, noteId, deckId, templateOrdinal, fsrsCard (scheduling data)
- `ReviewLog` - id, cardId, rating, reviewedAt, schedulingData

**Testing:** Unit tests for entity serialization/deserialization

---

### Module 2: Database Layer (Drift)

Type-safe SQLite persistence with full test coverage.

**Tables:**
- `decks` - Deck storage
- `note_types` - Note type definitions with JSON fields
- `notes` - Note data with field values as JSON
- `cards` - Card data including FSRS scheduling state
- `review_logs` - Review history for analytics
- `media` - Media file references

**DAOs:**
- `DeckDao` - CRUD for decks
- `NoteTypeDao` - CRUD for note types
- `NoteDao` - CRUD for notes with field access
- `CardDao` - CRUD for cards, due card queries
- `ReviewLogDao` - Insert reviews, query history

**Testing:** In-memory database tests for all DAOs

---

### Module 3: FSRS Scheduler Service

Wrapper around the fsrs package for testability.

**Interface:**
```dart
abstract class SchedulerService {
  /// Get the next card state after a review
  SchedulingResult reviewCard(Card card, Rating rating);

  /// Get cards due for review
  List<Card> getDueCards(List<Card> cards, DateTime now);

  /// Calculate retrievability for a card
  double getRetrievability(Card card);
}
```

**Implementation:**
- Wraps fsrs `Scheduler` class
- Handles UTC time conversions
- Configurable parameters (retention, steps)

**Testing:** Comprehensive unit tests verifying:
- New card → Learning state
- Learning progression through steps
- Graduation to Review state
- Lapse → Relearning state
- Interval calculations
- Retrievability calculations

---

### Module 4: APKG Import Service

Parse and import Anki deck packages.

**Steps:**
1. Extract ZIP archive to temp directory
2. Parse `media` JSON file
3. Open `collection.anki2` SQLite database
4. Extract models (note types) from `col` table
5. Extract decks from `col` table
6. Import notes with field separation (ASCII 31)
7. Import cards with scheduling reset
8. Copy media files to app storage

**Classes:**
- `ApkgParser` - Low-level .apkg extraction
- `AnkiDatabaseReader` - Read Anki's SQLite schema
- `ImportService` - Orchestrate full import

**Testing:**
- Unit tests with sample .apkg files
- Verify note type parsing
- Verify field extraction
- Verify media file handling

---

### Module 5: Template Renderer

Render note fields into card HTML.

**Features:**
- Parse `{{FieldName}}` placeholders
- Handle `{{FrontSide}}` on answer templates
- Process cloze deletions `{{c1::text::hint}}`
- Apply note type CSS
- Resolve media references

**Classes:**
- `TemplateParser` - Parse template syntax
- `TemplateRenderer` - Render with field values
- `ClozeProcessor` - Handle cloze syntax
- `MediaResolver` - Resolve media URLs

**Testing:**
- Template parsing tests
- Cloze extraction tests
- Full render tests with various note types

---

### Module 6: Study Session

Manage the review flow.

**Features:**
- Fetch due cards (new + review + learning)
- Present cards in proper order
- Handle user ratings
- Update card scheduling
- Track session statistics

**Classes:**
- `StudySession` - Session state and logic
- `CardQueue` - Priority queue for card ordering
- `SessionStats` - Track reviews, time, ratings

**Providers:**
- `studySessionProvider` - Current session state
- `currentCardProvider` - Card being studied
- `sessionStatsProvider` - Live statistics

**Testing:**
- Session creation with due cards
- Card ordering logic
- Rating and rescheduling
- Session completion

---

### Module 7: UI Screens

Match Anki's interface closely.

**Screens:**

1. **Deck List Screen** (Home)
   - List of decks with card counts (new/learning/review)
   - Tap to study, long-press for options
   - FAB for import/add deck
   - Matches Anki's main screen layout

2. **Study Screen**
   - Card display with HTML rendering
   - Tap to reveal answer
   - Rating buttons (Again, Hard, Good, Easy)
   - Shows interval preview above buttons
   - Progress indicator

3. **Import Screen**
   - File picker for .apkg
   - Import progress indicator
   - Success/error feedback

4. **Deck Options Screen**
   - New cards per day
   - Max reviews per day
   - (Minimal for now)

5. **Browse Screen**
   - Search cards
   - Filter by deck/tags
   - Edit cards

**Testing:** Widget tests for all screens

---

## Implementation Order

### Phase 1: Foundation (Modules 1-3)
1. ✅ Set up project structure and dependencies
2. ✅ Implement core entities
3. ✅ Set up Drift database with all tables
4. ✅ Implement and test all DAOs
5. ✅ Implement and thoroughly test FSRS Scheduler Service

### Phase 2: Import (Module 4)
6. ✅ Implement APKG parser
7. ✅ Implement Anki database reader
8. ✅ Implement import service
9. ✅ Test with real .apkg files

### Phase 3: Rendering (Module 5)
10. ✅ Implement template parser
11. ✅ Implement cloze processor
12. ✅ Implement template renderer
13. ✅ Test all note type rendering

### Phase 4: Study Logic (Module 6)
14. ✅ Implement study session logic
15. ✅ Implement card queue
16. ✅ Test session flow

### Phase 5: UI (Module 7)
17. ✅ Implement deck list screen
18. ✅ Implement study screen
19. ✅ Implement import flow
20. ✅ Implement browse screen

### Phase 6: Polish
21. ✅ Media playback (audio/video)
22. ✅ Error handling and edge cases
23. ✅ Integration tests

---

## Testing Strategy

Each module must pass tests before being marked complete.

| Module | Test Type | Coverage Target |
|--------|-----------|-----------------|
| Entities | Unit | 100% |
| Database | Integration | 100% of DAOs |
| Scheduler | Unit | 100% |
| Import | Unit + Integration | All code paths |
| Renderer | Unit | All template types |
| Study | Unit | Session logic |
| UI | Widget | All screens |

**Test Commands:**
```bash
# Run all tests
flutter test

# Run specific module tests
flutter test test/scheduler/
flutter test test/database/
flutter test test/import/
```

---

## Dependencies to Add

```yaml
dependencies:
  flutter:
    sdk: flutter

  # State Management
  flutter_riverpod: ^2.4.0
  riverpod_annotation: ^2.3.0

  # Database
  drift: ^2.14.0
  sqlite3_flutter_libs: ^0.5.0
  path_provider: ^2.1.0
  path: ^1.8.0

  # FSRS
  fsrs: ^2.0.0

  # File handling
  file_picker: ^6.1.0
  archive: ^3.4.0

  # HTML rendering
  flutter_html: ^3.0.0

  # Media
  audioplayers: ^5.2.0
  video_player: ^2.8.0

  # Utilities
  uuid: ^4.2.0
  collection: ^1.18.0
  equatable: ^2.0.5

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0

  # Code generation
  build_runner: ^2.4.0
  drift_dev: ^2.14.0
  riverpod_generator: ^2.3.0

  # Testing
  mockito: ^5.4.0
  build_runner: ^2.4.0
  mocktail: ^1.0.0
```

---

## File Structure Preview

After implementation, the project will look like:

```
lib/
├── core/
│   ├── constants/
│   │   └── app_constants.dart
│   ├── errors/
│   │   └── failures.dart
│   └── utils/
│       └── string_utils.dart
│
├── database/
│   ├── database.dart
│   ├── database.g.dart
│   ├── tables/
│   │   ├── decks_table.dart
│   │   ├── note_types_table.dart
│   │   ├── notes_table.dart
│   │   ├── cards_table.dart
│   │   └── review_logs_table.dart
│   └── daos/
│       ├── deck_dao.dart
│       ├── note_type_dao.dart
│       ├── note_dao.dart
│       ├── card_dao.dart
│       └── review_log_dao.dart
│
├── scheduler/
│   ├── scheduler_service.dart
│   └── scheduler_config.dart
│
├── features/
│   ├── import/
│   │   ├── data/
│   │   │   ├── apkg_parser.dart
│   │   │   └── anki_database_reader.dart
│   │   ├── domain/
│   │   │   └── import_service.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── import_provider.dart
│   │       └── screens/
│   │           └── import_screen.dart
│   │
│   ├── deck/
│   │   ├── domain/
│   │   │   └── entities/
│   │   │       └── deck.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── deck_provider.dart
│   │       └── screens/
│   │           └── deck_list_screen.dart
│   │
│   ├── study/
│   │   ├── domain/
│   │   │   ├── study_session.dart
│   │   │   └── card_queue.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── study_provider.dart
│   │       ├── screens/
│   │       │   └── study_screen.dart
│   │       └── widgets/
│   │           ├── card_display.dart
│   │           └── rating_buttons.dart
│   │
│   └── renderer/
│       ├── template_parser.dart
│       ├── template_renderer.dart
│       ├── cloze_processor.dart
│       └── media_resolver.dart
│
└── main.dart

test/
├── database/
│   ├── daos/
│   │   ├── deck_dao_test.dart
│   │   ├── note_type_dao_test.dart
│   │   ├── note_dao_test.dart
│   │   ├── card_dao_test.dart
│   │   └── review_log_dao_test.dart
│   └── database_test.dart
│
├── scheduler/
│   └── scheduler_service_test.dart
│
├── features/
│   ├── import/
│   │   ├── apkg_parser_test.dart
│   │   └── import_service_test.dart
│   ├── study/
│   │   └── study_session_test.dart
│   └── renderer/
│       ├── template_parser_test.dart
│       ├── cloze_processor_test.dart
│       └── template_renderer_test.dart
│
└── fixtures/
    └── sample.apkg
```

---

## Success Criteria

The app is complete when:

1. ✅ Can import any standard .apkg file
2. ✅ Displays cards with proper HTML/CSS rendering
3. ✅ Supports Basic, Basic+Reversed, and Cloze note types
4. ✅ Plays audio and displays images/video
5. ✅ Uses FSRS algorithm for scheduling
6. ✅ Persists all data locally
7. ✅ Shows deck list with accurate counts
8. ✅ Study flow matches Anki (reveal → rate)
9. ✅ All modules have passing tests
