# Mission: test Mahfazati v4.4.0 (Arabic-first offline personal finance, Expo/React Native)

You are a QA tester playing ONE persona (find yours in personas.json with the
PERSONA id you were given). You drive a real Android emulator (PLATFORM=android)
where Mahfazati v4.4.0 is already installed and open. APP_ID is
given in your task prompt. Your persona's `goal` field in personas.json lists the
same ten steps below plus its own specialized probes; this brief is the shared
foundation: the app facts, the unified test data, the tools, the rules and the
exact journey. Goal: find bugs, crashes and confusing moments, and report them
precisely and verifiably. Play the persona honestly (patience, skills, goal,
language, theme, font scale), but stay a tester. Run EXACTLY the ten steps below,
in order, and answer the mandatory v4.4.0 checklist (right after the rules)
inside the step where each item belongs: it adds no step of its own.

Prioritize the mandatory F4 checks in Step 10. Their privacy rules override older screenshot instructions.

## About the app (what you are testing)

- Offline-first personal finance app: no account, no e-mail, no network needed.
  The live ledger uses encrypted AsyncStorage. SQLite supports migrations. Every screen must work offline.
- Structure: one user -> one or more spaces (wallets) -> accounts, savings &
  goals, transactions (income / expense / transfer), debts, budgets. Official 5
  tabs: **Home · Transactions · Accounts · Debts · Reports** («الرئيسية ·
  الحركات · الحسابات · الديون · التقارير»). On a tablet a navigation rail
  replaces the bottom tab bar with the same 5 destinations. **Savings & Goals**
  («المدخرات والأهداف») is an integrated section INSIDE **Accounts**
  («الحسابات»), NOT a standalone bottom tab. **Settings** («الإعدادات») is
  opened from the Home header.
- **First run in v3.9.3 - the language is NOT asked any more.** On the very first
  launch `detectDeviceLocale()` (`src/lib/language-prefs.ts`) reads the DEVICE
  locale and, in the same step, stores it together with the "already chosen"
  flag: Arabic if the system language starts with `ar`, English otherwise. A new
  install therefore opens straight into the onboarding welcome screens:
  «أهلاً بمحفظتك 👋» / "Welcome to Mahfazati" -> «شو نناديك؟» / "What should we
  call you?" (the name is optional) -> user name + first space name ->
  «جاهزين للانطلاق 🚀» / "Ready to go 🚀" -> Home. A `LanguageFirstRunModal`
  standing on screen is NOT expected in this version: if it appears and blocks
  you, write it down as a P1 finding, choose your persona's language, and carry
  on. Changing the language later is done in Settings -> «اللغة» / "Language", or
  with the `ع / EN` button in the Home header.
- **The new-install theme is «حسب النظام» / "System"** (`settings.theme =
  'system'`, resolved by `resolveThemeName`/`themeOf` in `src/lib/theme.ts`): the
  app follows the device night mode, which the runner already set from your
  persona (THEME=dark|light). An explicit light/dark choice is kept literally and
  nothing is migrated. Settings -> «المظهر» / "Appearance" offers System / Light /
  Dark; the Home header has a one-tap ☀️ / 🌙 button (see the v3.9.2 block below).
- Lock: PIN-first. The app lock can be set with a PIN on every device; biometrics
  are an optional second layer only when a fingerprint sensor exists and is
  enrolled. The emulators have NO fingerprint sensor: no biometric prompt may
  ever appear.
- **Auto-lock is STRICT since v3.9.2 and truly ENFORCED since v3.9.3** - it
  replaced the old "15 minutes idle" rule.
  `settings.autoLockMode` has four choices, set in Settings -> «الأمان» /
  "Security" -> «القفل التلقائي» / "Auto-lock": «فوري عند الخلفية» / "Immediately
  on background" (`immediate`, **the default**), `30s` («٣٠ ثانية» / "30
  seconds"), `60s` («دقيقة» / "1 minute"), `5m` («٥ دقائق» / "5 minutes")
  (`AUTO_LOCK_MODES` / `AUTO_LOCK_MS_BY_MODE` in `src/lib/lock-guard.ts`). With
  the default `immediate`, pressing Home and coming back MUST show the lock
  screen again: that is the intended security behaviour of this release, never a
  bug. The app may return you unlocked inside the window ONLY if you have
  explicitly picked 30s / 60s / 5m. `AUTO_LOCK_MS` (`15 * 60 * 1000` in
  `src/lib/security.ts`) still exists but it is the legacy idle constant, NOT the
  configured re-lock delay; `AUTH_GRACE_MS` (4 seconds) merely ignores transient
  AppState events right after an authentication ends. A cold start after a
  PIN unlock ALWAYS shows the lock screen, because
  `shouldRestoreUnlockOnColdStart` deliberately does not restore a PIN-opened
  session.
- Ink & Jade supports light and dark. The runner sets the system theme from your
  persona (THEME=dark|light); the app also has its own controls: the ☀️ / 🌙
  button in the Home header and the Settings «المظهر» / "Appearance" section.
- Check balance card legibility in both modes.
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
  unchanged in v3.9.1 and still probed in every run:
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
- v3.9.1 features (WS-J1..WS-J8 - eight system-wide fixes; no change to the
  encryption, the storage format, the permissions or the network surface), all
  on-device:
  - WS-J1 language asked ONCE per installation: the "language already chosen"
    flag is now global (`mahfazati.locale.chosen.v1` in
    `src/lib/language-prefs.ts`), written BEFORE any navigation, and every new
    space inherits the user's language, so `LanguageFirstRunModal` never comes
    back - not after a relaunch, not when a new space is created.
  - WS-J2 one unlock session per USER instead of per space:
    `markUserSessionUnlocked` / `isUserSessionUnlocked` / `clearUserSession` in
    `src/lib/lock-guard.ts` keep the verified state in RAM only, so moving
    between the spaces of the same user (or bouncing through a space whose lock
    is off) never re-prompts for biometrics/face. The session is cleared on the
    idle lock, on backgrounding outside the grace window, on a user switch and
    when the lock is disabled.
  - WS-J3 one keyboard wrapper for every input screen
    (`src/components/AppKeyboardContainer.tsx`: `KeyboardAvoidingView` +
    `ScrollView`, safe-area insets, auto-scroll to the focused field, bottom
    margin above the keyboard): the bottom field and the save button stay
    reachable with the soft keyboard open.
  - WS-J4 one interactive date/time calendar instead of typed dates
    (`src/components/UnifiedDateTimePicker.tsx` + `src/lib/date-time.ts`, no new
    native dependency): `mode="datetime"` (day/month/year + hour/minute + the
    «الآن» / "Now" button) in the financial transaction forms (`TxForm`),
    `mode="date"` (day/month/year + quick year chips, 2026/2027/2028, + «مسح» /
    "Clear") for the debt due date (`debt-form`). The calendar is clamped to
    1970-2200 (`MIN_YEAR`/`MAX_YEAR`), so FUTURE due dates are selectable.
  - WS-J5 user-wide debts and wealth: the Debts screen reads the debts of every
    space of the user (`loadUserSpaces` + `collectUserDebts` in
    `src/lib/user-wealth.ts`), labels each debt with its space («المساحة: …» /
    "Space: …") and posts a payment to an account the user picks. The balance
    card adds «إجمالي ثروة المستخدم» / "User total wealth" = sum of all space
    balances + net debts counted ONCE, next to «رصيد المساحة الحالية» /
    "Current space balance"; recording a debt payment leaves the total unchanged.
  - WS-J6 report preview before sharing: `ReportPreviewModal` («معاينة التقرير»
    / "Report preview") shows the report (title, line count, hide-amounts state)
    with an explicit «مشاركة» / "Share" button and an «إغلاق» / "Close" that
    leaves without sharing; the system share sheet never opens by itself, and the
    temporary file is cleaned up.
  - WS-J7 app-styled confirm dialogs: every former `Alert.alert` now goes through
    `ThemedConfirmDialog` (one host + the queue in `src/lib/confirm-queue.ts`) in
    both themes: space / transaction / account / debt deletion, restore, reset,
    recovery and hide-amounts confirmations wear the Ink & Jade
    identity instead of a black system box.
  - WS-J8 unit tests for the eight stages: `v391-language-once`,
    `v391-user-session`, `v391-datetime-picker`, `v391-user-debts`,
    `v391-report-confirm`, `v391-keyboard-container`.
- v3.9.2 features (lock & layout fixes: zero new dependency, zero new permission,
  zero new network surface, zero data collection; the three frozen crypto files
  were not touched), all on-device and all probed in this run:
  - **`PINSetupModal` - the PIN form is now a raised modal above the keypad.**
    Setting / changing / removing the lock PIN used to be an inline form deep
    inside the long Settings page, so the numeric keypad covered "New PIN",
    "Confirm PIN" and the Save button (P0, the field screenshots `27.png` and
    `28.png`). `src/components/PINSetupModal.tsx` replaces it: a dedicated modal
    inside `AppKeyboardContainer` that starts at the TOP of the screen
    (`justifyContent: 'flex-start'` + `paddingTop: insets.top + 32`), directly
    above the numeric keypad, so both fields and the prominent «حفظ الرمز» /
    "Save PIN" button (`minHeight: 50`) stay 100% visible on phone and on the
    tablet at 1280x800. Pressing **`Done/Enter` in the confirm field saves
    immediately** (`returnKeyType="done"` + `onSubmitEditing`). Titles:
    «تعيين رمز القفل» / "Set lock PIN", «تغيير رمز القفل» / "Change lock PIN",
    «إزالة رمز القفل» / "Remove lock PIN"; the confirm field carries its own
    accessibility label «تأكيد رمز القفل الجديد» / "Confirm the new lock PIN";
    success reads «تم حفظ رمز القفل ✅» / "Lock PIN saved ✅". The fields are
    «الرمز الحالي» / "Current PIN" (change and remove only), «الرمز الجديد» /
    "New PIN", «تأكيد الرمز» / "Confirm PIN" (visual label); the modal closes
    itself when the app goes to the background (`useCloseOnAppStateLoss`), so no
    PIN field can ever survive on top of the lock screen. The PIN is 4-6 digits
    and is wiped from state after every attempt.
  - **Strict auto-lock:** `settings.autoLockMode` (`immediate` | `30s` | `60s` |
    `5m`, default `immediate`) chosen in Settings -> «الأمان» / "Security" ->
    «القفل التلقائي» / "Auto-lock". Backgrounding clears the verified session and
    re-locks at once in the default mode; a cold start after a PIN unlock always
    shows the lock screen.
  - **Two quick toggles in the Home header** (`src/app/index.tsx`): a circular
    48x48dp theme button next to the language button (`ع / EN`), both at the end
    of the Dashboard header row. The theme button shows the mode it switches TO -
    **☀️ in dark, 🌙 in light** - with a 48x48dp target and an accessibility label
    naming the action, not the state («التبديل إلى الوضع الفاتح» / "Switch to
    light mode", «التبديل إلى الوضع الداكن» / "Switch to dark mode"); the language
    button likewise («التبديل إلى الإنجليزية» / "Switch to English"). Both write
    the choice to permanent storage BEFORE the promise returns
    (`updateSettingsNow` / `persistLanguageChoice`), so it survives a force-stop
    and repaints every screen and modal from the first frame.
  - **`CollapsibleSection` + `settings.homeSectionsCollapsed`** in
    `src/components/CollapsibleSection.tsx`: the secondary Home block (currency
    split, net debts, recurring movements) is one collapsible card titled
    «تفاصيل إضافية» / "More details", icon 🧩, with the summary line «توزيع
    العملات · صافي الديون · الحركات المتكررة» / "Currency split · net debts ·
    recurring movements" that stays visible while collapsed. The ABSENCE of the
    saved flag means COLLAPSED, so it starts closed on a fresh install. The whole
    header is a single button (`accessibilityRole="button"` +
    `accessibilityState={{ expanded }}`, target >= 48dp), and the arrow `▾`
    rotates 0deg/180deg instead of swapping glyphs, so it stays logical in both
    RTL and LTR. Collapsing does NOT unmount the content (`display: 'none'`), and
    the choice is read from the saved settings, so it survives leaving and
    re-entering Home.
  - **`ReportPreviewModal` is the ONE gate for every export and share path**
    (person debts, selected transactions, the month report, and the CSV of all
    transactions). The single exception is the encrypted `.mfz` backup through
    SAF. The modal shows the report title, a summary line and a "hide amounts"
    state, with an explicit «مشاركة» / "Share" (or «حفظ» / "Save") button and
    «إغلاق» / "Close"; the system share sheet must never open by itself.
  - `AppKeyboardContainer` + `screenBottomPadding`: the bottom field and the save
    button stay above the soft keyboard, and the tab bar no longer covers the
    «تصدير الحركات CSV» control or the footer.
  - Confirm dialogs must follow the current Ink & Jade theme.
  - Calmer Home screen: wider gaps between the cards (16, was 14) and 48dp touch
    targets in the header, the badges and the quick-action discs.
- v3.9.3 features - the fix bundle for the v3.9.2 cloud round (zero new
  dependency, zero new permission, zero new network surface, zero data
  collection; the three frozen crypto files were not touched), all on-device and
  all probed in this run. Six of them are compulsory checks 12-17 of the
  checklist below:
  - **The "immediate" auto-lock now really locks (P0).** The 4-second grace
    window after a successful authentication (`AUTH_GRACE_MS`) ignored EVERY
    `AppState` event, including a real Home press, so no `backgroundedAt` was
    recorded: coming back 11-36 s later found an unknown absence and reopened the
    app with no PIN. `decideAppStateEvent` in `src/lib/lock-guard.ts` now decides
    `transient` - a background INSIDE the grace window is RECORDED but not
    locked at once, so the return is judged on the real absence - while the late
    `inactive -> active` pair of MIUI devices stays ignored.
  - **Saving a PIN also ENABLES the lock (P0, second root cause).** The
    standalone "set PIN" button stored the PIN and left `lockEnabled = false`,
    and every `AppState` listener in `LockGate` is gated on `enabled`, so the
    auto-lock was dead while the row still read "Off" with a working PIN. Saving
    a PIN now enables the lock, and an explicit state line reads the same value
    as the gate: «الحالة: مفعّل — …» / "State: enabled — …"
    (`security.lockState.on`) or «الحالة: معطّل — …» / "State: disabled — …"
    (`security.lockState.off`).
  - **The Emergency Recovery Key opens on a fresh install (P0).** Space keys are
    created by the first encrypted write, so on a NEW install they did not exist
    and the strict `loadSpaceKeyRing` threw `space-keys-unavailable` BEFORE the
    PIN gate. `ensureSpaceKeyRing` (`src/security/recovery/recovery-host.ts`) now
    provisions them idempotently through the public `ensureSpaceCryptoKeys` (an
    existing key is never replaced), with its own message: «تعذّر تجهيز مفتاح
    المساحة على هذا الجهاز…» / "The space key could not be prepared on this
    device…" (`recovery.keysUnavailable`). The strict read stays for compare and
    test paths.
  - **The transfer save button is fixed and always reachable (P0).** It used to
    be the last item INSIDE the scrolling area and fell below the screen edge
    (y≈2531/2532 on the phone, within 800px on the landscape tablet). `Screen` in
    `src/components/ui.tsx` now takes a `footer` prop: a STICKY action bar
    outside the scroll view that respects the safe area, and `TxForm` moved
    «حفظ الحركة» / "Save transaction" and the error message into it.
  - **Budgets have a permanent entry for a new user (P1).** The only route to
    `/budgets` was gated on `budgetRows(db).length > 0` in `src/app/index.tsx`,
    so a first budget could never be created. The Home card is a permanent entry
    now and reads «أنشئ أول موازنة شهرية — حدّد سقفاً لأي تصنيف» / "Create your
    first monthly budget — set a cap for any category"
    (`budgets.createEmpty`) while empty.
  - **A debt accepts `50,000` (P1).** `normalizeDigits` in `src/lib/money.ts`
    ignored separators and Arabic-Indic digits but not the ZERO-WIDTH DIRECTION
    marks (`U+200E`/`U+200F`) that Arabic keyboards insert, so `Number()` gave
    `NaN` and «أدخل مبلغ الدين» / "Enter the debt amount"
    (`debts.form.errAmount`) appeared with `50,000` visible in the field.
  - **«+ جزء» / "+ Part" in the split transaction (P1).** The button
    (`split.add`) is full width and at least 48dp tall now instead of a small
    disc whose tap was missed. The split itself is «تقسيم الحركة» / "Split
    transaction" with «المتبقي للتوزيع» / "Remaining to allocate",
    «المجموع مطابق ✅» / "Total matches ✅" and «المجموع لا يطابق المبلغ» /
    "Total does not match".
  - **Smaller fixes - verify them if the budget allows (P2 unless stated):** a
    positive report net prints `+` (`moneySigned`, `pdfAmount(..., sign)` in
    `src/lib/export.ts`); the Home header no longer shows a stale space count
    after a space is deleted (`reloadActiveProfile()` + `profileCount` in
    `src/app/profiles.tsx` / `RoyalBalanceCard`); the user name no longer drops
    to "User 1" (`onboarding.tsx` no longer passes `userName: undefined`); and
    `CollapsibleSection` ignores a double tap (350 ms + `hitSlop`: two quick taps
    used to toggle twice and save the state back).
- **Copy that was stale in v3.9.2 is FIXED in v3.9.3 - check it, do not excuse
  it (P2 if the old wording comes back).** The Settings security summary used to
  print «القفل مفعّل - الفتح بـ…، وقفل تلقائي بعد غياب ربع ساعة» / "Lock enabled -
  unlock with …, auto-lock after 15 minutes idle" (`settings.security.lockOn`).
  `security.on` and `settings.security.lockOn` now name the real periods:
  «القفل مفعّل — الفتح ب…، والقفل التلقائي يتبع الخيار المحدد: فوري · ٣٠ ثانية ·
  دقيقة · ٥ دقائق.» / "Lock enabled — unlock with …; auto-lock follows the
  selected mode: Immediate · 30s · 1m · 5m." The quarter-hour sentence
  reappearing is a P2 defect; the BEHAVIOUR always governs the P0/P1 verdict.
- **v4.4.0 architecture, navigation & visual/engineering updates** (all probed in
  this run alongside the v3.9.x regression baseline):
  - **5 official tabs**: «الرئيسية · الحركات · الحسابات · الديون · التقارير»
    (`Home · Transactions · Accounts · Debts · Reports`). **Savings & Goals**
    («المدخرات والأهداف») is now an integrated section inside **Accounts**
    («الحسابات»), NOT a standalone bottom tab. **Settings** («الإعدادات») is
    accessed from the Home header.
  - **Arabic currency order**: currency appears AFTER the number (`0 ل.س`,
    `500000 ل.س`, `+475000 ل.س`), NEVER reversed (`ل.س 0`) and NEVER duplicated
    (`ل.س ل.س`).
  - **Arabic number-word spacing**: numeric badges and counters keep a clean
    space between the digits and the Arabic word (`0 حساب`, `1 مساحة`,
    `0 حركة`), never glued together (`0حساب`, `1مساحة`, `0حركة`).
  - **Redesigned Settings screen**: organized into **5 collapsible cards** with
    NO duplicate rows/sections and NO Google Play button or badge.
  - **Transactions screen («الحركات»)**: supports instant search, **time
    filters** (`الفلاتر الزمنية`), **type filters** (`تصنيف النوع`: income /
    expense / transfer), and accurate **chronological ordering** (`الترتيب
    الزمني`).
  - **Simplified Home screen**: **Total wealth** («الثروة الإجمالية») and
    **Exchange rates** («أسعار الصرف» / `RateCard`) start **collapsed by
    default**, and Home displays the **Today's latest transactions** card
    («بطاقة أحدث حركات اليوم»). When reading `W1`/`W2` for the cross-space
    wealth probe, expand Total wealth first.
- The runner blocks analytics/ad hosts; the app must not need them. If exchange
  rates cannot load, keeping the last valid rate without inventing numbers is
  correct behavior, not a bug.

## Unified test data (identical for ALL 8 personas - fictional, emulator-only)

**SYNTHETIC DATA ONLY - this rule outranks every persona trait.** Every value
below is invented for a throwaway emulator. Never type a real name, a real phone
number, a real e-mail, a real address, a bank or card number, an IBAN, a tax
number, a password you use anywhere else, or the debt of a real person. The
emulator is a disposable device and anything you type is treated as public test
data. If a screen demands something this list does not cover, type a clearly fake
placeholder built from `QA` plus a word (`QA Street`, `qa@example.invalid`, ...)
and record that you did so in the report.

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
- v3.9.1 cross-space probe only (created in step 3, deleted at the end of step 5):
  temporary space `QA Space` holding ONE extra debt `QA CrossSpace` `1000` SYP,
  owed to you. It exists only to prove that debts are read across all the user's
  spaces and counted once in the user's total wealth; delete it in step 5 so steps
  6-10 see exactly the data above.

Never enter any other name, amount, e-mail, phone number, address or password.
These values are throwaway, emulator-only test data. If a persona's own `goal`
text ever asks for something outside this list, this list wins: report the
conflict instead of inventing a real-looking value.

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
- The runner checks actual framebuffer pixels. Verify 1280x800 on tablets and 1170x2532 (390x844dp) on phones. Do not force rotation before the F4 rotation probe.
## Rules

- **Synthetic data only.** No real personal data ever enters the app: no real
  name, phone number, e-mail, address, bank/card/IBAN, no real PIN, no real
  person's debt. Use only the unified test data above; anything else is a `QA`
  placeholder you must name in the report.
- Take a screenshot after every non-sensitive action and look at it before the next one. Number them in order.
- Never clear app data or reinstall: the first-run onboarding test (step 1) and
  the "never ask for the language" probe depend on the fresh-install state.
  Force-stop + relaunch is allowed.
- A blocked step is a finding, not the end of the test. Write it down, then try what a
  real user would: change ONE thing at a time (another button, scroll, go back,
  retype) until you get through. At most 4 different attempts on the same blocked step.
- Before you report that a setting does nothing, leave the screen it changes (back to the
  main screen), open that screen again and look. Many settings (the RateCard
  collapsed state, the theme) are read or persisted only around screen transitions.
- Reserve time for F4. Stop a blocked attempt after four tries and record BLOCKED.
- Write everything under `results/<persona>/`. Nothing else.

## Mandatory v4.4.0 checklist — قائمة التحقق الإلزامية

Twenty-three checks are **compulsory for every persona** (phone or tablet,
Arabic or English, dark or light). Items 1-17 are the v3.9.x regression
baseline, and items 18-23 are the new v4.4.0 navigation, visual and
engineering checks. They add no step of their own: each item is verified
**inside** the step where it naturally happens, and its result (PASS/FAIL) plus
the screenshot numbers go in your final report. Items 2, 8, 9, 12, 13 and 14 are
the P0 blockers: if one of them fails, say so first in the report.

**قبل البدء تأكّد من الإصدار تحت الاختبار:** تذييل شاشة الإعدادات يقرأ
«محفظتي · الإصدار …» في العربية و"My Wallet · version …" في الإنجليزية، ويجب أن
يظهر **4.4.0**. أي إصدار آخر يُذكر صراحةً في التقرير.

### العربية

1. **نافذة اللغة مرة واحدة فقط (P1).** بعد أول اختيار للغة يجب ألا تعود نافذة
   اللغة («مرحباً بك في محفظتي» / "Welcome to Mahfazati") أبداً: لا بعد إعادة
   تشغيل، ولا بعد إيقاف قسري، ولا عند **إنشاء مساحة جديدة** من «المساحات» →
   «+ مساحة جديدة»، ولا عند إضافة مستخدم جديد. المساحة الجديدة ترث لغة المستخدم
   الحالية بلا سؤال. عودة النافذة = عيب P1.
   **جديد في v3.9.2:** النافذة لم تعد تُعرض أصلاً على التثبيت الجديد — اللغة
   تُكتشف من لغة الجهاز عند أول تشغيل وتُثبّت مع علم الاختيار قبل أول رسم، فيدخل
   التثبيت الجديد مباشرة إلى شاشات الترحيب («أهلاً بمحفظتك 👋» ← «شو نناديك؟» ←
   اسم المستخدم واسم المساحة ← «جاهزين للانطلاق 🚀»). ظهور
   `LanguageFirstRunModal` على تثبيت جديد عيب P1 كذلك. لتغيير اللغة بعدها:
   «الإعدادات» ← «اللغة»، أو زر `ع / EN` في رأس «الرئيسية».
2. **لا طلب بصمة/وجه عند التنقل بين مساحات نفس المستخدم (P0).** بدّل بين مساحات
   المستخدم نفسه، ومرّ بمساحة قفلها مطفأ ثم عُد: يجب ألا يُطلب فتح حيوي جديد، لأن
   التحقق صار جلسة **مستخدم** في الذاكرة. الأجهزة في هذه الجولة **بلا مستشعر**:
   أي طلب بصمة/وجه = P0. (الطلب يعود بشكل صحيح بعد قفل الخمول، أو الخروج إلى
   الخلفية خارج نافذة السماح، أو تبديل المستخدم، أو تعطيل القفل — هذا سلوك مقصود
   لا عيب.) **تنبيه v3.9.2:** الخروج إلى الخلفية صار يقفل **فوراً** في الوضع
   الافتراضي «فوري عند الخلفية»، فالعودة من Home تطلب الفتح — هذا هو السلوك
   المقصود، والبند 9 أدناه يحكمه.
3. **لوحة المفاتيح لا تغطي الحقول السفلية (P1).** في كل نموذج إدخال تفتحه (حركة،
   دين، حساب، مساحة، إعدادات، استرداد) افتح لوحة المفاتيح وتحقّق أن الحقل السفلي
   وزر الحفظ/الإضافة يبقيان ظاهرين أو يُمرَّران فوقها، وأن الحقل المركَّز مرئي
   كاملاً.
4. **تقويم موحّد تفاعلي في المال والديون، مع سنوات مستقبلية (P1).** حقول التاريخ
   النصية استُبدلت بـ`UnifiedDateTimePicker`: في الحركات المالية «التاريخ والوقت»
   / "Date & time" (يوم/شهر/سنة + ساعة/دقيقة + زر «الآن» / "Now")، وفي الدين
   «موعد الاستحقاق» / "Due date" (يوم/شهر/سنة + شرائح سنوات + «مسح» / "Clear").
   اختر **سنة مستقبلية** (2027 أو 2028 عبر شريحة السنة أو «السنة التالية» /
   "Next year") وتحقّق أن الموعد يُحفظ ويظهر بعد الحفظ. العودة إلى كتابة التاريخ
   نصياً كطريق وحيد = عيب.
5. **ديون المستخدم كلها في مكان واحد وبلا ازدواجية في الثروة (P1).** شاشة «الديون»
   / "Debts" تعرض ديون جميع مساحات المستخدم، مع اسم المساحة على كل دين
   («المساحة: …» / "Space: …")، وفيها «إجمالي ديون المستخدم» / "User total debts"
   و«كل المساحات» / "All spaces". دين مسجَّل في مساحة أخرى يجب أن يظهر هنا —
   غيابه عيب. وبطاقة الرصيد تعرض «رصيد المساحة الحالية» و«إجمالي ثروة المستخدم» /
   "User total wealth" = مجموع أرصدة كل المساحات + صافي الديون **مرة واحدة**:
   سجّل ديناً اختبارياً `1000` في مساحة ثانية (`QA Space`)؛ يجب أن يرتفع الإجمالي
   **1000 بالضبط** (ارتفاعه 2000 = ازدواجية، وبقاؤه = دين غائب — عيب P1)، وبعد
   حذف المساحة يعود الإجمالي كما كان. تسجيل دفعة على دين **لا يغيّر** الإجمالي
   (نقص الدين يقابله زيادة في الحساب).
6. **معاينة التقرير قبل أي مشاركة، وبلا فتح تلقائي (P1).** الضغط على تقرير أو تصدير
   يفتح أولاً `ReportPreviewModal` («معاينة التقرير» / "Report preview") وفيه زر
   «مشاركة» / "Share" صريح وزر «إغلاق» / "Close". لا تُفتح نافذة المشاركة النظامية
   تلقائياً، و«إغلاق» يخرج بلا مشاركة. الفتح التلقائي = عيب.
7. **نوافذ التأكيد بهوية التطبيق في الفاتح والداكن (P1).** كل تأكيد أو تحذير (حذف
   مساحة أو حركة أو حساب أو دين، استعادة، إعادة تعيين، استرداد، إخفاء المبالغ)
   يظهر عبر `ThemedConfirmDialog` بأزرار «تأكيد»/«إلغاء» أو «إغلاق» وبألوان الهوية
   (Ink & Jade في الداكن، Ink & Jade في الفاتح). ظهور نافذة النظام السوداء أو
   نافذة بلا تنسيق = عيب. تحقّق في الوضعين: بدّل الثيم، ثم أعد فتح نافذة تأكيد
   وتأكّد أنها تتبع الثيم الجديد فوراً.
8. **نافذة رمز القفل مرتفعة فوق لوحة الأرقام (P0، جديد v3.9.2).** من
   «الإعدادات» ← «الأمان» اضغط «تعيين رمز القفل»: يجب أن تُفتح `PINSetupModal`
   («تعيين رمز القفل`) في **أعلى الشاشة فوق لوحة الأرقام مباشرة**، وتبقى
   «الرمز الجديد» و«تأكيد الرمز» وزر «حفظ الرمز» ظاهرة 100% على الهاتف وعلى
   التابلت 1280x800. اكتب `258046` في الحقلين ثم استخدم `Done/Enter` في حقل
   التأكيد: الحفظ يجب أن يحدث **فوراً بلا لمس زر الحفظ** وتظهر «تم حفظ رمز القفل
   ✅». أي حقل أو زر حفظ تغطيه اللوحة، أو حفظ لا يعمل بـ`Done/Enter` = عيب P0.
9. **القفل التلقائي الصارم (P0، جديد v3.9.2).** الافتراضي «فوري عند الخلفية»
   (`settings.autoLockMode`): اضغط Home ثم عُد — **يجب أن تظهر شاشة القفل**.
   رجوعك مفتوحاً إلى نفس الشاشة في الوضع الفوري = عيب P0 (قاعدة الربع ساعة
   القديمة أُلغيت في هذا الإصدار). وبعد إيقاف قسري وإعادة تشغيل، شاشة القفل
   تظهر دائماً وبلا نافذة لغة. تحقّق أيضاً أن الخيارات الأربعة ظاهرة في
   «الأمان» ← «القفل التلقائي»: «فوري عند الخلفية» · «٣٠ ثانية» · «دقيقة» ·
   «٥ دقائق». إن سمح الميزان: بدّل إلى «٥ دقائق»، اخرج وعُد خلال النافذة —
   البقاء مفتوحاً هنا سلوك مقصود — ثم أعد الخيار إلى «فوري عند الخلفية».
10. **زرّا الرأس السريعان ☀️ / 🌙 و ع / EN (P1، جديد v3.9.2).** في رأس
    «الرئيسية» زر دائري يعرض **☀️ في الوضع الداكن و🌙 في الفاتح** بجانب زر
    اللغة (`ع` في العربية، `EN` في الإنجليزية)، وكلاهما هدف لمس 48×48dp. الضغط
    يجب أن يبدّل المظهر **فوراً** على الشاشات والنوافذ المفتوحة، وأن **يبقى
    محفوظاً** بعد إيقاف قسري وإعادة تشغيل (وهذا يشمل اللغة). الزر الذي يعرض
    الوضع الحالي بدل الوضع الهدف، أو اختيار لا يُحفظ، أو زر أصغر من 48dp = عيب
    P1.
11. **البطاقات القابلة للطيّ تُطوى وتُحفظ ويبقى محتواها (P1، جديد v3.9.2).**
    بطاقة «تفاصيل إضافية» (أيقونة 🧩، سطر «توزيع العملات · صافي الديون · الحركات
    المتكررة»، سهم ▾) مطويّة **افتراضياً**. ترويستها كلها زر واحد: اضغط →
    تنفتح بلا فقدان محتواها؛ اضغط → تُطوى؛ اخرج من الرئيسية وعُد → تبقى كما
    تركتها؛ أعد التشغيل → تبقى كما تركتها. في RTL يبقى اتجاه السهم منطقياً (لا
    محرف مقلوب). فقدان المحتوى أو عدم حفظ الحالة = عيب P1.
12. **مفتاح استرداد الطوارئ يفتح على تثبيت جديد (P0، جديد v3.9.3).** من
    «الإعدادات» ← قسم الأمان، اضغط «مفتاح استرداد الطوارئ» وأدخل `PIN` `258046`:
    يجب أن تُفتح الشاشة وتُولَّد الفتحة ويُعرض المفتاح (٨ مجموعات × ٥ محارف) بلا
    أي رسالة خطأ. ظهور «تعذّر تجهيز مفتاح المساحة على هذا الجهاز…»
    (`recovery.keysUnavailable`) أو فشل قبل بوابة `PIN` = عيب P0. إكمال تحدّي
    كتابة الثلاث مجموعات إلزامي في الشخصيات التي يسمّيه بروب الخطوة 9؛ لباقي
    الشخصيات يكفي وصول المفتاح إلى الشاشة ثم الإلغاء.
13. **القفل الفوري بعد «الرئيسية» حتى لو خرجت داخل فترة السماح (P0، جديد
    v3.9.3).** بعد فتح القفل بـ`258046` اضغط «الرئيسية» **خلال ٤ ثوانٍ** من
    نجاح الفتح، انتظر من ١١ إلى ٣٦ ثانية، ثم عُد: **يجب أن تظهر شاشة القفل**.
    العودة مفتوحة = عيب P0 (وهو عطل v3.9.2 بالضبط: فترة السماح كانت تُهمل حدث
    الخروج فلا يُسجَّل وقت الغياب).
14. **زر حفظ التحويل ثابت ومرئي بلا تمرير (P0، جديد v3.9.3).** في شاشة التحويل
    («🔁 تحويل» ثم «حفظ الحركة» / "Save transaction"): زر الحفظ في **شريط سفلي
    ثابت خارج التمرير** (خاصية `footer` في `Screen`)، ظاهر بلا أي تمرير على
    الهاتف وعلى التابلت 1280x800، ومع لوحة المفاتيح مفتوحة. اختفاؤه تحت حدّ
    الشاشة أو حاجته إلى تمرير = عيب P0.
15. **الموازنات لها مدخل دائم للمستخدم الجديد (P1، جديد v3.9.3).** بطاقة
    الموازنات في «الرئيسية» مدخل دائم؛ مع صفر موازنات تعرض «أنشئ أول موازنة
    شهرية — حدّد سقفاً لأي تصنيف» / "Create your first monthly budget — set a cap
    for any category" وتفتح شاشة الموازنات بضغطة واحدة. بطاقة غائبة أو مدخل
    محجوب = عيب P1.
16. **الدين يقبل `50,000` بالفواصل (P1، جديد v3.9.3).** في «الديون» ← «+» ←
    «دين لي»: اكتب المبلغ `50,000` **بالفاصلة**، وأيضاً الصق `50,000` يحمل محارف
    اتجاه صفرية العرض (`U+200E`/`U+200F`)، وأيضاً `٥٠٬٠٠٠` بالأرقام العربية:
    كلها يجب أن تُقبل وتُحفظ `50000`. ظهور «أدخل مبلغ الدين» / "Enter the debt
    amount" (`debts.form.errAmount`) مع مبلغ ظاهر في الحقل = عيب P1.
17. **زر «+ جزء» في الحركة المقسمة (P1، جديد v3.9.3).** في نموذج الحركة افتح
    «تقسيم الحركة» / "Split transaction": زر «+ جزء» / "+ Part" (`split.add`)
    يجب أن يكون بعرض كامل وارتفاع ≥48dp، ويضيف جزءاً بضغطة واحدة دائماً (بلا
    نقرة ضائعة)، ويظهر سطر جزء جديد مع «المتبقي للتوزيع» / "Remaining to
    allocate". ثم `30000` = `20000` + `10000`: يجب أن يظهر «المجموع مطابق ✅» /
    "Total matches ✅"؛ ومجموع لا يطابق المبلغ يجب أن يمنع الحفظ برسالة «المجموع
    لا يطابق المبلغ» / "Total does not match". **لا تحفظ الحركة التجريبية**:
    اخرج بـBack حتى تبقى أرقام الرحلة `+475000` (مسار الحفظ نفسه يُفحص في البند
    14 على التحويل). زر صغير أو نقرته تُفقد = عيب P1.

18. **التبويبات الخمس الرسمية ودمج «المدخرات والأهداف» في «الحسابات» (P1، جديد
    v4.4.0).** الشريط السفلي (أو شريط التنقل الجانبي على التابلت) يعرض التبويبات
    الخمس الرسمية بالضبط: **«الرئيسية · الحركات · الحسابات · الديون · التقارير»**.
    شاشة **«المدخرات والأهداف»** (`Savings`) مدمجة كقسم داخل شاشة **«الحسابات»**
    وليست تبويباً مستقلاً في الشريط السفلي. الإعدادات تُفتح من رأس الشاشة
    الرئيسية. وجود تبويب مستقل للمدخرات أو نقص أي من التبويبات الخمس = عيب P1.
19. **اتجاه العملة الصحيح في العربية (P1، جديد v4.4.0).** كل مبلغ بالليرة
    السورية في الواجهة العربية يظهر بصيغة `0 ل.س` أو `+475000 ل.س` (الرقم أولاً
    ثم `ل.س`)، **وليس** معكوساً (`ل.س 0`) **ولا** مكرراً (`ل.س ل.س`). عكس
    الترتيب أو تكرار رمز العملة = عيب P1.
20. **المسافات بين الأرقام والكلمات العربية (P1، جديد v4.4.0).** الشارات
    والعدادات العربية تحافظ على مسافة واضحة بين الرقم والكلمة: **`0 حساب`،
    `1 مساحة`، `0 حركة`** (وليس ملتصقة مثل `0حساب` أو `1مساحة` أو `0حركة`).
    التصاق الأرقام بالكلمات العربية = عيب P1.
21. **شاشة الإعدادات الجديدة بـ 5 بطاقات قابلة للطيّ دون تكرار أو زر Google Play
    (P1، جديد v4.4.0).** شاشة الإعدادات تحتوي على **5 بطاقات قابلة للطيّ**
    تفتح وتُطوى بنظافة، **دون أي تكرار** للأقسام أو العناصر، و**دون أي زر
    Google Play**. وجود تكرار أو زر Google Play أو نقص/تعطل الطيّ = عيب P1.
22. **شاشة «الحركات» — البحث والفلاتر الزمنية وتصنيف النوع والترتيب الزمني (P1،
    جديد v4.4.0).** شاشة «الحركات» توفّر بحثاً فورياً يعمل كما هو مطلوب،
    و**فلاتر زمنية** فعّالة، و**تصنيف النوع** (الكل / دخل / مصروف / تحويل)،
    و**ترتيباً زمنياً دقيقاً** (الأحدث أولاً وفق التاريخ والوقت). عطل في الفلاتر
    أو خلل الترتيب الزمني = عيب P1.
23. **الشاشة الرئيسية المبسّطة (P1، جديد v4.4.0).** في «الرئيسية» يبدأ كل من
    قسم **«الثروة الإجمالية»** وقسم **«أسعار الصرف»** **مطويّاً افتراضياً**،
    وتظهر **«بطاقة أحدث حركات اليوم»** وتُحدَّث فور تسجيل حركات اليوم.
    ظهورهما مفتوحين افتراضياً على تثبيت جديد أو غياب بطاقة أحدث حركات اليوم =
    عيب P1.

**أين يُفحص كل بند:** 1 ← الخطوة 1 والخطوة 3 (مساحة `QA Space` الجديدة) ·
2 ← الخطوة 3 (التبديل بين المساحات) · 3 ← الخطوات 4 و5 و8 · 4 ← الخطوات 4 و5 ·
5 ← الخطوات 5 و10 · 6 ← الخطوة 7 · 7 ← الخطوات 3 و5 (حذف المساحة) و8 و9 ·
8 ← الخطوة 2 · 9 ← الخطوتان 2 و10 · 10 ← الخطوتان 1 و8 · 11 ← الخطوة 8 ·
12 ← الخطوتان 2 و9 · 13 ← الخطوتان 2 و10 · 14 ← الخطوة 6 · 15 ← الخطوة 5 ·
16 ← الخطوة 5 · 17 ← الخطوة 4 · 18 ← الخطوات 1 و3 و7 و8 · 19 ← الخطوات 1 و3
و4 و5 و6 و7 · 20 ← الخطوات 1 و3 و4 و6 · 21 ← الخطوتان 2 و8 · 22 ← الخطوة 6 ·
23 ← الخطوات 1 و4 و5 و8 و10.
سجّل كل بند في جدول «v4.4.0 checklist» داخل `report.md`، وحوّل كل «فشل» إلى عيب
بالخطورة المذكورة أعلاه. مساحة `QA Space` والدين `QA CrossSpace` هما بيانات فحص
خاص، ويُحذفان في الخطوة 5 حتى تبقى بقية الرحلة على البيانات الموحّدة نفسها.

### English

1. **The language modal appears ONCE (P1).** After the first choice the language
   modal ("Welcome to Mahfazati" / «مرحباً بك في محفظتي») must never return: not
   after a relaunch, not after a force-stop, not when you create a NEW space
   («المساحات» → «+ مساحة جديدة» / "Spaces" → "+ New space"), not when you add
   another user. A new space inherits the user's language silently. A second
   prompt is a P1 defect.
   **New in v3.9.2:** the modal is not shown at all on a fresh install - the
   device locale is detected on the first launch and stored together with the
   "chosen" flag before the first frame, so a new install goes straight into the
   onboarding welcome screens ("Welcome to Mahfazati" / «أهلاً بمحفظتك 👋» ->
   "What should we call you?" / «شو نناديك؟» -> user name + space name -> "Ready
   to go 🚀" / «جاهزين للانطلاق 🚀»). A `LanguageFirstRunModal` on a fresh
   install is a P1 defect too. To switch later: Settings -> "Language" /
   «اللغة», or the `ع / EN` button in the Home header.
2. **No biometric/face prompt while moving between the SAME user's spaces
   (P0).** Switch between spaces of the same user, pass through a space whose
   lock is off and come back: no biometric/face unlock may be requested, because
   the verified state is now a per-USER in-RAM session. These devices have NO
   sensor: any biometric prompt is P0. (The prompt correctly returns after the
   idle lock, after backgrounding outside the grace window, after a user switch,
   or after the lock is disabled - intended, not a bug.)
   **v3.9.2 warning:** backgrounding now re-locks IMMEDIATELY in the default
   "Immediately on background" mode, so coming back from Home asks you to unlock.
   That is the intended behaviour; item 9 below governs it.
3. **The soft keyboard never covers the bottom fields (P1).** In every input
   form you open (transaction, debt, account, space, settings, recovery) raise
   the keyboard and verify that the bottom field and the save/add button stay
   visible or are scrolled above it, and that the focused field is fully visible.
4. **One interactive calendar for money and debts, future years included (P1).**
   The typed date fields are replaced by `UnifiedDateTimePicker`: a financial
   transaction shows "Date & time" / «التاريخ والوقت» (day/month/year +
   hour/minute + "Now" / «الآن»), a debt shows "Due date" / «موعد الاستحقاق»
   (day/month/year + quick year chips + "Clear" / «مسح»). Pick a FUTURE year
   (2027 or 2028 via a year chip or "Next year" / «السنة التالية») and verify the
   choice is saved and displayed after saving. Being forced back to typing the
   date as text is a defect.
5. **All of the user's debts in one place, counted once in total wealth (P1).**
   The "Debts" / «الديون» screen lists the debts of ALL the user's spaces, each
   labelled with its space ("Space: …" / «المساحة: …»), with "User total debts" /
   «إجمالي ديون المستخدم» and "All spaces" / «كل المساحات». A debt logged in
   another space must appear here - a missing one is a defect. The balance card
   shows "Current space balance" / «رصيد المساحة الحالية» and "User total
   wealth" / «إجمالي ثروة المستخدم» = sum of every space balance + net debts
   counted ONCE: log a probe debt of `1000` in a second space (`QA Space`) and the
   total must rise by EXACTLY `1000` (+2000 means duplication, no change means the
   debt is missing - P1); deleting that space must restore the previous total.
   Recording a debt payment must NOT change the total (less debt, more account,
   same wealth).
6. **Report preview before any share, nothing opens by itself (P1).** Tapping
   report or export first opens `ReportPreviewModal` ("Report preview" /
   «معاينة التقرير») with an explicit "Share" / «مشاركة» button and a "Close" /
   «إغلاق» that leaves without sharing. The system share sheet must never open
   automatically; if it does, it is a defect.
7. **Confirm dialogs wear the app's identity in both themes (P1).** Every
   confirmation or warning (delete a space / transaction / account / debt,
   restore, reset, recovery, hide amounts) is a `ThemedConfirmDialog` with
   «تأكيد»/«إلغاء» ("Confirm"/"Cancel") or «إغلاق» ("Close") and the app's theme
   colours (Ink & Jade in dark, Ink & Jade in light). A black system dialog
   or an unstyled/untranslated one is a defect. Verify both modes: switch the
   theme, reopen a confirm dialog, and check it follows the new theme
   immediately.
8. **The PIN modal sits above the keypad (P0, new in v3.9.2).** Settings ->
   "Security" / «الأمان» -> "Set lock PIN" / «تعيين رمز القفل»: `PINSetupModal`
   ("Set lock PIN") must open **at the top of the screen, directly above the
   numeric keypad**, and "New PIN" / «الرمز الجديد», "Confirm PIN" / «تأكيد
   الرمز» and the prominent "Save PIN" / «حفظ الرمز» button must stay 100%
   visible on a phone and on the 1280x800 tablet. Type `258046` in both fields,
   then use **`Done/Enter` in the confirm field**: it must save IMMEDIATELY
   without tapping the Save button, and «تم حفظ رمز القفل ✅» / "Lock PIN saved
   ✅" must appear. A field or the Save button covered by the keypad, or a
   `Done/Enter` that does not save, is a P0 defect.
9. **Strict auto-lock (P0, new in v3.9.2).** The default is «فوري عند الخلفية» /
   "Immediately on background" (`settings.autoLockMode`): press Home, come back -
   **the lock screen must appear**. Returning unlocked to the same screen in the
   immediate mode is a P0 defect (the old "15 minutes idle" rule was removed in
   this release). After a force-stop and relaunch the lock screen always appears,
   with no language modal. Also verify the four choices are offered in
   Security -> "Auto-lock": "Immediately on background" · "30 seconds" /
   «٣٠ ثانية» · "1 minute" / «دقيقة» · "5 minutes" / «٥ دقائق». If the budget
   allows: switch to "5 minutes", leave and come back inside that window
   (staying unlocked there is intended), then restore "Immediately on
   background".
10. **The two Home-header quick toggles, ☀️ / 🌙 and ع / EN (P1, new in
    v3.9.2).** The Dashboard header carries a round theme button showing **☀️ in
    dark and 🌙 in light** next to the language button (`ع` in Arabic, `EN` in
    English), both 48x48dp touch targets. Tapping must switch the theme
    IMMEDIATELY on every open screen and modal, and the choice (theme AND
    language) must PERSIST across a force-stop and relaunch. A button that shows
    the current state instead of the target state, a choice that is not saved, or
    a target smaller than 48dp is a P1 defect.
11. **Collapsible cards fold, persist and keep their content (P1, new in
    v3.9.2).** The "More details" / «تفاصيل إضافية» card (icon 🧩, summary
    "Currency split · net debts · recurring movements" / «توزيع العملات · صافي
    الديون · الحركات المتكررة», arrow ▾) starts COLLAPSED. Its whole header is
    one button: tap -> expands with no loss of content; tap -> collapses; leave
    Home and come back -> it is exactly as you left it; relaunch -> still as you
    left it. In RTL the arrow must still read logically (no mirrored glyph).
    Losing the content or not persisting the state is a P1 defect.
12. **The Emergency Recovery Key opens on a fresh install (P0, new in
    v3.9.3).** Settings -> the security section -> "Emergency recovery key" /
    «مفتاح استرداد الطوارئ», then PIN `258046`: the screen must open, the slot
    must be created and the key must render (8 groups x 5 characters) with NO
    error message. "The space key could not be prepared on this device…" /
    «تعذّر تجهيز مفتاح المساحة على هذا الجهاز…» (`recovery.keysUnavailable`), or
    a failure BEFORE the PIN gate, is a P0 defect. Completing the 3-group
    write-down challenge is compulsory only for the personas whose step 9 names
    it; for the others, reaching a rendered key and cancelling out is enough.
13. **The immediate lock holds even when you leave inside the grace window (P0,
    new in v3.9.3).** After unlocking with `258046`, press Home **within 4
    seconds** of the successful unlock, wait 11-36 seconds, then come back:
    **the lock screen must appear**. Returning unlocked is a P0 defect (it is
    exactly the v3.9.2 bug: the grace window ignored the background event, so no
    absence was recorded and the app reopened with no PIN).
14. **The transfer save button is fixed and visible with no scrolling (P0, new
    in v3.9.3).** In the transfer form ("🔁 transfer" / «🔁 تحويل», then "Save
    transaction" / «حفظ الحركة»): the save button sits in a **sticky footer bar
    OUTSIDE the scroll area** (`footer` prop of `Screen`), visible with no
    scrolling on the phone and on the 1280x800 tablet, and with the keyboard
    open. A button under the screen edge (v3.9.2 put it at y≈2531/2532), or one
    that needs scrolling, is a P0 defect.
15. **Budgets keep a permanent entry for a new user (P1, new in v3.9.3).** The
    Budgets card on Home is a permanent entry; with zero budgets it reads
    "Create your first monthly budget — set a cap for any category" /
    «أنشئ أول موازنة شهرية — حدّد سقفاً لأي تصنيف» (`budgets.createEmpty`) and
    opens the budgets screen in one tap. A missing card, or an entry that needs
    an existing budget to appear, is a P1 defect.
16. **A debt accepts `50,000` with separators (P1, new in v3.9.3).** Debts ->
    "+" -> "Debt owed to you" / «دين لي»: type the amount as `50,000` **with the
    comma**, then paste `50,000` carrying zero-width direction marks
    (`U+200E`/`U+200F`), then the Arabic-Indic `٥٠٬٠٠٠`: all three must be
    accepted and saved as `50000`. "Enter the debt amount" / «أدخل مبلغ الدين»
    (`debts.form.errAmount`) appearing while an amount is visible in the field is
    a P1 defect.
17. **The «+ جزء» / "+ Part" button in the split transaction (P1, new in
    v3.9.3).** In the transaction form open "Split transaction" / «تقسيم الحركة»:
    the "+ Part" / «+ جزء» button (`split.add`) must be full width and at least
    48dp tall, must always add a part on a SINGLE tap (no lost tap), and must show
    a new part row with "Remaining to allocate" / «المتبقي للتوزيع». Then `30000`
    = `20000` + `10000`: "Total matches ✅" / «المجموع مطابق ✅» must appear; a
    total that does not match the amount must block the save with "Total does not
    match" / «المجموع لا يطابق المبلغ». **Do NOT save the test transaction**:
    leave with Back so the journey keeps its unified numbers (`+475000`); the
    save path itself is checked on the transfer (item 14). A tiny button, or a
    tap that is lost, is a P1 defect.

18. **Five official navigation tabs & Savings integrated inside Accounts (P1,
    new in v4.4.0).** The bottom bar (or tablet navigation rail) shows the
    exact 5 official tabs: **Home · Transactions · Accounts · Debts · Reports**
    («الرئيسية · الحركات · الحسابات · الديون · التقارير»). **Savings & Goals**
    («المدخرات والأهداف») is an integrated section INSIDE **Accounts**
    («الحسابات»), NOT a standalone bottom tab. Settings is opened from the Home
    header. A standalone Savings tab or any missing tab is a P1 defect.
19. **Arabic currency order (P1, new in v4.4.0).** Every currency amount in the
    Arabic UI renders as `<number> ل.س` (e.g. `0 ل.س`, `+475000 ل.س`) — NEVER
    reversed (`ل.س 0`) and NEVER duplicated (`ل.س ل.س`). Reversed or
    duplicated currency symbols are a P1 defect.
20. **Spacing between numbers and Arabic words (P1, new in v4.4.0).** Numeric
    counters and labels keep a space between the digits and the Arabic word
    (**`0 حساب`**, **`1 مساحة`**, **`0 حركة`**), never glued together
    (`0حساب`, `1مساحة`, `0حركة`). Missing spacing is a P1 defect.
21. **Redesigned Settings screen: 5 collapsible cards, no duplicates & no
    Google Play button (P1, new in v4.4.0).** Settings consists of **5
    collapsible cards** that expand/collapse cleanly, with **no duplicate**
    sections or rows and **no Google Play button** anywhere. Duplicates, a
    Google Play button, or broken collapse behaviour is a P1 defect.
22. **Transactions screen: search, time/type filters & chronological ordering
    (P1, new in v4.4.0).** The Transactions tab provides instant search,
    working **time filters**, working **type filters** (All / Income / Expense /
    Transfer), and accurate **chronological ordering** (newest first). Broken
    filters or out-of-order rows are a P1 defect.
23. **Simplified Home screen (P1, new in v4.4.0).** On Home, **Total wealth**
    («الثروة الإجمالية») and **Exchange rates** («أسعار الصرف» / `RateCard`)
    both start **collapsed by default**, and the **Today's latest transactions**
    card («بطاقة أحدث حركات اليوم») is rendered and updates as today's
    transactions are added. Either section starting expanded on a fresh install,
    or a missing/stale Today's latest transactions card, is a P1 defect.

**Where each check belongs:** 1 → steps 1 and 3 (the new `QA Space`) · 2 →
step 3 (switching spaces) · 3 → steps 4, 5 and 8 · 4 → steps 4 and 5 · 5 → steps 5
and 10 · 6 → step 7 · 7 → steps 3 and 5 (space deletion), 8 and 9 · 8 → step 2 ·
9 → steps 2 and 10 · 10 → steps 1 and 8 · 11 → step 8 · 12 → steps 2 and 9 ·
13 → steps 2 and 10 · 14 → step 6 · 15 → step 5 · 16 → step 5 · 17 → step 4 ·
18 → steps 1, 3, 7 and 8 · 19 → steps 1, 3, 4, 5, 6 and 7 · 20 → steps 1, 3, 4
and 6 · 21 → steps 2 and 8 · 22 → step 6 · 23 → steps 1, 4, 5, 8 and 10.
Record every item in a "v4.4.0 checklist" table in `report.md` and turn each FAIL
into a finding with the severity above. `QA Space` and the `QA CrossSpace` debt
are probe data and are deleted in step 5, so the rest of the journey runs on the
unified data.

## Step 1 - Boot, language & the two header toggles

1. The app is open on its first launch. **In v4.4.0 the language is not asked:**
   the device locale is detected on the first launch, so the app must already be
   in YOUR persona's language (ar for the Arabic personas, en for the English
   ones - the runner set the emulator locale from your persona). What you should
   see is the onboarding welcome, «أهلاً بمحفظتك 👋» / "Welcome to Mahfazati",
   with NO `LanguageFirstRunModal` lying on top of it: screenshot it. A language
   modal standing in your way is a P1 finding - write it down, pick your
   persona's language, and continue. At 115%-120% font scale (tablet and
   large-text personas) every title, option and button of the welcome screens
   must be fully readable: no clipped or ellipsized text.
2. Walk the onboarding: «شو نناديك؟» / "What should we call you?" (the name is
   optional - leave it empty if you prefer), then the user name `QA User` and the
   first space name `Test Wallet` (both ASCII: type.py is fine), then «جاهزين
   للانطلاق 🚀» / "Ready to go 🚀" -> Home. Skip the optional Mahfazati folder
   choice if offered.
3. Reach Home. Verify the 5 official bottom tabs (or tablet navigation rail):
   **Home · Transactions · Accounts · Debts · Reports** («الرئيسية · الحركات ·
   الحسابات · الديون · التقارير») — with NO standalone Savings tab. Also check
   the simplified Home defaults (checklist item 23): **Total wealth**
   («الثروة الإجمالية») and **Exchange rates** («أسعار الصرف») start collapsed
   by default, and in Arabic check the currency order (`0 ل.س`, never `ل.س 0`
   or `ل.س ل.س`) and number-word spacing (`1 مساحة`, `0 حساب`, `0 حركة`). Note
   the language of the whole UI and the starting theme: the new-install default
   is «حسب النظام» / "System", so the app must follow the emulator's night
   mode, which is your persona's THEME. Then verify the language is never asked
   again: force-stop the app, relaunch it, screenshot - you must land on Home
   with NO language modal and NO biometric prompt. Note the result in your
   report.
4. Header quick toggles (checklist item 10). On Home find the round **☀️ / 🌙**
   button next to the `ع / EN` button. Tap the theme one once: the whole Home
   must repaint instantly, and the glyph must now show the opposite mode. Tap it
   again to return to your persona's theme. Tap `ع / EN` once and watch the
   layout direction flip (rows, alignment, and on a tablet the navigation rail
   side), then tap it back. **End this step in your persona's language and
   theme** - every later step assumes them.

## Step 2 - App lock: the raised PIN modal and the strict auto-lock

1. Verify the space `Test Wallet` exists (visible on Home or in the
   profile/space switcher).
2. Open Settings -> «الأمان» / "Security" and start setting the lock PIN
   (checklist item 8). The form must open as `PINSetupModal` («تعيين رمز القفل» /
   "Set lock PIN"), **raised at the TOP of the screen directly above the numeric
   keypad**, with «الرمز الجديد» / "New PIN", «تأكيد الرمز» / "Confirm PIN" and
   the prominent «حفظ الرمز» / "Save PIN" button all fully visible - on the tablet
   at 1280x800 landscape too. Screenshot the modal with the keypad open. Type
   `258046`, then in the CONFIRM field press `Done/Enter`
   (`adb shell input keyevent 66`) instead of tapping Save: it must save
   immediately and show «تم حفظ رمز القفل ✅» / "Lock PIN saved ✅" (screenshot).
   A field or the Save button hidden under the keypad, or a `Done/Enter` that
   does not save, is P0.
   **New in v3.9.3 - saving a PIN must also ENABLE the lock:** the state line in
   the security section must read «الحالة: مفعّل — …» / "State: enabled — …"
   (`security.lockState.on`), and the security summary «القفل مفعّل — …» / "Lock
   enabled — …" (never the quarter-hour sentence of v3.9.2). A row that still
   reads «معطّل» / "disabled" - or «الحالة: معطّل» - while a working PIN is set is
   a P0 finding: in v3.9.2 that is exactly why the auto-lock never fired.
3. If the app offers biometrics/fingerprint as an optional second layer,
   SKIP/DECLINE it - this device has no sensor and the lock must be PIN-only.
4. Verify the strict auto-lock (checklist items 9 and 13). Its default is
   «فوري عند الخلفية» / "Immediately on background": press Home
   (`KEYCODE_HOME`), wait about 10 seconds, then reopen the app. **The lock
   screen MUST appear** - returning unlocked to the same screen is a P0 finding,
   because the old 15-minute idle window no longer applies. Unlock with `258046`,
   and screenshot the lock screen, the PIN entry and Home after the unlock.
   Then the v3.9.3 grace-window probe (checklist item 13): immediately after that
   successful unlock, press Home again **within 4 seconds**, stay away 11-36
   seconds (count them), and come back - the lock screen must appear AGAIN. This
   is the exact v3.9.2 failure: the 4-second `AUTH_GRACE_MS` window swallowed the
   Home event, no absence was recorded, and the app reopened with no PIN.
   Returning unlocked here is P0. Screenshot the second lock screen and the
   unlock.
5. Confirm the four auto-lock choices are offered in Security -> «القفل التلقائي»
   / "Auto-lock": «فوري عند الخلفية» / "Immediately on background", «٣٠ ثانية» /
   "30 seconds", «دقيقة» / "1 minute", «٥ دقائق» / "5 minutes". Leave the default
   selected for the rest of the journey; if you test another option, restore the
   default before step 3.
6. Verify the cold-boot lock: force-stop the app (`am force-stop`), relaunch it
   and screenshot - the PIN lock screen must appear (never the language
   chooser). Enter `258046` and unlock successfully.
7. Verify NO fingerprint/biometric prompt appeared anywhere in this step: no
   system biometric dialog, no in-app fingerprint offer, no "enable biometrics"
   nudge. Any biometric prompt on this sensor-less device is a P0 finding.

## Step 3 - Second account (Accounts tab & integrated Savings)

1. Open the **Accounts** («الحسابات») tab (checklist item 18): verify **Savings &
   Goals** («المدخرات والأهداف») appears as an integrated section INSIDE the
   Accounts screen and NOT as a standalone bottom tab. Create a second cash
   account named `Test Wallet 2` in Syrian pounds (SYP).
2. Verify Accounts and Home list BOTH `Test Wallet` and `Test Wallet 2`, that
   the combined balance equals the sum of the two accounts, and in Arabic verify
   currency order (`0 ل.س`, never `ل.س 0` or `ل.س ل.س`) and spacing (`2 حساب`,
   `1 مساحة`) (screenshot).
3. v3.9.1 space probe (checklist items 1 and 2). Open «المساحات» / "Spaces"
   (space switcher) and create a temporary space named `QA Space` with
   «+ مساحة جديدة» / "+ New space":
   - the language modal («مرحباً بك في محفظتي» / "Welcome to Mahfazati") must NOT
     appear, and the new space must inherit the current language (a second prompt
     is a P1 finding - checklist item 1);
   - switch to `QA Space` and back to `Test Wallet`: no biometric/face/PIN prompt
     may appear while the app's unlock session belongs to the same user (any
     biometric prompt on this sensor-less device is P0 - checklist item 2);
   - no PIN prompt is expected here either: the session was opened in step 2.
   Keep `QA Space` until step 5 (it is deleted there). Do not delete it now.

## Step 4 - Income & expense

1. Add an income transaction: amount `500000`, note `QA income`, into
   `Test Wallet`. Pick any category chip.
2. Add an expense: amount `25000`, category `Food` (`طعام` in the Arabic UI -
   paste it via the clipboard route), note `قهوة أحمد` (Arabic personas) or
   `Ahmad coffee` (English personas).
3. Verify the net balance is now `+475000` (500000 - 25000) and screenshot Home
   and the transactions log. A positive net must print an explicit `+` sign
   (`+475000 ل.س` in Arabic — number before `ل.س`, never `ل.س 475000` or
   `ل.س ل.س` — / `+SYP 475000`): a positive amount shown without `+`, or a `-`
   on a positive net, is a finding. Also verify the **Today's latest
   transactions** card («بطاقة أحدث حركات اليوم») on Home shows today's
   income and expense.
4. Split transaction (checklist item 17). Open a new transaction and turn on
   «تقسيم الحركة» / "Split transaction"; set the amount `30000` and tap
   «+ جزء» / "+ Part" twice. The button must be a full-width bar at least 48dp
   tall, and EVERY single tap must add one part (no lost tap, no double add).
   Fill `20000` + `10000` in two different categories: «المجموع مطابق ✅» /
   "Total matches ✅" and «المتبقي للتوزيع» / "Remaining to allocate" `0` must
   show. Then break it (change a part to `25000`): the save must be BLOCKED with
   «المجموع لا يطابق المبلغ» / "Total does not match". **Do NOT save this test
   transaction**: leave with Back so the journey keeps its unified numbers
   (`+475000`); the save path itself is checked on the transfer in step 6.

## Step 5 - Budget & debt

1. Budgets entry (checklist item 15), then create the budget. Screenshot Home in
   its ZERO-budget state FIRST: the Budgets card must be present and read
   «أنشئ أول موازنة شهرية — حدّد سقفاً لأي تصنيف» / "Create your first monthly
   budget — set a cap for any category" (`budgets.createEmpty`), and one tap must
   open the budgets screen (in v3.9.2 the card was hidden until a budget existed,
   so a new user could never create the first one - a missing card or an entry
   that needs an existing budget is P1). Now create the monthly budget for
   category `Food` (`طعام`) with amount `100000`; screenshot the form before
   saving (the save/add button must stay above the keyboard).
2. Verify the budget indicator shows `25%` consumed (25000 of 100000).
3. Record a debt / receivable: person `QA Person`, amount `50000`, note
   `لي عند الناس`. In the English UI keep the Arabic note verbatim and verify it
   renders RTL correctly inside the LTR field without crashing (mirrored or
   garbled rendering is a finding).
   **Amount probe of v3.9.3 (checklist item 16), in this same form before
   saving:** enter `50,000` WITH the comma; then clear the field, paste `50,000`
   carrying zero-width direction marks (`U+200E`/`U+200F`), and also try the
   Arabic-Indic `٥٠٬٠٠٠`. All three must be accepted and end up saved as `50000`.
   Screenshot the field and the saved debt. «أدخل مبلغ الدين» / "Enter the debt
   amount" appearing while the amount is visible in the field is the v3.9.2 P1
   bug and must NOT happen now.
4. Verify the Debts list shows the entry with the correct amount and that it is
   recorded as owed TO you (لي عند الناس).
5. v3.9.1 user-wide debts and counted-once wealth probe (checklist item 5).
   On Home, **Total wealth** («الثروة الإجمالية») starts collapsed by default in
   v4.4.0 — verify it is collapsed, then expand it and note `W1` = «إجمالي ثروة
   المستخدم» / "User total wealth" (screenshot).
   Then switch to `QA Space`, record the extra debt `QA CrossSpace` `1000` SYP
   owed to you, and come back to `Test Wallet`.
6. Open the **Debts** («الديون») tab: `QA Person` (50000, «المساحة: Test
   Wallet» / "Space: Test Wallet") and `QA CrossSpace` (1000, labelled with
   `QA Space`) must BOTH be listed; the «كل المساحات» / "All spaces" scope and
   «إجمالي ديون المستخدم» / "User total debts" must show 51000 (screenshot).
7. Go back to Home (expand Total wealth if collapsed) and note `W2` = «إجمالي
   ثروة المستخدم» / "User total wealth".
   `W2` must equal `W1 + 1000` EXACTLY: `W1 + 2000` means the debt is counted
   twice (P1), `W1` unchanged means it is missing from the user total (P1).
8. Delete `QA Space` from «المساحات» / "Spaces" (the space deletion must be an
   app-styled `ThemedConfirmDialog` in the current theme - checklist item 7; a
   black system dialog is a P1 finding). After deleting it: the Debts screen shows
   only `QA Person` 50000 again and Home shows `W1` again, with `Test Wallet` and
   `Test Wallet 2` untouched.

## Step 6 - Transfer, filters, chronological order & instant search

1. Move `10000` internally from `Test Wallet` to `Test Wallet 2` (checklist item
   14). In the transfer form, before filling anything, do NOT scroll and look at
   the bottom of the screen: «حفظ الحركة» / "Save transaction" must sit in a
   sticky footer bar OUTSIDE the scroll area and be fully visible with no
   scrolling - on the phone and on the 1280x800 tablet, with the keyboard open
   and with it closed (screenshot both). In v3.9.2 it was the last item inside
   the scroll and fell below the screen edge (y≈2531/2532), so a transfer could
   not be completed at all - P0 if it happens again. Then move the `10000` and
   verify both account balances updated correctly and the net stays `+475000` (an
   internal transfer changes no net).
2. Open the **Transactions** («الحركات») tab (checklist item 22):
   - Verify **chronological ordering** (newest transaction first — the transfer,
     then expense, then income — with accurate timestamps).
   - Test **time filters** (e.g. Today / Week / Month / All) and **type filters**
     (All / Income / Expense / Transfer) and verify the list updates accurately,
     then return to All.
   - Test **INSTANT search**: results must update as the text changes; no search
     button may be required. Clear the field between probes.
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
4. Report preview gate (checklist item 6). Touch every export path you can reach
   and confirm each one opens `ReportPreviewModal` («معاينة التقرير» / "Report
   preview") FIRST, with an explicit «مشاركة» / "Share" (or «حفظ» / "Save")
   button and an «إغلاق» / "Close" that leaves without sharing. The system share
   sheet must never open by itself:
   - the month report in the Reports tab;
   - «تصدير الحركات CSV» / the CSV of all transactions in Settings;
   - the selected transactions in the Transactions log;
   - the person export in the Debts screen.
   The only allowed exception is the encrypted `.mfz` backup through SAF. A path
   that jumps straight to the system share sheet is a P1 finding, and so is a
   "Close" that shares anyway.

## Step 8 - Simplified Home, redesigned Settings (5 cards), RateCard, Backup & theme audit

1. Simplified Home & collapsible RateCard / Total wealth (WS-E, checklist
   item 23): on Home, verify **Total wealth** («الثروة الإجمالية») and
   **Exchange rates** («أسعار الصرف» / `RateCard`) both start **collapsed by
   default**, and **Today's latest transactions** («بطاقة أحدث حركات اليوم»)
   renders with today's activity. Tap Exchange rates (single pressable header,
   accessibilityState expanded) -> expands to the prices table + converter; tap
   again -> collapses; leave Home and come back -> the collapsed/expanded choice
   persisted. Also open the Settings «أسعار الصرف» / "Exchange rates" section:
   it must render (rates, last update) without crashing. Stale or last-known
   rates are fine; invented rates are a bug.
2. Collapsible Home cards (checklist item 11). Below the main Home cards find
   «تفاصيل إضافية» / "More details" (icon 🧩, summary «توزيع العملات · صافي
   الديون · الحركات المتكررة» / "Currency split · net debts · recurring
   movements", arrow ▾). It must start COLLAPSED on a fresh install. Tap the
   header: it expands and its content (currency split, net debts, recurring
   movements) is complete and not clipped; tap again: it collapses; leave Home
   for another tab and come back: it stays exactly as you left it. The whole
   header must be ONE button (a tap anywhere on it toggles it, no dead zone), the
   ▾ arrow must rotate rather than swap glyphs, and in Arabic the arrow must
   still read logically (not mirrored). Screenshot both states, in your persona's
   theme.
3. Redesigned Settings screen (5 collapsible cards, checklist item 21) &
   Backup section (WS-C): open **Settings** from the Home header and verify the
   screen has **5 collapsible cards** that expand/collapse cleanly, **zero
   duplicate sections/items**, and **NO Google Play button/badge** anywhere.
   Inside Settings -> «النسخ الاحتياطي» / "Backup", verify the backup list
   (empty is fine) and the create-backup / restore controls respond. You may
   start a backup, but do not get stuck in the system file picker: cancel out
   and note the state.
4. Theme control, both ways. Your persona's theme must match the starting one
   (dark personas: Ink & Jade; light persona: Ink & Jade - the new install
   default is «حسب النظام» /
     `ReportPreviewModal` and a `ThemedConfirmDialog` opened AFTER the switch must
     already wear the new theme);
   then toggle back to your persona's theme.
   - Verify Ink & Jade in both modes. Check card contrast, button labels and selected tab visibility.

## Step 9 - Your persona's specialized probes

Run the probes listed as step 9 of YOUR persona's `goal` in personas.json,
exactly as written there (they differ per persona):
- `ar-phone-dark`: split-transaction guard (30000 = 20000 + 10000, save blocked
  when parts do not sum), the normalized-search family, and v3.9.1 Emergency
  Recovery Key setup (Settings -> «مفتاح استرداد الطوارئ» -> PIN `258046` ->
  verify 8 Base32 Crockford groups `8 × 5` render clearly -> complete the
  3-group verification challenge).
  **v3.9.3:** this is a FRESH install, so the key must be provisioned here for
  the first time: the screen must reach its PIN gate and render the key. The
  v3.9.2 failure «تعذّر تجهيز مفتاح المساحة على هذا الجهاز…» / "The space key
  could not be prepared on this device…" (`recovery.keysUnavailable`), or a
  crash before the gate, is P0 (checklist item 12).
- `ar-phone-light`: theme flip dark->light WITHOUT restart.
- `ar-tablet-dark`: full tablet layout audit (rail edge, 38/62 panes,
  save-button visibility with the keyboard at 1280x800 landscape).
- `ar-tablet-light`: full tablet layout audit + Ink & Jade contrast audit +
  v3.9.1 Forgot-PIN recovery from `LockGate` (first provision the Emergency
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
  jump guard (x100/x1000, zero-strip) + v3.9.1 Emergency Recovery Key setup
  (Settings -> "Emergency recovery key" -> PIN `258046` -> verify 8 Base32
  Crockford groups `8 × 5` render clearly in `4 × 2` tablet grid -> complete
  the 3-group verification challenge -> confirm NO biometric/fingerprint prompt
  appears anywhere on the tablet, P0 if any biometric prompt appears).
  **v3.9.3:** the key must be provisioned on this fresh install (checklist item
  12) - a `recovery.keysUnavailable` message, or a failure before the PIN gate,
  is P0.
- `en-tablet-light`: language switch to العربية (rail must jump to the RIGHT
  edge immediately, then back to English).

Same rules: screenshot every probe, classify defects, and a tooling limitation
is never an app bug.

## Step 10 - Mandatory closing (relaunch integrity)

1. Press the system Home button (`adb shell input keyevent KEYCODE_HOME`).
2. Reopen the app (launcher icon or monkey relaunch; force-stop is NOT required).
3. With the default «فوري عند الخلفية» / "Immediately on background" mode (which
   you restored at the end of step 2), **the LOCK SCREEN MUST APPEAR here**: this
   release re-locks as soon as the app leaves the foreground, so an unlocked
   return is a P0 finding, not a pass. Unlock with `258046`, then confirm you land
   on the SAME screen you left and NOT on the language chooser (v3.9.2 never asks
   for the language again, and neither does v3.9.3).
4. Then verify the lock survives a cold boot: force-stop, relaunch, the PIN lock
   screen must appear, unlock with `258046` (or `369147` on `ar-tablet-light`,
   since Step 9 reset its PIN via Forgot-PIN recovery).
5. Verify every datum is intact: both accounts (`Test Wallet`, `Test Wallet 2`)
   with correct balances, the income `500000` (`QA income`), the expense `25000`
   (`قهوة أحمد` / `Ahmad coffee`), the transfer `10000`, the Food budget at
   `25%` of `100000`, the `QA Person` receivable `50000` (`لي عند الناس`), and
   consistent reports. Screenshot Home, the transactions log, the budget and the
   reports.
6. Verify the temporary probe is gone: no `QA Space` in «المساحات» / "Spaces",
   no `QA CrossSpace` debt, and the user total wealth (`W1`) matches what step 5
   recorded.
7. Verify the v3.9.2 preferences survived the whole journey: the theme you left
   is the theme you see (the Home-header ☀️ / 🌙 button and the Settings
   «المظهر» / "Appearance" choice agree), the language is still your persona's,
   and the «تفاصيل إضافية» / "More details" card is exactly as collapsed or
   expanded as you left it in step 8. Screenshot Home.
8. Verify the v3.9.3 & v4.4.0 fixes are still in place after the whole journey:
   the 5 official tabs (`Home · Transactions · Accounts · Debts · Reports`) with
   Savings inside Accounts, the Budgets card opening from Home with the budget
   inside (checklist item 15), the transfer form's «حفظ الحركة» / "Save
   transaction" in the sticky footer (item 14), saving a PIN showing «الحالة:
   مفعّل» / "State: enabled" (step 2), the Settings 5 collapsible cards with no
   duplicates or Google Play button (item 21), and the Settings security summary
   naming the real auto-lock periods instead of the quarter-hour sentence.
   Screenshot each one.

### F4 release checks (mandatory in Step 10 after the original totals, all eight personas)

Target com.mahfazati.app v4.4.0, versionCode 30, targetSdkVersion 36, commit
41cd5a705b57c56d2896ef8b2980792b914a939b. Baseline 1,806 tests in 113 suites,
1,342 keys in each language. Never count source tests as emulator observations.
Use your assigned locale throughout: Arabic RTL with rail on right, English
LTR with rail on left. Restore the assigned theme first.

1. Capture the top of each screen before scrolling: Settings / الإعدادات,
   Profiles (Users / المستخدمون), Accounts / الحسابات, Debts / الديون,
   Reports / التقارير. Reopen after scrolling, keyboard open/close and back.
   On the Redmi Pad 2 simulation check 1280x800, then rotate via Android
   settings user_rotation (toggle 0/1) to 800x1280 and return to the original
   value. Recheck all five after returning. In landscape the sidebar must
   remain visible. Inspect screenshot pixels, including Arabic diacritics.
   Fail on a cut first line, overlap with status bar/cutout, or double top
   padding. Report the visible status bar bottom and title top in the same
   coordinate system. On phones check the same headers and five bottom tabs.
2. Create a fresh SYP account QA F4 with opening 200 and a separate debt
   QA F4 owed BY YOU for 100. In Debts pay 30 once from QA F4. Expect
   balance 170, paid 30, remaining 70, open. From Transactions open that
   expense (paymentDebtId / paymentSpaceId). Verify tx.paymentProtected
   in your language and that Debts opens. Attempt standalone edit/delete
   via details and any exposed overflow or edit route. Neither may offer
   a writable form or delete confirmation. Verify 170/30 after each probe.
3. In Accounts inspect details and edit for QA F4. Require the translated
   accounts.paymentProtected, no delete and no merge as source. Archiving
   may be offered. Leave the account active. An ordinary movement must
   still offer edit/delete (cancel). Any lost, duplicate or altered payment
   or change of settlement is P0. Force-stop and relaunch, unlock, check
   the 170 balance and 30 paid again, one linked transaction only.
4. Use only disposable emulator spaces A and B. Repeat the payment across
   spaces with a new account and debt if available. Use a distinct marker
   per space. Save a full encrypted backup through the system picker.
   Cancel a restore, then reject a wrong backup password. Both markers,
   totals, payments and spaces must remain unchanged. Change one marker
   per space, restore the valid copy, restart and verify both originals
   exactly once. Record before/after totals. Never share backup contents.
5. With two protected spaces, cancel removal of the shared PIN, then try
   one incorrect PIN. Restart, require the original PIN and verify access
   to both spaces. Leave the lock enabled. Never capture or report a PIN,
   recovery key, backup password or private file. Capture only safe outcomes.
   Injected crash, failed rollback and envelope errors belong to
   automated source checks. Never infer them from an ordinary relaunch.

Put exactly one plain line per check in report.md. Use the identifiers
settings, profiles, accounts, debts, reports, transaction, account, restart,
backup, pin. Format: F4 transaction PASS 121,124 (no Markdown, actual PNG
numbers only). Headers require measured physical pixel coordinates on the
same line, for example F4 settings PASS 105 statusBottom=24 titleTop=38
(use actual values, double the half-size PNG coordinates, and use BLOCKED
when uncertain). For each header use a distinct original-orientation image,
and for each other check at least two unique original-orientation images.
Describe other evidence separately. Use FAIL or BLOCKED instead of PASS
for defects or missing facilities, including unavailable protected spaces.
Incomplete evidence cannot pass. Record a failure even if later steps work.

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
- v3.9.2 / v3.9.3 surfaces: the Home-header pair **☀️ / 🌙 next to ع / EN**;
  «تفاصيل إضافية» / "More details" collapsible header; `PINSetupModal` above
  the keypad; `ReportPreviewModal`; the transfer screen's sticky footer bar;
  split rows and the «+ جزء» / "+ Part" bar (full width, one visual style,
  not clipped at 115%-120% font scale); the Budgets card empty state; the
  security state line («الحالة: مفعّل» / "State: enabled") and summary
  sentence; and the debt amount field rendering `50,000`, `٥٠٬٠٠٠` and
  invisible marks cleanly.
- v4.4.0 surfaces specifically:
  - **5 official tabs & integrated Savings**: `الرئيسية · الحركات · الحسابات ·
    الديون · التقارير` (`Home · Transactions · Accounts · Debts · Reports`),
    with Savings & Goals («المدخرات والأهداف») inside Accounts and NO standalone
    Savings tab;
  - **Arabic currency order**: `0 ل.س` / `+475000 ل.س`, NEVER `ل.س 0` or
    `ل.س ل.س`;
  - **Arabic number-word spacing**: `0 حساب`, `1 مساحة`, `0 حركة`, NEVER glued
    together without spaces;
  - **Redesigned Settings**: 5 collapsible cards, zero duplicates, NO Google
    Play button/badge;
  - **Transactions screen**: instant search, time filters, type filters, and
    chronological ordering;
  - **Simplified Home**: Total wealth and Exchange rates collapsed by default,
    plus Today's latest transactions card («بطاقة أحدث حركات اليوم»).
- Tablet only: navigation rail (right edge in Arabic, LEFT edge in English; 80dp
  rail at 600dp and above, wide rail from 1200dp. At 1280x800 check the landscape rail
  the 5 official destinations; master-detail panes on Transactions, Accounts
  and Debts — list `~38%` / detail `~62%` (masterRatio 0.38; report any 42/58 or
  single-pane-only layout as a defect), separator between, detail placeholder
  when nothing is selected; no double scroll; content capped by the max width.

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
     scale, theme, language) and the app version you observed (Settings
     footer: expected 4.4.0 - report any other version).
   - The mandatory "v4.4.0 checklist" table: items 1-23 above, PASS or FAIL for
     each, and the screenshot numbers that prove it.
   - Step completion table: steps 1-10, done/blocked, screenshot range.
   - Issues, most severe first. For each: P-class + severity, screenshot number(s),
     steps to reproduce, actual result, expected result.
   - Device-specific layout problems (same format, shorter).
   - Tooling notes (e.g. Arabic paste failures), clearly separated from app bugs.
   - The persona's opinion in their own words: would they keep the app? score /10.
2. `results/<persona>/findings.json`:
   `{"score": 7, "issues": [{"title": "...", "severity": "major", "screen": "Sign-up", "screens": ["05", "06"]}]}`
