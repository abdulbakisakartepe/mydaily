# MyDaily

A simple, offline daily planner for Android, built with Flutter.
MyDaily was the first app published by [Batufa Studio](https://batufa.com) on Google Play.

MyDaily brings notes, a personal diary and daily plans together in one app. All data stays on the
device: there is no account, no server and no tracking.

## Features

- **Notes:** create, edit and delete notes.
- **Diary:** write daily entries and attach photos from your gallery.
- **Plans:** plan your day and mark each plan with a status color.
- **Dark theme:** switch between light and dark themes.
- **Offline first:** everything is stored locally in a SQLite database.
- **Turkish interface** with Turkish date formatting.

## Tech stack

| Area | Technology |
| --- | --- |
| Framework | Flutter (Dart) |
| State management | Provider |
| Local database | sqflite (SQLite) |
| Settings | shared_preferences |
| Media | image_picker, cached_network_image |
| UI | google_fonts, Material 3 |

## Project structure

```
lib/
├── main.dart              # App entry point: providers, theme, navigation
├── database/              # SQLite helper (create, read, update, delete)
├── models/                # Note, DiaryEntry and Plan data models
├── screens/               # Home, notes, diary, plans and settings screens
└── themes/                # Light/dark themes and the theme provider
```

## Getting started

```bash
git clone https://github.com/abdulbakisakartepe/mydaily.git
cd mydaily
flutter pub get
flutter run
```

Requires the Flutter SDK (Dart 3.10 or newer).

## Privacy

MyDaily does not collect or send any personal data. See the
[privacy policy](https://github.com/abdulbakisakartepe/mydaily-privacy).

## Author

**Abdulbaki Sakartepe** · Co-founder of Batufa Studio
[LinkedIn](https://www.linkedin.com/in/abdulbaki-sakartepe-8581753a0) · [batufa.com](https://batufa.com)
