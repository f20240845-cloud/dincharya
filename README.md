# Dincharya

Voice-first daily planner for Android (Flutter, so an iPhone build is possible later).

## What it does

- **Calendar** in the style of Google Calendar: day, 3-day, week and month views with a time grid.
  Timetable classes repeat every week; tasks sit on top, colour-coded by type.
- **Mic to tasks**: speak in English, Hindi or Hinglish. Dates, times, the type of task
  (quiz, lab test, midsem, compre, assignment, or non-study) and the course are picked out
  by on-phone rules. No AI key, no cost.
- **Three marks per task**: tick = 70–100% done, `~` = 20–70%, cross = 0–20%.
- **Add to other days** from any task, and an **evening review** that asks where unfinished tasks go.
- **Study tasks before exams**: a quiz, test, exam or assignment adds a study task some days
  earlier with a reminder at a time you choose.
- **Surprise quiz**: say "DD surprise quiz this week" and every DD class that week is marked.
- **Courses and abbreviations** (Digital Design = DD) and **My words** to correct speech-to-text.
- **Journal**: speak about your day; it is sorted into My day, Interactions, Learnings,
  Keep in mind next time (highlighted) and How I will improve. Share to WhatsApp, ChatGPT, anywhere.
- **Progress**: a GitHub-style grid where days get greener as you finish more.
- **Manifestations**, dark theme by default, local reminders, backup export.
- **3-2 semester built in** (from the "Routine for 3-2" page): courses with English and Hindi
  abbreviations, dated timetable with the mid-sem week off, the daily routine as a calendar layer
  with now/next on Today, exam dates, and the sleep-shift plan before classes.
- **Daily DSA**: done or not, problems, minutes and topic, streaks, the roadmap week from the
  "DSA roadmap to SI season" sheet, and a GitHub-style calendar to SI season.
- **Daily list**: wake, sleep, bath, morning and night sadhana, hand practice, mood. Tap to fill or
  say "6:15 pe utha, 7 baje sadhana ki 50 minute". Rows are editable.
- **Reflect**: the routine's five lines (pattern to stop, what worked, if-then plan), a weekly review
  that counts triggers, and a "ask ChatGPT / Claude about this week" share.
- **Voice**: Google voice typing popup by default, or the phone's default app, the keyboard mic, or
  the in-app listener. "Add to Dincharya" in any app's text-selection menu and Share sheet.

All data stays on the phone in one file.

## Getting the app

Every push to `main` builds an APK with GitHub Actions and publishes it under
**Releases → latest** as `dincharya.apk`. Open that file on the phone to install.
New builds are signed with the same key, so they install over the old one and keep your data.

## Layout

| Path | Purpose |
| --- | --- |
| `lib/parser.dart` | Speech text → task drafts (rules for English, Hindi, Hinglish) |
| `lib/journal_rules.dart` | Journal text → sections |
| `lib/store.dart` | Data, saving, reminders planning, one-time 3-2 setup |
| `lib/log_parser.dart` | Speech text → daily-list values and DSA entries |
| `lib/seed_data.dart` | 3-2 courses, timetable, routine, exams, DSA roadmap |
| `tool/android/` | Native code: voice typing popup and "Add to Dincharya" |
| `screens/screens_test.dart` | Renders the main screens to PNG in CI (pushed to the `ci-screens` branch) |
| `lib/ui/` | Screens |
| `tool/patch_android.py` | Permissions and settings applied to the generated Android project |
| `.github/workflows/build.yml` | The APK build |

The `android/` folder is generated during the build (`flutter create`) and then patched,
so it is not kept in the repository.

## Building on your own computer

```
flutter create --platforms=android --org com.arnav --project-name dincharya /tmp/gen
cp -r /tmp/gen/android ./android
python3 tool/patch_android.py
flutter pub get
flutter test
flutter build apk --release
```
