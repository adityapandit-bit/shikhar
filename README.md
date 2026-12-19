# SHIKHAR

A complete school learning platform for students, parents and teachers — Flutter app,
Supabase backend.

`SHIKHAR · powered by Ramas Academy`

---

## The student app, redesigned

The whole student experience now follows **one design language**, mixed from the reference
screens you shared:

| Reference idea | Where it lives now |
| --- | --- |
| Paper background, serif welcome line, level card with XP bar and Shop | **Path** tab (home) — `lib/features/students/student_home.dart` |
| Daily XP Clubs dark panel with 100→500 milestone rail | `_ClubPanel` / `_MilestoneRail` in the same file |
| "Today's streak is safe" subject chips | `_StreakCard` |
| COUNTDOWNS panel with live IST clock and day/hour/min/sec | `_CountdownPanel` (ticks every second, follows the nearest saved exam) |
| Your class badge + locked entrance-exam chips (LOCKED / WAITING) | `_ExamStrip`, requests are saved and shown as WAITING |
| Chapter page: Practice corner, Test Corner, Homework, PDFs, Complete Subject | `lib/features/students/student_library.dart` |
| Profile: appearance skins, leaderboard/sounds/reminder switches, class locked, SIGN OUT | `lib/features/students/student_profile.dart` |
| Onboarding: name → role → class → board → medium → AI buddy | `lib/features/onboarding/onboarding_flow.dart` |

Bottom navigation is the same four tabs everywhere: **PATH · LEARN · TESTS · ME**.

### One set of tokens, not six designs

* `lib/core/theme/study_theme.dart` — `StudySkin` (Classic, Sunrise, Sage, Enchanted, Jungle,
  Space) and the resolved `Palette` handed to every screen through `StudyTheme.of(context)`.
  Changing the skin in Profile repaints the entire app, including the paper art.
* `lib/core/theme/skin_backdrop.dart` — the paper, the two soft blobs and the faint study glyphs.
* `lib/core/theme/app_theme.dart` — type scale (`AppFonts.display` serif, `.heading`, `.label`,
  `.body`), buttons, inputs, switches, and the compatibility widgets (`GlassCard`,
  `AppBackground`, `SectionLabel`, `StatCard`, `GradientButton`) that the teacher and admin
  screens already use, so they pick up the same voice for free.
* `lib/shared/ui.dart` — the component kit: `Wordmark`, `SummitMark`, `StatPill`, `AvatarOrb`,
  `IconTile`, `TrackBar`, `InkPanel`, `ActionRow`, `SettingRow`, `EmptyState`, `ErrorState`,
  `AppBottomBar`, `StudentPage`.

### Honest gamification

`lib/core/state/study_progress.dart` keeps XP, level, streak and daily club progress **on the
device**, and every point is earned from something real:

* open a chapter → 25 XP
* read a lesson → 10 XP
* submit a test → 60 XP
* mark a subject as studied today → keeps the streak alive

Level maths: `390 XP` per level, so the card reads like the reference (`207 / 390 XP`,
`183 XP to level 39`). Test submissions still go to Supabase exactly as before.

`AppSettings` (skin, buddy, board, medium, toggles) and `ExamStore` (board exam + your own
school exams) are persisted with `shared_preferences`.

### Static design preview

`preview/index.html` is a browser mirror of these screens — handy for reviewing the look
without building the APK. Serve it with:

```bash
python3 -m http.server 8000 --directory preview
```

---

## Screens

| File | Purpose |
| --- | --- |
| `lib/features/students/student_dashboard.dart` | Shell: loads profile + subjects, four tabs, first-run onboarding |
| `lib/features/students/student_home.dart` | Path: welcome, level, XP clubs, streak, countdowns, exams, subjects |
| `lib/features/students/student_library.dart` | Learn → subjects → chapters → chapter hub → lessons → PDFs |
| `lib/features/students/student_tests.dart` | Test corner (MCQ + written), results and review |
| `lib/features/students/student_profile.dart` | Profile, appearance, privacy, reminders, school exams, sign out |
| `lib/features/onboarding/onboarding_flow.dart` | Six-step onboarding, saves the name to `profiles.full_name` |
| `lib/features/home/welcome_screen.dart` | First screen before login |
| `lib/features/auth/login_screen.dart` | School email + password sign in |
| `lib/features/auth/dashboard/*` | Teacher / admin dashboards (same theme, unchanged logic) |

## Data

Reads only the tables the app already had: `profiles`, `learning_classes`, `learning_subjects`,
`learning_chapters`, `learning_topics`, `learning_resources`, `learning_tests`,
`test_questions`, `test_attempts`, `test_answers`, plus the `learning-resources` bucket.

## Build

```bash
flutter pub get
flutter build apk --release \
  --dart-define=SUPABASE_URL="..." \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="..."
```

CI: `.github/workflows/build-apk.yml` (GitHub Actions) and `codemagic.yaml`.
