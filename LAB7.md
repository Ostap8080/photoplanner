# PhotoPlanner · Лабораторна робота №7

Налаштування середовищ виконання (`dev` і `prod`) та CI/CD для Windows-застосунку Flutter.

## Середовища (`dev` і `prod`)

Конфігураційні параметри винесено у файли `.env.dev` та `.env.prod` і зчитуються класом `AppConfig` (`lib/core/app_config.dart`).
Передбачено також окремі точки входу `lib/main_dev.dart` та `lib/main_prod.dart`, які викликають спільну функцію `bootstrap(AppConfig)` (`lib/bootstrap.dart`).

| Параметр | `.env.dev` | `.env.prod` |
| --- | --- | --- |
| `APP_ENV` | `dev` | `prod` |
| `APP_NAME` | `PhotoPlanner (DEV)` | `PhotoPlanner` |
| `ENABLE_LOGGING` | `true` | `false` |
| `ENABLE_TELEMETRY` | `false` | `true` |
| `SHOW_ENV_BANNER` | `true` | `false` |
| `FIRESTORE_HOST` | `firestore.googleapis.com` | `firestore.googleapis.com` |

## Команди запуску та збирання

```powershell
flutter pub get

# Запуск у середовищі DEV
flutter run -d windows -t lib/main_dev.dart --dart-define-from-file=.env.dev

# Запуск у середовищі PROD
flutter run -d windows -t lib/main_prod.dart --dart-define-from-file=.env.prod

# Збирання Windows Release (PROD)
flutter build windows --release -t lib/main_prod.dart --dart-define-from-file=.env.prod

# Збирання Windows Release (DEV)
flutter build windows --release -t lib/main_dev.dart --dart-define-from-file=.env.dev
```

## Перевірка

```powershell
flutter analyze
flutter test
flutter test --dart-define-from-file=.env.dev test/app_config_test.dart
flutter test --dart-define-from-file=.env.prod test/app_config_test.dart
```
