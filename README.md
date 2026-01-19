<div align="center">

  <h1>📱 WhatsApp Status Saver</h1>

  <p>Save and share WhatsApp & WhatsApp Business statuses easily with this open-source Flutter app</p>

  [![Flutter](https://img.shields.io/badge/Flutter-3.38.7-02569B?logo=flutter)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.10.7-0175C2?logo=dart)](https://dart.dev)
  [![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
  [![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](http://makeapullrequest.com)

  <img src="assets/icon/app_icon.png" alt="App Icon" width="120" height="120">

</div>

---

## ✨ Features

- 📸 **View Statuses** - Browse all WhatsApp & WhatsApp Business statuses in a beautiful gallery view
- 💾 **Save Statuses** - Download images and videos to your device with one tap
- 🔍 **Smart Duplicate Detection** - Automatically detects if a status is already saved (by filename + file size)
- 📂 **Organized Storage** - Saves images to Pictures/StatusSaver and videos to Movies/StatusSaver
- 🎬 **Built-in Video Player** - Watch videos directly within the app
- 🖼️ **Full-screen Image Viewer** - View images in full-screen mode
- 📤 **Share Functionality** - Share saved statuses with other apps
- 🔄 **Auto-refresh** - Automatically reloads statuses when you return to the app
- 🔒 **Security First** - Validates file content using magic numbers to prevent spoofed files
- 🎨 **Material Design 3** - Modern, clean UI with WhatsApp-inspired colors
- 📱 **Android Support** - Optimized for Android devices

---

## 📸 Screenshots

> **Note:** Screenshots will be added. For now, here's what you can expect:

| Home Screen | Status Viewer | Saved Statuses |
|-------------|---------------|----------------|
| *Coming soon* | *Coming soon* | *Coming soon* |

---

## 🚀 Installation

### Method 1: Install APK

1. Download the latest APK from the [Releases](https://github.com/yourusername/whatsapp_status_saver/releases) section
2. Enable "Install from unknown sources" in your phone's Settings > Security
3. Tap the APK file to install

### Method 2: Build from Source

#### Prerequisites

- Flutter SDK 3.38.7 or higher
- Dart SDK 3.10.7 or higher
- Android Studio / VS Code with Flutter extensions
- Android device or emulator running Android 5.0+ (API level 21+)

#### Steps

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/whatsapp_status_saver.git
   cd whatsapp_status_saver
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   # For debug build
   flutter run

   # For release build
   flutter run --release
   ```

4. **Build APK**
   ```bash
   # Build release APK
   flutter build apk --release

   # Output: build/app/outputs/flutter-apk/app-release.apk
   ```

---

## 📖 Usage Guide

### First Time Setup

1. **Open the App** - Launch WhatsApp Status Saver on your Android device
2. **Grant Permissions** - Allow storage permissions when prompted
3. **Select WhatsApp Folder** - Navigate to your WhatsApp .Statuses folder:
   - For WhatsApp: `/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/.Statuses`
   - For WhatsApp Business: `/storage/emulated/0/Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses`

### Saving Statuses

1. **Browse** - Scroll through the gallery to find a status you like
2. **Tap to View** - Tap any status to view it in full-screen
3. **Save** - Tap the save icon (💾) in the top-right corner
4. **Confirmation** - You'll see a SnackBar confirmation with a "VIEW" button
5. **View Saved File** - Tap "VIEW" to open the saved file in your default gallery/video player

### Understanding Duplicate Detection

- If you try to save a status that's already saved, the app will detect it
- You'll see an orange "Already saved" notification
- The "VIEW" button will show you where the file is saved
- Duplicate detection uses both filename AND file size for accuracy

---

## 🏗️ Architecture

This app follows a **clean architecture** pattern with clear separation of concerns:

```
lib/
├── core/                  # Core utilities and constants
│   ├── constants/        # App constants
│   ├── theme/           # App theme configuration
│   └── utils/           # Utility functions (date, file, etc.)
├── data/                 # Data layer
│   ├── models/          # Data models (StatusItem)
│   ├── repositories/    # Repository implementations
│   └── services/        # External services (MediaStore)
├── presentation/         # UI layer
│   ├── home/            # Home screen (status gallery)
│   ├── viewer/          # Viewer screen (full-screen view)
│   └── widgets/         # Reusable widgets
└── routes/              # App navigation
```

### Key Components

- **StatusRepository** - Handles all file operations and status fetching
- **ViewerController** - Manages viewer screen state using Provider pattern
- **FileUtils** - Utility functions for file operations and validation
- **MediaStoreService** - Handles Android MediaStore API interactions

---

## 🔧 Technical Details

### State Management
- **Provider** (`^6.1.2`) - Simple and efficient state management

### Key Dependencies

| Package | Version | Purpose |
|---------|---------|---------|
| `video_player` | ^2.9.1 | Play videos within the app |
| `cached_network_image` | ^3.4.1 | Cache and display images |
| `permission_handler` | ^12.0.0 | Handle Android permissions |
| `path_provider` | ^2.1.4 | Get device directory paths |
| `photo_manager` | ^3.0.0 | MediaStore API access |
| `media_scanner` | ^2.2.0 | Register files with MediaStore |
| `open_file` | ^3.5.3 | Open files with default apps |
| `share_plus` | ^10.0.2 | Share files with other apps |
| `flutter_staggered_grid_view` | ^0.7.0 | Masonry grid layout |

### Security Features

- **Magic Number Validation** - Validates file content to prevent spoofed extensions
- **File Size Verification** - Checks file size for duplicate detection
- **Path Sanitization** - Removes invalid characters from file paths
- **Permission Checks** - Proper runtime permission handling

### Performance Optimizations

- **Lazy Loading** - Statuses are loaded on-demand
- **Caching** - Images and thumbnails are cached
- **Non-blocking Video Initialization** - Videos load in background with progress updates
- **Tree-shaking** - Unused icons are removed during build (99.8% reduction)

---

## 🐛 Troubleshooting

### Statuses not appearing?

1. Make sure you've **viewed the statuses in WhatsApp** first
2. Check that you selected the correct .Statuses folder
3. Try pulling down to refresh the status list
4. Check app permissions in Settings > Apps > WhatsApp Status Saver

### "File not found" error when clicking VIEW?

This issue has been fixed in version 1.0.0. The app now sanitizes file paths to remove any invalid characters.

### Can't save statuses?

1. Check storage permissions are granted
2. Ensure your device has sufficient storage space
3. Try restarting the app

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Development Setup

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Code Style

This project follows Flutter best practices:
- Use `flutter_lints` for code quality
- Follow effective Dart guidelines
- Write clean, readable code with proper documentation
- Add tests for new features

---

## 📝 Future Enhancements

- [ ] Multi-language support
- [ ] Dark/Light theme toggle
- [ ] Status deletion within the app
- [ ] Batch save functionality
- [ ] Organize saved statuses by date
- [ ] Search functionality
- [ ] WhatsApp status download status/progress indicator
- [ ] Support for WhatsApp status status updates (channels)

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- **Flutter Team** - For the amazing cross-platform framework
- **WhatsApp** - For the inspiration behind the app design
- **Open Source Community** - For the incredible packages and libraries

---

## 📞 Support

If you find this app helpful, please consider:
- ⭐ Starring the repository on GitHub
- 🐛 Reporting issues or bugs
- 💡 Suggesting new features
- 📖 Sharing with friends who might find it useful

---

<div align="center">

  **Made with ❤️ using Flutter**

  [🔝 Back to Top](#-whatsapp-status-saver)

</div>
