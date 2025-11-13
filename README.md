# Factory Main — Smart Maintenance & Technician Suite

Factory Main is a cross‑platform Flutter app for factory maintenance management. It streamlines machine scheduling, technician workflows, spare‑parts tracking, and admin visibility — with a clean, modern UI.


## ✨ Highlights

- Automated maintenance scheduling (Added + 10 days by default, configurable per machine)
- Calendar view for upcoming/overdue tasks (admin)
- Technician dashboard with due‑soon/overdue badges
- Spare‑parts replacement history with costs and per‑log linkage
- Role‑based access (Admin / Technician)
- Smooth, consistent page transitions across platforms
- Firebase Auth + Firestore (rules templates included)


## 📸 Screenshots (placeholders)

> Replace these with your own images (e.g. from the `screenshots/` folder).

| Admin Dashboard | Machine Details | Technician Home |
| --- | --- | --- |
| ![Admin](screenshots/admin.png) | ![Details](screenshots/details.png) | ![Tech](screenshots/tech.png) |


## 🧱 Architecture

- State management: Provider
- Data: Firebase Auth + Cloud Firestore
- Modules:
  - `auth/` login & signup
  - `admin/` dashboard, machines, calendar, requests
  - `technician/` home, logs, daily reading, details
  - `provider/` domain providers (auth, admin, machine, maintenance)
  - `utils/` validators, PDF report


## 🚀 Quick Start

1) Prerequisites

- Flutter 3.x+ (stable channel)
- A Firebase project (Android + iOS apps created)

2) Clone & install

```bash
git clone <repo-url>
cd factory_main
flutter pub get
```

3) Firebase setup

- Download and place your Firebase config files:
  - Android: `android/app/google-services.json`
  - iOS: `ios/Runner/GoogleService-Info.plist`
- Ensure these files are provided locally. They’re excluded from git by default for safety.

4) Run

```bash
flutter run
```


## 🔐 Environment & Secrets

Sensitive files are ignored via `.gitignore`:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `android/local.properties`, keystores (`*.jks`, `*.keystore`)
- All build artifacts (`build/`, `.dart_tool/`, etc.)

Commit your Firebase configs only if your team policy allows it. Otherwise distribute them securely (CI secrets, password vaults).


## 🧩 Notable Features (Deep‑dive)

- Maintenance scheduling
  - On machine add: `nextMaintenanceDate = addedDate + 10 days` (default)
  - On log/daily reading add: recompute based on interval days (default 10 / machine‑level override)
- Calendar
  - Markers for due‑soon (≤2 days), overdue, and upcoming
  - Bottom sheet with machine info
- Technician view
  - Assigned machines, due‑soon/overdue badges
  - Add logs and daily readings
- Spare parts
  - Parts per maintenance log with cost split
  - Dedicated tab in Details with totals and per‑part costs
- Smooth transitions
  - Global `PageTransitionsTheme` for consistent navigation across platforms


## 🗂 Folder Structure (short)

```
lib/
  admin/            # Admin pages
  auth/             # Auth pages + provider
  provider/         # Providers (admin, machine, maintenance, auth)
  technician/       # Technician pages
  utils/            # Helpers (validators, PDF)
  main.dart         # App entry
```


## 🧪 Running Tests

```bash
flutter test
```


## 🧰 Useful Commands

```bash
# Get deps
flutter pub get

# Run (device/emulator must be attached)
flutter run

# Build APK (debug)
flutter build apk --debug

# Build release APK / AppBundle
flutter build apk --release
flutter build appbundle --release
```


## 🧾 Firestore Security

See `FIRESTORE_RULES_SETUP.md` and `FIRESTORE_RULES_SUMMARY.md` for development and production rules examples. Always test with the emulator or a staging project before deploying rules.


## 🛠 Troubleshooting

- App doesn’t navigate after login until hot restart
  - Fixed: we rebuild on auth state changes and reload data; ensure you’re on latest main.
- RenderFlex overflow in machine details
  - Fixed by stacking dates vertically and wrapping badges; ensure you’re on latest main.
- Dark mode tab labels are not readable
  - Fixed by using theme colors for TabBar labels.


## 🤝 Contributing

Pull requests are welcome. Please:

- Use feature branches
- Keep PRs focused and small
- Add screenshots for UI changes where possible


## 📄 License

This project is licensed under the MIT License. See `LICENSE` (add if not present) for details.


---
Made with Flutter ❤️
