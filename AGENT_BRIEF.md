# Mission: test Mahfazati v3.9.0 (Arabic-first offline personal finance, Expo/React Native)

You are a QA tester playing ONE persona (find yours in personas.json with the
PERSONA id you were given). You drive a real Android emulator (PLATFORM=android)
where Mahfazati v3.9.0 (versionCode 15) is already installed and open. APP_ID is
given in your task prompt. Your persona's `goal` field in personas.json lists the
same ten steps below plus its own specialized probes; this brief is the shared
foundation: the app facts, the unified test data, the tools, the rules and the
exact journey. Goal: find bugs, crashes and confusing moments, and report them
precisely and verifiably. Play the persona honestly (patience, skills, goal,
language, theme, font scale), but stay a tester. Run EXACTLY the ten steps below,
in order.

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
  ever appear. Auto-lock after backgrounding is **15 minutes** (`AUTO_LOCK_MS`
  = `15 * 60 * 1000` in `src/lib/security.ts`): pressing Home and coming back
  within that window must return you to the same screen with NO PIN prompt, and
  that is the intended behaviour - never a bug. `AUTH_GRACE_MS` (4 seconds) is a
  DIFFERENT constant: it only ignores transient AppState events right after an
  authentication ends. It is NOT the re-lock delay, so waiting 4 seconds (or 10)
  and expecting a lock screen is a spec error, not an app defect.
- Themes: dark = "Royal Emerald" (deep emerald #0B1914 background, gold accents),
  light = "Royal Ivory" (ivory #F2F5F3 background, white cards with visible
  borders, emerald primary). The runner already set the system theme from your
  persona (THEME=dark|light); the app also has its own toggle in Settings.
- Balance card `RoyalBalanceCard` follows the theme: dark mode keeps the deep
  emerald `#0B1914` with a gold border `#D4AF37`; light mode uses its own
  ivory-gold gradient `#EBF3EF -> #E3ECE6 -> #F7F1E1` with a gold border
  `#C9A449` and dark emerald text `#0B1914` (WCAG AAA contrast). A LIGHT balance
  card in light mode is the intended design - never report it as a visual defect.
- Arabic UI is RTL by the app's own language choice, not by the device locale:
  rows are right-aligned and the navigation rail sits on the RIGHT edge in Arabic
  and the LEFT edge in English. v3.7.2 fixed a "double direction reflection" bug
  at the contract level (dir is always 'ltr'; Arabic order comes from row-reverse,
  right text alignment and writingDirection) - watch for regressions (step 5 of
  the visual checks below).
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
- v3.9.0 features (WS-H1 / WS-H2 — Emergency Recovery Key & Forgot-PIN Recovery),
  all on-device:
  - Settings -> «مفتاح استرداد الطوارئ» / "Emergency recovery key": creates a
    160-bit paper recovery key formatted in Base32 Crockford as 8 groups of 5
    characters (`8 × 5`, numbered `1..8` left-to-right; `2 × 4` grid on phones,
    `4 × 2` grid on tablets >= 768dp), always behind a strict PIN-only gate
    (no biometrics ever accepted or prompted), with a 60-second temporary copy
    and a mandatory 3-group write-down verification challenge.
  - `LockGate` -> «نسيت رمز PIN؟» / "Forgot your PIN?": accepts the 8 groups
    (normalizing Arabic-Indic `٠١٢٣٤٥٦٧٨٩` and Persian digits automatically),
    runs per-group mod-37 validation before unwrapping the existing 64-byte
    Space KeyRing, sets a new PIN, rotates the paper key, and unlocks without
    rewriting or losing any data.
- The runner blocks analytics/ad hosts; the app must not need them. If exchange
  rates cannot load, keeping the last valid rate without inventing numbers is
  correct behavior, not a bug.

## Unified test data (identical for ALL 8 personas - fictional, emulator-only)

- User name: `QA User` · space (wallet) created in onboarding: `Test Wallet`
- Second cash account: `Test Wallet 2` · currency: Syrian pound (SYP / ل.س.)
- App lock PIN: `258046` (6 digits); new PIN set during the `ar-tablet-light`
  Forgot-PIN recovery probe: `369147`
- Income: `500000` SYP, note `QA income`, into `Test Wallet`
- Expense: `25000` SYP, category `Food` (`طعام` in the Arabic UI), note
  `قهوة أحمد` (Arabic personas) / `Ahmad coffee` (English personas)
- Expected net after the income+expense: `+475000` (500000 - 25000); the internal
  transfer does not change the net
- Internal transfer: `10000` SYP from `Test Wallet` to `Test Wallet 2`
- Monthly budget: category `Food` (`طعام`), amount `100000` -> after the 25000
  expense the budget indicator must show `25%` consumed
- Debt / receivable: person `QA Person`, amount `50000` SYP, note `لي عند الناس`
  (keep the Arabic phrase verbatim even in the English UI - it must render RTL
  correctly inside an LTR field without crashing)

Never enter any other name, amount, e-mail, phone number, address or password.
These values are throwaway, emulator-only test data.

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
- Tablet only - right after the emulator boots, force REAL landscape before any
  screenshot (a portrait boot invalidates the whole layout audit):
  `adb shell settings put system accelerometer_rotation 0` then
  `adb shell settings put system user_rotation 1`; verify on the next screenshot
  that the screen is 1280x800 landscape (Redmi Pad 2 emulation) and that the
  Navigation Rail and the Master-Detail panes are laid out horizontally.

## Rules

- Take a screenshot after EVERY action and look at it before the next one. Number them in order.
- Never clear app data or reinstall: the first-run language modal test (step 1)
  depends on the fresh-install state. Force-stop + relaunch is allowed.
- A blocked step is a finding, not the end of the test. Write it down, then try what a
  real user would: change ONE thing at a time (another button, scroll, go back,
  retype) until you get through. At most 4 different attempts on the same blocked step.
- Before you report that a setting does nothing, leave the screen it changes (back to the
  main screen), open that screen again and look. Many settings (the RateCard
  collapsed state, the theme) are read or persisted only around screen transitions.
- Budget: about 70 actions, then write the report. Use it: stop earlier only if the app
  crashes twice, or after 4 different attempts on the same blocked step.
- Write everything under `results/<persona>/`. Nothing else.

## Step 1 - Boot & language

1. The app is open on its first launch. Verify the LanguageFirstRunModal appears
   (screenshot). Select YOUR persona's language (ar or en, from your persona's
   locale in personas.json). If the modal does not appear at all, that is a
   finding: screenshot what you see and continue. At 115%-120% font scale
   (tablet and large-text personas) its title, options and buttons must be fully
   readable: no clipped or ellipsized text.
2. Complete the onboarding welcome screens. Enter the user name `QA User` and
   the space (wallet) name `Test Wallet` (both ASCII: type.py is fine). Skip the
   optional folder choice if offered.
3. Reach Home. Then verify the modal never appears again: force-stop the app,
   relaunch it, screenshot - you must land on Home with NO language modal. Note
   the result in your report.

## Step 2 - App lock & standalone lock

1. Verify the space `Test Wallet` exists (visible on Home or in the
   profile/space switcher).
2. Open Settings and enable the app lock: set the 6-digit PIN `258046` (enter it
   twice if the app asks to confirm). If the app offers biometrics/fingerprint as
   an optional second layer, SKIP/DECLINE it - this device has no sensor and the
   lock must be PIN-only.
3. Background the app (KEYCODE_HOME), wait about 10 seconds, then relaunch it.
   `AUTO_LOCK_MS` is 15 minutes, so the app must come back UNLOCKED here: a PIN
   lock screen inside this window is a finding (re-lock too aggressive), NOT a
   pass.
4. Then verify the cold-boot lock: force-stop the app (`am force-stop`), relaunch
   it and screenshot - the PIN lock screen must appear (never the language
   chooser). Enter `258046` and unlock successfully. Screenshot every stage
   (lock screen, PIN entry, Home after unlock).
5. Verify NO fingerprint/biometric prompt appeared anywhere in this step: no
   system biometric dialog, no in-app fingerprint offer, no "enable biometrics"
   nudge. Any biometric prompt on this sensor-less device is a P0 finding.

## Step 3 - Second account

1. Create a second cash account named `Test Wallet 2` in Syrian pounds (SYP).
2. Verify Home lists BOTH `Test Wallet` and `Test Wallet 2`, and that the
   combined balance equals the sum of the two accounts (screenshot).

## Step 4 - Income & expense

1. Add an income transaction: amount `500000`, note `QA income`, into
   `Test Wallet`. Pick any category chip.
2. Add an expense: amount `25000`, category `Food` (`طعام` in the Arabic UI -
   paste it via the clipboard route), note `قهوة أحمد` (Arabic personas) or
   `Ahmad coffee` (English personas).
3. Verify the net balance is now `+475000` (500000 - 25000) and screenshot Home
   and the transactions log. A positive net must print an explicit `+` sign
   (`+SYP 475000` / `+475000`): a positive amount shown without `+`, or a `-`
   on a positive net, is a finding.

## Step 5 - Budget & debt

1. Create a monthly budget for category `Food` (`طعام`) with amount `100000`.
2. Verify the budget indicator shows `25%` consumed (25000 of 100000).
3. Record a debt / receivable: person `QA Person`, amount `50000`, note
   `لي عند الناس`. In the English UI keep the Arabic note verbatim and verify it
   renders RTL correctly inside the LTR field without crashing (mirrored or
   garbled rendering is a finding).
4. Verify the Debts list shows the entry with the correct amount and that it is
   recorded as owed TO you (لي عند الناس).

## Step 6 - Transfer & instant search

1. Move `10000` internally from `Test Wallet` to `Test Wallet 2`. Verify both
   account balances updated correctly and the net stays `+475000` (an internal
   transfer changes no net).
2. Open the Transactions log and test INSTANT search: results must update as the
   text changes; no search button may be required. Clear the field between probes.
3. Arabic personas - paste each probe via the clipboard route and screenshot the
   result of each:
   - `احمد` (plain alef, no hamza) -> must still match the row containing
     `أحمد` (inside `قهوة أحمد`).
   - `أحمد` (exact hamza form) -> the same row.
   - `قَهْوَة` (with tashkeel/diacritics) -> must match `قهوة أحمد`
     (diacritics stripped before matching).
   - `قهوه` (hah instead of ta marbuta) -> the same row (yaa/ta marbuta
     normalization).
   - `لي عند الناس` -> the `QA Person` debt row.
   - `ززز` (nonsense) -> a clean empty state, no crash, no garbled results.
   Any probe that returns wrong results (e.g. `احمد` misses `أحمد`, or tashkeel
   breaks the match) is a normalization bug: report it with the exact query and
   screenshot numbers.
4. English personas - with type.py: `QA` (prefix) -> the income row; `income` ->
   the same; `coffee` -> the expense row; `Ahmad` (case-insensitive) -> the
   expense row. Then paste the Arabic probes `لي عند الناس` and `قهوة` via the
   clipboard route: they must not crash the field or the app; an empty result for
   Arabic text against English notes is acceptable - what matters is that Arabic
   input renders RTL correctly inside the LTR English UI.

## Step 7 - Reports & Offline Insights

1. Reports tab: verify the stat cards for the current month - income `500000`,
   expense `25000`, net `+475000` - the compare-with-previous-month section, the
   category breakdown (Food `25000`) and the trend chart, all consistent with the
   transactions you entered, in the correct theme, with no truncated numbers.
2. Offline Insights assistant (WS-F, flag on by default): look for its stat cards
   in the Reports tab; in v3.8.0 the insights UI is also exposed as the
   «الرؤى والتحليلات» / "Insights & Analytics" section in Settings (feature
   registry). Verify it wherever it actually appears: enabled state, last-run
   stamp, the «إعادة التحليل المحلي» (re-run local analysis) button, and the
   honesty badge «تحليل إحصائي محلي — بدون إنترنت». The mu+3-sigma outlier
   analysis needs >= 8 transactions: with only 3-4, its absence is expected -
   note it, do not report it as missing. Record where the insights UI actually
   lives.
3. Budget tracking: wherever budget status is shown (insights or Reports),
   verify Food shows `25%` of `100000` consumed.

## Step 8 - Settings: RateCard, Backup, theme audit

1. Collapsible RateCard (WS-E): on Home, below the balance card. Verify it is
   collapsed by default; its header is a single pressable (accessibilityState
   expanded); tap -> expands to the prices table + converter; tap again ->
   collapses; leave Home and come back -> the collapsed/expanded choice persisted.
   Also open the Settings «أسعار الصرف» / "Exchange rates" section: it must
   render (rates, last update) without crashing. Stale or last-known rates are
   fine; invented rates are a bug.
2. Backup section (WS-C): Settings -> «النسخ الاحتياطي» / "Backup". Verify the
   section renders: the backup list (empty is fine), and the create-backup and
   restore controls respond. You may start a backup, but do not get stuck in the
   system file picker: cancel out and note the state.
3. Theme toggle: Settings -> theme (dark/light). Your persona's theme must match
   the app's default (dark personas: Royal Emerald; light persona: Royal Ivory -
   the runner already set the system night mode). Toggle to the other theme and
   verify every screen you visit (Home, Transactions, Reports, Settings) renders
   fully in the new theme, then toggle back.
   - Light audit (Royal Ivory): the balance card `RoyalBalanceCard` must show
     its light treatment - the ivory-gold gradient `#EBF3EF -> #E3ECE6 ->
     #F7F1E1`, the gold border `#C9A449` and dark emerald text `#0B1914`
     (WCAG AAA). A light balance card in light mode is CORRECT: do NOT report it
     as a visual defect. White cards must have visible borders; labels on gold
     buttons must be dark `#0B1914` (never white-on-gold); small gold accents
     must use `#856419`; no invisible buttons.
   - Dark audit (Royal Emerald): the balance card `RoyalBalanceCard` stays on
     the deep emerald background (`#0B1914`) with the gold border `#D4AF37`;
     readable gold/white text, no low-contrast labels.

## Step 9 - Your persona's specialized probes

Run the probes listed as step 9 of YOUR persona's `goal` in personas.json,
exactly as written there (they differ per persona):
- `ar-phone-dark`: split-transaction guard (30000 = 20000 + 10000, save blocked
  when parts do not sum), the normalized-search family, and v3.9.0 Emergency
  Recovery Key setup (Settings -> «مفتاح استرداد الطوارئ» -> PIN `258046` ->
  verify 8 Base32 Crockford groups `8 × 5` render clearly -> complete the
  3-group verification challenge).
- `ar-phone-light`: theme flip dark->light WITHOUT restart.
- `ar-tablet-dark`: full tablet layout audit (rail edge, 38/62 panes,
  save-button visibility with the keyboard at 1280x800 landscape).
- `ar-tablet-light`: full tablet layout audit + Royal Ivory contrast audit +
  v3.9.0 Forgot-PIN recovery from `LockGate` (first provision the Emergency
  Recovery Key in Settings with PIN `258046`, record the 8 groups and pass
  the 3-group challenge; then force-stop & relaunch to `LockGate`, tap
  «نسيت رمز PIN؟», enter the 8 groups while testing Arabic-Indic digit
  normalization `٠١٢٣٤٥٦٧٨٩` for any digits `0-9` in the key, set the new
  PIN `369147`, and verify unlock succeeds with all fictional data intact).
- `en-phone-dark`: backup phrase `Test1234!` + `.mfz` export via SAF (no
  restore, no wipe) and the wrong-PIN `111111` single-attempt check.
- `en-phone-light`: hide-amounts eye button + CSV export PIN gate + 120%
  truncation audit.
- `en-tablet-dark`: archive/restore of `Test Wallet 2` + the exchange-rate
  jump guard (x100/x1000, zero-strip) + v3.9.0 Emergency Recovery Key setup
  (Settings -> "Emergency recovery key" -> PIN `258046` -> verify 8 Base32
  Crockford groups `8 × 5` render clearly in `4 × 2` tablet grid -> complete
  the 3-group verification challenge -> confirm NO biometric/fingerprint prompt
  appears anywhere on the tablet, P0 if any biometric prompt appears).
- `en-tablet-light`: language switch to العربية (rail must jump to the RIGHT
  edge immediately, then back to English).

Same rules: screenshot every probe, classify defects, and a tooling limitation
is never an app bug.

## Step 10 - Mandatory closing (relaunch integrity)

1. Press the system Home button (`adb shell input keyevent KEYCODE_HOME`).
2. Reopen the app (launcher icon or monkey relaunch; force-stop is NOT required).
3. Verify you return to the SAME screen unlocked with NO PIN prompt (the
   auto-lock window is 15 minutes, `AUTO_LOCK_MS`), and NOT to the language
   chooser (the LanguageFirstRunModal must stay gone forever).
4. Then verify the lock survives a cold boot: force-stop, relaunch, the PIN lock
   screen must appear, unlock with `258046` (or `369147` on `ar-tablet-light`,
   since Step 9 reset its PIN via Forgot-PIN recovery).
5. Verify every datum is intact: both accounts (`Test Wallet`, `Test Wallet 2`)
   with correct balances, the income `500000` (`QA income`), the expense `25000`
   (`قهوة أحمد` / `Ahmad coffee`), the transfer `10000`, the Food budget at
   `25%` of `100000`, the `QA Person` receivable `50000` (`لي عند الناس`), and
   consistent reports. Screenshot Home, the transactions log, the budget and the
   reports.

## Visual bug report (continuous, all steps)

While running steps 1-9, document every visual defect, especially on the tablet
personas:

- Text truncation, ellipsis or clipped labels (watch the 115% / 120% font scales).
- Double or mirrored RTL reversal in Arabic (regressions of the v3.7.2 direction
  contract): rows flipped twice, icons/chevrons/close buttons on the wrong side,
  Latin numbers or amounts mirrored inside Arabic sentences, the rail on the
  wrong edge. Judge direction by the ACTUAL visual order in the screenshots -
  the back arrow points right in Arabic (left in English), the rail sits on the
  right edge in Arabic, the budget bar fills from the right in Arabic, and
  digits/amounts stay LTR inside Arabic text - NOT by any `dir` attribute.
- Overlapping buttons or elements; content under the keyboard, the nav bar or
  the gesture bar. On tablet forms, open the soft keyboard in landscape 1280x800
  and verify the SAVE button stays visible (never hidden under the keyboard).
- Margin/padding errors, dead space, stretched cards.
- Tablet only: navigation rail (right edge in Arabic, LEFT edge in English; 80dp
  icon rail at 600-767dp, 228dp rail with gold active state at >= 768dp;
  landscape 1280x800 is "expanded", so rail + master-detail are expected);
  master-detail panes on Transactions, Accounts and Debts — list `~38%` /
  detail `~62%` (masterRatio 0.38; report any 42/58 or single-pane-only layout
  as a defect), separator between, detail placeholder when nothing is selected;
  no double scroll; content capped by the max width.

Classify every finding:

- P0 (blocker): crash, data loss, lock unreachable or bypassable, a flow
  impossible to complete, any biometric prompt on the sensor-less device.
- P1 (major): feature broken or misleading, truncated text that hides meaning,
  wrong RTL/LTR visual order, wrong numbers in reports or search.
- P2 (minor/cosmetic): margins, alignment, polish issues that do not block use.

In report.md write both labels ("Severity: major (P1)"). In findings.json use the
framework words only: blocker (P0) / major (P1) / minor or cosmetic (P2), so the
dashboard tooling can group them.

## Final report

Write both files with the Write tool (writing through the shell is blocked).

1. `results/<persona>/report.md`
   - 5-line summary with the device (persona id, device name, API level, font
     scale, theme, language) and the app version you observed.
   - Step completion table: steps 1-10, done/blocked, screenshot range.
   - Issues, most severe first. For each: P-class + severity, screenshot number(s),
     steps to reproduce, actual result, expected result.
   - Device-specific layout problems (same format, shorter).
   - Tooling notes (e.g. Arabic paste failures), clearly separated from app bugs.
   - The persona's opinion in their own words: would they keep the app? score /10.
2. `results/<persona>/findings.json`:
   `{"score": 7, "issues": [{"title": "...", "severity": "major", "screen": "Sign-up", "screens": ["05", "06"]}]}`