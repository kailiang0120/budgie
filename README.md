# Budgie

![Flutter](https://img.shields.io/badge/Flutter-3.44%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.12%2B-0175C2?logo=dart&logoColor=white)
![Local--First](https://img.shields.io/badge/Database-Drift%20SQLite-003B57?logo=sqlite&logoColor=white)
![Gemini AI](https://img.shields.io/badge/AI-Google%20Gemini-4285F4?logo=google&logoColor=white)

Budgie is a **local-first personal finance and expense tracker** built with Flutter. It stores budgets, expenses, financial goals, and analysis results in a local Drift (SQLite) database, while pairing with the [BudgieFastAPI backend](https://github.com/kailiang0120/BudgieFastAPI) for AI-assisted spending insights, budget reallocation, and multi-currency exchange rates.

## Key Features

- **Local-First Expense Tracking**: Record, edit, filter, and categorize expenses with offline-first storage in Drift SQLite.
- **Notification Expense Detection**: Capture Android payment notifications to prepare structured expense drafts for user review before saving.
- **Monthly Category Budgets & Auto Reallocation**: Set category-level budgets and request AI-suggested reallocations when spending shifts.
- **Savings Goals & Funding Allocation**: Track savings goals with progress snapshots, icons, deadlines, and cent-exact allocation from previous months' MYR savings.
- **Multi-Currency Conversion**: Convert expenses and current budgets using MYR-based Bank Negara Malaysia (BNM) exchange rates with dated offline caching.
- **AI Spending Behavior Analysis**: Summarize spending patterns, category utilization, and actionable recommendations tailored to the user's financial profile.

## Requirements

- Flutter 3.44+ (Dart 3.12+)
- Android SDK 35 for Android builds

## Run

```sh
flutter pub get
flutter run
```

The API defaults to `https://budgie-api.kailiang0120.workers.dev` and version `v1`. Override them with `--dart-define=BUDGIE_API_BASE_URL=https://your-api.example` and `--dart-define=BUDGIE_API_VERSION=v1`.

Cross-currency conversion requires the backend `GET /v1/exchange-rates` endpoint. Its response provides MYR-based rates and an effective date. The app keeps a dated local cache for offline use; conversions fail clearly if no usable rate is available.

## Repository guide

- [Companion Backend (BudgieFastAPI)](https://github.com/kailiang0120/BudgieFastAPI)
- [Architecture](docs/architecture.md)
- [Database](docs/database.md)
- [Data and privacy](docs/data-and-privacy.md)
- [Development](docs/development.md)

Earlier refactoring proposals are archived under `docs/archive/` and describe historical versions.
