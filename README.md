# Budgie

Budgie is a local first personal finance app built with Flutter. It stores budgets, expenses, goals, and analysis results in a local Drift database. Android notification capture can prepare an expense draft; the user reviews it before saving.

## Requirements

- Flutter 3.44.9 (Dart 3.12)
- Android SDK 35 for Android builds

## Run

```sh
flutter pub get
flutter run
```

The API defaults to `https://budgiefastapi.onrender.com` and version `v1`. Override them with `--dart-define=BUDGIE_API_BASE_URL=https://your-api.example` and `--dart-define=BUDGIE_API_VERSION=v1`.

Cross-currency conversion requires the backend `GET /v1/exchange-rates` endpoint. Its response provides MYR-based rates and an effective date. The app keeps a dated local cache for offline use; conversions fail clearly if no usable rate is available.

## Repository guide

- [Architecture](docs/architecture.md)
- [Database](docs/database.md)
- [Data and privacy](docs/data-and-privacy.md)
- [Development](docs/development.md)

Earlier refactoring proposals are archived under `docs/archive/` and describe historical versions.
