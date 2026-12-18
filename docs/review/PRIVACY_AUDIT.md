# The Good Garden: child-privacy audit (first pass, 2026-12-12)

> **Gardener update, 2026-12-18.** The original findings below predate the bedroom mirror. The garden now stores the selected appearance and an optional typed or suggested nickname. This supersedes the original summary, garden save row and findings on typing, avatars and names. Read the [current privacy notes](../REVIEW.md#part-3-child-privacy) for the new behavior and remaining device checks. This update is separate from the historical audit.

> **Status.** This is the audit as written, before the fixes. What was changed since, and what is still open, is in [../REVIEW.md](../REVIEW.md) (part 3). Line numbers refer to the code as it was then.

**Scope.** The working tree on 2026-12-12: commit `e1fd1fc` plus work then in progress (eight new Bible-story activities, eight real-world invitations, art changes, a content-validator change, and one new talk question at `scripts/ui/parent_panel.gd:116-119`). None of that work stores or sends anything new. Also checked: the built web version in `build/web/` (files dated 2026-12-12 14:18) and the list of files inside its `index.pck`. Where the behaviour depends on the engine rather than the game code, the Godot 4.3-stable sources were read; those are cited as `godot:<path>:<line>`. The audit itself changed nothing.

**How to read this.** "Verify" marks something that depends on a particular device or browser and cannot be settled by reading code. "Not found" means a search of `scripts/`, `autoload/`, `content/`, `project.godot` and `export_presets.cfg` found nothing. Appendix A lists the searches.

---

## 1. Summary

Judged by its code, the game keeps its main promise. It has no networking code at all: no ads, analytics, crash reporting, update checks, accounts, chat, links or add-ons. The Android build asks for no permissions, not even internet access. The game never asks for or stores a child's name, age, photo, voice or anything typed. There is nowhere to type, and letters are built from fixed word cards. Everything it keeps stays in ordinary files on the device: the garden, a journal of the game's own sentences, a log of what the child did, and settings, including a grown-up's "younger/older" choice.

The code cannot guarantee what the game tells parents, though: "Nothing leaves this device." The biggest gap is reading aloud. It is on by default, some of it ignores the off switch, and the game takes the first voice the device or browser lists. On the web (Chrome's "Google" voices, Edge's "Online" voices) and on some Android tablets, that first voice can be an online service. Each sentence read aloud (prayers, Bible stories, the child's word-card letters) would then go to Google or Microsoft. This needs checking on real devices, and a small change so the game prefers voices that run on the device. On the iPad app, Mac, Windows and Linux the voices already run on the device.

Other gaps:
- The web version depends on its host (itch.io) and on the browser keeping its storage.
- The weekly picture is saved to shared places (downloads, the computer's Pictures folder, Android's public Pictures), and it probably fails on the iPad app.
- The grown-ups' gate is a 3-second press-and-hold. That is the same gesture the game teaches children for hearing a button, and the gate reads "Hold here" aloud.
- A child can wipe the garden from the title screen.
- The game stores exact clock times and mistakes that it never shows anyone.
- There is no "delete everything" button.
- Desktop builds write engine log files.

Each of these has a small fix (section 7).

---

## 2. Data inventory

### 2.1 What the game keeps

| # | Item | File (under `user://`) | Written when | What is in it | Identifies the child? | How a grown-up removes it |
|---|---|---|---|---|---|---|
| 1 | Garden save | `saves/garden_1.json` (`autoload/save_service.gd:12`) | After each finished activity (`autoload/activity_runner.gd:88`), at bedtime (`scripts/main.gd:242`), on leaving (`scripts/main.gd:189,196`), when a new garden starts (`scripts/main.gd:146`) | JSON built in `save_service.gd:49-63`: `schema_version`; `saved_at` (UTC clock time, `:55` `"saved_at": Time.get_datetime_string_from_system(true)`); game day; world facts; letters received; journal (row 3); observation log (row 2); places found; player position. The world facts include the hat and shirt chosen and the best stone-skip count. They also hold the text of letters the child built from word cards (`content/activities/letter_to_sam.json:139` `"value": "$letter.text"`; likewise `$card.text`, `$invite.text`, `$note.text`, `$thanks.text`, `$signs.words`). | No name, age, photo, voice or typed text. It does show what the child did and when. | No button in the game. "Begin a new garden" overwrites it (`scripts/main.gd:90-96,142-146`). Otherwise: uninstall (Android, iOS), clear the site's data (web), or delete the folder (desktop). `SaveService.delete_save()` (`save_service.gd:104-106`) is only called from `tests/` and `tools/`. |
| 2 | Observation log (inside 1) | inside 1 | Every event (`autoload/observations.gd:16-27`) | One entry per event: `"time": int(Time.get_unix_time_from_system())` (`:18`, to the second), game day, kind, activity id, a little data. Keeps the last 2,000 (`:11`, `:25-26`). Event kinds and where they are recorded are listed below the table. | Not identifying. It is a timed diary of when and how the child plays and where they struggle. | Same as 1. |
| 3 | Journal (inside 1) | inside 1 | `autoload/journal.gd:11-18` | Day, kind, a sentence, a ref, and a "tried" tick. Every sentence comes from the content files: e.g. `Journal.add("work", tr(def.journal_line), def.id)` (`activity_runner.gd:76-77`). None comes from the child. | No | Same as 1. |
| 4 | Settings | `settings.json` (`autoload/settings.gd:10`) | On every change (`:44-50`, `:81-86`) | Comfort settings: text size, read-aloud, motion, five volumes, drag help, scenery. Grown-up settings: work level (`:26` `# younger (about 5-7) \| older (about 8-10)`), guide bird, bedtime prayer, real-world invitations, rest-reminder minutes. Also `parents_intro_seen`. | An age band only, set by a grown-up. | Survives a new garden on purpose (`settings.gd:4-6`). No reset in the UI: `reset_to_defaults()` (`:53`) is never called. Uninstall, clear the site's data, or delete the folder. |
| 5 | Weekly picture | `GoodGarden-week-<n>.png` (`scripts/ui/week_summary.gd:71`), saved outside `user://` (section 2.2) | Only when a grown-up presses "Save this week as a picture" (`scripts/ui/parent_panel.gd:271-277`) | A 1200×900 page (`week_summary.gd:23-62`): "The Good Garden: week n", day dots, four counts, up to six journal postcards, talk questions, and the footer "Made on this device from the child's own journal. Nothing was sent anywhere." Meant "for grown-ups to keep or share" (`:3`). | No name or calendar date. It describes the child's week. | Delete it like any picture. Uninstalling the game does not remove it. |
| 6 | Engine log (desktop builds only) | `logs/godot.log` plus up to 4 older copies | Every run | On by default on desktop: `GLOBAL_DEF("debug/file_logging/enable_file_logging.pc", true)` (`godot:main/main.cpp:1867`), path `user://logs/godot.log`, 5 files (`:1868-1869`). `project.godot` does not change this. The logs on the development machine hold the engine banner, GPU name, speech-engine errors and the game's `push_error` lines (section 2.4). No personal data. | No | Delete the folder. |
| 7 | Shader cache | `shader_cache/` | By the engine | Compiled shaders only (checked on the development machine). | No | Delete the folder. |

What the observation log records:
- Activity started, finished (with seconds) or set aside (`activity_runner.gd:43,75,80`).
- Place found (`autoload/discovery.gd:40`), day rested (`autoload/days.gd:57`), real-world invitation ticked (`journal.gd:34`).
- Read-aloud asked for (`scripts/ui/dialogue_box.gd:46`, `scripts/ui/invitation_card.gd:32`, `scripts/activity/activity_workspace.gd:283`), help asked for (`:292`), restarted (`:298`), retold (seconds) (`story_figures.gd:200`).
- Fourteen kinds of mistake or retry. `mismatch` is recorded at 9 sites, and `build_word.gd:178` adds the word being attempted. The others are `overfilled`, `compare_retry`, `too_much_change`, `too_many`, `short_payment`, `short_change`, `share_more`, `not_shared`, `not_on_note`, `not_equal`, `missing`, `look_again` and `restarted`.

### 2.2 Where `user://` lives on each platform, and what the platform does with it

| Platform | Location | Copied elsewhere by the system? | Removed by |
|---|---|---|---|
| Windows | `%APPDATA%\Godot\app_userdata\The Good Garden\`. There is no custom user folder in `project.godot`, and the name comes from `project.godot:13`. | Whatever backs up the user's profile | Deleting the folder. Removing a desktop game usually leaves it behind. |
| macOS | `~/Library/Application Support/Godot/app_userdata/The Good Garden/` | Time Machine, if used | Deleting the folder |
| Linux | `~/.local/share/godot/app_userdata/The Good Garden/` (seen on the development machine) | The user's own backups | Deleting the folder |
| Android | The app's private files folder | Not in Google Drive backup: Godot writes `allowBackup` from `user_data_backup/allow`, which defaults to false (`godot:platform/android/export/export_plugin.cpp:1011,1107,1883`), and the preset does not set it. Android's own documentation says that for apps targeting Android 12+, on some devices `allowBackup="false"` "doesn't disable device-to-device transfers" (verify). | Uninstalling (`package/retain_data_on_uninstall=false`, `export_presets.cfg:129`) or "Clear storage" |
| iOS / iPadOS app | The app's Documents folder (`godot:platform/ios/os_ios.mm:321-329`), not shown in the Files app (`export_presets.cfg:167`) | Included in the family's iCloud or computer device backups (Documents is backed up) | Deleting the app |
| Web | The browser's IndexedDB for the site that serves the game. Godot mounts `/userfs` as persistent (`build/web/index.js`). The playtest instructions use itch.io (`docs/TABLETS.md:29-43`). | No | Clearing the site's data (`docs/TABLETS.md:42-43`: "clearing Safari's website data clears the garden"), a private window, or the browser's own clean-up (F8) |

### 2.3 What the game does not ask for or keep (not found)

- **Name, birthday, school, photo, drawing, voice recording, location, contacts.** Not found. The only age-related item is the grown-up's "Younger (about 5 to 7) / Older (about 8 to 10)" choice (`parent_panel.gd:344-345`).
- **Typing.** No `LineEdit` or `TextEdit` anywhere in `scripts/`. Letters are built from fixed word cards, and a card only fits a blank of its own colour (`scripts/activity/primitives/compose_letter.gd:155-158`). Signatures are written in the content (e.g. `"signature": "your new friend"`, `content/activities/letter_to_sam.json:88`). The comment at `compose_letter.gd:18` says the signature defaults to `"from {child}"`. The code actually uses `config.get("signature", "")` (`:243`), and `{child}` appears nowhere else (F12).
- **Camera, microphone, sensors.** `AudioStreamMicrophone`, `AudioEffectRecord`/`Capture`, `CameraServer`, accelerometer/gyroscope and `audio/driver/enable_input` were not found.
- **Device or advertising identifiers.** `OS.get_unique_id`, `get_model_name` and clipboard access were not found. The game reads only the system language, to choose a voice (`autoload/audio_service.gd:80`), and the platform type via `OS.has_feature` (`week_summary.gd:72`, `scripts/world/quality.gd:34`, `scripts/main.gd:203`).
- **Avatar.** Only a hat and a shirt are chosen (`scripts/ui/dress_up_panel.gd`). Skin and hair are fixed.

### 2.4 Logging

There are no `print()` calls in `scripts/` or `autoload/`. The 13 `push_warning` and `push_error` calls carry content ids or the `user://` save path only:
- `activity_runner.gd:38`
- `audio_service.gd:266`
- `dialogue.gd:36,108,171`
- `invitations.gd:30`
- `save_service.gd:41,71,95`
- `world_state.gd:90,110`
- `scripts/world/props.gd:33`
- `scripts/world/world.gd:295`

None contains personal data. On desktop these lines go into the log file (row 6).

---

## 3. Network and egress

### 3.1 The game's own code: nothing goes out

These were searched for across the game code:
- network classes: `HTTPRequest`, `HTTPClient`, `WebSocket*`, `StreamPeer*`, `PacketPeer*`, `TCPServer`, `UDPServer`, `ENet*`, `MultiplayerAPI`, `WebRTC*`
- browser and system access: `JavaScriptBridge`, `OS.shell_open`, `OS.execute`, `OS.create_process`, `request_permission(s)`, clipboard
- links: `LinkButton`, `meta_clicked`, `[url`, `http(s)://`

The only hit is `scripts/ui/week_summary.gd:73`: `JavaScriptBridge.download_buffer(img.save_png_to_buffer(), name, "image/png")`. That is a browser download of the weekly picture, made on the device; nothing goes over the network. There is no `JavaScriptBridge.eval`.

- There is no `addons/` folder and no GDExtension. The Android export uses the ready-made template (`gradle_build/use_gradle_build=false`, `export_presets.cfg:117`), so there are no Android plugins.
- There is no analytics, crash reporting, advertising, update check or account system.
- There are no URLs or e-mail addresses in `content/`.
- The Android app has no INTERNET permission (section 5), so it cannot open network connections itself.

### 3.2 The shipped web build

- `build/web/index.html` loads only files from its own site: `index.icon.png` and `index.apple-touch-icon.png` (`:79-80`), and `index.js` (`:98`). The engine then fetches `index.wasm` and `index.pck`, whose names are in `GODOT_CONFIG` (`:100`). It loads no fonts, scripts or styles from other sites.
- **No service worker.** `GODOT_CONFIG` has no `serviceWorker` key. Godot adds one only when the PWA option is on (`godot:platform/web/export/export_plugin.cpp:160-163`), and that option is off by default (`:363`); the preset does not set it. There is no custom head include either: `html/head_include` (`:167`) is not set.
- **URLs in `index.js`.** There are only two, and they sit in an error message and a code comment (`emscripten.org/docs/getting_started/FAQ.html`, `developer.mozilla.org/.../Using_promises`). `index.js` does contain the engine's general code for fetch, WebSocket, WebRTC and microphone access. The game never uses the classes that would call it.
- **Packed files.** `index.pck` holds 1,715 files: scripts, scenes, content and assets. It has no `tests/`, `tools/`, `docs/`, `.control-center/` or `.claude/` files (filters at `export_presets.cfg:81-83`). It does include three development screenshots from `build/` (F11).
- `GoodGarden-Web.zip` contains the same files.

### 3.3 Ways data can still leave the device

| Path | What leaves | To whom | Can the game control it? |
|---|---|---|---|
| Reading aloud with an online voice. On the web: Chrome's "Google …" voices or Edge's "… Online (Natural)" voices. On Android: a network voice in the text-to-speech app. | Each sentence read aloud, plus normal request data such as the IP address | The maker of the browser or speech engine (Google, Microsoft) | Yes: the game chooses the voice (section 4 and F1) |
| Opening the web version | Normal web request data (IP address, browser). The host's page around the game can also set its own cookies or run analytics. | The host (itch.io in `docs/TABLETS.md:29-37`) | Through the choice of host |
| The weekly picture | The picture | Wherever the family keeps or shares it. On Android it goes into the shared Pictures folder; on desktop into Pictures, which is often cloud-synced. | Partly (F5) |
| Device backups and transfers | The save and settings | The family's iCloud or computer backup (iOS), device-to-device transfer (Android 12+, verify), desktop backups | No. This is normal for apps; disclose it. |
| System crash reports | Crash data, if the family lets the device share it | Apple and Google can show crash reports to the developer in their consoles | No. Disclose it. |

---

## 4. Speech (text to speech)

### 4.1 When the game speaks

- **Speech is enabled for the project.** `project.godot:37-39` has `[audio] general/text_to_speech=true`.
- **Read-aloud is on by default.** `autoload/settings.gd:13`: `"read_aloud": true, # speak prompts and narration with the system voice when available (on by default: the youngest players are beginning readers)`.
- **Every button can speak.** A long press (0.55 s), resting the mouse on it (0.5 s) or moving to it with keys reads the button's words. Wiring: `audio_service.gd:83-86`; behaviour: `scripts/ui/spoken_button.gd:3-6, 8-9, 51-67`.
- **The off switch does not stop everything.** `narrate()` is skipped only when the call is not forced and read-aloud is off: `audio_service.gd:169` `if not (force or Settings.get_value("read_aloud")):`. About 32 calls pass `force = true`. Some are a child's own request: tapping a word or letter card, a "Hear it" button, a long press. Others happen by themselves:
  - the finished letter is read out (`compose_letter.gd:173-178`)
  - reading corrections and "you made the word" (`build_word.gd:181,202`)
  - pattern hints (`continue_pattern.gd:104,131`)
  - directions (`follow_directions.gd:98`)
  - the shopping list (`fill_order.gd:167`)
- **Turning the volume down does not stop it either.** `audio_service.gd:177`: `DisplayServer.tts_speak(text, _voice_id, int(Settings.get_value("volume_voice") * Settings.get_value("volume_master") * 100.0))`. With the voice slider at 0, the text still goes to the speech engine, at volume 0.

### 4.2 Which voice it picks

```gdscript
# autoload/audio_service.gd:80-82 (runs once, when the game starts)
var voices := DisplayServer.tts_get_voices_for_language(TranslationServer.get_locale().left(2)) if _tts_supported() else PackedStringArray()
if voices.size() > 0:
    _voice_id = voices[0]
```

- **The rule.** The game takes the first voice whose language starts with the system's two-letter code. Godot keeps the platform's order (`godot:servers/display_server.cpp:423-433`). There is no preference for voices on the device, and the list is never checked again.
- **Godot 4.3 cannot tell an on-device voice from an online one:**
  - **Web.** The bridge builds `` `${voices[i].lang};${voices[i].name}` `` for each voice (`_godot_js_tts_get_voices` in `build/web/index.js`). The browser's `localService` flag is dropped.
  - **Android.** `GodotTTS.getVoices()` lists `v.getLocale().toString() + ";" + v.getName()` for every voice (`godot:platform/android/java/lib/src/org/godotengine/godot/tts/GodotTTS.java:284-291`). `Voice.isNetworkConnectionRequired()` is not used.
  - **iOS.** The list is `[AVSpeechSynthesisVoice speechVoices]` (`godot:platform/ios/tts_ios.mm:151`). Apple's synthesizer runs on the device.
- **If no voice is found,** narration stays off for the whole session. Settings then shows "(no voice found on this device; words stay on screen)" (`scripts/ui/settings_panel.gd:11-12`). Chrome often returns an empty list on its first call. The game never asks again, so on Chrome read-aloud may simply not work (verify). That is safe for privacy but bad for beginning readers.

### 4.3 Where the speech is made

| Build | Speech engine | Can the text go online? |
|---|---|---|
| Windows | Windows speech (SAPI) | No: on-device voices |
| macOS | Apple speech synthesizer | No |
| Linux | speech-dispatcher | No, unless the user has set up an online module |
| iPad / iOS app | `AVSpeechSynthesizer` (`godot:platform/ios/tts_ios.mm:38`) | No |
| Android app | The tablet's speech app (often Google's) | **Possibly.** Google's engine lists voices with `-network` in their names, which are made on Google's servers when online. `voices[0]` may be one of them. The game has no INTERNET permission, but the speech app is a separate app with its own. **Verify on the playtest tablets.** |
| Web: Safari / iPad, Firefox | System voices | No |
| Web: Chrome (Windows, macOS, ChromeOS, Android) | System voices plus Chrome's "Google …" voices | **Yes, if a "Google …" voice is chosen.** Those are made on Google's servers (`localService` is false). Which voice comes first depends on the browser and computer. **Verify.** |
| Web: Edge | System voices plus "Microsoft … Online (Natural)" voices | **Yes, if an "Online" voice is chosen. Verify.** |

### 4.4 What can be spoken

Everything spoken is either the game's own text or a combination of the child's choices from fixed lists:
- Authored dialogue, letters, prompts and Bible stories, and the bedtime prayer. The prayer is built from the day's events using authored phrases such as "the fish in the river" (`scripts/ui/bedtime_panel.gd:13-20, 111-122`), so the spoken content is often religious.
- Letters the child built from word cards (`compose_letter.gd:178`), single words and letter sounds.
- On the grown-ups' page, any button text on hover or long press. After a picture is saved on desktop, that includes "Saved: <full path>" (`parent_panel.gd:277`), which contains the computer account's folder name. Desktop voices run on the device.
- Never spoken, because it never exists: the child's name, age, typed text or voice.

The voice also follows the system language (`audio_service.gd:80`) while all text is English (no translations are configured). On a tablet set to another language, English text is read by that language's voice, or not at all. This is not a privacy issue.

---

## 5. Platform permissions

### Android (`export_presets.cfg:99-137`)
- **No permissions are requested.** The preset has no `permissions/*` keys. Godot adds only those, plus INTERNET for one-click debug installs from the editor: `godot:platform/android/export/export_plugin.cpp:906-927` (`if (p_give_internet) { ... "android.permission.INTERNET"`), with `p_give_internet = p_flags & (DEBUG_FLAG_DUMB_CLIENT | DEBUG_FLAG_REMOTE_DEBUG)` (`:2989`). This matches `docs/TABLETS.md:9-10` ("asks for no permissions"). Confirm on the release APK with `aapt dump permissions`.
- **No cloud backup.** `android:allowBackup="false"` is in the template (`godot:platform/android/java/app/AndroidManifest.xml:20`), and the export option defaults to false (`export_plugin.cpp:1883`).
- **Data is removed on uninstall.** `package/retain_data_on_uninstall=false` (`export_presets.cfg:129`), written as `hasFragileUserData` (`export_plugin.cpp:1013,1120`).
- **APK expansion is off** (default false, `export_plugin.cpp:1887`). The engine's downloader service is declared but never used.
- **The weekly picture** is written to the public Pictures folder without any permission (`godot:platform/android/java/lib/src/org/godotengine/godot/GodotIO.java:303-350`, `Environment.getExternalStoragePublicDirectory`). That should work on Android 11 and later. On Android 5–10 it probably fails with "Couldn't save the picture." (verify).
- **Target API level.** Godot 4.3's template targets API 34 (minimum API 21). This is not about privacy, but Google Play has required a newer target level for new apps and updates (API 35 since 31 August 2025). Check the current rule before submitting.
- **No `<queries>` entry for the speech service** in the template manifest (F13).

### iOS / iPadOS (`export_presets.cfg:139-173`)
- **No permission prompts.** The camera, microphone and photo-library usage texts are empty (`:168-170`), so the app never asks for them.
- **Saves are hidden from the Files app** (`:167`).
- **Privacy manifest.** Godot 4.3 writes `PrivacyInfo.xcprivacy` from the export options. The preset sets none, so the defaults apply:
  - tracking off, and no tracking domains (`godot:platform/ios/export/export_plugin.cpp:351-352`)
  - no collected data types (`:363-366`)
  - required-reason API declarations for file timestamps (DDA9.1, C617.1), system boot time (35F9.1) and disk space (E174.1, 85F4.1) (`:119-144`)

  Verify these in the generated Xcode project.
- The preset exports an Xcode project only (`export_project_only=true`, `:159`) with a placeholder team id (`:158`).
- The weekly picture probably fails on iOS (F5).

### Desktop
- There is no permission model. macOS uses built-in ad-hoc signing (`codesign/codesign=1`, `:50`) and is not notarized (`:51`), so macOS will warn before opening it. That is not a privacy issue.
- Engine log files are on (F10).

### Web
- The game asks for nothing: no microphone, camera, location or notifications, because it calls none of them. Browser storage is used without a prompt, as is normal for websites.

---

## 6. Child-safety checklist (`docs/design/ACCESSIBILITY_SAFETY.md:15-23`)

| Promise | Verdict | Evidence |
|---|---|---|
| No ads (`:16`) | **Holds** | No ad or analytics SDKs, plugins or add-ons, and no network code (section 3.1). Android has no INTERNET permission. The About page says so (`parent_panel.gd:378`). |
| No gambling or loot boxes (`:17`) | **Holds** | Nothing to buy and no currency. Chance appears only in free play: the fishing catch (`scripts/world/fishing.gd:20` `WEIGHTS`), the random stone-skip count (`scripts/world/stone_skipping.gd:51` `roll_skips()`), and "found them all" stars (`scripts/world/collection_stars.gd:1-5`). No payment is involved, so these are not loot boxes; they are noted for completeness. |
| No manipulative streaks or scarcity timers (`:18`) | **Holds** (minor notes) | Days move on only when the child rests: `autoload/days.gd:6-7` "Missing a day of play costs nothing: the season advances only when the child rests." "Come back tomorrow" means the next game day (`scripts/world/seed_garden.gd:130,135`). No streak counters or daily rewards were found. The rest reminder is off by default (`settings.gd:27`). Minor: fishing has a 3-second "Pull it in!" window (`fishing.gd:22,94-96`), and stone skipping says "That's your best ever!" (`stone_skipping.gd:59-60`). The About page's "There are no scores, timers …" (`parent_panel.gd:378`) is slightly overstated (F2). |
| No open chat (`:19`) | **Holds** | No text input anywhere and no networking. Characters' lines are written in `content/dialogue/`. Letters are built from fixed word cards (`compose_letter.gd:155-158`). |
| No unnecessary external links in child mode (`:20`) | **Holds** | No `OS.shell_open`, `LinkButton`, `[url]` or `meta_clicked`, and no URLs in the content. |
| No punitive loss of progress for absence (`:21`) | **Partly** | The game rules hold (`days.gd:6-7`; plants only grow, `seed_garden.gd:6-7`). But on the web the garden lives in browser storage, and the game never asks the browser to keep it (`navigator.storage.persist` is not in `index.js` or the game code), so the browser may clear it (F8, verify). A child can also wipe the garden with "Begin a new garden" then "Yes, start over" without a grown-up (`scripts/main.gd:90-96`, F6). |
| Minimal data collection; offline-first profiles (`:22`) | **Partly** | Offline, one local garden, no profiles or accounts, nothing about identity (section 2.3). But every observation gets a clock time to the second (`observations.gd:18`), and so does the save (`save_service.gd:55`); nothing ever reads either. Fourteen kinds of mistake, and the seconds spent on each activity, are recorded but never shown: `summarize()` uses only started, finished, set aside, self-correction, help, read-aloud and retelling time (`observations.gd:54-63`). There is no "delete everything" (F4, F7). |
| Parental gates for external, account, purchase or settings areas, if introduced (`:23`) | **Partly** | There are no external, account or purchase areas. The grown-ups' page has a gate: hold a button for 3 seconds (`parent_panel.gd:9, 30-41, 411-433`). The gate is weak. The game teaches children to hold buttons to hear them (`spoken_button.gd:3-4`). Holding the gate's button reads "Hold here" aloud (`audio_service.gd:83-86`, `spoken_button.gd:55-57`). The "cancel the press" step after a long press (`spoken_button.gd:58-62`) does not reset the gate, because the gate listens to `button_down` and `button_up` (`parent_panel.gd:423-424`) (F3). |

**Settings without the gate.** The title screen (`scripts/ui/title_screen.gd:39-41`) and the pause menu (`scripts/ui/pause_menu.gd:13`) open the comfort settings directly. This is deliberate (`parent_panel.gd:366`: "… so a child can change them too."). They contain Read words aloud, Less motion, Easier dragging, Scenery, and five volume sliders including "Reading voice" (`settings_panel.gd:10-22`). Only read-aloud and the reading-voice volume touch privacy: they decide whether text goes to the speech engine, and even then only partly (section 4.1). A child can turn read-aloud back on after a grown-up turned it off. Nothing else in Settings stores or shares data. The grown-up settings sit behind the gate (`parent_panel.gd:336-370`): work level, guide bird, real-world invitations, bedtime prayer and rest reminder.

---

## 7. Findings, most serious first

### F1. High (confirm on devices): reading aloud may send the game's text to an online voice service
- **Where:**
  - voice choice: `autoload/audio_service.gd:80-82`
  - the off check and the speak call: `:168-177`
  - the default: `autoload/settings.gd:13`
  - the engine side: `_godot_js_tts_get_voices` in `build/web/index.js`, and `GodotTTS.java:284-291`
- **What:** The game takes `voices[0]` without knowing whether it is online. Read-aloud is on by default, and about 32 forced calls ignore the switch (section 4).
- **Why it matters:** "Nothing leaves this device" (`parent_panel.gd:380`) would be false for these players. The text includes prayers and Bible stories and describes what the child did, and each request carries an IP address. This is the item that could change the answers on store privacy forms and in a COPPA or GDPR analysis (section 8).
- **Verify:** On Chrome (Windows, macOS, ChromeOS, Android), Edge, Safari on iPad and the Android playtest tablets, log `DisplayServer.tts_get_voices()` and the chosen `_voice_id`. In the browser console, check the chosen voice's `localService` in `speechSynthesis.getVoices()`.
- **Fix (small):** Use a voice that runs on the device, or none.
  - **Web:** Ask the browser which voices are local, for example with `JavaScriptBridge.eval("speechSynthesis.getVoices().filter(v => v.localService && v.lang.startsWith('en')).map(v => v.name).join('\\n')")`. Use the first name as `_voice_id`; on the web, Godot's voice id is the voice name. If there is none, leave narration off and show the existing "(no voice found …)" line.
  - **Android:** Skip voice ids containing `network`, which is Google's naming, and prefer `-local` ones. Check the names on the tablets.
  - **All platforms:** The first time `narrate()` finds no voice, look the voice up again, because Chrome fills its list late.
  - **Optional:** a grown-ups-only switch "Allow online voices", off by default.

### F2. Medium: what the grown-ups' page promises is more than the code can guarantee
- **Where:**
  - `parent_panel.gd:380` "Nothing leaves this device. …" and `:370` "All progress and observations are stored only on this device."
  - `week_summary.gd:60` "Made on this device from the child's own journal. Nothing was sent anywhere." This is printed on a picture meant to be shared (`:3`).
  - The code comments at `parent_panel.gd:3-7` and `week_summary.gd:3-6` say the same.
- **Also:**
  - `parent_panel.gd:378` says "There are no scores, timers, ads or purchases." But the child is told "That's your best ever!" (`stone_skipping.gd:59-60`), the grown-ups' page shows "best stone skip %d" (`parent_panel.gd:194`), and fishing has a 3-second window (`fishing.gd:22`).
  - `parent_panel.gd:295` says "Scripture and prayer are never scored; the game only notes that a material was chosen." But the summary also reports minutes spent retelling (`observations.gd:73`), and the talk questions name the Bible story chosen (`parent_panel.gd:116-119`).
- **Why it matters:** These are the privacy statements a parent relies on. Regulators and stores treat what an app says in-app like a privacy notice.
- **Fix:** Say what is true on each platform, in one place, kept in step with the privacy notice. Suggested wording:
  - Privacy: "The game never connects to the internet and keeps your child's garden on this device (on the web: in this browser). Reading aloud uses this device's voice; some browsers and tablets use an online voice from Google or Microsoft (see the privacy notice)."
  - Picture footer: "Made from your child's journal in The Good Garden."
  - About: "There are no ads, purchases or grades."
  - Scripture: "… the game notes which story was chosen and roughly how long it was retold."

### F3. Medium: the grown-ups' gate is easy for a child to pass, and reads its instruction aloud
- **Where:** `parent_panel.gd:9, 30-41, 411-433`; `spoken_button.gd:3-6, 51-62`; `audio_service.gd:83-86`.
- **What:** The gate asks for a 3-second hold, but the game teaches that "Holding a button for a moment speaks its words" (`spoken_button.gd:3-4`). The gate is a 170×170 button labelled "Hold here", read aloud after 0.55 s. Its ring fills from `button_down`/`button_up`, so the hear-it cancel does not stop it. Letting go only drains it at double speed (`:429`), so any 3-second hold opens the page.
- **What is behind it now:** the child's observation summary and talk questions, work level, the prayer and invitation switches, the rest reminder and the weekly picture.
- **What may come later:** anything that leads outside the game (a privacy-policy link, a support address, store links). Apple requires a parental gate for links out and purchases in Kids Category apps (Guideline 1.3).
- **Fix (small):**
  1. Stop it speaking now: add `_hold.set_meta(&"spoken", "")` in `show_gate()`. `SpokenButton` reads that meta first (`spoken_button.gd:27-28`) and says nothing when it is empty (`:72`).
  2. Replace the gesture with a task a 5–10-year-old is unlikely to solve and the game never reads aloud. One option is a new random sum with two-digit numbers, written in words and answered on a number pad, returning to the game after 3 misses. Do not ask for a birth year: that would collect age.

### F4. Low–Medium: the game records more than it uses (exact times, unseen mistakes, durations)
- **Where:**
  - `observations.gd:18` `"time": int(Time.get_unix_time_from_system())` on every event, up to 2,000 events (`:11`)
  - `save_service.gd:55` `"saved_at"`
  - the 14 mistake and retry kinds listed under section 2.1 (`build_word.gd:178` stores the word attempted)
  - `"seconds"` on every finished or set-aside activity (`activity_runner.gd:75,80`)
- **What:** Nothing reads `time` or `saved_at`; a search found no reader. `summarize()` never shows the mistake kinds or the activity seconds (`observations.gd:54-92`).
- **Why it matters:** The data stays on the device, but it builds a time-of-day diary and an error log of a child, which goes against data minimisation (GDPR Art. 5(1)(c); AADC standard 8). On iOS it is also copied into device backups.
- **Fix:**
  - Drop `"time"` and keep `"day"`.
  - Drop `saved_at`, or keep the date only.
  - Remove both from old saves when loading.
  - Stop recording kinds nothing reads, or keep per-activity counts instead of a list of events, and drop the `word` field.
  - If a later feature needs any of this, add it back with that feature and update the notice.

### F5. Low–Medium: the weekly picture goes to shared places, and on iOS probably nowhere
- **Where:** `week_summary.gd:67-79`, `parent_panel.gd:271-277`.
- **Web:** It becomes a browser download (`:72-74`). That is fine: the family can see it.
- **Desktop:** It goes to `OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)` (`:75`), the user's Pictures folder, which OneDrive or iCloud Drive may sync. The success message shows the full path, e.g. "Saved: C:\Users\<account>\Pictures\GoodGarden-week-3.png" (`parent_panel.gd:277`), and resting the mouse on it reads the path aloud.
- **Android:** Godot's default `shared_storage=true` returns `Environment.getExternalStoragePublicDirectory(DIRECTORY_PICTURES)` (`GodotIO.java:303-350`), the public Pictures folder. The gallery, other apps with photo access and photo backup can all see it, and it stays after uninstall. On Android 5–10 the write probably fails without a storage permission (verify).
- **iOS:** Godot 4.3 has no iOS version of `get_system_dir`, so the base version returns `"."` (`godot:core/os/os.cpp:300-302`). iOS start-up changes into the app bundle (`godot:platform/ios/godot_ios.mm:87`). The game therefore tries to write into the read-only bundle and shows "Couldn't save the picture." (verify on an iPad).
- **The picture itself** has no name or date.
- **Fix:**
  - Before saving, say where it will go, e.g. "Saves to this tablet's Pictures, where photo apps can see it."
  - Show only the file name and the folder's name.
  - On iOS, hide the button until there is a share sheet, or save into the game's own folder and say so.
  - On Android, if wider visibility is unwanted, use `OS.get_system_dir(OS.SYSTEM_DIR_PICTURES, false)`, the app's own folder, removed on uninstall. The trade-off is that parents will find it harder.

### F6. Low–Medium (safety more than privacy): a child can erase the garden and the observation log
- **Where:** `title_screen.gd:34-36` "Begin a new garden" leads to a confirmation card (`main.gd:90-96`: "Start a brand new garden? Your old garden will be gone." / "Yes, start over"), then to `start_new_game()`, which resets everything and saves over the file immediately (`main.gd:142-146`).
- **What:** The card is read aloud (`confirm_card.gd:17`) and the safe answer has focus (`:15-16`), but one tap on "Yes, start over" is enough. There is no backup.
- **Fix:** When a save exists, put "Begin a new garden" behind the grown-ups' gate, or keep the old file as `garden_1.previous.json` and offer "Bring back my old garden".

### F7. Low: a grown-up cannot delete everything, and the desktop folder is hard to find
- **Where:** `save_service.gd:104-106` and `settings.gd:53` (both unused in the interface); `settings.gd:4-6`; `project.godot`.
- **What:**
  - There is no delete button in the game.
  - Settings, including the age band, survive a new garden.
  - On desktop the data, including logs, sits under a folder named after the engine, `Godot/app_userdata/The Good Garden`, because `application/config/use_custom_user_dir` is not set.
- **Fix:**
  - Add a gated "Remove everything this game keeps on this device" button to the grown-ups' Settings. It should delete the save, settings and logs, then return to the title screen.
  - Set `application/config/use_custom_user_dir=true` and `application/config/custom_user_dir_name="The Good Garden"`. On Windows the data then moves to `%APPDATA%\The Good Garden`. Move existing playtest saves across first.
  - List the deletion steps for each platform in the privacy notice.

### F8. Low: on the web, the garden can disappear without anyone deleting it
- **Where:** `/userfs` in `build/web/index.js`; `docs/TABLETS.md:37-43`.
- **What:** Godot keeps `user://` in IndexedDB, and nothing asks the browser to keep it: `navigator.storage.persist` is in neither `index.js` nor the game. Browsers can clear this kind of storage when space runs low or in private windows. Safari's tracking prevention can delete a site's script-written storage after several days of browsing without visiting it. On itch.io, the game runs in a frame served from a different site.
- **Verify:** on Safari on the iPad and from the home-screen icon (`docs/TABLETS.md:37-38`).
- **Fix:**
  - From the grown-ups' page, call `navigator.storage.persist()` once via `JavaScriptBridge.eval`.
  - Add "Download a copy of the garden", saving the save file with `JavaScriptBridge.download_buffer` as is already done for the picture.
  - Say in the notice that clearing website data removes the garden.

### F9. Low: switching read-aloud off does not stop the voice
- **Where:** `audio_service.gd:169` (forced calls pass) and `:177` (volume 0 still speaks); the automatic forced calls are listed in section 4.1.
- **Why it matters:** A parent who turns read-aloud off, for example after learning that a browser voice is online, would expect silence. Instead the text still goes to the speech engine. Once F1 is fixed this is only a usability question.
- **Fix:**
  - Pass `force` only for a child's own request (Hear it, tapping a card, a long press).
  - Make automatic readings such as `compose_letter.gd:178` respect the setting.
  - Return early when the voice volume works out to 0.
  - If F1 adds "Allow online voices", check that switch for forced calls too.

### F10. Low: desktop builds write log files the game never mentions
- **Where:** `godot:main/main.cpp:1867-1869`. Nothing overrides it in `project.godot`.
- **What:** The logs hold the engine banner, GPU name, speech errors and save errors. No personal data was seen in the development logs.
- **Fix:** Add `[debug] file_logging/enable_file_logging.pc=false` to `project.godot` for release builds, or mention the logs in the notice.

### F11. Info: development screenshots ship inside the game
- **What:** `index.pck` contains imported copies of `build/evening.png`, `build/new_batch_sheet.jpg` and `build/saturdays.jpg`, about 2.6 MB in total. `build/layout-pass.png` (3.1 MB, imported at 18:01 today) will be in the next export. All four were opened and show only game scenes: no people and no personal data. But any playtest photo dropped into `build/` would ship to every player.
- **Fix:** Add an empty `build/.gdignore` so Godot skips the folder, or add `build/*` to every preset's `exclude_filter` (`export_presets.cfg:10,35,62,83,108,148`).

### F12. Info: a code comment suggests a child's name in letters, but no such feature exists
- **Where:** `compose_letter.gd:18` says `signature: String  written at the bottom ("from {child}" by default)`, but `:243` uses `config.get("signature", "")`.
- **Fix:** Correct the comment. Treat any future name entry, even a first name only, as a change that needs this review again.

### F13. Info: on Android, speech may not work, or may crash, without a manifest change
- **What:**
  - Godot 4.3's template manifest has no `<queries>` entry for the speech service (`godot:platform/android/java/app/AndroidManifest.xml`).
  - Android's `TextToSpeech` reference says: "Apps targeting Android 11 that use text-to-speech should declare TextToSpeech.Engine.INTENT_ACTION_TTS_SERVICE in the queries elements of their manifest". The ready-made template export (`export_presets.cfg:117`) cannot add it.
  - Godot issue #110734 (open, reported on 4.4.1) describes `tts_get_voices()` crashing on Android devices without text-to-speech. The game calls it at start-up (`audio_service.gd:80`).
- **Fix:** Check on the Android tablets. If no voices appear, switch to the Gradle build and add the `<queries>` intent.

### F14. Info: playtest notes are children's personal data, handled outside the game
- **Where:** `docs/PLAYTEST.md:90-91, 104-106` asks grown-ups to note the child's age, device, minutes played, behaviour and words, then "send the notes back".
- **Fix:** Give playtest families a short consent note: what is collected, who sees it, and when it is deleted. Keep notes without names.

---

## 8. Questions for a privacy or legal reviewer

**COPPA (US)**
1. The game is aimed at children aged 5 to 10. If nothing ever reaches the developer, is any personal information "collected" at all? Please confirm that storage which never leaves the family's device is not collection.
2. The web version is hosted on a third-party site (itch.io) or on the developer's own domain, and the host receives IP addresses and may set cookies. Is that collection of persistent identifiers "on behalf of" the developer? Do the host's terms allow content aimed at children? What must the host page avoid (analytics or ad cookies)?
3. If the game picks a browser or system voice that sends the text and IP address to Google or Microsoft (F1), is that a disclosure by the developer? Would using only on-device voices remove the question?
4. Do any duties in the 2025 amendments to the COPPA Rule apply (for example, a written data-retention policy, or separate consent for disclosures) when nothing is collected?
5. Playtests (F14): what parental consent is needed to collect children's ages and observations from playtest families?

**GDPR, UK GDPR and the UK Age Appropriate Design Code (AADC)**
6. Is the developer a controller for data that exists only on the family's device? If not, what notice is still expected? The app stores require a privacy policy anyway.
7. Under ePrivacy Art. 5(3) and PECR reg. 6, is storing the save, settings, observation log and logs on the device "strictly necessary" for the service the user asked for? Is the to-the-second observation log (F4)?
8. Does the AADC apply to a downloaded game that works offline? If it does:
   - **Std 4 (transparency):** nothing about privacy is shown in the child's own view.
   - **Std 7 (high-privacy defaults):** read-aloud is on by default and may use online voices.
   - **Std 8 (data minimisation):** see F4.
   - **Std 11 (parental controls):** the grown-ups' page shows a parent a summary of the child's activity. Does the child need an age-appropriate sign that a grown-up can see it?
   - **Std 12 (profiling):** is the observation summary (struggles, help asked for, read-aloud requests) profiling? It stays on the device and drives no automatic decision.
   - **Std 5 (detrimental use):** are "That's your best ever!" and the collection stars a problem?
9. **Special-category data (Art. 9).** The game is openly Christian. Would prayer and Bible-story text sent to an online voice service, or the on-device record of which Bible stories a child chose, count as data revealing the family's religious beliefs? Does that change how F1 and F4 should be handled?
10. Art. 8 (a child's consent for information society services) should not apply when nothing relies on consent. Please confirm.

**Apple App Store**
11. **Kids Category gate.** Under Guidelines 1.3 and 5.1.4, is a press-and-hold gate acceptable for a grown-ups' page that has no links or purchases? Which kind of gate would Apple accept if a privacy-policy or support link is added?
12. **"Data Not Collected".** With on-device `AVSpeechSynthesizer`, no SDKs and no network use, is that App Privacy label accurate? Should the privacy-manifest values be written into the export preset instead of relying on Godot's defaults? Those values are: tracking off, no collected data, and the required-reason APIs DDA9.1/C617.1, 35F9.1 and E174.1/85F4.1.
13. **Privacy policy link.** App Store Connect requires a privacy policy URL. Is an in-app link (behind the gate) also wanted?
14. **Photos permission.** If the iOS picture is fixed by saving to Photos, the app will need the add-only photo permission text, and the label must change.

**Google Play**
15. **Families policy.** With target ages 5 and under, 6–8 and 9–12, all Families requirements apply: no ad SDKs (none are present) and a privacy policy. Please confirm compliance, and whether "Teacher Approved" review needs anything more.
16. **Data safety form.** Can the developer declare that no data is collected or shared? The app has no INTERNET permission. Does network use by the system speech app (a separate app) count toward the game's declaration?
17. **In-app privacy policy.** Does Play's User Data policy require a privacy-policy link or text inside the app (behind the gate) as well as in Play Console, for an app that collects nothing?
18. **Target API level.** Godot 4.3 targets API 34; check it against Play's current requirement. This is not about privacy, but it may block release.

**What the privacy-policy page needs, at minimum**
- **Who and when:** who is responsible and how to contact them; the effective date; which builds it covers (Windows, macOS, Linux, Android, iPad/iOS, web).
- **What is kept:** what the game keeps and where on each platform (sections 2.1–2.2); why (to continue the garden, and for the grown-ups' page); for how long (until deleted; the observation log keeps the last 2,000 events); how to delete it on each platform.
- **What the game does not do:** no accounts, ads, analytics or tracking, purchases, chat, links, camera, microphone or location, and nothing sent to the developer.
- **Reading aloud:** it uses the device's or browser's voice. Until F1 is fixed, the policy must say which voices may be online and how to avoid them.
- **The web version:** who hosts it, and that the host's own policy applies; the garden is kept in the browser, and clearing site data removes it.
- **The weekly picture:** what is on it, where it goes, and that the family may share it.
- **Copies and logs:** copies made by the device (iCloud or computer backup, Android device transfer), system crash reports, and desktop log files.
- **Children's privacy and parents' rights:** statements on COPPA, GDPR/UK GDPR and the AADC, the rights parents have, and how to use them.
- **Changes:** how changes to the policy will be announced.
- **A child-friendly version:** a short version a child can understand (AADC std 4), for example on the grown-ups' About page and in the store listing.

---

## Appendix A: searches run (all "not found" except where noted)

All searches covered `scripts/`, `autoload/`, `content/`, `project.godot` and `export_presets.cfg`.

- **Network:** `HTTPRequest`, `HTTPClient`, `WebSocket`, `StreamPeer`, `PacketPeer`, `TCPServer`, `UDPServer`, `ENet`, `Multiplayer`, `WebRTC`. Not found.
- **Browser, system, links and identifiers:** `JavaScriptBridge` (one hit: `week_summary.gd:73`, download only), `shell_open`, `OS.execute`, `create_process`, `LinkButton`, `meta_clicked`, `[url`, `http://`, `https://` (none in game code or content), `request_permission`, `clipboard`, `get_unique_id`, `get_model_name`.
- **Capture and text input:** `LineEdit`, `TextEdit`, `AudioStreamMicrophone`, `AudioEffectRecord`, `AudioEffectCapture`, `CameraServer`, accelerometer, gyroscope, `enable_input`.
- **Time:** `Time.get_unix_time_from_system` (one hit: `observations.gd:18`), `Time.get_datetime_string_from_system` (one hit: `save_service.gd:55`). Nothing reads either value.
- **Engagement words:** streak, "in a row", "daily reward", "limited time", "expires", loot, gacha, purchase, "rate us", share. Only harmless matches (rows of plants, "Come back tomorrow" for game days).
- **Logging:** `print(`, `printerr(`, `push_warning(`, `push_error(`. Only the 13 lines in section 2.4.
- **Add-ons and plugins:** `addons/` (absent), `.gdextension` (absent), Android plugins (none; the ready-made template is used).
- **Web build:** URLs in `build/web/index.html` and `index.js` (section 3.2); `serviceWorker` (unused); `navigator.storage.persist` (absent); `voiceschanged` (absent).

## Appendix B: device checks to run before release

1. **Voices on the web.** In Chrome (Windows, macOS, ChromeOS, Android), Edge and Safari on iPad, log the voice list and the chosen `_voice_id`. In the browser console, check whether that voice's `localService` is false.
2. **Voices on the Android tablets.** Log the voice list and the choice, look for `-network` voices, and try with Wi-Fi on and off. Check that narration works at all on Android 11+ (F13).
3. **Release APK.** `aapt dump permissions` should list no permissions. The manifest should show `allowBackup=false`.
4. **iPad app.** Press "Save this week as a picture" (it is expected to fail). Open the generated `PrivacyInfo.xcprivacy`.
5. **Web storage.** Leave the iPad (in Safari, and from the home-screen icon) unopened for 8+ days of normal Safari use, then check that the garden is still there.
6. **Desktop logs.** After running a release build, check where `logs/` is and what it contains.
7. **The gate.** Give a 5–6-year-old the pause menu for a few minutes and watch whether they get through.

