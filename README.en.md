<div align="center">

<img src="assets/icon/icon.png" width="96" alt="FitLog icon">

# FitLog

**Track every step of progress**: a clean, offline workout log for strength and cardio that keeps your data on your phone

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS-4F46E5)
![Offline](https://img.shields.io/badge/data-100%25%20local-10B981)
![Version](https://img.shields.io/badge/version-1.0.0-6366F1)

[中文](README.md) · **English**

<img src="docs/screenshots/home.jpg" width="240" alt="Home calendar">&nbsp;&nbsp;
<img src="docs/screenshots/day-flow.jpg" width="240" alt="Day log (flow)">&nbsp;&nbsp;
<img src="docs/screenshots/progress.jpg" width="240" alt="Progress curve">

</div>

---

## Overview

FitLog is a workout tracker built with Flutter for Android and iOS.
It opens on a calendar that shows which days you trained. Tap a date to log that day's session.
It works without a network connection or a cloud account. **All data stays on your phone**, and you can move it to another device with a backup file.

- 🗓️ Calendar home with month, two-week and week views
- 🔁 Two ways to log: a time-ordered **flow** or an unordered **list**
- 📈 Reports, per-exercise progress curves and body-measurement trends
- 🏆 A celebration when you set a new personal record (PR)
- 🔒 App lock (PIN, fingerprint or Face ID) and careful on-device security
- 🌗 Dark mode, with Chinese and English UI

> Screenshots show the Traditional Chinese UI. Switch to English under **Settings → Language**.

---

## Feature tour

### 🗓️ Calendar home

<table>
<tr>
<td width="250"><img src="docs/screenshots/home.jpg" width="240" alt="Home"></td>
<td>

- Training days are highlighted in **indigo**, and the dots show how many exercises you did
- The top-right button cycles **Month → 2 weeks → Week**. The two-week and week views always include the current week
- Choose the default view in Settings
- Below the calendar are this month's training days, exercise count, current streak and a list of this month's sessions
- Tap **Train today** to start logging

</td>
</tr>
</table>

### ✍️ Two ways to log

<table>
<tr>
<td width="250"><img src="docs/screenshots/day-flow.jpg" width="240" alt="Flow mode"></td>
<td width="250"><img src="docs/screenshots/day-list.jpg" width="240" alt="List mode"></td>
</tr>
<tr>
<td align="center"><b>Flow</b><br><sub>Exercises in time order, linked by arrows. Set a start time, drag to reorder or swipe to delete</sub></td>
<td align="center"><b>List</b><br><sub>No order. Pick everything you did and see it grouped by muscle group</sub></td>
</tr>
</table>

Pick the default mode in Settings, or switch from the top-right of the day screen. The day header shows the exercise count and total volume, and you can undo a deletion.

### 🏋️ Sets, last session and personal records

<table>
<tr>
<td width="250"><img src="docs/screenshots/editor.jpg" width="240" alt="Set editor"></td>
<td width="250"><img src="docs/screenshots/pr.jpg" width="240" alt="PR celebration"></td>
</tr>
<tr>
<td align="center"><b>Set editor</b><br><sub>Fills in your last session's sets and shows them, e.g. "Last 11/6 · 55×8 …"</sub></td>
<td align="center"><b>New record!</b><br><sub>Beat your best weight to see a celebration and a 🏆 PR badge</sub></td>
</tr>
</table>

- **Exercise library**: 51 common strength moves across chest, back, legs and glutes, shoulders, arms and core, plus 9 cardio activities. You can add your own exercises
- **Tracking types**: weight × reps, reps only, seconds (e.g. plank), and cardio (time, distance and calories)

### 📈 Reports and progress curves

<table>
<tr>
<td width="250"><img src="docs/screenshots/reports.jpg" width="240" alt="Reports"></td>
<td width="250"><img src="docs/screenshots/progress.jpg" width="240" alt="Progress curve"></td>
</tr>
<tr>
<td align="center"><b>Reports</b><br><sub>Week, month or year. Swipe to change the period</sub></td>
<td align="center"><b>Progress curve</b><br><sub>One exercise's best-weight trend and history</sub></td>
</tr>
</table>

- **Reports** show training days, exercise count, total volume and cardio time. Bar charts show how often you trained and which muscle groups you worked, and each exercise's heaviest set in the period is listed. Tap a set to jump to that day
- **Progress curves** cover 3 months, 6 months, 1 year or all time, with your all-time best, how much you've improved and how many sessions you've logged. The chart plots weight, reps, seconds or distance, depending on the exercise. Open it from Reports or from the top-right of the set editor

### ⚖️ Body measurements

<table>
<tr>
<td width="250"><img src="docs/screenshots/body.jpg" width="240" alt="Body measurements"></td>
<td>

- Log **weight, body fat and waist**. Each card shows the latest value and its change
- Tap a measurement to chart its trend over 3 months, 6 months, 1 year or all time
- Open it from the scale button at the top right of the home screen

</td>
</tr>
</table>

### ⚙️ Settings, dark mode and App lock

<table>
<tr>
<td width="250"><img src="docs/screenshots/settings.jpg" width="240" alt="Settings"></td>
<td width="250"><img src="docs/screenshots/dark.jpg" width="240" alt="Dark mode"></td>
<td width="250"><img src="docs/screenshots/lock.jpg" width="240" alt="App lock"></td>
</tr>
<tr>
<td align="center"><b>Settings</b></td>
<td align="center"><b>Dark mode</b><br><sub>(two-week view)</sub></td>
<td align="center"><b>App lock</b></td>
</tr>
</table>

| Setting | Options |
|---|---|
| Language | 中文 / English |
| Appearance | System, light or dark |
| Logging mode | Flow or list |
| Default calendar view | Month, 2 weeks or week. This only sets the view at launch |
| Week starts on | Monday or Sunday |
| App lock | Off, 4-digit PIN, or biometrics (fingerprint or Face ID, with the PIN as a fallback). The app asks to unlock at launch and after more than 30 s in the background. If you forget the PIN, sign in with your password instead |
| Data backup | Export a JSON backup, export CSV (opens in Excel), or restore from a backup |
| Account | Register, sign in and sign out with a local account |

---

## 🔐 Security

| Area | Approach |
|---|---|
| Passwords & PIN | Salted PBKDF2-HMAC-SHA256 (120,000 iterations for passwords, 60,000 for the PIN), computed in a background isolate and checked with a constant-time comparison. Older hashes are upgraded the next time you sign in |
| Brute force | After 5 failed sign-ins, the app makes you wait 30 s, doubling each time up to 15 minutes. After 5 wrong PINs, you must sign in with your password. Failure counts persist when the app restarts |
| Screen privacy | With App lock on, Android blocks screenshots and the recents preview (FLAG_SECURE), and iOS hides the app behind a privacy cover in the background |
| Sensitive actions | You must enter your current PIN to turn off App lock or change the PIN |
| System backup | Android auto-backup and device transfer are off. Your data only moves through FitLog's own backup file |
| Restore | The app checks the backup's format, value ranges and size (10 MB max). If any record is invalid, it rejects the whole file |
| CSV export | Cells starting with `= + - @` are neutralized to prevent spreadsheet formula injection. Temporary export files are removed the next time the app starts |
| Signing | Release builds are signed with the keystore in `android/key.properties` (git-ignored), or the debug key if that file is missing |

> [!NOTE]
> FitLog does not encrypt the data on your phone. It's stored as plain text in the app's private storage. Other apps on a normal phone can't read it, but it may be readable on a rooted or jailbroken device.

---

## 🧰 Tech stack

| Area | Packages |
|---|---|
| Framework | Flutter 3 · Dart 3 |
| State | provider (`ChangeNotifier`, with data scoped to the signed-in user) |
| Storage | shared_preferences (JSON) |
| UI | table_calendar, flutter_animate, animations, custom line and bar charts |
| Security | crypto (PBKDF2), local_auth (fingerprint and Face ID) |
| Files | share_plus, file_picker, path_provider |
| Other | intl (dates and localization), uuid |

<details>
<summary><b>Project structure</b></summary>

```
lib/
  main.dart                   Entry point, providers, theme and lock flow
  theme.dart                  White + indigo theme (incl. dark), transitions
  l10n/strings.dart           Chinese / English strings
  models/models.dart          Data models (user, workout, sets, body records)
  data/exercise_catalog.dart  Built-in exercise catalog
  providers/                  Auth, settings, workouts, body data, app lock
  services/
    storage.dart              On-device storage (SharedPreferences / JSON)
    backup.dart               Backup export / restore, CSV
    crypto_utils.dart         PBKDF2, constant-time compare
    secure_window.dart        Android screenshot blocking
  screens/                    Auth, lock, home, day, reports, progress, body, settings
  widgets/                    Flow, list, exercise picker, set editor, charts
test/                         Unit tests (logic, security)
assets/icon/                  App icon source
assets/exercises/             Exercise images (<id>.png, replaceable)
docs/screenshots/             README screenshots
```

</details>

---

## 📱 Use the web app on iPhone (data on your home PC)

The web build doesn't keep data in the phone's browser. It stores everything on the PC that runs the server, and the iPhone reaches that PC over a private [Tailscale](https://tailscale.com) network.

```
iPhone Safari ──Tailscale (HTTPS)──▶ PC: tailscale serve ──▶ FitLog server (127.0.0.1:8787) ──▶ FitLogData\fitlog-data.json
```

**One-time setup (on the PC)**

```bash
flutter build web                          # build the web app
dart run bin/fitlog_server.dart            # start the server (keep this window open)
tailscale serve --bg 8787                  # share it on your tailnet over HTTPS
tailscale serve status                     # shows the URL, e.g. https://my-pc.tail1234.ts.net
```

**On the iPhone**: install the Tailscale app and sign in with the same account, open the URL in Safari, then tap Share → **Add to Home Screen**.

| Topic | Details |
|---|---|
| Where data lives | `%USERPROFILE%\FitLogData\fitlog-data.json` (change it with `--data <folder>`). Before the first write each day, a copy is saved in `snapshots\` and kept for 30 days |
| Who can connect | The server only listens on `127.0.0.1`, so the LAN can't reach it. Only devices in your Tailscale account get in, through `tailscale serve`. **Don't use `tailscale funnel`**, which publishes it to the internet |
| When offline | A banner appears at the top; changes stay in the page and are retried automatically. The app can't open while the PC is unreachable |
| Several devices | Each device signs in on its own. If another device changed the data, the app asks you to reload so an old screen can't overwrite newer data |
| Limits | The PC must be on and awake. The web app has no biometrics or screenshot blocking (use the PIN). Export opens the share sheet or downloads the file |
| Server options | `--port 8787`, `--host 127.0.0.1`, `--data <folder>`, `--web build/web` |

To keep a web build's data in the browser instead (no server): `flutter build web --dart-define=FITLOG_LOCAL=true`.

---

## 🚀 Build & run

```bash
flutter pub get            # install packages
flutter run                # run on a device or emulator
flutter test               # unit tests
flutter build apk          # Android package
flutter build web          # web app (served by bin/fitlog_server.dart, see above)
```

- iOS builds are signed and packaged in Xcode on a Mac (`flutter build ios`)
- To update the app icon, run `flutter test tool/render_icon_test.dart`, then `dart run flutter_launcher_icons`
- To use your own exercise images, save them as `assets/exercises/<id>.png` and rebuild. The list of IDs is in [ICON_TODO.md](ICON_TODO.md)

> [!IMPORTANT]
> Keep the project path **ASCII-only with no spaces** (e.g. `F:\Claude_fitlog`). On Windows, the Dart analyzer and Android Gradle fail on paths that contain Chinese characters.

<div align="center"><sub>Screenshots use a demo account with sample data</sub></div>
