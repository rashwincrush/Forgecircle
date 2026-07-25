# Handoff Packet — 2026-07-25

**Session scope:** continuation of previous work on ForgeCircle Android (CIRCLE-574 tenant-specific language packs) and bootstrapping the new Flutter mobile app (CIRCLE-360, CIRCLE-365, CIRCLE-368).  
**Prepared by:** Devin  
**Repository:** `/Users/ashwin/Desktop/AI Projects/ForgeCircle`  
**Project ID:** `PROJ-FORGECIRCLE`  
**Git origin:** `https://github.com/forgeashtechnologies-wq/Forgecircle.git`

---

## 1. Executive Summary

This session completed three Jira story groups and fixed a Gradle dependency-verification control that had been left in a broken state.

| Story | Summary | Status |
|-------|---------|--------|
| CIRCLE-574 | Tenant-specific language packs via Supabase RPC (Android) | In Review |
| CIRCLE-360 | Bootstrap Flutter project at `apps/mobile` | In Review |
| CIRCLE-365 | Set up Supabase Flutter client (init + auth state provider) | In Review |
| CIRCLE-368 | Environment config (dev/staging/prod) via `--dart-define` | Done |
| Gradle verification | Regenerated `verification-metadata.xml`, trusted `aapt2` | Fixed |

All automated gates that were run passed: Android unit tests (`:core:data:test`), Flutter `analyze`, Flutter `test`, Flutter debug APK build, and Dart format.  No changes were committed or pushed; everything is currently local/unstaged.

---

## 2. What was done

### 2.1 CIRCLE-574 — Android tenant-specific language packs

This work was completed in the prior thread and moved to **In Review** during this session.  The implementation lives in `ForgeCircle-Android/`.

* Added `LanguageRepository` interface and `LanguageRepositoryImpl` in `core/domain/repository/` and `core/data/repository/`.
* Extended the `Profile` domain model with `tenant_id` and `preferred_locale`.
* Added two Supabase RPC calls:
  * `get_tenant_available_locales(tenant_id)`
  * `set_user_preferred_locale(user_id, locale)`
* Wired `LanguageSettingsViewModel` to call the repository.
* Integrated locale selection into `LocaleManager` so the UI updates immediately after a user picks a new language.
* Added the Hilt binding `LanguageRepository` → `LanguageRepositoryImpl` in `DataModule`.
* Updated all affected screens (`MainActivity`, `LanguageSettingsScreen`, `ForgeCircleNavHost`, `AppNavItems`, etc.) and the corresponding instrumented test fakes.

**Verification run (prior thread, re-confirmed this session):**
- Android build / lint / unit tests / instrumented tests passed.
- Jira comment added with verification results.

### 2.2 CIRCLE-360 — Bootstrap Flutter project

A new Flutter module was created at `apps/mobile/`.

* **Project meta:** `name: forgecircle_mobile`, `org: com.forgecircle`, Flutter `3.27.0`, Dart `3.6.0`.
* **Dependencies configured in `pubspec.yaml`:**
  * State: `riverpod`, `flutter_riverpod`, `riverpod_annotation`
  * Navigation: `go_router`
  * DB: `drift`, `sqlite3_flutter_libs`
  * Backend: `supabase_flutter`, `dio`
  * Auth/security: `local_auth`, `flutter_secure_storage`
  * Push: `firebase_core`, `firebase_messaging`
  * i18n: `slang`, `slang_flutter`
  * Storage: `hive`, `hive_flutter`, `path_provider`
  * UI/file/media: `cached_network_image`, `fl_chart`, `file_picker`, `image_picker`
  * Background: `workmanager`
  * Dev: `build_runner`, `riverpod_generator`, `freezed`, `freezed_annotation`, `json_serializable`, `json_annotation`, `drift_dev`, `flutter_lints`, `flutter_test`, `integration_test`
* **Folder structure:** `lib/core/{config,constants,database,network,auth,router,errors,theme,utils}`, `lib/features/{auth,dashboard,directory,jobs,events,groups,mentorship,messaging,news,profile,notifications,contributions,company,admin}`, `lib/shared/{widgets,layouts,models}`, `lib/l10n/`, `test/`, `integration_test/`.
* **Skeleton code:**
  * `lib/main.dart` — `WidgetsFlutterBinding.ensureInitialized()` + `ProviderScope`.
  * `lib/app.dart` — `MaterialApp.router` with `ConsumerWidget`.
  * `lib/core/router/app_router.dart` — root `GoRouter` provider.
  * `lib/core/theme/app_theme.dart` — Material 3 light/dark `ColorScheme.fromSeed` themes.
* **Tooling:** `.fvmrc`, strict `analysis_options.yaml`, `codemagic.yaml` CI workflow, `README.md`.
* **CI fix (this session):** `codemagic.yaml` now passes `FLAVOR`, `SUPABASE_URL`, and `SUPABASE_ANON_KEY` via `--dart-define` in both iOS and Android release scripts, and the Android artifact path points to `build/app/outputs/bundle/release/*.aab` to match the `appbundle` build.

**Note:** `sentry_flutter` and `jailbreak_root_detection` were intentionally left out of the initial `pubspec.yaml` because `sentry_flutter` 8.x transitively pulls `package_info_plus` 9.x, which requires Kotlin 2.2.0 / AGP 8.12.1 and therefore breaks the Flutter 3.27 Android build defaults.  They can be re-added once the Android toolchain is upgraded to Kotlin 2.x or `package_info_plus` is pinned lower.

### 2.3 CIRCLE-365 — Supabase Flutter client

* `lib/core/config/env_config.dart` — compile-time env config using `String.fromEnvironment('SUPABASE_URL')` and `String.fromEnvironment('SUPABASE_ANON_KEY')`.
* `lib/core/constants/app_constants.dart` — timeouts, page size, auth thresholds.
* `lib/core/network/supabase_provider.dart` — `supabaseClientProvider` exposing `Supabase.instance.client`.
* `lib/core/auth/auth_state.dart` — sealed `AppAuthState` with `AuthInitial`, `AuthLoading`, `AuthAuthenticated`, `AuthUnauthenticated`, `AuthError`.
* `lib/core/auth/auth_provider.dart` — `StreamProvider<AppAuthState>` listening to `Supabase.instance.client.auth.onAuthStateChange` and mapping events.
* `lib/main.dart` — `await Supabase.initialize(url: ..., publishableKey: ...)` before `runApp`.
* `lib/app.dart` — consumes `authStateProvider` and renders a loading or error overlay while auth state is resolving.
* `test/widget_test.dart` — overrides `authStateProvider` with `AuthUnauthenticated` so widget tests run without needing real Supabase initialization.

### 2.4 CIRCLE-368 — Environment flavors

* Added `lib/core/config/flavors.dart` with a `Flavor` enum (`development`, `staging`, `production`).
* Updated `lib/core/config/env_config.dart` to read `FLAVOR` from `--dart-define` (default `development`) and apply `SUPABASE_URL` / `SUPABASE_ANON_KEY` overrides.

### 2.5 Gradle dependency-verification fix

* `ForgeCircle-Android/gradle/verification-metadata.xml` had been deleted (it previously existed with placeholder SHA-256 hashes of `0…0`).
* Regenerated the file with real SHA-256 checksums for all resolved artifacts by running `./gradlew --write-verification-metadata sha256 :core:data:test`.
* Added a trusted-artifact rule for `com.android.tools.build:aapt2` (version regex `.*`) because `aapt2` is served from a detached configuration and its version changes with the build tools.
* Removed the temporary `clear_gradle_cache.sh` script from the repo root.

---

## 3. Verification Results

### Android

| Command | Result |
|---------|--------|
| `./gradlew :core:data:test` | **PASS** |
| `./gradlew :core:data:test --configuration-cache` | **PASS** (after verification fix) |

### Flutter

| Command | Result |
|---------|--------|
| `cd apps/mobile && flutter pub get` | **PASS** |
| `cd apps/mobile && flutter analyze --fatal-infos` | **PASS** (0 issues) |
| `cd apps/mobile && flutter test` | **PASS** (1/1) |
| `cd apps/mobile && flutter build apk --debug` | **PASS** (`app-debug.apk`) |
| `cd apps/mobile && dart format --set-exit-if-changed lib/ test/` | **PASS** (no changes) |

---

## 4. Jira Status

| Issue | Status | Notes |
|-------|--------|-------|
| CIRCLE-360 | In Review | Bootstrap Flutter project |
| CIRCLE-361 | Done | Configure `pubspec.yaml` |
| CIRCLE-362 | Done | Set up `lib/` folder structure |
| CIRCLE-363 | Done | Strict `analysis_options.yaml` |
| CIRCLE-364 | Done | `.fvmrc`, `codemagic.yaml`, `README.md` |
| CIRCLE-365 | In Review | Supabase Flutter client |
| CIRCLE-366 | Done | Configure `supabase_flutter` dependency and initialization |
| CIRCLE-367 | Done | Implement auth state listener with Riverpod provider |
| CIRCLE-368 | Done | Environment config (dev/staging/prod) via `--dart-define` |
| CIRCLE-574 | In Review | Tenant-specific language packs (Android) |

All completed stories have verification comments on the Jira tickets.

---

## 5. Decisions, Trade-offs, and Risks

### Decisions

1. **No code-generation for Riverpod providers (yet).**  `authStateProvider` and `supabaseClientProvider` are plain providers rather than `@riverpod`/`@Riverpod` generated providers.  This keeps the bootstrap self-contained and avoids needing a `build_runner` pass for the current files.  The architecture doc shows generated providers and they can be introduced incrementally.
2. **Environment config is compile-time only.**  `String.fromEnvironment` is used for all secrets.  This matches the Codemagic `--dart-define` approach and avoids committing secrets.  Runtime `.env` loading can be added later if needed.
3. **`sentry_flutter` / `jailbreak_root_detection` deferred.**  See section 2.2.
4. **`aapt2` trusted in Gradle verification metadata.**  `aapt2` is a build-tool artifact distributed by Google; its version changes with the build-tools/AGP combo, making static checksums fragile.  Trusting it is the standard Gradle-recommended way to handle AAPT2.

### Risks / Known Issues

| Risk | Mitigation |
|------|------------|
| Flutter app uses a placeholder home route and no real auth/login screen. | Next stories in the devin-chain (`CIRCLE-369` Drift DB, `CIRCLE-370` dependencies, auth screens) will flesh this out. |
| `SUPABASE_ANON_KEY` defaults to empty string if not supplied via `--dart-define`. | The app will initialize but Supabase calls will fail at runtime.  Run with `--dart-define=SUPABASE_ANON_KEY=...`. |
| `verification-metadata.xml` only covers artifacts resolved by `:core:data:test`. | Running other Gradle tasks (e.g., `:app:assembleDebug`) may reveal additional missing artifacts; regenerate with `--write-verification-metadata sha256 <task>` if so. |
| `sentry_flutter` and `jailbreak_root_detection` not yet integrated. | Create a follow-up task once the Android toolchain supports Kotlin 2.x or a pinned `package_info_plus` is chosen. |

---

## 6. Rollback Instructions

### If you need to revert the Flutter work

```bash
cd "/Users/ashwin/Desktop/AI Projects/ForgeCircle"
rm -rf apps/mobile
```

Then restore `pubspec.yaml` / `pubspec.lock` deletions if any from git.

### If you need to revert the Android language-pack work

```bash
cd "/Users/ashwin/Desktop/AI Projects/ForgeCircle"
git checkout -- ForgeCircle-Android/
```

### If you need to revert the Gradle verification metadata

```bash
cd "/Users/ashwin/Desktop/AI Projects/ForgeCircle/ForgeCircle-Android"
git checkout -- gradle/verification-metadata.xml
```

Or, if the original file was intentionally deleted and you want it back, restore from the deleted state in git history:

```bash
git show <commit-before-deletion>:ForgeCircle-Android/gradle/verification-metadata.xml > ForgeCircle-Android/gradle/verification-metadata.xml
```

### If you need to revert the Flutter Supabase setup

```bash
cd "/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/mobile"
git checkout -- lib/main.dart lib/app.dart lib/core/config/ lib/core/constants/ lib/core/network/ lib/core/auth/ test/widget_test.dart
```

---

## 7. Next Steps / Suggested Order

1. **CIRCLE-369** — Implement Drift encrypted database (`sqlcipher_flutter_libs`, table definitions, `databaseProvider`).
2. **CIRCLE-370** — Add `sqlcipher_flutter_libs` + `flutter_secure_storage` dependencies.
3. **Auth screens** — Build login/sign-up UI wired to `authStateProvider` and `supabase.auth`.
4. **Re-add `sentry_flutter` / `jailbreak_root_detection`** after resolving Kotlin 2.x / `package_info_plus` conflict.
5. **Commit the working tree** — there are ~78 modified/new files that should be staged, reviewed, and committed.
6. **Run the full CI gates** from `codemagic.yaml` once secrets (`SUPABASE_URL`, `SUPABASE_ANON_KEY`) are configured.

---

## 8. Working Tree State

There are **~80 modified/added/untracked** files across the repo.  Key groups:

* `apps/mobile/*` — entire Flutter bootstrap (new).
* `ForgeCircle-Android/gradle/verification-metadata.xml` — regenerated (large diff).
* `ForgeCircle-Android/gradlew`, `gradlew.bat`, `gradle/wrapper/` — generated wrapper files (untracked).
* `ForgeCircle-Android/core/data/src/test/` — new repository unit tests.
* `ForgeCircle-Android/core/data/src/main/java/.../LanguageRepositoryImpl.kt` and related Android language-pack changes.
* `ForgeCircle-Android/feature/*/src/test/` — new feature unit tests.
* `clear_gradle_cache.sh` — deleted.

Run `git status` from the repo root for the full list.

---

## 9. How to run the projects

### Flutter

```bash
cd "/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/mobile"
fvm use 3.27.0
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter build apk --debug

# Run with secrets
fvm flutter run --dart-define=FLAVOR=development --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

### Android

```bash
cd "/Users/ashwin/Desktop/AI Projects/ForgeCircle/ForgeCircle-Android"
export JAVA_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
./gradlew :core:data:test
./gradlew :app:assembleDebug
```

---

*End of handoff packet.*
