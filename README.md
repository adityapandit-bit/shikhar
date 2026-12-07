# SHIKHAR

Complete school learning platform built with **Flutter** and **Supabase** for students and administrators.

## Features

### Students
- **Personal Dashboard**: Live counts for completed tests, best MCQ score, and programme progress, plus account help and profile details.
- **Study Library**: Scoped to the student's assigned programme — browse active subjects, filter published chapters, read lesson topics with adjustable font sizes and Previous/Next navigation, and open signed PDF resources.
- **Test Corner**: Attempt MCQ and written tests with a live answer progress bar, accidental-exit confirmation, instant MCQ grading, model-answer comparison for written questions, and past attempt review.

### Administrators
- **Dashboard**: Real-time counts for students, programmes, subjects, chapters, unassigned students, draft tests, and total submissions.
- **Students & Access**: Search and filter (`All`, `Assigned`, `Unassigned`, `Blocked`), update student profiles, assign programmes, and toggle access.
- **Programme Structure**: Create, rename, edit, publish/unpublish, and delete programmes (classes), subjects, and chapters.
- **Lesson Topics**: Write, edit, reorder, publish/unpublish (individually or in bulk), and delete chapter topics.
- **PDF Resources**: Upload PDFs to Supabase Storage (`learning-resources`), edit metadata, preview signed PDFs, publish/unpublish, and delete with storage cleanup.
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
│   ├── theme/
│   │   └── app_theme.dart
│   ├── utils/
│   │   └── formatters.dart
│   └── widgets/
│       └── app_widgets.dart
└── features/
    ├── admin/
    │   ├── admin_dashboard.dart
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
        └── student_tests.dart
```

## Supabase Backend

Pass credentials at run/build time via `--dart-define`:
- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`

Expected tables: `profiles`, `learning_classes`, `learning_subjects`, `learning_chapters`, `learning_topics`, `learning_resources`, `learning_tests`, `test_questions`, `test_attempts`, `test_answers`, and `ai_audit_log`.
Expected storage bucket: `learning-resources`.
Expected Edge Function: `shikhar-ai`.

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
