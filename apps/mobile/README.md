# ForgeCircle Mobile

The Flutter native app for ForgeCircle.

## Getting Started

```bash
# Pin Flutter version (optional but recommended)
fvm install
fvm use 3.27.0

# Install dependencies
fvm flutter pub get

# Generate code (when drift/riverpod models are added)
fvm dart run build_runner build --delete-conflicting-outputs

# Run
fvm flutter run

# Analyze & test
fvm dart analyze lib/ --fatal-infos
fvm dart format lib/ --set-exit-if-changed
fvm flutter test
```

## Project Structure

- `lib/core/` — cross-cutting infrastructure (config, database, network, auth, router, theme, errors, utils)
- `lib/features/` — feature-first modules (auth, dashboard, directory, jobs, events, groups, etc.)
- `lib/shared/` — reusable widgets, layouts, and shared models
- `lib/l10n/` — localization files (slang)

## Architecture

- State management: `flutter_riverpod` 2.x
- Navigation: `go_router` 14.x
- Local database: `drift` with `sqlite3_flutter_libs`
- Backend: `supabase_flutter` + `dio`
- CI/CD: `codemagic.yaml`
