<div align="center">

<img src="assets/icon/icon.png" width="96" alt="FitLog icon">

# FitLog · Web Server Edition

**Log your workouts on your iPhone and keep the data on your own PC**

![Web](https://img.shields.io/badge/client-iPhone%20Safari%20%28Web%29-4F46E5)
![Server](https://img.shields.io/badge/server-Dart%20on%20your%20PC-0175C2?logo=dart&logoColor=white)
![Tailscale](https://img.shields.io/badge/network-Tailscale%20%28private%29-242424?logo=tailscale&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)

[中文](README.md) · **English**

<img src="docs/screenshots/home.jpg" width="240" alt="Home calendar">&nbsp;&nbsp;
<img src="docs/screenshots/day-flow.jpg" width="240" alt="Day log (flow)">&nbsp;&nbsp;
<img src="docs/screenshots/progress.jpg" width="240" alt="Progress curve">

</div>

---

## Overview

This is the **web server edition** of FitLog (the `feature/web-server` branch):

- Use it in **Safari on your iPhone**. It has the same screens and features as the mobile app, and you can add it to your Home Screen to open it like an app
- **All data is stored on your home PC**, not in the phone's browser, so it survives Safari clearing website data or switching to a new phone
- The phone reaches the PC over a private **[Tailscale](https://tailscale.com)** network. You can log workouts at home or at the gym on mobile data, and **only your own devices can connect**
- You don't need a cloud server, and you don't open any ports to the internet

> For the fully offline mobile app (Android / iOS, data stored on the phone), see the [`main` branch](https://github.com/wyc915/FitLog/tree/main). Both editions share one codebase, and Android / iOS builds are still the offline app.

---

## 🏗️ Architecture

```mermaid
flowchart LR
    subgraph Phone["📱 iPhone"]
        A["Safari / Home Screen icon<br>FitLog web app"]
    end
    subgraph PC["💻 Home PC"]
        B["tailscale serve<br>HTTPS :8443"]
        C["FitLog server<br>127.0.0.1:8787"]
        D[("FitLogData<br>fitlog-data.json<br>+ snapshots")]
    end
    A -- "Tailscale private network (encrypted)" --> B
    B -- "forwards" --> C
    C -- "reads / writes" --> D
```

| Component | Role |
|---|---|
| **FitLog web app** (Flutter Web, `build/web`) | All screens and features. It loads your data from the PC when it opens and writes each change back in order |
| **FitLog server** (`bin/fitlog_server.dart`) | Serves the web app and a data API, and stores the data as a JSON file. It only listens on `127.0.0.1`, so the LAN can't reach it |
| **Tailscale serve** | Serves FitLog at `https://<pc-name>.<tailnet>.ts.net:8443` with a real HTTPS certificate, and only lets devices in your Tailscale account through to the server. Port 8443 keeps it clear of other services on the same PC that use the default port 443 |

**Where data lives**

| Data | Location |
|---|---|
| Accounts, workouts, body measurements, settings, App lock | PC: `%USERPROFILE%\FitLogData\fitlog-data.json` |
| Daily backups | PC: `FitLogData\snapshots\` (a copy is saved before the first write each day and kept for 30 days) |
| Sign-in session | Each device's browser. Each device signs in on its own, and if the session is cleared you just sign in again; your records aren't affected |

---

## 🚀 Getting started

### 1. One-time setup (PC)

You need [Flutter](https://docs.flutter.dev/get-started/install) (includes Dart) and [Tailscale](https://tailscale.com/download). In the project folder, run:

```bash
flutter pub get                       # install packages
flutter build web                     # build the web app into build/web
dart run bin/fitlog_server.dart       # start the server (keep this window open)
```

When you see `FitLog server on http://127.0.0.1:8787`, **open a second terminal**:

```bash
tailscale serve --bg --https=8443 http://127.0.0.1:8787   # share it on port 8443 of your tailnet (only needed once)
tailscale serve status                                     # shows the URL, e.g. https://my-pc.tail1234.ts.net:8443
```

If `status` lists `proxy http://127.0.0.1:8787` under `…ts.net:8443 (tailnet only)`, it worked. The URL you open on the iPhone **includes `:8443`**.

> [!CAUTION]
> Always include `--https=8443`. Without it (e.g. `tailscale serve --bg 8787`), FitLog takes the default port 443 and **replaces any other service on this PC that already uses 443** (such as a monitoring dashboard). Don't run `tailscale serve reset` either; it removes every service's setting. If Tailscale asks you to enable HTTPS in its admin console the first time, follow the link it gives you.

### 2. One-time setup (iPhone)

1. Install **Tailscale** from the App Store, sign in with the **same account** as the PC and turn the connection on
2. Open the URL from the previous step in **Safari** and create an account
3. Tap Share → **Add to Home Screen**, then open FitLog from that icon from now on

### 3. Before each use

| Situation | What to do |
|---|---|
| The PC has stayed on and the server window is still open | Nothing. Just open FitLog on the iPhone |
| **After the PC restarts** | In the project folder, run `dart run bin/fitlog_server.dart` and keep the window open |
| After updating the code (e.g. `git pull`) | Run `flutter build web` first, then restart the server |

**What happens after the PC restarts**

| Component | After a restart |
|---|---|
| Tailscale | ✅ Starts automatically with Windows |
| `tailscale serve` setting | ✅ Kept. No need to set it up again |
| FitLog server | ❌ **Doesn't start automatically.** Start it by hand; until you do, the iPhone can't open the page |
| Your data | ✅ Safe in the `FitLogData` folder |

### 4. If the iPhone can't connect

1. Check that the PC is on and **not asleep**. Setting Windows' sleep option to **Never** is recommended
2. Check that the server window is still open
3. Check that Tailscale is connected on the iPhone
4. On the PC, check that `tailscale serve status` still lists `proxy http://127.0.0.1:8787` under `:8443`, and that the URL on the iPhone includes `:8443`
5. If the server says `Can't listen on 127.0.0.1:8787` when it starts, another program is using that port. Start it with `--port 8788` and run `tailscale serve --bg --https=8443 http://127.0.0.1:8788`

> [!WARNING]
> Only use `tailscale serve`. **Don't use `tailscale funnel`**, which publishes the site to the whole internet.

---

## 🔄 How syncing works

| Situation | What happens |
|---|---|
| Normal use | Each change is written to the PC right away, in the order you made it |
| The PC drops off while you're using the app | A "can't reach your PC" banner appears at the top. Your changes stay in the page and are retried every 5 seconds, then saved automatically once the PC is back. Don't close the page in the meantime |
| The PC is unreachable when you open the app | The page doesn't open, because the PC also serves the page itself |
| Several devices at once | When you return to the app and the data changed on another device, it reloads automatically. If you edit an out-of-date screen, the save is blocked and you're asked to **Reload**, so newer data is never overwritten. You'll need to redo that change |

---

## 📱 Feature tour

> The screenshots show the web app, which looks the same as the mobile app. They use the Traditional Chinese UI; switch to English under **Settings → Language**.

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
<td align="center"><b>App lock (PIN)</b></td>
</tr>
</table>

| Setting | In the web edition |
|---|---|
| Language | 中文 / English |
| Appearance | System, light or dark |
| Logging mode | Flow or list |
| Default calendar view | Month, 2 weeks or week. This only sets the view at launch |
| Week starts on | Monday or Sunday |
| App lock | Off or a 4-digit PIN. If you forget the PIN, sign in with your password instead. **The web edition has no biometrics**; fingerprint and Face ID are only in the mobile app |
| Data backup | Exporting a JSON backup or a CSV (opens in Excel) opens the iPhone share sheet, or downloads the file in a desktop browser. You can also restore from a backup |
| Account | Register, sign in and sign out. Accounts are stored on the PC, and each device signs in on its own |

---

## 🔐 Security

**Network and server**

| Area | Approach |
|---|---|
| Exposure | The server only listens on `127.0.0.1`, so neither the LAN nor the internet can reach it. The only way in is `tailscale serve`, which only accepts devices in your Tailscale account |
| Encryption in transit | Tailscale (WireGuard) encryption plus a real HTTPS certificate for `*.ts.net` |
| Cross-site requests | The data API requires a custom `X-FitLog` header, so other websites can't read or write your data through your browser |
| Input checks | Key names and write sizes (16 MB max) are checked, and requests for static files that try to climb out of the web folder with `..` are rejected |
| Consistency | Every record has a version number. A write based on an old version is rejected (409), so it can't overwrite newer data from another device |
| Safe writes | The server writes to a temporary file and then swaps it in, so a power cut mid-write can't corrupt the data. A daily snapshot is kept for 30 days |

**The app itself**

| Area | Approach |
|---|---|
| Passwords & PIN | Salted PBKDF2-HMAC-SHA256 (120,000 iterations for passwords, 60,000 for the PIN), checked with a constant-time comparison. Older hashes are upgraded the next time you sign in |
| Brute force | After 5 failed sign-ins, the app makes you wait 30 s, doubling each time up to 15 minutes. After 5 wrong PINs, you must sign in with your password. Failure counts are stored on the PC, so reloading the page doesn't reset them |
| Sensitive actions | You must enter your current PIN to turn off App lock or change the PIN |
| Restore | The app checks the backup's format, value ranges and size (10 MB max). If any record is invalid, it rejects the whole file |
| CSV export | Cells starting with `= + - @` are neutralized to prevent spreadsheet formula injection |

> [!NOTE]
> - `fitlog-data.json` on the PC is plain JSON and isn't encrypted. Make sure your Windows account has a password, and consider including the `FitLogData` folder in your PC backups
> - The web edition can't block screenshots. FLAG_SECURE in the mobile app only applies to Android

---

## 🧰 Tech stack

| Area | Used |
|---|---|
| Front end | Flutter 3 Web · Dart 3 |
| Server | Dart `dart:io` HttpServer with no extra packages, in `bin/fitlog_server.dart` |
| Network | Tailscale (`tailscale serve` provides HTTPS and private access) |
| Sync | The http package. `RemoteStore` keeps an in-memory cache, writes changes back in order and detects conflicts with version numbers |
| State | provider (`ChangeNotifier`, with data scoped to the signed-in user) |
| UI | table_calendar, flutter_animate, animations, custom line and bar charts |
| Security | crypto (PBKDF2) |
| Files | share_plus (share sheet / download on the web), file_picker |
| Other | intl (dates and localization), uuid, shared_preferences (only for the sign-in session) |

<details>
<summary><b>Project structure</b></summary>

```
bin/
  fitlog_server.dart          PC server (web files + data API + daily snapshots)
lib/
  main.dart                   Entry point, providers, sync banner, server-down screen
  theme.dart                  White + indigo theme (incl. dark), transitions
  l10n/strings.dart           Chinese / English strings
  models/models.dart          Data models (user, workout, sets, body records)
  data/exercise_catalog.dart  Built-in exercise catalog
  providers/                  Auth, settings, workouts, body data, app lock
  services/
    storage.dart              Storage layer: server on the web, on-device on Android / iOS
    remote_store.dart         Server sync (cache, write queue, retries, conflict detection)
    backup.dart               Backup export / restore, CSV
    crypto_utils.dart         PBKDF2, constant-time compare
    platform/                 Web page reload (conditional import)
  screens/                    Auth, lock, home, day, reports, progress, body, settings
  widgets/                    Flow, list, exercise picker, set editor, charts
test/                         Unit tests (logic, security, server and sync)
docs/screenshots/             README screenshots
```

</details>

---

## 🛠️ Build & develop

```bash
flutter pub get                                   # install packages
flutter test                                      # unit tests (incl. server and sync)
flutter build web                                 # web app -> build/web
dart run bin/fitlog_server.dart                   # start the server
```

**Server options**

| Option | Default | Description |
|---|---|---|
| `--port` | `8787` | Port to listen on. If you change it, also run `tailscale serve --bg --https=8443 http://127.0.0.1:<port>` |
| `--host` | `127.0.0.1` | Address to listen on. Keep it local and let Tailscale handle outside access |
| `--data` | `%USERPROFILE%\FitLogData` | Data folder |
| `--web` | `build/web` | Location of the web app files |

**Other builds**

- To keep a web build's data in the browser instead (no server): `flutter build web --dart-define=FITLOG_LOCAL=true`
- Android / iOS app (data on the phone): `flutter build apk`. iOS is signed and packaged in Xcode on a Mac (`flutter build ios`)

> [!IMPORTANT]
> Keep the project path **ASCII-only with no spaces** (e.g. `F:\Claude_fitlog`). On Windows, the Dart analyzer and Android Gradle fail on paths that contain Chinese characters.

<div align="center"><sub>Screenshots use a demo account with sample data</sub></div>
