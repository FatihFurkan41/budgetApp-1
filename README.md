# CeppApp (BudgetApp)

A personal budget and finance management app built with Flutter, featuring income/expense tracking, subscription management, and investment tracking.

## Features

- **Income & Expense Tracking:** Add, edit, and filter categorized transactions
- **Subscription Management:** Track recurring subscriptions with local notification reminders
- **Investment Tracking:** Monitor investment items and their current values
- **Analytics & Charts:** Pie charts (l_chart) and category-based spending breakdowns
- **Calendar View:** Date-based transaction and payment overview (	able_calendar)
- **Secure Storage & Sync:** Encrypted local database (sqflite_sqlcipher) and Firebase synchronization

## Tech Stack

- **Framework:** Flutter (Dart)
- **State Management:** Riverpod (lutter_riverpod)
- **Local Database:** SQLite / SQLCipher (sqflite_sqlcipher), lutter_secure_storage
- **Backend & Auth:** Firebase Auth, Google Sign-In, Cloud Firestore
- **Charts & Calendar:** l_chart, 	able_calendar
- **Notifications:** lutter_local_notifications

## Getting Started

`ash
git clone https://github.com/FatihFurkan41/budgetApp-1.git
cd budgetApp-1
flutter pub get
flutter run
`

> **Note:** To enable Firebase features, add your own google-services.json and irebase_options.dart configuration files.