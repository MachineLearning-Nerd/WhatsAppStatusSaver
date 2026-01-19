# Splash Screen Logo

Place your splash logo in this directory:

## Required File:

**splash_logo.png** (512x512px)
- With transparency (PNG format)
- Centered logo for splash screen
- Will be displayed on green background (#25D366)

## Design Specifications:

- **Background**: Green (#25D366) - handled by splash config
- **Logo**: White or transparent design
- **Style**: Simplified version of app icon
- **Size**: 512x512px (will be scaled automatically)

## After creating splash logo:

Run these commands to generate splash screens:
```bash
flutter pub get
dart run flutter_native_splash:create
```
