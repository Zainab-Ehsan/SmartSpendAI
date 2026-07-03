# SmartSpend AI

SmartSpend AI is a Flutter-based personal finance management app that helps users track income, expenses, budgets, currency exchange, analytics, savings goals, recurring bills, receipt scanning, and monthly PDF reports. The app is designed with a clean Material 3 interface, multilingual support, and Firebase-backed authentication/data storage.

## Features

- Secure login, signup, email verification, and password reset
- Dashboard with monthly balance, income, expense, and smart insights
- Add income and expense records with category, note, date, and currency
- Expense history with search, filters, edit, delete, and currency conversion
- Currency exchange screen with live conversion and quick currency pairs
- Analytics dashboard with spending comparison, forecast, charts, category breakdown, and insights
- Monthly budget setup with alert threshold and budget health status
- Savings goals with progress tracking and contribution updates
- Recurring bills with monthly due tracking, mark-as-paid, and automatic expense creation
- Receipt scanner with gallery/camera image selection, OCR, smart total extraction, and expense creation
- PDF reports in the selected app language
- Multilingual UI support including English, Urdu, Arabic, Farsi, German, Chinese, French, Spanish, Turkish, and Hindi

## Screenshots

> Keep the `screenshots/` folder in the project root so these images appear correctly on GitHub.

<table>
  <tr>
    <td><b>Dashboard</b></td>
    <td><b>Dashboard Overview</b></td>
  </tr>
  <tr>
    <td><img src="screenshots/dashboard.png" width="300" /></td>
    <td><img src="screenshots/dashboard_overview.png" width="300" /></td>
  </tr>
  <tr>
    <td><b>Quick Actions</b></td>
    <td><b>Add Expense</b></td>
  </tr>
  <tr>
    <td><img src="screenshots/quick_actions.png" width="300" /></td>
    <td><img src="screenshots/add_expense.png" width="300" /></td>
  </tr>
  <tr>
    <td><b>Expense History</b></td>
    <td><b>Analytics</b></td>
  </tr>
  <tr>
    <td><img src="screenshots/expense_history.png" width="300" /></td>
    <td><img src="screenshots/analytics.png" width="300" /></td>
  </tr>
  <tr>
    <td><b>Currency Exchange</b></td>
    <td><b>Settings</b></td>
  </tr>
  <tr>
    <td><img src="screenshots/currency_exchange.png" width="300" /></td>
    <td><img src="screenshots/settings.png" width="300" /></td>
  </tr>
  <tr>
    <td><b>Recent Activity</b></td>
    <td><b>Receipt Scanner</b></td>
  </tr>
  <tr>
    <td><img src="screenshots/recent_activity.png" width="300" /></td>
    <td><img src="screenshots/receipt_scanner.png" width="300" /></td>
  </tr>
</table>

## Tech Stack

- **Flutter** for cross-platform app development
- **Dart** as the programming language
- **Riverpod** for state management
- **GoRouter** for navigation and route guards
- **Firebase Authentication** for login/signup/password reset
- **Cloud Firestore** for user finance data storage
- **Material 3** for modern UI components
- **Printing + PDF** for monthly report generation
- **Image Picker** for gallery/camera receipt image selection
- **Google ML Kit Text Recognition** for receipt OCR on Android/iOS
- **Intl** for date formatting and localization support

## Main Modules

```txt
lib/
├── app/
│   ├── app_router.dart
│   └── main_shell.dart
├── core/
│   ├── constants/
│   ├── localization/
│   └── utils/
├── features/
│   ├── analytics/
│   ├── auth/
│   ├── budget/
│   ├── currency/
│   ├── dashboard/
│   ├── expenses/
│   ├── profile/
│   ├── receipt_scanner/
│   ├── recurring_bills/
│   ├── reports/
│   └── savings_goals/
└── shared/
    └── widgets/
```

## Installation

Clone the repository:

```bash
git clone https://github.com/your-username/smartspend-ai.git
cd smartspend-ai
```

Install dependencies:

```bash
flutter pub get
```

Run the app:

```bash
flutter run
```

For web testing:

```bash
flutter run -d chrome
```

For Android testing:

```bash
flutter run -d android
```

## Required Packages

Add the core packages used by the project:

```bash
flutter pub add flutter_riverpod go_router firebase_core firebase_auth cloud_firestore intl pdf printing image_picker google_mlkit_text_recognition
```

## Firebase Setup

Create a Firebase project and enable:

- Email/password authentication
- Google sign-in if enabled in your app
- Cloud Firestore database

Then configure Firebase for Flutter:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This will generate `firebase_options.dart`. Make sure it is imported in your app startup file.

## Receipt Scanner Notes

The receipt scanner supports:

- Picking a receipt image from gallery
- Taking a photo from the camera
- OCR text extraction
- Smart merchant, date, category, and final amount detection
- Automatic expense saving when the final total is confidently detected

Important: Google ML Kit text recognition works on Android and iOS. For Flutter Web/Chrome, OCR is not supported by ML Kit, so test the scanner on Android/iOS.

## PDF Reports

The reports screen generates monthly PDF summaries using the selected app language. It supports translated labels, localized dates, RTL layout for Urdu/Arabic/Farsi, and readable fonts for supported languages.

PDF report includes:

- Monthly income
- Monthly expenses
- Balance
- Budget status
- Top spending categories
- Transaction records
- Smart insight

## Build Commands

Build Android APK:

```bash
flutter build apk --release
```

Build Android App Bundle:

```bash
flutter build appbundle --release
```

Build Web:

```bash
flutter build web
```

## Future Improvements

- Add AI-based receipt category prediction
- Add recurring income support
- Add export to Excel/CSV
- Add dashboard widgets customization
- Add push notifications for budget alerts and bill due dates
- Add cloud backup and restore controls
- Add advanced spending anomaly detection

## Author

Developed by Mohsin Sayyad.

## License

This project is for educational and portfolio use. Add your preferred open-source license before publishing publicly.
