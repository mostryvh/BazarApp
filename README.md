# BazarApp


![BazarApp Banner](docs/screenshots/banner.jpeg)


![Flutter](https://img.shields.io/badge/Flutter-cross--platform-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13%2B-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black)
![State management](https://img.shields.io/badge/State-BLoC%20%2F%20Cubit-6B4EFF)

BazarApp is a Flutter bookstore application for web and mobile. It combines a customer storefront with an administration dashboard, Firebase-backed data, and Arabic/English localization.

## Contents

- [Key Features](#key-features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Run and Build](#run-and-build)
- [Testing](#testing)
- [Screenshots](#screenshots)

## Key Features

### Storefront (Customer)

- Browse books, categories, authors, featured collections, and current offers.
- Search by book title, author, or category.
- Save favorites locally with Hive.
- Read and submit book ratings and reviews.
- Manage a shopping cart, apply promo codes, and review order totals.
- Check out with Vodafone Cash, InstaPay, or cash on delivery (COD); online payments can include an uploaded transfer receipt.
- View order history and in-app notifications.
- Contact support through the Help Center.
- Switch between light and dark themes.
- Use Arabic or English with RTL/LTR layout direction.

### Admin Dashboard & RBAC

- Role-aware access for `super_admin`, `admin`, `staff`, and `user`.
- Manage books, authors, categories, offers, orders, and team members.
- Configure payment methods and shipping fees.
- Review electronic payment receipts and update order/payment statuses.
- View sales totals, order-status distribution, and best-selling books.
- Staff capabilities are controlled by assigned permissions.

### Visual Polish

- Custom animated splash screen with a page-flipping book.
- Hero transitions between book cards and book details.
- Theme-aware shimmer loading and staggered card entrances.
- Responsive layouts for mobile and wide web screens.
- Animated cart item-count badge.

## Tech Stack

| Area | Technology |
| --- | --- |
| App and UI | Flutter, Dart |
| Authentication | Firebase Authentication |
| Data | Cloud Firestore |
| State management | `flutter_bloc` (Cubit) |
| Favorites | Hive |
| Image uploads | Cloudinary |
| Charts | `fl_chart` |
| Email notifications | Google Apps Script over HTTP |
| Localization | Flutter localization, Arabic and English |

## Project Structure

```text
lib/
├── main.dart
├── firebase_options.dart
├── Screans/
│   ├── Authentication/       # Sign in, sign up, verification
│   ├── Start_App/            # Splash and onboarding
│   ├── admin/                # Admin dashboard and management screens
│   ├── all_App_screans/      # Storefront, search, cart, checkout, books
│   └── profileScrean/        # Profile, favorites, help, order history
├── core/
│   ├── Widget/               # Shared UI components
│   └── helpers/              # Routes, themes, validation, services
└── cubit/
    ├── Authentication_cubit/
    ├── cart_cubit/
    ├── app_settings_cubit.dart
    └── main_navigation_cubit.dart

test/
├── unit/
└── widget/
```

The existing `Screans` and `screan` spellings are retained because they are part of the current import paths.

## Getting Started

### Prerequisites

- Flutter SDK and Dart SDK compatible with the constraint in `pubspec.yaml` (Dart `^3.13.1`).
- Chrome for web, or an Android emulator/device for mobile.
- A Firebase project for authentication and Firestore-backed features.

### Install

```bash
git clone https://github.com/mostryvh/BazarApp.git
cd BazarApp
flutter pub get
```

### Configure services

1. **Firebase**
   - Create or select a Firebase project and enable the authentication providers used by the app.
   - Configure Firebase for the desired platforms with FlutterFire CLI:

     ```bash
     dart pub global activate flutterfire_cli
     flutterfire configure
     ```

   - This generates/updates `lib/firebase_options.dart`. The repository also contains a Firebase options file; use the configuration for your own Firebase project when running a separate deployment.
   - Create a Firestore database and apply production-appropriate security rules for user-owned data, orders, notifications, and admin roles. Do not use open test rules in production.
   - Add any required native Firebase platform configuration for your own project. Never commit Firebase service-account credentials or other private keys.

2. **Cloudinary image uploads**
   - Configure the Cloudinary cloud name and unsigned upload preset expected by the app.
   - Never put a Cloudinary API secret in Flutter client code or commit it to the repository.

3. **Email notifications**
   - Deploy a Google Apps Script endpoint for order and support emails.
   - Configure its deployment URL as `EmailService.scriptUrl` in `lib/core/helpers/email_service.dart`.
   - Keep credentials and private deployment data out of source control. Email delivery requires a reachable, correctly deployed endpoint.
## Run and Build

Run in Chrome:

```bash
flutter run -d chrome --web-port=8080
```

Run on a connected mobile device or selected emulator:

```bash
flutter run
```

Build the web app or Android APK:

```bash
flutter build web
flutter build apk
```

## Testing

Run the automated tests and static analysis:

```bash
flutter test
flutter analyze
```

## Screenshots

| Splash | Onboarding | Login |
| :---: | :---: | :---: |
| <img src="docs/screenshots/splash.png" alt="Splash Screen" width="240" /> | <img src="docs/screenshots/onboarding.jpg" alt="Onboarding Screen" width="240" /> | <img src="docs/screenshots/login.png" alt="Login Screen" width="240" /> |

| Home (Dark Mode) | Category (Light Mode) | Admin Dashboard |
| :---: | :---: | :---: |
| <img src="docs/screenshots/home-dark.jpg" alt="Home Screen Dark Mode" width="240" /> | <img src="docs/screenshots/category-light.jpg" alt="Category Screen Light Mode" width="240" /> | <img src="docs/screenshots/admin-dashboard.jpg" alt="Admin Dashboard" width="240" /> |

| BazarApp-diagram |
| :---: | :---: | :---: |
| <img src="docs/screenshots/BazarApp-diagram.png" alt="BazarApp-diagram" width="240" /> | 
