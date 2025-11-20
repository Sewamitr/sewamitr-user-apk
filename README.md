# SewaMitr - Civic Issue Reporting Platform

A Flutter mobile app for reporting and tracking civic issues with real-time updates, community engagement, and government integration.

## Features

- 📧 Email/Password Authentication
- 🌍 Multi-language Support (English/Hindi)
- 📸 Issue Reporting with Photos & Audio
- 🗺️ OpenStreetMap Integration (No API Key Required)
- 📍 Location-based Issue Tracking
- 👥 Community Feed & Voting
- 🎯 Real-time Issue Status Updates
- 🏆 Gamification System

## Tech Stack

- **Frontend**: Flutter 3.0+
- **Backend**: Supabase (PostgreSQL, Storage, Auth)
- **Maps**: OpenStreetMap via flutter_map
- **State Management**: Provider

## Prerequisites

- Flutter SDK 3.0 or higher
- Dart SDK
- Android Studio / VS Code
- Supabase Account (Free tier available)

## Quick Setup

### 1. Clone Repository

```bash
git clone <repository-url>
cd sewamitr
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Setup Supabase

Follow the detailed instructions in [SUPABASE_SETUP.md](SUPABASE_SETUP.md)

**Quick steps:**
1. Create Supabase project
2. Run SQL from `SUPABASE_SETUP.md`
3. Create storage bucket named "sewamitr"
4. Get your URL and anon key

### 4. Configure App

Create `.env` file from example:

```bash
cp .env.example .env
```

Edit `.env` and add your Supabase credentials:

```
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
```

### 5. Run App

```bash
flutter run
```

### 6. Build APK

```bash
flutter build apk --release
```

APK location: `build/app/outputs/flutter-apk/app-release.apk`

## Project Structure

```
lib/
├── models/              # Data models
│   ├── issue_model.dart
│   └── user_model.dart
├── screens/             # UI screens
│   ├── auth/           # Login & Signup
│   ├── dashboard/      # Main app screens
│   └── profile/        # User profile
├── services/            # Business logic
│   ├── auth_service.dart
│   ├── issue_service.dart
│   ├── location_service.dart
│   └── language_service.dart
├── widgets/             # Reusable components
│   ├── audio_recorder_widget.dart
│   └── osm_feed_map.dart
└── main.dart           # App entry point
```

## Key Features Explained

### 1. Issue Reporting
- Capture photos or select from gallery
- Record audio descriptions
- Pin location on map
- Categorize issues (road, water, electricity, etc.)

### 2. Community Feed
- View nearby issues (1km radius)
- Filter by trending, priority, or new
- Upvote issues
- Real-time map view

### 3. Location Services
- OpenStreetMap integration (no API key needed)
- Tap-to-pin location selection
- Automatic address lookup (on mobile)
- Distance calculation

### 4. Audio Recording
- Record voice descriptions
- Automatic upload to Supabase storage
- Playback support

## Customization

### Change App Icon & Splash Screen

1. Place your logo (512x512 PNG) at: `assets/images/logo.png`
2. Run:
```bash
flutter pub run flutter_launcher_icons
flutter build apk --release
```

### Change Colors

Edit `lib/main.dart`:
```dart
colorScheme: ColorScheme.fromSeed(
  seedColor: const Color(0xFF2196F3), // Change this
),
```

## Troubleshooting

### Audio Recording Not Working
```bash
flutter clean
flutter pub get
flutter run
```
(Full rebuild required for native plugins)

### Map Not Loading
- Check internet connection
- OpenStreetMap tiles load from internet
- On web, address lookup shows coordinates only

### Build Errors
```bash
flutter clean
flutter pub get
flutter build apk --release
```

## Dependencies

```yaml
dependencies:
  flutter_map: ^6.2.1          # OpenStreetMap
  supabase_flutter: ^2.3.4     # Backend
  provider: ^6.1.1             # State management
  geolocator: ^10.1.1          # Location
  image_picker: ^1.0.7         # Photos
  record: ^5.2.1               # Audio
  permission_handler: ^11.4.0  # Permissions
```

## Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## License

MIT License - see LICENSE file for details

## Support

For issues and questions:
- Open an issue on GitHub
- Check [SUPABASE_SETUP.md](SUPABASE_SETUP.md) for backend setup

## Acknowledgments

- OpenStreetMap for free map tiles
- Supabase for backend infrastructure
- Flutter community for amazing packages
