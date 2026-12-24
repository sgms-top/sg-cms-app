<div align="center">

# SG APP — SG Management Systems Mobile Companion

**Enterprise White-Label Flutter Companion App for SG CMS & Management Systems**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Architecture](https://img.shields.io/badge/Architecture-GetX%20MVC-8B5CF6)](https://pub.dev/packages/get)
[![Realtime](https://img.shields.io/badge/Realtime-Socket.IO%20v4-10B981)](https://socket.io)
[![Security](https://img.shields.io/badge/Auth-Passkeys%20%7C%202FA%20%7C%20Biometrics-F59E0B)](#security--authentication)
[![White-Label](https://img.shields.io/badge/White--Label-Ready-0EA5E9)](WHITE_LABEL.md)

[SG Management Systems (sgwa.net)](https://sgwa.net) · [SGMS Platform (sgms.top)](https://sgms.top) · [White-Label Guide](WHITE_LABEL.md)

</div>

---

## Overview

**SG APP** is the official cross-platform mobile companion application for **SG | Management Systems** ([sgwa.net](https://sgwa.net) / [sgms.top](https://sgms.top)). Built with **Flutter** and **GetX MVC**, it delivers full web-dashboard parity for managing tasks, real-time team chat, multi-language blog articles, media & downloads libraries, personal notes, submissions, and inquiries — all powered by dynamic server-driven branding, localization, and permissions.

---

## Key Features

### Dynamic Branding & Multi-Language (RTL / LTR)
- **Zero-Rebuild Branding**: Fetches light/dark logos, color palettes, maintenance status, and force-update rules dynamically from `GET /api/v1/app/config`.
- **Dynamic Languages**: Populated at runtime from `GET /api/v1/app/languages` with full Arabic (RTL) & English (LTR) support and **Almarai** typography across Light, Dark, and System themes.
- **Role-Based Permissions**: Every navigation tab, quick action, section, and destructive action is gated dynamically by user permissions from the backend.

### Security & Authentication
- **Passkeys (WebAuthn / FIDO2)**: Passwordless sign-in and device passkey management (`POST /auth/passkeys/*`, `/profile/passkeys/*`) with iOS Associated Domains & Android Digital Asset Links.
- **Two-Factor Authentication (2FA)**: Full TOTP setup with QR code, copyable secret key, 8 recovery codes, regeneration, and login challenge verification.
- **Biometric App Lock**: Native Face ID, Touch ID, and Fingerprint app lock on launch and background resume.
- **Password & Session Management**: 2-step Forgot/Reset Password flow, Change Password, and Active Sessions viewer with remote revoke.

### Tasks, Missions & Real-Time Collaboration
- **3-Step Task Assignment Wizard**: Basic Details, Team & External Participants (Single Employee, searchable Group, Entire Role, External Only), and drag-and-drop reorderable **Missions & Sub-items**.
- **Web-Parity Stage Workflow**: Read-only automatic stages (`new`, `in_progress`, `awaiting_review`) and gated manual transitions (`in_review`, `revision`, `completed`).
- **Live Task Chat**: Real-time messaging with voice note recording/playback, file attachments, and unread-only badge counters.
- **Enriched Task Notes**: Segmented **Internal Notes** vs **Shared Notes**, color-coded categories (`info`, `warning`, `decision`, `action`), pinning, and inline voice notes.
- **External Participant Sharing**: Uses authoritative `access_url` links from the backend with a native Share Sheet (**Copy Link**, **WhatsApp**, **Messenger**, **System Share**).
- **Paginated Activity Log & Attachments**: Full audit trail with pagination and direct file upload.

### Blog Posts & Multi-Language CMS
- **True WYSIWYG HTML Editor**: Two-row visual editor (Font Family, Headings 1–4 + Normal, Sizes Small/Normal/Large/Huge, formatting, alignment, lists, quotes, code, links, Media Library images, YouTube embeds, and `</> HTML` toggle).
- **One-Click Auto-Translate**: Translates titles, short excerpts, HTML bodies, and SEO metadata across all active languages via `POST /api/v1/app/translate` when enabled by the backend.
- **Editorial Workflow**: Role-gated status transitions (`draft`, `in_review`, `approved`, `published`, `scheduled`) with schedule date/time picker and full-fidelity article preview.

### Media Library & Downloads (SGdownloads)
- Nested folder navigation with clickable breadcrumbs, amber folder cards, and **Long-Press Drag & Drop** file organization.
- Reusable folder-navigable Media Picker across Blog Posts and Editors.
- Full Downloads management with Service/Post linking, extension-filtered uploads, and Trash (**Restore**, **Delete Permanently**, **Empty Trash**).

### Personal Notes, Inbox & Realtime Push
- **Personal Notes**: Adaptive 2-column / full-width grid, collapsible Pinned section, color filtering, Note Preview modal, Rich HTML editor, and Bulk Delete mode.
- **Submissions & Inquiries**: Real-time inbox with live status updates and unread tracking.
- **Realtime + Push Notifications**:
  - **Socket.IO v4** live updates (`task.changed`, `submission.changed`, `notification.created`) with automatic reconnection.
  - **Dynamic Firebase Cloud Messaging (FCM)**: Runtime `FirebaseOptions` initialization directly from `GET /api/v1/app/config` (`config.fcm`) — no bundled `google-services.json` or `GoogleService-Info.plist` required.

---

## Project Architecture

```text
lib/
├── main.dart                     # Pre-bootstrap config, dynamic Firebase init, GetX DI
├── app.dart                      # Dynamic ThemeData (Light/Dark + Almarai) & RTL/LTR
├── core/                         # Barrel: lib/core/core.dart
│   ├── constants/                # Configurable BASE_URL (--dart-define)
│   ├── localization/             # Bilingual EN/AR translations
│   ├── network/                  # Dio ApiClient + interceptors
│   ├── notifications/            # Dynamic FcmService (register/unregister/tap routing)
│   ├── realtime/                 # Socket.IO v4 RealtimeService
│   ├── security/                 # BiometricService (Face ID / Touch ID / Fingerprint)
│   ├── storage/                  # GetStorage + FlutterSecureStorage
│   ├── theme/                    # Dynamic BrandColors & AppTheme
│   └── utils/                    # UrlHelper, PermissionHelper, DateUtils
├── models/                       # Barrel: lib/models/models.dart
├── services/                     # Barrel: lib/services/services.dart
├── controllers/                  # Barrel: lib/controllers/controllers.dart
├── widgets/                      # Barrel: lib/widgets/widgets.dart
└── screens/                      # Feature modules (auth, dashboard, tasks, posts, media, downloads, notes, submissions, testimonials, notifications, profile, splash)
```

---

## Getting Started

### Prerequisites
- Flutter SDK `3.x` / Dart SDK `3.x`
- Xcode (for iOS builds) & Android Studio / JDK 17 (for Android builds)
- A running **SG CMS / SG Management Systems** backend exposing `/api/v1/app`

### Installation & Local Run
```bash
# 1. Clone the repository
git clone https://github.com/sgms-top/sg-cms-app.git
cd sg-cms-app

# 2. Install packages
flutter pub get

# 3. Run against your backend API URL
flutter run --dart-define=BASE_URL=https://your-domain.com/api/v1/app
```

---

## White-Label Rebranding (3 Commands)

This repository is engineered for rapid White-Label deployment across multiple clients without editing Dart source code. See [WHITE_LABEL.md](WHITE_LABEL.md) for the complete checklist.

```bash
# 1. Set client Package Name / Bundle ID (Android & iOS)
dart run change_app_package_name:main com.client.app

# 2. Set client App Display Name (All platforms)
dart run rename_app:main all="Client App"

# 3. Replace assets/icon/app_icon.png & regenerate launcher icons
dart run flutter_launcher_icons

# 4. Build release binaries with the client's API endpoint
flutter build appbundle --release --dart-define=BASE_URL=https://client.com/api/v1/app
flutter build ipa --release --dart-define=BASE_URL=https://client.com/api/v1/app
```

---

## Official Links

- **SG Management Systems**: [https://sgwa.net](https://sgwa.net)
- **SGMS Platform**: [https://sgms.top](https://sgms.top)
- **Repository**: [https://github.com/sgms-top/sg-cms-app](https://github.com/sgms-top/sg-cms-app)

---

## Copyright & License

**Copyright © 2026 Eslam Awad — SG Management Systems ([sgwa.net](https://sgwa.net) / [sgms.top](https://sgms.top)). All rights reserved.**

This software and its source code are the proprietary intellectual property of **Eslam Awad / SG Management Systems (SGWA / SGMS)**. Unauthorized copying, redistribution, resale, or commercial use without prior written permission from the copyright holder is strictly prohibited.

For licensing, white-label inquiries, or enterprise support, contact **dev@sgwa.net** or visit **[sgwa.net](https://sgwa.net)** / **[sgms.top](https://sgms.top)**.
