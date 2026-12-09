# SHIKHAR

Complete school learning platform built with **Flutter** and **Supabase** for students and administrators.

## Features

### Students
- **Personal Dashboard**: Live counts for completed tests, best MCQ score, and programme progress, plus account help and profile details.
- **Study Library**: Strictly scoped to the student's admin-assigned programme — Class 6-10 or NDA — with bundled SHIKHAR curriculum packs (chapters, deep notes and practice tests) merged over the school's live Supabase subjects.
- **Test Corner**: Attempt school-recorded tests or bundled programme practice tests — 5 tiers per chapter, with 10 MCQ + 10 model-answer written questions (school packs) or 20 UPSC-pattern MCQs with explanations (NDA).

### Administrators
- **Dashboard**: Real-time counts for students, programmes, subjects, chapters, unassigned students, draft tests, and total submissions.
- **Students & Access**: Search and filter (`All`, `Assigned`, `Unassigned`, `Blocked`), update student profiles, assign programmes, and toggle access.
- **Programme Structure**: Create, rename, edit, publish/unpublish, and delete programmes (classes), subjects, and chapters.
- **Lesson Topics**: Write, edit, reorder, publish/unpublish (individually or in bulk), and delete chapter topics.
- **PDF Resources**: Upload PDFs to Supabase Storage (`learning-resources`), edit metadata, preview signed PDFs, publish/unpublish, and delete with storage cleanup.
- **Curriculum Packs**: Idempotently sync any bundled SHIKHAR pack into Supabase — CBSE / NCERT Classes 6-10 (5 subjects per programme) and UPSC NDA (Maths, English, General Science and General Knowledge) — so chapter notes and tests become editable school content.
- **Test Corner**: Create, edit, publish/unpublish (including AI-generated drafts), and manage MCQ & written questions with reordering.
- **Progress & Reports**: Filter student test submissions by programme or search query, inspect full MCQ and written answers, and reset individual attempts.
- **SHIKHAR AI**: Admin assistant backed by the `shikhar-ai` Supabase Edge Function to query syllabus data and preview draft topics or tests before saving.

## Project Structure

```text
lib/
├── main.dart
├── app/
│   └── shikhar_app.dart
├── core/
│   ├── auth/
│   │   ├── auth_gate.dart
│   │   └── role_service.dart
│   ├── config/
│   │   └── supabase_config.dart
│   ├── curriculum/
│   │   ├── curriculum_models.dart
│   │   └── curriculum_repository.dart
│   ├── theme/
│   │   ├── app_theme.dart
│   │   └── subject_style.dart
│   ├── utils/
│   │   ├── formatters.dart
│   │   └── simple_pdf_writer.dart
│   └── widgets/
│       └── app_widgets.dart
└── features/
    ├── admin/
    │   ├── admin_dashboard.dart
    │   ├── curriculum_pack_screen.dart
    │   ├── chapter_management_screen.dart
    │   ├── progress_reports_screen.dart
    │   ├── resource_management_screen.dart
    │   ├── student_management_screen.dart
    │   ├── test_management_screen.dart
    │   └── topic_management_screen.dart
    ├── ai/
    │   └── ai_assistant_screen.dart
    ├── auth/
    │   └── login_screen.dart
    ├── home/
    │   └── welcome_screen.dart
    └── students/
        ├── student_dashboard.dart
        ├── student_library.dart
        ├── student_tests.dart
        └── practice_test_runner.dart
```

## Supabase Backend

Pass credentials at run/build time via `--dart-define`:
- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`

Expected tables: `profiles`, `learning_classes`, `learning_subjects`, `learning_chapters`, `learning_topics`, `learning_resources`, `learning_tests`, `test_questions`, `test_attempts`, `test_answers`, and `ai_audit_log`.
Expected storage bucket: `learning-resources`.
Expected Edge Function: `shikhar-ai` (source: `supabase/functions/shikhar-ai/index.ts`). The deployed function keeps `verify_jwt` enabled, checks `learning_admins` before answering, and requires the `GEMINI_API_KEY` secret (optional `GEMINI_MODEL` override, defaults to `gemini-3.6-flash`).

## Cloud updates (OTA, no Play Store)

Students get update prompts inside the app — no repeated manual installs.

How it works:
1. CI builds the release APK and publishes a **GitHub Release** with two fixed assets: `shikhar.apk` and `version.json` (generated from `pubspec.yaml`'s `version: x.y.z+N` plus `force`/`notes`).
2. On launch, the app fetches `releases/latest/download/version.json` (stable URL, no API tokens or rate limits) and compares `version_code` with the installed build number.
3. If newer, students see **“Naya update available hai — Update karo”**. Tapping opens the APK download in the system browser; the student taps the download notification and installs. Android does not allow silent installs for sideloaded apps (that needs Play Store / MDM).
4. `force: true` in the manifest (workflow dispatch input) makes the prompt non-dismissible — use it only for breaking backend changes.

To cut a release:
1. Bump `version:` in `pubspec.yaml` (e.g. `1.1.0+2` → `1.2.0+3`). Build number must increase or installed apps will not be prompted.
2. Push to `main` (auto-publishes) or run **Build SHIKHAR APK** via workflow dispatch (choose `publish_release` / `force_update`).
3. Students on the old build get the prompt on next launch.

## Local Development

Platform folders (such as `android/`) are generated automatically in CI. To run locally:

```bash
flutter create --platforms=android --org com.shikhar --project-name shikhar .
rm -f test/widget_test.dart
flutter pub get
flutter analyze
flutter test

flutter run \
  --dart-define=SUPABASE_URL="https://YOUR_PROJECT.supabase.co" \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="YOUR_PUBLISHABLE_KEY"
```

## Release Builds (CI/CD)

- **GitHub Actions** (`.github/workflows/build-apk.yml`): Triggers on pushes/PRs to `main` and manual `workflow_dispatch`. Generates the Android project (`compileSdk = 36`), adds `INTERNET` permission, applies `app_icon.png`, runs `flutter analyze` and `flutter test`, and uploads `SHIKHAR-APK`.
- **Codemagic** (`codemagic.yaml`): Uses the `supabase` environment group for `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`.

## Bundled Curriculum Packs

The app ships with 29 plain-JSON packs (uncompressed, registered in `assets/curriculum/manifest.json`):

| Programme | Packs | Chapters | Tests | Questions |
|---|---|---:|---:|---:|
| CBSE / NCERT Class 6 | Maths, Science, SST, Hindi, English | 63 | 315 | 6,300 |
| CBSE / NCERT Class 7 | Maths, Science, SST, Hindi, English | 67 | 335 | 6,700 |
| CBSE / NCERT Class 8 | Maths, Science, SST, Hindi, English | 71 | 355 | 7,100 |
| CBSE / NCERT Class 9 | Maths, Science, SST, Hindi, English | 73 | 365 | 7,300 |
| CBSE / NCERT Class 10 | Maths, Science, SST, Hindi, English | 81 | 405 | 8,100 |
| UPSC NDA (aligned) | Maths, English, General Science, General Knowledge | 49 | 245 | 4,900 |
| **Total** | **29** | **404** | **2,020** | **40,400** |

Bundled packs are read-only inside the app and are visible only to students whose admin-assigned programme maps to the pack's programme key. Admins can sync a selected pack into Supabase to edit notes, publish tests and record official scores.
