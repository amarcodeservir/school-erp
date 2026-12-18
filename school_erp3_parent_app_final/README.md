# 🎓 School ERP — Student & Parent App

A feature-rich **Flutter** mobile application designed for parents and students to stay connected with their school's academic ecosystem. Part of the [Projectworlds Multi-School ERP](https://github.com/projectworldsofficial-team) platform.

> **Current Version:** `2.0.0` · **SDK:** Flutter ≥ 3.9.2 · **Dart:** ≥ 3.9.2

---

## ✨ Features

| Module | Description |
|---|---|
| **Dashboard** | Centralized overview with quick-access cards for every module |
| **Attendance** | Daily / monthly attendance history with visual indicators |
| **Homework** | View assignments, due dates, and submission status |
| **Timetable** | Weekly class schedule with period-level detail |
| **Exams & Results** | Exam schedules, marks, grade cards |
| **Online Exams** | Take MCQ-based assessments directly in the app |
| **Fees & Payments** | Outstanding fees, payment history, and online payment (Razorpay, Stripe, Flutterwave, PayPal, PayU, Cashfree) |
| **Notices** | School announcements and circulars |
| **Calendar** | Academic calendar with events and holidays |
| **Gallery** | School event photos and media albums |
| **Library** | Book catalogue, issued/returned book tracking |
| **Study Center** | Study materials, video lessons (YouTube, native video), PDFs |
| **Transport** | Bus routes, stops, and live tracking via maps |
| **Health Records** | Student health history and medical information |
| **School Visits** | Schedule and track parent-teacher meetings |
| **Communication History** | Message logs between parents and school staff |
| **Profile** | Student profile management |
| **AI Chatbot** | In-app assistant for quick queries |
| **Biometric Auth** | Face / fingerprint login via device biometrics |
| **Push Notifications** | Real-time alerts via Firebase Cloud Messaging |

---

## 🏗️ Architecture

```
lib/
├── core/
│   ├── api/             # Dio HTTP client, auth interceptor, response parser
│   ├── error/           # Typed AppException layer & central ErrorHandler
│   ├── config/          # Environment & app configuration
│   └── theme/           # App-wide theming
├── features/            # Feature-first modules (19 modules)
│   └── <feature>/
│       ├── data/        # Repository + models
│       └── presentation/# Screens + widgets (Riverpod providers)
├── shared/
│   └── widgets/         # Reusable UI components (ErrorStateWidget, etc.)
└── main.dart            # App entry with global error boundary
```

**Key architectural decisions:**
- **State management:** [Riverpod](https://riverpod.dev/) (v3)
- **Networking:** [Dio](https://pub.dev/packages/dio) with typed interceptors
- **Routing:** [GoRouter](https://pub.dev/packages/go_router) for declarative navigation
- **Error handling:** Centralized `AppException` hierarchy with automatic Dio → friendly-message mapping
- **Push notifications:** Firebase Messaging + Flutter Local Notifications

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK **≥ 3.9.2**
- Android Studio / VS Code with Flutter plugin
- A running instance of the **Multi-School ERP Backend** (Laravel)

### Setup

```bash
# Clone the repository
git clone https://github.com/projectworldsofficial-team/projectworlds-multi-school-erp-student-parent-app.git
cd projectworlds-multi-school-erp-student-parent-app

# Install dependencies
flutter pub get

# Run on a connected device / emulator
flutter run
```

### Configuration

1. Update the API base URL in `lib/core/config/` to point to your backend instance.
2. Configure Firebase:
   - Place `google-services.json` (Android) in `android/app/`
   - Place `GoogleService-Info.plist` (iOS) in `ios/Runner/`
3. For payment gateways, add your merchant keys in the respective configuration files.

---

## 💳 Supported Payment Gateways

| Gateway | Package |
|---|---|
| Razorpay | `razorpay_flutter` |
| Stripe | `flutter_stripe` |
| Flutterwave | `flutterwave_standard` |
| PayPal | `flutter_paypal_payment` |
| PayU (India) | `payu_checkoutpro_flutter` |
| Cashfree | `flutter_cashfree_pg_sdk` |

---

## 📱 Supported Platforms

- ✅ Android
- ✅ iOS
- 🔧 Web (experimental)
- 🔧 Windows / macOS / Linux (experimental)

---

## 📋 Changelog

See [CHANGELOG.md](CHANGELOG.md) for a detailed history of changes.

### Latest — v2.0.0 (2026-05-30)

**Robust API & Error Handling Overhaul**
- Added typed `AppException` layer with automatic Dio failure classification
- Centralized `ErrorHandler` for consistent error logging
- Safe `ResponseParser` utilities to prevent crashes on malformed/HTML responses
- Release-mode crash fallback widget
- Hardened all 16 feature repositories with safe parsing
- Migrated all screen error states to use typed error objects
- Increased API timeouts to prevent false crash reports on slow networks

---

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

---

## 📄 License

This project is proprietary software by [Projectworlds](https://projectworldsofficial.com). All rights reserved.

---

<p align="center">
  Built with ❤️ using <a href="https://flutter.dev">Flutter</a> by the Projectworlds Team
</p>