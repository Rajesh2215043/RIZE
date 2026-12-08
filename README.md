# RIZE

**Wake up. Level up.**  
*Don't just turn off your alarm. Prove that you're awake.*

RIZE is an offline-first, challenge-based Android alarm clock built with **Flutter** and **native Android (Kotlin)**. Designed for heavy sleepers, serial snoozers, and anyone building a consistent morning routine, RIZE will not stop ringing until you complete your chosen mental or physical wake-up mission.

---

## Screenshots

| Alarms Dashboard | Edit Alarm & Mission | Settings & Reliability |
| :---: | :---: | :---: |
| <img src="Screenshots/WhatsApp%20Image%202026-12-06%20at%2012.35.59%20AM.jpeg" width="260" alt="RIZE Dashboard" /> | <img src="Screenshots/WhatsApp%20Image%202026-12-06%20at%2012.35.58%20AM.jpeg" width="260" alt="RIZE Edit Alarm" /> | <img src="Screenshots/WhatsApp%20Image%202026-12-06%20at%2012.35.58%20AM%20(1).jpeg" width="260" alt="RIZE Settings" /> |
| Next-alarm countdown, `+15m`–`+1h` Quick Nap bar, challenge badges, swipe-to-delete with Undo | Wheel time picker, day selector, custom audio picker, vibration pattern, snooze & checklist | OLED Dark & Solar Gold theme, permission readiness, Wake-Up Guard, sound & challenge tools |

---

## How RIZE Works (For New Users)

1. **Create an Alarm & Pick a Mission**  
   Tap **+** on the Dashboard to set a wake-up time (or tap a **Quick Nap** chip like `+15m`, `+30m`, `+45m`, or `+1h` for an instant auto-deleting nap). Attach one or more wake-up challenges, reorder multi-stage missions by dragging, and pick either a built-in alarm tone or your own MP3/audio file.
2. **Rings Reliably — Even When Locked**  
   When the alarm fires, RIZE's native Android `AlarmForegroundService` wakes the screen and opens `AlarmActivity` directly on top of the lock screen. If **Volume Floor** and **Built-in Speaker** are enabled, RIZE guarantees audible speaker playback even if hardware volume was turned down or Bluetooth earphones are connected.
3. **Solve the Mission to Silence It**  
   There is no one-tap dismiss button. While solving challenges (including Typing on a locked screen using the built-in keypad), audio can optionally pause for a configurable idle window and immediately resume at full blast if you stop interacting. With **Wake-Up Guard** enabled, pressing Back, Home, or Recents returns you straight to the active challenge.
4. **Confirm You Stayed Awake & Log Your Routine**  
   After dismissing, check off your custom **Morning Routine Checklist** (e.g., *Drink water*, *Make bed*, *Stretch*). A few minutes later, RIZE sends a **Post-Wake "Are You Still Awake?"** notification—if you do not tap **I'm Awake!** within 60 seconds, the alarm re-triggers at full volume. Every completion feeds your local **History** and **Wake-Up Analytics**.

---

## Key Features

### 7 Wake-Up Challenges (Chainable & Reorderable)
- **Math** — Solve arithmetic equations scaled across Easy, Medium, Hard, and Extreme difficulties.
- **Typing** — Type motivational passages accurately, with an automatic built-in lock-screen keyboard when the device is locked.
- **Memory** — Memorize and repeat expanding tile sequences.
- **Pattern** — Identify missing elements in visual/numeric sequence grids.
- **Sliding Puzzle** — Arrange shuffled numbered tiles into order.
- **Shake** — Physically shake the phone using accelerometer detection.
- **QR Code Scan** — Walk to a registered QR/barcode (such as the bathroom or kitchen) to silence the alarm.
- **Multi-Stage Missions** — Chain multiple challenges together and drag-to-reorder their exact sequence, or enable **Random** mode.

### Heavy-Sleeper Reliability & Anti-Cheat
- **Post-Wake Check ("Are You Still Awake?")** — Configurable 3–5+ minute post-dismissal check-in; auto-retriggers at 100% volume if unconfirmed within 60 seconds.
- **Wake-Up Guard** — Blocks Back navigation and automatically returns RIZE to the foreground if you tap Home or Recents before completing the mission.
- **Alarm Volume Floor & Built-In Speaker Routing** — Enforces a minimum `STREAM_ALARM` volume level and routes audio to the phone's built-in speaker even when headphones are connected.
- **Challenge Audio & Inactivity Timeout** — Temporarily silence alarm sound while actively solving and auto-resume if idle past the configured timeout.
- **Configurable Emergency Stop Fallback** — Choose between **Hold 3s**, **Hold 15s**, **50 Vigorous Shakes**, or **Disabled (Strict)**.

### Daily UX, Widget & Data Ownership
- **Quick Nap Presets** — 1-tap `+15m`, `+30m`, `+45m`, and `+1h` power naps that auto-delete after completion.
- **Skip Next Occurrence** — Long-press any repeating alarm card to skip only the next scheduled morning without disabling the whole schedule.
- **Swipe-to-Delete with Undo** — Swipe any alarm card left to remove it with an immediate **UNDO** snackbar.
- **Interactive Post-Wake Checklist** — Track daily morning habit adherence alongside wake-up streaks in **Stats**.
- **Native Android Home Screen Widget** — Displays your next alarm time and countdown with a 1-tap `ON`/`OFF` toggle.
- **Local JSON Backup & Restore** — Export and import alarms, registered QR codes, history, and settings locally with zero cloud dependency.

---

## Permissions Explained (100% Offline & Private)

RIZE contains **no ads, no analytics SDKs, no accounts, and no internet permission**. Every Android permission is used strictly on-device:

| Permission | Tier | Why RIZE Needs It |
| :--- | :--- | :--- |
| **Notifications (`POST_NOTIFICATIONS`)** | Required | Runs the foreground alarm service cleanly and delivers active challenge controls, snooze status, and post-wake *"Are You Still Awake?"* check-in notifications. |
| **Exact Alarms (`SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM`)** | Required | Allows Android `AlarmManager` (`setAlarmClock`) to wake the device at the exact scheduled minute instead of deferring alarms during Doze mode. |
| **Full-Screen Intent (`USE_FULL_SCREEN_INTENT`)** | Required | Launches the full-screen ringing & challenge experience directly on top of your lock screen as soon as an alarm fires. |
| **Display Over Other Apps (`SYSTEM_ALERT_WINDOW`)** | Recommended | Enables **Wake-Up Guard** to automatically bring back the active mission screen if you press Home or Recents before dismissing the alarm. |
| **Ignore Battery Optimizations** | Recommended | Prevents Android or OEM battery managers from killing scheduled background alarm services, countdowns, or reboot rescheduling. |
| **Camera (`CAMERA`)** | Optional | Used solely on-device for the **QR Code** wake-up challenge and registering QR codes. No photos or video are recorded or transmitted. |
| **Foreground Service / Wake Lock / Vibrate / Boot Completed** | Automatic | Keeps audio playback alive while locked (`foregroundServiceType="mediaPlayback"`), drives custom vibration patterns, and restores all alarms after device reboot. |

Inside the app, open **Settings → Permission settings** at any time to see the live status and explanation for each permission along with device-specific OEM tips.

---

## Tech Stack & Architecture

- **UI Framework:** Flutter (Dart, Material 3) with OLED Dark + Solar Gold visual system and customizable theme/accent options.
- **State Management:** `flutter_riverpod` (`Notifier` / `AsyncNotifier`).
- **Local Persistence:** `sqflite` (SQLite v3 for alarms, history, custom sounds, and QR codes) + `shared_preferences` (user settings).
- **Native Android Engine (Kotlin):**
  - `AlarmManager.setAlarmClock` scheduling & reboot restoration (`AlarmScheduler.kt`, `AlarmReceiver.kt`, `BootReceiver.kt`)
  - Foreground ringing service & low-level audio/speaker/volume-floor control (`AlarmForegroundService.kt`, `AlarmAudioEngine.kt`)
  - Lock-screen ringing activity & Wake-Up Guard lifecycle coordination (`AlarmActivity.kt`, `MainActivity.kt`, `RizeChannelHandler.kt`)
  - Native Home Screen AppWidget (`RizeAlarmWidgetProvider.kt`)

---

## Project Structure

```text
lib/
  app/              # Material 3 theme, router, app shell
  core/             # Alarm calculator, time formatter, backup service, MethodChannel bridge, permissions
  data/             # SQLite DB, repositories, immutable models (Alarm, Challenge, History, Settings)
  features/         # Dashboard, Alarm Editor/Mission/Ringing, 7 Challenges, Sound Library, History, Stats, Onboarding, Permissions, Settings
  shared/           # Reusable buttons, cards, RIZE custom-painted logo, How RIZE Works guide sheet
android/
  app/src/main/kotlin/com/rize/alarm/rize/
    alarm/          # AlarmActivity, AlarmScheduler, RizeAlarmStore, AlarmCalculatorNative
    permissions/    # RizePermissionHelper (runtime checks & OEM battery guidance)
    receivers/      # AlarmReceiver (ring + post-wake check), BootReceiver
    services/       # AlarmForegroundService, AlarmAudioEngine
    widget/         # RizeAlarmWidgetProvider
```

---

## Build & Run

### Prerequisites
- Flutter SDK (Dart `>=3.14.0`)
- Android SDK (API 24+ minSdk)

### Commands
```bash
# Install dependencies
flutter pub get

# Run static analysis and unit/widget tests
flutter analyze --no-fatal-infos
flutter test

# Build release APK
flutter build apk --release
```

> **Note for Play Store / Production Distribution:** Update `signingConfig` in `android/app/build.gradle.kts` with your release keystore before publishing to Google Play.
