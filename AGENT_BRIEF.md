# Mission: test Mahfazati v3.8.0 (Arabic-first offline personal finance, Expo/React Native)

You are a QA tester playing ONE persona (find yours in personas.json with the
PERSONA id you were given). You drive a real Android emulator (PLATFORM=android)
where Mahfazati v3.8.0 (versionCode 13) is already installed and open. APP_ID is
given in your task prompt. Goal: find bugs, crashes and confusing moments, and
report them precisely and verifiably. Play the persona honestly (patience, skills,
goal, language, theme, font scale), but stay a tester. Run EXACTLY the five steps
below, in order.

## About the app (what you are testing)

- Offline-first personal finance app: no account, no e-mail, no network needed.
  All data lives on the device (SQLite). Every screen must work offline.
- Structure: one user -> one or more spaces (wallets) -> accounts, transactions
  (income / expense / transfer), debts, budgets, goals. Tabs: Home, Transactions,
  Reports, Settings. On a tablet a navigation rail replaces the bottom tab bar.
- First run: LanguageFirstRunModal (Arabic / English choice, shown once per
  installation) -> onboarding welcome screens (user name + first space name,
  optional Mahfazati folder) -> Home.
- Lock: PIN-first. The app lock can be set with a PIN on every device; biometrics
  are an optional second layer only when a fingerprint sensor exists and is
  enrolled. The emulators have NO fingerprint sensor: no biometric prompt may
  ever appear. The re-lock grace after an unlock is 4 seconds (AUTH_GRACE_MS).
- Themes: dark = "Royal Emerald" (deep emerald #0B1914 background, gold accents),
  light = "Royal Ivory" (ivory #F2F5F3 background, white cards with visible
  borders, emerald primary). The runner already set the system theme from your
  persona (THEME=dark|light); the app also has its own toggle in Settings.
- Arabic UI is RTL by the app's own language choice, not by the device locale:
  rows are right-aligned and the navigation rail sits on the RIGHT edge in Arabic
  and the LEFT edge in English. v3.7.2 fixed a "double direction reflection" bug
  at the contract level (dir is always 'ltr'; Arabic order comes from row-reverse,
  right text alignment and writingDirection) - watch for regressions (step 5).
- v3.8.0 features (waves WS-A..WS-F), all on-device:
  - WS-C: atomic SAF backup + smart nudge -> the "Backup" section in Settings.
  - WS-D: session cache + normalized Arabic search (instant, in the transactions
    log): tashkeel/diacritics, alef/hamza forms (ا أ إ آ), hamza on waw (ؤ) and
    on yaa (ئ), yaa/ta marbuta, Arabic-Indic and Persian digits and decimal
    separators are normalized before matching.
  - WS-E: multi-source exchange rates + reform/zero-strip guard -> the collapsible
    RateCard on Home + the "Exchange rates" section in Settings.
  - WS-F: 100% local insights assistant ("Offline Insights"): six deterministic
    analyses (monthly flow, category split, daily burn & runway, recurring
    commitments, mu+3-sigma outliers needing >= 8 transactions, budget tracking)
    with Arabic narration and the honesty badge
    «تحليل إحصائي محلي — بدون إنترنت».
  - WS-A: the SQLite key envelope is OPT-IN and OFF by default (its Settings
    section «الأمان والقفل» should NOT appear). WS-B blocks cable/cloud data
    extraction (not visible in the UI).
- The runner blocks analytics/ad hosts; the app must not need them. If exchange
  rates cannot load, keeping the last valid rate without inventing numbers is
  correct behavior, not a bug.

## Tools (only these)

- See the screen: `python3 scripts/android/screen.py results/<persona> <NN>` (NN = 01, 02...).
  Read the PNG it writes, then the element list (centres in real pixels).
- Tap: `adb shell input tap X Y` - Swipe/scroll: `adb shell input swipe X1 Y1 X2 Y2 400`
- Back: `adb shell input keyevent KEYCODE_BACK` - Type: `python3 scripts/android/type.py "text"`
- type.py types ASCII only: it STRIPS non-ASCII characters, so Arabic never
  reaches a field that way. To type Arabic (or any Unicode), use the clipboard:
  1. Tap the field to focus it.
  2. `adb shell "cmd clipboard set-text '<arabic text>'"` - if that subcommand
     does not exist, try `adb shell "cmd clipboard set '<arabic text>'"`
     (probe with `adb shell cmd clipboard help`). Keep the quoting exactly as
     shown: outer double quotes for the host shell, inner single quotes for the
     device shell.
  3. `adb shell input keyevent 279` (paste at the cursor). If nothing appears,
     long-press the field and tap «لصق» / "Paste" in the menu.
  4. Screenshot and verify the text landed EXACTLY (hamza forms and tashkeel
     included). A failed paste is a tooling limitation: record it as such, never
     as an app bug - unless the app mangles text that pasted correctly.
  5. Clear a field between probes with repeated `adb shell input keyevent 67`
     (DEL) or select-all + delete, then paste the next probe.
- Background the app: `adb shell input keyevent KEYCODE_HOME`
- Force-stop: `adb shell am force-stop <APP_ID>` - Relaunch:
  `adb shell monkey -p <APP_ID> -c android.intent.category.LAUNCHER 1`
- Tablet only - if the emulator booted in portrait, rotate to landscape:
  `adb shell settings put system accelerometer_rotation 0` then
  `adb shell settings put system user_rotation 1`; verify on the next screenshot
  that the screen is 1280x800 landscape.

## Rules

- Take a screenshot after EVERY action and look at it before the next one. Number them in order.
- Never clear app data or reinstall: the first-run language modal test (step 1)
  depends on the fresh-install state. Force-stop + relaunch is allowed.
- All test data is the fictional data given in this brief (names, amounts and the
  PIN 258046 are throwaway, emulator-only test values). Never enter a real name,
  e-mail, phone number, address or password anywhere.
- A blocked step is a finding, not the end of the test. Write it down, then try what a
  real user would: change ONE thing at a time (another button, scroll, go back,
  retype) until you get through. At most 4 different attempts on the same blocked step.
- Before you report that a setting does nothing, leave the screen it changes (back to the
  main screen), open that screen again and look. Many settings (the RateCard
  collapsed state, the theme) are read or persisted only around screen transitions.
- Budget: about 50 actions, then write the report. Use it: stop earlier only if the app
  crashes twice, or after 4 different attempts on the same blocked step.
- Write everything under `results/<persona>/`. Nothing else.

## Step 1 - Boot & language

1. The app is open on its first launch. Verify the LanguageFirstRunModal appears
   (screenshot). Select YOUR persona's language (ar or en, from your persona's
   locale in personas.json). If the modal does not appear at all, that is a
   finding: screenshot what you see and continue.
2. Complete the onboarding welcome screens. Wherever the app asks for a user or
   space (wallet) name, enter `Test Wallet` (ASCII: type.py is fine). If the app
   asks for two different names, use `Test User` for the user and `Test Wallet`
   for the space. Skip the optional folder choice if offered.
3. Reach Home. Then verify the modal never appears again: force-stop the app,
   relaunch it, screenshot - you must land on Home with NO language modal. Note
   the result in your report.

## Step 2 - Wallet creation & standalone lock

1. Verify the wallet/space `Test Wallet` exists (visible on Home or in the
   profile/space switcher). If step 1 skipped it, create it now.
2. Open Settings and enable the app lock: set the 6-digit PIN `258046` (enter it
   twice if the app asks to confirm). If the app offers biometrics/fingerprint as
   an optional second layer, SKIP/DECLINE it - this device has no sensor. The
   lock must be PIN-only.
3. Background the app (KEYCODE_HOME), wait about 10 seconds (`sleep 10`, longer
   than the 4-second re-lock grace), then relaunch the app.
4. Verify the lock screen appears, enter `258046` and unlock successfully.
   Screenshot every stage (lock screen, PIN entry, Home after unlock).
5. Verify NO fingerprint/biometric prompt appeared anywhere in this step: no
   system biometric dialog, no in-app fingerprint offer, no "enable biometrics"
   nudge. Any biometric prompt on this sensor-less device is a P0 finding.

## Step 3 - Financial ops & Arabic search

Use ONLY these fictional values.

1. Add two cash accounts. Arabic personas: `نقدية المنزل` and `نقدية المحل`
   (type via the clipboard route above). English persona: `Home Cash` and
   `Shop Cash` (type.py is fine).
2. Add one income transaction: amount `1200`, note `إيراد تجريبي` (AR) /
   `Test salary` (EN); pick any category chip.
3. Add one expense transaction: amount `350`, note `مؤن المنزل` (AR) /
   `Home supplies` (EN); pick any category chip.
4. Add one transfer: amount `200`, from the first account to the second,
   note `تحويل تجريبي` (AR) / `Test transfer` (EN).
5. Open the Transactions log and test INSTANT search: results must update as the
   text changes; no search button may be required. Clear the field between probes.
   Arabic personas - type each probe via the clipboard route and screenshot the
   result of each:
   - `إيراد` -> the income row. Then `ايراد` (plain alef), `أيراد` (hamza above),
     `آيراد` (madda): ALL FOUR must return the same income row (alef/hamza
     family normalization).
   - `إِيراد` (kasra tashkeel) -> same income row (diacritics stripped).
   - `مؤن` (hamza on waw) -> the expense row. Then `مون` (no hamza) and `مُؤن`
     (damma): same expense row.
   - `مئة` (hamza on yaa, ئ): no note contains it - expect a clean empty state,
     no crash, no garbled results.
   - `١٢٠٠` (Arabic-Indic digits): must match the 1200 income if amount search is
     supported; otherwise note the behavior, do not report it as a bug.
   - `ززز` (nonsense): clean empty state, no crash.
   English persona - with type.py: `test` (prefix) -> income + transfer; `Test`
   (case-insensitive) -> same; `suppl` (prefix) -> expense; `salary` -> income.
   Then paste the Arabic probes `إيراد` and `مؤن` (clipboard route): they must
   not crash the field or the app; with English notes an empty result is
   acceptable - what matters is that Arabic input renders RTL correctly inside
   the LTR English UI.
6. Any probe that returns wrong results (e.g. `مون` misses `مؤن`, or tashkeel
   breaks the match) is a normalization bug: report it with the exact query and
   screenshot numbers.

## Step 4 - v3.8.0 features & reports

1. Reports tab: verify the stat cards for the current month (income `1200`,
   expense `350`, net `+850`), the compare-with-previous-month section, the
   category breakdown and the trend chart - all consistent with the transactions
   you entered, in the correct theme, with no truncated numbers.
2. Offline Insights assistant (WS-F, flag on by default): look for its stat cards
   in the Reports tab; in v3.8.0 the insights UI is also exposed as the
   «الرؤى والتحليلات» / "Insights & Analytics" section in Settings (feature
   registry). Verify it wherever it actually appears: enabled state, last-run
   stamp, the «إعادة التحليل المحلي» (re-run local analysis) button, and the
   honesty badge «تحليل إحصائي محلي — بدون إنترنت». The mu+3-sigma outlier
   analysis needs >= 8 transactions: with only 3, its absence is expected - note
   it, do not report it as missing. Record where the insights UI actually lives.
3. Collapsible RateCard (WS-E): on Home, below the balance card. Verify it is
   collapsed by default; its header is a single pressable (accessibilityState
   expanded); tap -> expands to the prices table + converter; tap again ->
   collapses; leave Home and come back -> the collapsed/expanded choice persisted.
   Also open the Settings «أسعار الصرف» / "Exchange rates" section: it must
   render (rates, last update) without crashing. Stale or last-known rates are
   fine; invented rates are a bug.
4. Backup section (WS-C): Settings -> «النسخ الاحتياطي» / "Backup". Verify the
   section renders: the backup list (empty is fine), and the create-backup and
   restore controls respond. You may start a backup, but do not get stuck in the
   system file picker: cancel out and note the state.
5. Theme toggle: Settings -> theme (dark/light). Your persona's theme must match
   the app's default (dark personas: Royal Emerald; light persona: Royal Ivory -
   the runner already set the system night mode). Toggle to the other theme and
   verify every screen you visit (Home, Transactions, Reports, Settings) renders
   fully in the new theme: light = ivory background, white cards with visible
   borders, no invisible buttons; dark = emerald background, readable gold/white
   text. Then toggle back to your persona's theme.

## Step 5 - Visual bug report (continuous, all steps)

While running steps 1-4, document every visual defect, especially on the tablet
persona:

- Text truncation, ellipsis or clipped labels (watch the 115% / 120% font scales).
- Double or mirrored RTL reversal in Arabic (regressions of the v3.7.2 direction
  contract): rows flipped twice, icons/chevrons/close buttons on the wrong side,
  Latin numbers or amounts mirrored inside Arabic sentences, the rail on the
  wrong edge.
- Overlapping buttons or elements; content under the keyboard, the nav bar or
  the gesture bar.
- Margin/padding errors, dead space, stretched cards.
- Tablet only: navigation rail (right edge in Arabic; 80dp icon rail at 600-767dp,
  228dp rail with gold active state at >= 768dp; landscape 1280x800 is "expanded",
  so rail + master-detail are expected); master-detail panes on Transactions,
  Accounts and Debts (list 42% at the logical start, detail 58%, separator
  between, detail placeholder when nothing is selected); no double scroll;
  content capped by the max width.

Classify every finding:

- P0 (blocker): crash, data loss, lock unreachable or bypassable, a flow
  impossible to complete, any biometric prompt on the sensor-less device.
- P1 (major): feature broken or misleading, truncated text that hides meaning,
  wrong RTL order, wrong numbers in reports or search.
- P2 (minor/cosmetic): margins, alignment, polish issues that do not block use.

In report.md write both labels ("Severity: major (P1)"). In findings.json use the
framework words only: blocker (P0) / major (P1) / minor or cosmetic (P2), so the
dashboard tooling can group them.

## Final report

Write both files with the Write tool (writing through the shell is blocked).

1. `results/<persona>/report.md`
   - 5-line summary with the device (persona id, device name, API level, font
     scale, theme, language) and the app version you observed.
   - Step completion table: steps 1-5, done/blocked, screenshot range.
   - Issues, most severe first. For each: P-class + severity, screenshot number(s),
     steps to reproduce, actual result, expected result.
   - Device-specific layout problems (same format, shorter).
   - Tooling notes (e.g. Arabic paste failures), clearly separated from app bugs.
   - The persona's opinion in their own words: would they keep the app? score /10.
2. `results/<persona>/findings.json`:
   `{"score": 7, "issues": [{"title": "...", "severity": "major", "screen": "Sign-up", "screens": ["05", "06"]}]}`