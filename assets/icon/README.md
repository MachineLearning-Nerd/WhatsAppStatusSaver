# App Icon Assets

Place your icon files in this directory:

## Required Files:

1. **app_icon.png** (1024x1024px)
   - Main app icon with transparency
   - Used for iOS and Android adaptive foreground

2. **app_icon_adaptive.png** (1024x1024px)
   - Icon WITHOUT transparency (solid background)
   - Used for Android adaptive icon layering

## Design Specifications:

- **Colors**:
  - Primary: #25D366 (WhatsApp light green)
  - Secondary: #075E54 (WhatsApp dark green)
  - Accent: #DCF8C6 (Light green)

- **Style**: Abstract geometric shapes, clean and modern

## Recommended Tools:

1. **Figma** (Free, web-based) - https://figma.com
2. **Inkscape** (Free, open-source) - https://inkscape.org
3. **Canva** (Freemium) - https://canva.com

## Design Concept:

Create an icon with:
- Gradient green background circle
- White play/save triangle in center
- Small accent circles suggesting movement/status
- Clean, modern, works at small sizes

## After creating icons:

Run these commands to generate all platform icons:
```bash
flutter pub get
dart run flutter_launcher_icons
```
