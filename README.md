# PhotoPlanner — лабораторна робота №7

Цільова платформа — Windows (Flutter). Проєкт продовжує лабораторні №1–6 і додає
підтримку середовищ `dev` / `prod` та автоматизований CI/CD для перевірки й збирання Windows `.exe`.

## Конфігурації середовищ (`dev` і `prod`)

Параметри середовищ винесено у файли `.env.dev` та `.env.prod` і зчитуються через `AppConfig`
(`lib/core/app_config.dart`). Для запуску також передбачено окремі точки входу
`lib/main_dev.dart` та `lib/main_prod.dart` поверх спільного `lib/bootstrap.dart`.

- **DEV (`.env.dev`):** `APP_ENV=dev`, `APP_NAME=PhotoPlanner (DEV)`, `ENABLE_LOGGING=true`,
  `ENABLE_TELEMETRY=false`, `SHOW_ENV_BANNER=true` (відображається банер і бейдж `DEV`).
- **PROD (`.env.prod`):** `APP_ENV=prod`, `APP_NAME=PhotoPlanner`, `ENABLE_LOGGING=false`,
  `ENABLE_TELEMETRY=true`, `SHOW_ENV_BANNER=false` (активна телеметрія Sentry/Aptabase, без `DEV`-банера).

## Запуск і збирання

```powershell
flutter pub get

# Запуск DEV
flutter run -d windows -t lib/main_dev.dart --dart-define-from-file=.env.dev

# Запуск PROD
flutter run -d windows -t lib/main_prod.dart --dart-define-from-file=.env.prod

# Збирання Release (PROD)
flutter build windows --release -t lib/main_prod.dart --dart-define-from-file=.env.prod
```

## Перевірки та CI/CD

```powershell
flutter analyze
flutter test
flutter test --dart-define-from-file=.env.dev test/app_config_test.dart
flutter test --dart-define-from-file=.env.prod test/app_config_test.dart
```

Конфігурації CI/CD:
- `.gitlab-ci.yml` — GitLab CI/CD (`analyze_and_test` → `build_windows` + збереження артефакту `.zip`/`.exe`).
- `.github/workflows/ci-windows.yml` — GitHub Actions (`verify` → `build_windows` на `windows-latest` + `actions/upload-artifact@v4`).
