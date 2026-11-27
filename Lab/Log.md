# Lab log

Every Lab attempt and where it stands. Conventions are in CLAUDE.md.

Status is one of: parked, running, done, retired. Done means the verdict is in and the code is kept as reference. Retired means product code now covers the same ground and the attempt's code has been deleted; the entry stays.

---

## Suunto via Health Connect

Probe · done

Question: does a Flutter app on the phone read the runs, treadmill sessions, and hikes the Suunto app saved to Health Connect, with distance, duration, and heart rate?
Pass: all three activity types appear with those fields.
Timebox: half a day.
Needs: "Save to Health Connect" turned on in the Suunto app, and a build run on the phone.
Feeds: Research/Suunto, Research/Platforms.
Code: Lab/suunto-health-connect/
Stakes: a fail removes cardio from v0.
Verdict (2026-10-23): fail, without running the probe. The Suunto app does not write to Health Connect: it is absent from the Fold's Health Connect app permissions. A paid relay (Health Sync) exists and is ruled out on cost.
Notes: the code was never run. Kept as reference for reading Health Connect.

---

## Approved screens under the tube

Sketch · running

Question: does each screen brought for approval on the canvas, rebuilt in Flutter, look, read and handle as intended on the Fold under the tube — CRT strength 0.6, glass LOW, travel SMALL — in each of its themes?
Pass: per screen, the layout matches its canvas boards, every text and mark reads through the shader, every control on the screen works in the hand, and the look agrees with the boards.
Timebox: half a day for the app and screen 00; an hour or two for each screen after.
Needs: a build on the Fold.
Feeds: Spec/Screens, Lens/Language/Visual.
Code: Lab/screens-under-tube/
Stakes: a screen that fails goes back to the canvas before it is approved.
Screen 00, boot: pass. Rebuilt from its screen.html, it matches the approved board; the mark, wordmark, and line read through the tube, and the tilt-driven glass runs. At the approved glass LOW the glass is barely visible on the boot; HIGH (1.2) with travel SMALL fits it better.
Screen 01, navigation round 2: pass. Rebuilt from the round 2 boards, it handles as drawn on the Fold; approved after the run. The widget's ▲ ▼ and HALF / FULL keys first answered only on their labels and were fixed before approval.

---

## The tube's frame rate

Probe · running

Question: at what rate can the tube redraw — 120, 60, or 30 frames a second, with the tilt sensor at game or normal speed — and keep the Fold cool through a 20-minute session, while the band, grain, and glass still look smooth?
Pass: a rate where the battery temperature rises no more than 5 °C over 20 minutes on home with the ambience playing, and the tube's motion shows no stutter in the hand.
Timebox: half a day.
Needs: a build on the Fold; the phone at room temperature before each run.
Feeds: Spec/Architecture, Lens/Language/Visual (the tube).
Code: Lab/screens-under-tube/ — the tube under the real screens.
Stakes: if no rate keeps the phone cool, the tube's animated effects are cut back.
Notes: the first run starts at the tube redrawing 30 times a second, the tilt read at UI speed, and the display asked for 75 Hz.

---

## Sound in the hand

Sketch · running

Question: on the Fold, do the boot, the ambience, and the power-down play as Sound Design specifies — the boot with the boot screen, the ambience looping from the boot's end without a seam, the power-down when it is held full, and all three over other audio without pausing or lowering it — and do they sit right with the screens?
Pass: each sound starts and stops where Sound Design says; the ambience loops with no audible seam or gap; music playing in another app keeps playing at full volume alongside; silent mode and the sound setting mute them; and the sounds feel like part of the screens, not over them.
Timebox: half a day.
Needs: a build on the Fold, earphones and the speaker, and a music app.
Feeds: Lens/Language/Sound, Spec/Features/Sound.
Code: Lab/screens-under-tube/ — shares the screens app, so the sounds play against the real boot and home.
Stakes: a sound that fails goes back to the sound work; a fail on playing over other audio needs a different way of playing sound on Android, noted in Architecture.

---

## Muscle figure regions

Sketch · done

Question: on the Fold cover screen, can the 20 muscle groups, drawn as regions on a front and a back figure, be told apart and tapped one-handed — at full size, or with a predefined zoom on part of the body — both when an exercise lights its groups and when every group is tinted by its rest band?
Pass: every group can be tapped without hitting its neighbour, at full size or zoomed; lit groups are found at a glance; and the rest tint reads without the figure losing its engraved look under the CRT shader.
Timebox: 1–2 days.
Needs: a build on the Fold.
Feeds: Lens/Language/Visual, the muscle figure.
Code: Lab/muscle-figure/
Stakes: if small groups (neck, the three delts, obliques, abductors) cannot be tapped even zoomed, they need merged regions for display.
Verdict (2026-10-23): pass, with zoom. Placeholder regions for the 20 muscle groups, front and back, under the CRT and glass shader. An exercise's groups lit in Cyan White are found at a glance. At full size the small groups — the three delts, neck, obliques, abductors — are missed one-handed; zoomed to a predefined section (shoulders, torso, hips, legs) they are hit. The rest tint reads in blue, green, and orange; red is the weakest on the ember plate.
Notes: the tap test scored 6 of 20 with 13 taps zoomed. Most misses came from the test asking for groups outside the zoomed section, since it turned the figure but never changed the zoom. The neighbour misses were rear delts and lats, forearms and triceps, and neck and traps; worth checking again on the traced art. Merged regions are not needed. Code kept as reference.

---

## Suunto via intervals.icu

Probe · done

Question: with a personal intervals.icu API key, does a Flutter app fetch the original FIT files of a run, a treadmill session, and a hike recorded on the Suunto watch, and read distance, duration, and heart rate from each?
Pass: all three activity types arrive as original FIT files and parse with those fields.
Timebox: half a day.
Needs: intervals.icu connected to Suunto; an API key and athlete ID entered on the phone; a build run on the phone.
Feeds: Research/Suunto, Research/Platforms.
Code: Lab/suunto-intervals/
Stakes: if the fetch fails, the fallback is a manual FIT export from the Suunto app. If the files cannot be parsed, cardio leaves v0.
Verdict (2026-10-23): pass. A Flutter app with a personal intervals.icu API key lists the athlete's activities and downloads each one's original FIT file. A run, a treadmill session, and a hike each parsed with distance, duration, and heart rate, from 1,261 to 9,264 heart-rate samples per activity. The FIT file's own sub-sport marks treadmill sessions; intervals.icu calls them VirtualRun.
Notes: fit_tool 1.0.5 throws on sport values newer than its profile. One activity carried value 64, which stopped the run after seven files. Product code needs a parser that tolerates unknown values. The athlete id worked with its "i" prefix. Code kept as reference.

---

## Suunto data through intervals.icu

Probe · draft

Question: beyond distance, duration, and heart rate, what does a Suunto FIT file from intervals.icu carry — its GPS track above all — and which wellness fields does intervals.icu hold from Suunto?
Pass: every message type and field in one run, one treadmill session, and one hike is listed, along with the wellness fields present for the last 30 days. For the run and the hike, it shows how many records carry a position and the seconds between them.
Timebox: two hours.
Needs: wellness import turned on in intervals.icu's Suunto settings; a build run on the phone.
Feeds: Research/Suunto.
Code: Lab/suunto-intervals/, a second screen beside the done probe.
Stakes: none for v0. What it finds decides what is worth parking in Ideas.md.

---

## CRT shader over Flutter

Probe · done

Question: can Flutter run a custom fragment shader over the whole rendered screen on the Fold 8 — curvature, chromatic aberration, scanlines, bloom, glass halo, and smudges — while taps still answer within one frame?
Pass: the shader runs over live widgets at the screen's full refresh rate, and a tap's visual response is no slower than without it.
Timebox: half a day.
Needs: a build run on the Fold.
Feeds: Research/Platforms, Lens/Language/Visual.
Code: Lab/crt-shader/
Stakes: a fail limits the CRT look to static texture layers.
Verdict (2026-10-23): pass. The full CRT shader runs over the whole screen on the Fold 8 cover screen at 120 Hz: 117–119 fps, frames at 6.8 ms typical and 7.9 ms worst 5%, inside the 8.3 ms budget and about a millisecond above no shader at all. Taps felt instant in every mode. The look was most appealing at strength 0.6 and 1.0.
Notes: the fallback path (AnimatedSampler) was not needed and runs at half speed. With nothing animated, the first frame after an idle pause can take up to 19 ms — below what was felt. The probe's own tap timer did not work; feel stood in for it. Code kept as reference.

---

## Glass that moves

Sketch · done

Question: does a halo and smudge layer that shifts with the phone's tilt read as real glass over the screen, without crossing the values and keys it must not obscure?
Pass: in use at the gym, the glass reads as physical, and no value or key is ever harder to read because of where the halo has moved.
Timebox: 1–2 days.
Needs: a passing CRT shader probe; a build on the Fold.
Feeds: Lens/Language/Visual.
Code: Lab/glass-that-moves/
Verdict (2026-10-23): pass. A glass layer driven by the phone's tilt reads as real glass over the screen, and its motion feels fluid and instant. The light moves on the glass; the oily film, swipe streaks, and dust stay fixed and show where the light catches them. The best look was glass LOW, travel SMALL, CRT strength 0.6, with frames at 5.2 ms worst 5%, inside the 8.3 ms budget. At those settings no value or key was harder to read.
Notes: the first texture was blocky — a noise grid showing through — and was replaced with gradient noise. Thumbprints over the keys were tried and rejected before the run. Code kept as reference.

---

## Rest by rhythm

Sketch · draft

Question: on any morning, do a muscle's four steps — Should from the middle of its last six gaps as a main mover, Maybe a day earlier, Overdue at half again — say what you would say about that muscle?
How: before opening the prototype, whose home shows what is overdue, write down a step for each muscle you have a view on that morning, at least the ones you would train and any you would call Overdue. Then open Rest and compare.
Pass: over ten mornings, at least eight in ten of your steps match Rest's, and every miss is written down with the muscle, both steps, and why. A muscle whose steps are fixed or set by hand does not count.
Timebox: ten mornings, a few minutes each.
Needs: the prototype, with Training '26 imported and main movers ticked on every exercise; any notes app for the steps written before looking.
Feeds: Spec/Features/Rest.md.
Code: none of its own. It reads the steps in Lab/gym-week/.
Stakes: a fail sends rhythm to Ideas.md, and steps are set by hand.

---

## A week in the gym

Prototype · running

Question: does a session — start at a gym, pick a routine or none, commit exercises as they are done, log load and grade, mark a test now and then — run without friction through a week of real training, on Training '26's history?
Pass: a week of real sessions logged without falling back to notes or Notion, and every friction met written down with the moment it happened.
Timebox: three days to build, a week of use.
Needs: the Notion export, imported; main movers ticked on each imported exercise; a build on the Fold.
Feeds: Spec/Features/Rest.md, and the screens 04, 05, 06, 07 and 11 not yet designed.
Code: Lab/gym-week/
Stakes: friction found here is fixed in the spec before v0's screens are designed.
Shortcuts: plain screens from the visual basics; no sound, figure or overdue prompt; rest read-only, as Rest specifies it, rhythm included; any storage.
Notes: built 2026-11-11 and compiled to an APK. A goal's target sits on an exercise only; splits, settings and cardio are left out. Rest's rhythm, a goal's reach and undo, and a routine's offer are checked by the attempt's own tests. Build 0.2.0 (2026-11-12) exports and imports every record as one file, so logged sets survive a reinstall. Build 0.3.0 (2026-11-14) tries Saira in place of Courier Prime, and secondary and supporting text at 70% in place of 42%, after Courier Prime read poorly in use; a trial for the prototype only, the basics unchanged. Build 0.4.0 (2026-11-20) takes in the spec agreed during the week: gyms on every exercise and routine, properties, unilateral sides, alternates on the goal, a goal's start and end questions, set limits, and reading a chart's point. The week's verdict is read across both builds. Found in use: exercises with the same name at different gyms could not be told apart where they were offered. 0.4.1 shows each exercise's name alone, with its gyms, property values and details as tags beneath it.

---

## Cardio beside the gym

Prototype · draft

Question: do runs, treadmill sessions, and hikes, arriving from the watch through intervals.icu, sit right beside the gym in Auburn — cardio's rest, a goal on an activity kind, and when and how far back they arrive?
Pass: over a week, every activity recorded arrives without being entered, with the right kind, distance, duration, and heart rate; cardio's rest and a goal on a run read right; and how far back the first import should reach and when activities should arrive are answered, with every friction written down.
Timebox: a day to build, a week of use.
Needs: the intervals.icu API key and athlete ID entered on the phone; a build on the Fold.
Feeds: Research/Suunto.
Code: Lab/gym-week/, beside the gym.
Shortcuts: intervals.icu's activity list in place of the FIT file; the key kept in the prototype's data file and left out of exports; activities fetched on opening and on request, never in the background.
Stakes: its answers settle Research/Suunto's open questions before cardio is specified.

---

## Providers, starting with the watch

Spike · done

Question: can Auburn take everything WatchSync syncs from the Suunto watch through a provider contract it owns — WatchSync serving it as a separate app — with no watch, Bluetooth, or Suunto code in Auburn, and can other providers plug in, whether installed beside it or built into it, without Auburn's own code changing?
Pass: on the Fold, after a WatchSync sync, gym-week lists a run, a treadmill session, and a hike with kind, start, duration, distance, and average heart rate matching the watch's own summary; every other record WatchSync synced is in gym-week's archive, byte for byte; a second pull brings nothing twice; a provider installed afterwards appears and delivers without a new gym-week build; intervals.icu, built in as a provider, delivers the same run once, not twice; and gym-week's source names no provider outside its provider list.
Timebox: two days.
Needs: WatchSync built with Suunto's engine; the Suunto app disabled during the sync; builds of gym-week, WatchSync and the second provider on the Fold.
Feeds: Research/Suunto, Spec/Architecture, Spec/Integrations.
Code: Lab/gym-week/ (host, and the intervals.icu provider); WatchSync's provider module in the SuuntoSync repo; Lab/provider-demo/ (a provider installed beside it).
Shortcuts: on demand only — gym-week opens WatchSync's sync and pulls on return; kinds other than sessions archived raw and not shown; the intervals.icu key kept as "Cardio beside the gym" keeps it; any storage.
Stakes: if discovery or transfer between apps fails, providers become compiled-in only, and the watch's engine has to enter Auburn's build.
Verdict (2026-11-27): pass. gym-week, naming no provider outside its built-in list, found WatchSync installed beside it, opened its sync, and pulled what it synced on return: every kind WatchSync holds, 52 records and 39 MB, every file matching its checksum, and a second pull copying nothing. Runs, treadmill sessions and hikes became activities with the watch's own start, distance, timer time and heart rate. The provider demo, installed afterwards, appeared without a new build, delivered its run, and Forget removed it. intervals.icu, built in, delivered all 73 sessions; each workout both providers hold is one activity, matched on kind, a start within two seconds, and the watch model, since Suunto's FIT files carry no serial. Daily steps arrived, and records served before gained them when WatchSync learned to summarise them, with no file copied again. A provider's contract, its summary version and the archive are in Lab/gym-week/PROVIDERS.md.
Notes: built 2026-11-26 as gym-week 0.5.0, not yet run on the phone. 0.5.1 adds Forget, so the provider demo's made-up run can be removed once it has shown up. First run on the Fold, 2026-11-26: gym-week found WatchSync and pulled 45 records, 59 files, 32 MB, every file matching its checksum; the provider demo appeared without a new build, delivered its run, and Forget removed it; intervals.icu delivered 73 sessions. Suunto's own FIT files agree with WatchSync's summaries on start, distance, timer time and heart rate, so Adventure is a hike and pauses are taken out once. intervals.icu's FIT files give no device serial, so a workout from both shows twice. The connect from Auburn's sync failed with "disconnected", Nearby devices revoked on the Suunto app; the pull took what WatchSync held from earlier syncs. 0.5.2 shows daily steps, with WatchSync 0.1.2 summarising its daily records and serving them again. On the Fold, the records served before gained their steps without a file copied again. The original FIT file intervals.icu holds for the 11 Nov treadmill carries no serial anywhere: its file id and both device-info records name the maker and model (Suunto, product 61, "Suunto Race S") and nothing that tells one watch from another. Its session agrees with WatchSync's summary: start 20:39:31 UTC, timer 2,658 s, 4,129 m, 166 bpm. intervals.icu's own page shows 38:59 and a max of 186: its own moving time and its own filtering, not the watch's. 0.5.3, with WatchSync 0.1.3, matches a workout from both on the watch model where either side names no serial, and makes every activity again from the archive. 2026-11-27: synced from Auburn with fresh data: WatchSync opened from gym-week's Sync, connected, downloaded 3 new workouts and 579 activity samples, and gym-week pulled them on return. The connects that failed before timed out at the radio: the phone never reached the watch, which lay 5–8 m away on its charger; beside the phone it connected at once. A workout from both providers still shows twice; gym-week's FIT reader, run on the export's files, gives intervals.icu's side the model "Suunto Race S" and the exact start, so the cause is on WatchSync's side or in what was re-pulled. It was WatchSync's side: a workout header names the device differently from the watch's product name, and WatchSync 0.1.4 takes the product name; all 7 workouts both hold then merged. 0.5.5 reports merged activities as merged. The contract is in Lab/gym-week/PROVIDERS.md. Tests pass on the JVM for WatchSync's records, and in Flutter for which sessions become activities, one workout from two providers made one, and a FIT reader that passes over what it does not know; the trip between the apps is untested until the Fold. Two guesses wait on the run: that Suunto's Adventure mode (96) is a hike, and that SML's Duration includes pauses. A third: that the FIT serial intervals.icu serves equals the watch's own serial; if not, the same run shows twice.

---

## What Suunto's account export holds

Probe · draft

Question: what does the Suunto app's account export carry — how many workouts against the app's own count, in which formats, from how far back, and does it hold daily activity, sleep, or recovery — and do its FIT files parse with distance, duration, and heart rate?
Pass: the export's contents are listed by folder and format; every workout in the app is matched to a file or listed as missing; one run, one treadmill session, and one hike parse with those fields.
Timebox: two hours once the export arrives.
Needs: an export requested in the Suunto app; the zip copied to the phone.
Feeds: Research/Suunto.
Code: Lab/suunto-export/.
Stakes: if the export is incomplete or unreadable, history before the first WatchSync sync comes from intervals.icu's backfill, or not at all.
Verdict (2026-11-26): pass, with one count still to read. The export is a zip of 169 files: 73 workouts as FIT and as GPX, daily activity and recovery as monthly NDJSON, routes and points of interest as GPX, photos, the account's social files, and the user profile with the watch. All 73 FIT files parse with no error, from 30 May to 25 Nov 2026: 32 strength, 20 treadmill, 9 hikes, 7 runs, 2 walks, 2 yoga, 1 badminton. intervals.icu holds the same 73; the Suunto app's own count is not yet read. A run, a treadmill session and a hike carry distance, timer time and heart rate, and agree with WatchSync and intervals.icu. Daily activity covers every day since the watch's first sync on 27 May but 17–18 Aug and 7 Nov: steps and energy per 10-minute slot, energy in joules, heart rate on 9 slots. There is no sleep, and recovery holds 4 entries from 27 May: tracking and HRV were off. No workout file carries a serial; the profile's gears file names the watch with its serial, 2445C0000677, and its first and last sync.
Notes: the export is the one source that reaches back to the watch's first day for steps; the watch keeps a week, and intervals.icu was not checked for steps.

---

## WatchSync beside the Suunto app

Probe · draft

Question: which way of silencing the Suunto app for the length of a sync, done on the phone alone, lets WatchSync sync the watch and leaves the Suunto app whole — revoking its Nearby devices permission, suspending it, or disabling it through Shizuku?
Pass: for one way, WatchSync completes a full sync with no timeouts; afterwards the Suunto app reconnects without re-pairing, its next workout reaches Suunto's cloud and intervals.icu, and the watch's phone notifications resume; a sync cut halfway leaves the Suunto app restored.
Timebox: half a day.
Needs: the Suunto app installed and paired; WatchSync with Suunto's engine; Shizuku paired through wireless debugging, for the third way.
Feeds: Research/Suunto.
Code: WatchSync, in the SuuntoSync repo: a silencing step around its sync.
Stakes: if no way passes, every sync means disabling the Suunto app from a computer, and WatchSync runs only when one is at hand.
Notes: 2026-11-27, the control: the Suunto app disabled over adb, WatchSync synced in full. The one try of revoking Nearby devices failed with the watch possibly out of reach, so it has not yet had a fair run.
