# Mission: test Mahfazati v3.9.1 (Arabic-first offline personal finance, Expo/React Native)

You are a QA tester playing ONE persona (find yours in personas.json with the
PERSONA id you were given). You drive a real Android emulator (PLATFORM=android)
where Mahfazati v3.9.1 (versionCode 16) is already installed and open. APP_ID is
given in your task prompt. Your persona's `goal` field in personas.json lists the
same ten steps below plus its own specialized probes; this brief is the shared
foundation: the app facts, the unified test data, the tools, the rules and the
exact journey. Goal: find bugs, crashes and confusing moments, and report them
precisely and verifiably. Play the persona honestly (patience, skills, goal,
language, theme, font scale), but stay a tester. Run EXACTLY the ten steps below,
in order, and answer the mandatory v3.9.1 checklist (right after the rules)
inside the step where each item belongs: it adds no step of its own.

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
    recovery and hide-amounts confirmations wear the Royal Emerald / Royal Ivory
    identity instead of a black system box.
  - WS-J8 unit tests for the eight stages: `v391-language-once`,
    `v391-user-session`, `v391-datetime-picker`, `v391-user-debts`,
    `v391-report-confirm`, `v391-keyboard-container`.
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
- v3.9.1 cross-space probe only (created in step 3, deleted at the end of step 5):
  temporary space `QA Space` holding ONE extra debt `QA CrossSpace` `1000` SYP,
  owed to you. It exists only to prove that debts are read across all the user's
  spaces and counted once in the user's total wealth; delete it in step 5 so steps
  6-10 see exactly the data above.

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
- Budget: about 85 actions (the v3.9.1 space/wealth probe adds ~12), then write the
  report. Use it: stop earlier only if the app crashes twice, or after 4 different
  attempts on the same blocked step.
- Write everything under `results/<persona>/`. Nothing else.

## Mandatory v3.9.1 checklist — قائمة التحقق الإلزامية

Seven checks are **compulsory for every persona** (phone or tablet, Arabic or
English, dark or light). They add no step of their own: each item is verified
**inside** the step where it naturally happens, and its result (PASS/FAIL) plus
the screenshot numbers go in your final report.

**قبل البدء تأكّد من الإصدار تحت الاختبار:** تذييل شاشة الإعدادات يقرأ
«محفظتي · الإصدار …» في العربية و"My Wallet · version …" في الإنجليزية، ويجب أن
يظهر **3.9.1** (`versionCode 16`، كوميت `83a5b86`). أي إصدار آخر يُذكر صراحةً في
التقرير.

### العربية

1. **نافذة اللغة مرة واحدة فقط (P1).** بعد أول اختيار للغة يجب ألا تعود نافذة
   اللغة («مرحباً بك في محفظتي» / "Welcome to Mahfazati") أبداً: لا بعد إعادة
   تشغيل، ولا بعد إيقاف قسري، ولا عند **إنشاء مساحة جديدة** من «المساحات» →
   «+ مساحة جديدة»، ولا عند إضافة مستخدم جديد. المساحة الجديدة ترث لغة المستخدم
   الحالية بلا سؤال. عودة النافذة = عيب P1.
2. **لا طلب بصمة/وجه عند التنقل بين مساحات نفس المستخدم (P0).** بدّل بين مساحات
   المستخدم نفسه، ومرّ بمساحة قفلها مطفأ ثم عُد: يجب ألا يُطلب فتح حيوي جديد، لأن
   التحقق صار جلسة **مستخدم** في الذاكرة. الأجهزة في هذه الجولة **بلا مستشعر**:
   أي طلب بصمة/وجه = P0. (الطلب يعود بشكل صحيح بعد قفل الخمول، أو الخروج إلى
   الخلفية خارج نافذة السماح، أو تبديل المستخدم، أو تعطيل القفل — هذا سلوك مقصود
   لا عيب.)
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
   (Royal Emerald في الداكن، Royal Ivory في الفاتح). ظهور نافذة النظام السوداء أو
   نافذة بلا تنسيق = عيب. تحقّق في الوضعين: بدّل الثيم، ثم أعد فتح نافذة تأكيد
   وتأكّد أنها تتبع الثيم الجديد فوراً.

**أين يُفحص كل بند:** 1 ← الخطوة 1 والخطوة 3 (مساحة `QA Space` الجديدة) ·
2 ← الخطوة 3 (التبديل بين المساحات) · 3 ← الخطوات 4 و5 و8 · 4 ← الخطوات 4 و5 ·
5 ← الخطوات 5 و10 · 6 ← الخطوة 7 · 7 ← الخطوات 3 و5 (حذف المساحة) و8 و9. سجّل كل
بند في جدول «v3.9.1 checklist» داخل `report.md`، وحوّل كل «فشل» إلى عيب بالخطورة
المذكورة أعلاه. مساحة `QA Space` والدين `QA CrossSpace` هما بيانات فحص خاص بهذا
الإصدار، ويُحذفان في الخطوة 5 حتى تبقى بقية الرحلة على البيانات الموحّدة نفسها.

### English

1. **The language modal appears ONCE (P1).** After the first choice the language
   modal ("Welcome to Mahfazati" / «مرحباً بك في محفظتي») must never return: not
   after a relaunch, not after a force-stop, not when you create a NEW space
   («المساحات» → «+ مساحة جديدة» / "Spaces" → "+ New space"), not when you add
   another user. A new space inherits the user's language silently. A second
   prompt is a P1 defect.
2. **No biometric/face prompt while moving between the SAME user's spaces
   (P0).** Switch between spaces of the same user, pass through a space whose
   lock is off and come back: no biometric/face unlock may be requested, because
   the verified state is now a per-USER in-RAM session. These devices have NO
   sensor: any biometric prompt is P0. (The prompt correctly returns after the
   idle lock, after backgrounding outside the grace window, after a user switch,
   or after the lock is disabled - intended, not a bug.)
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
   colours (Royal Emerald in dark, Royal Ivory in light). A black system dialog
   or an unstyled/untranslated one is a defect. Verify both modes: switch the
   theme, reopen a confirm dialog, and check it follows the new theme
   immediately.

**Where each check belongs:** 1 → steps 1 and 3 (the new `QA Space`) · 2 →
step 3 (switching spaces) · 3 → steps 4, 5 and 8 · 4 → steps 4 and 5 · 5 → steps 5
and 10 · 6 → step 7 · 7 → steps 3 and 5 (space deletion), 8 and 9. Record every item
in a "v3.9.1 checklist" table in `report.md` and turn each FAIL into a finding with
the severity above. `QA Space` and the `QA CrossSpace` debt are v3.9.1 probe data
and are deleted in step 5, so the rest of the journey runs on the unified data.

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
5. v3.9.1 user-wide debts and counted-once wealth probe (checklist item 5).
   On Home, note `W1` = «إجمالي ثروة المستخدم» / "User total wealth" (screenshot).
   Then switch to `QA Space`, record the extra debt `QA CrossSpace` `1000` SYP
   owed to you, and come back to `Test Wallet`.
6. Open the Debts screen: `QA Person` (50000, «المساحة: Test Wallet» / "Space:
   Test Wallet") and `QA CrossSpace` (1000, labelled with `QA Space`) must BOTH be
   listed; the «كل المساحات» / "All spaces" scope and «إجمالي ديون المستخدم» /
   "User total debts" must show 51000 (screenshot).
7. Go back to Home and note `W2` = «إجمالي ثروة المستخدم» / "User total wealth".
   `W2` must equal `W1 + 1000` EXACTLY: `W1 + 2000` means the debt is counted
   twice (P1), `W1` unchanged means it is missing from the user total (P1).
8. Delete `QA Space` from «المساحات» / "Spaces" (the space deletion must be an
   app-styled `ThemedConfirmDialog` in the current theme - checklist item 7; a
   black system dialog is a P1 finding). After deleting it: the Debts screen shows
   only `QA Person` 50000 again and Home shows `W1` again, with `Test Wallet` and
   `Test Wallet 2` untouched.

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
  when parts do not sum), the normalized-search family, and v3.9.1 Emergency
  Recovery Key setup (Settings -> «مفتاح استرداد الطوارئ» -> PIN `258046` ->
  verify 8 Base32 Crockford groups `8 × 5` render clearly -> complete the
  3-group verification challenge).
- `ar-phone-light`: theme flip dark->light WITHOUT restart.
- `ar-tablet-dark`: full tablet layout audit (rail edge, 38/62 panes,
  save-button visibility with the keyboard at 1280x800 landscape).
- `ar-tablet-light`: full tablet layout audit + Royal Ivory contrast audit +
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
6. Verify the temporary probe is gone: no `QA Space` in «المساحات» / "Spaces",
   no `QA CrossSpace` debt, and the user total wealth (`W1`) matches what step 5
   recorded.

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
     scale, theme, language) and the app version you observed (Settings
     footer: expected 3.9.1 / versionCode 16 - report any other version).
   - The mandatory "v3.9.1 checklist" table: items 1-7 above, PASS or FAIL for
     each, and the screenshot numbers that prove it.
   - Step completion table: steps 1-10, done/blocked, screenshot range.
   - Issues, most severe first. For each: P-class + severity, screenshot number(s),
     steps to reproduce, actual result, expected result.
   - Device-specific layout problems (same format, shorter).
   - Tooling notes (e.g. Arabic paste failures), clearly separated from app bugs.
   - The persona's opinion in their own words: would they keep the app? score /10.
2. `results/<persona>/findings.json`:
   `{"score": 7, "issues": [{"title": "...", "severity": "major", "screen": "Sign-up", "screens": ["05", "06"]}]}`