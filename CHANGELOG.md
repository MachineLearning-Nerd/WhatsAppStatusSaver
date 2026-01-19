# Changelog

All notable changes to the "WhatsApp Status Saver" project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-01-19

### Added
- Initial release of WhatsApp Status Saver
- View and browse WhatsApp & WhatsApp Business statuses
- Save images and videos to device storage
- Smart duplicate detection (by filename + file size)
- Organized storage (images to Pictures/StatusSaver, videos to Movies/StatusSaver)
- Built-in video player with progress indicator
- Full-screen image viewer
- Share functionality for saved statuses
- Auto-refresh on app resume
- Security features:
  - Magic number validation for file content
  - File size verification
  - Path sanitization
- Material Design 3 UI with WhatsApp-inspired colors
- Comprehensive error handling
- Debug logging for troubleshooting

### Fixed
- Extra colon issue in video view path that caused "File not found" error
- Path sanitization now removes leading colons from file paths
- Defensive programming: path sanitization at multiple layers

### Security
- Implemented file content validation using magic numbers
- Added checks for spoofed file extensions
- Proper runtime permission handling

---

## [Unreleased]

### Planned
- Multi-language support
- Dark/Light theme toggle
- Status deletion within the app
- Batch save functionality
- Organize saved statuses by date
- Search functionality
- Download progress indicator
