# FinBalance

> **FinBalance** is an offline-first, multi-profile personal finance and net worth management application for Android and Web, built with Flutter and SQLite (Drift).

### Current Release Focus (0.59.0)

- **Stocks:** All / NSE / BSE filter, and the share's latest closing price on the card and the stock page.

### Earlier in 0.58.0

- **Full-screen performance chart:** zoom, drag, returns %, high / low and your average price.

### Earlier in 0.57.1

- **Clearer performance charts:** date range, values, available history and year on every date label.

### Earlier in 0.57.0

- **Chart sorting:** order the Overview charts by name, percent or closing soon.
- **Portfolio chart:** all loans show as one "Loans" slice.

### Earlier in 0.56.3

- **Whole numbers on fund and stock cards:** amounts, P&L, ATP, IRR and percentages are shown without decimals, rounded down.

### Earlier in 0.56.2

- Fund history falls back to the price service's stored history when MFapi cannot give it.

### Earlier in 0.56.1

- NAVs: every source is asked and the newest NAV wins (mutual funds: MFapi, TIGZIG, AMFI; NPS: the price service and npsnav.in).
- Mutual fund NAVs also come from the price service (AMFI's latest), so the whole AMFI file is downloaded only when the service is missing or behind.
- Holding cards: Current value and ATP are shown in whole rupees.

### Earlier in 0.56.0

- Support: one gentle, dismissible card on Overview about two weeks after the first open asks if you want to chip in (Support opens the Ko-fi / PayPal / UPI options; Not now closes it). It shows once and never again; nothing is sent anywhere.

### Earlier in 0.55.1

- Support: the contact email in Settings and the privacy policy is now naksharatech@gmail.com (was a placeholder).
- Privacy policy now hosted at nakshara.vercel.app/finbalance/privacy.

### Earlier in 0.55.0

- Stocks: BSE-only companies (for example Anjani Foods, Amerise Biosciences) can now be searched, bought and priced like NSE stocks. They come from BSE's daily file through the price service; no app update is needed to see them once the service has loaded them.

### Earlier in 0.54.0

- Backup & restore: automatic backups to the phone and to your own Google Drive (hidden app-only folder), with a Daily / Weekly / Monthly interval, Back up now, and Restore from either. Restore and export tested across all tables.
- Google Drive needs a Google Cloud OAuth setup and `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` at build time (see CHANGELOG 0.54.0).

### Earlier in 0.53.0

- Mutual fund and stock cards show ATP (average trading price per unit) next to Invested and Current value; Overall P&L moved to the second row with Today's P&L and IRR.

### Earlier in 0.52.3

- Assets: the name filter, sort and sold/redeemed toggle are kept separately for Mutual Funds and Stocks.

### Earlier in 0.52.2

- Overview charts list their categories in alphabetical order.

### Earlier in 0.52.1

- Term insurance now shows its numbers (premiums paid as invested and value) on the Assets tab card and summary, while staying out of net worth, the Overview totals and charts, and the family totals.

### Earlier in 0.52.0

- Insurance money back: set a number of refunds instead of relying on the valid-until date. When filled it ends the plan after that many refunds; when empty the valid-until date still ends it.

### Earlier in 0.51.0

- Stocks tab now has the same name filter, sort (name, cost, value, 1 day P&L %, return %) and a collapsed Sold section as mutual funds.

### Earlier in 0.50.0

- Settings: choose the font (System default, Sans, Serif, Monospace; all built into the phone) and the text size (Small, Normal, Large), with a Reset to default button.

### Earlier in 0.49.1

- Overview: the Assets chart groups like Portfolio (all mutual funds as one slice, all stocks as one, deposits by type) instead of one slice per holding.

### Earlier in 0.49.0

- Insurance: new policy type "Term insurance". Premiums are recorded, but a term policy has no value, so it is left out of assets and the overview. The details page says "Term insurance" and shows premiums paid.

### Earlier in 0.48.1

- Insurance: money back received is shown on its own and no longer added to "Premiums paid + bonus" (the policy's value).

### Earlier in 0.48.0

- Assets summary card redone for every category (mutual funds, stocks, PPF, NPS, insurance...): Invested, Current value, Overall P&L, Today's P&L, Overall IRR in larger type; amounts in K / L / Cr from 10K with an expand button for full amounts. No summary card for NSC (like FD and RD). Each mutual fund and stock card shows Overall P&L, Today's P&L and IRR.

### Earlier in 0.47.0

- Stock dividends: add a cash dividend (date, amount, per share, tax deducted) from the + button on a stock; a separate Dividends card shows total received, last 12 months, yield on value and on cost; Dividends filter in Transactions. Dividends count in IRR.

### Earlier in 0.46.0

- Stock page now matches the mutual fund page: Overview, Transactions and Performance History tabs (price chart and trailing returns).
- Short and long term capital gains for both mutual funds and stocks (units held more than 365 days are long term, oldest sold first), with Units in hand and Units redeemed cards on the Overview.

### Earlier in 0.45.0

- Stocks & ETFs: search NSE and BSE stocks and ETFs, record buys and sells (quantity, price, charges), see average price, value, profit / loss, IRR and today's change. Prices come from the FinBalance price service (end-of-day closes) and refresh with the NAVs.

### Earlier in 0.44.7

- Overview donut: soft shadow, tapped slice pops out, total in the centre (Net worth / Assets / Liabilities).

### Earlier in 0.44.6

- Overview Portfolio chart: one donut combining assets and liabilities by type (all MFs in one, each deposit / loan type, Other Assets and Other Borrowings as totals).
- Overview: the list under the chart follows the selected tab (Assets only, Liabilities only, or both on Portfolio).

### Earlier in 0.44.4

- Overview charts: "Assets & Liabilities" tab removed; "Portfolio Assets" renamed "Portfolio".

### Earlier in 0.44.3

- Overview Assets chart: each mutual fund, stock / ETF and deposit as its own slice; Other Assets as one total. Liabilities chart: each loan its own slice, Other Borrowings as one total.

### Earlier in 0.44.2

- Overview charts: Cash Flow removed; new Assets (per holding) and Liabilities (per category) charts.

### Earlier in 0.44.1

- Family overview cards: Assets, Liabilities, Net Worth order, larger text, and "Overall P&L".

### Earlier in 0.44.0

- Insurance: **Money back** policies. Policy type Normal / Money back, with refund-from date, "every N days / months / years", amount, and refunds that end on the valid-until date and are added automatically (past ones up to today).

### Earlier in 0.43.2

- NPS contribution on an old date: a gap in the price service's history now falls back to npsnav.in instead of leaving the NAV empty.
- Family overview and member cards use K / L short amounts for every figure, net worth included.

### Earlier in 0.43.1

- The FD and RD chips no longer show the combined summary card; open a deposit for its own overview.

### Earlier in 0.43.0

- **Insurance** policies in Deposits: company, policy number, premium, frequency (monthly / quarterly / half-yearly / yearly), first premium date (past ones are added up to today automatically) and a valid-until date. The policy page lets you edit or delete every entry and add interest and bonus received.

### Earlier in 0.42.0

- NPS NAVs are read from our own price service first (official NPS CRA file) and from npsnav.in only as a fallback. Turn it on with `prices.env` (copy `prices.env.example`; `make build-release` picks it up); the NPS page shows a **NAV source** line so you can see which one answered; without them only npsnav.in is used. Server side: the `fin-balance-prices` repo (`npm run nps`, `/nps/*` endpoints).

### Earlier in 0.41.4

- NPS "NAV as of" now shows the real date of the newest NAV (not the day you refreshed), so it matches the daily gain / loss date.

### Earlier in 0.41.3

- The family overview page now shows **Profit / Loss and Today's P&L** for the whole family and on each member's card.

### Earlier in 0.41.2

- NAVs no longer lag on weekends: if a fund's stored NAV is older than the newest one due (Friday's on Saturday, Sunday and Monday), the app checks again within a few hours instead of waiting until the next day.

### Earlier in 0.41.1

- Other Borrowings: the top card now also shows **Ongoing borrowing, Borrowed till now and Repaid till now** (replacing the separate Total remaining card on that tab).
- Lent to Others / Other Borrowings: the top card now shows **interest earned (or paid) this month and overall**. "Lent this month" counts only entries dated in the current month (a later-dated entry no longer shows there), and interest totals now use every transaction, not just the latest 50. The Saved logins form is now a full screen.

### Earlier in 0.41.0

- New **Saved logins** (Settings > Security): keep the name, website, username and password for your MF, stocks, NPS, loan and bank sites. It opens only with fingerprint, face or phone PIN and locks when the app goes to the background; usernames and passwords stay hidden behind an eye button (re-hidden after 15 s); screenshots and screen recording are blocked on that screen. Stored encrypted (AES-256-GCM, key in the Android Keystore) in its own file, so it is **not** part of backups.

### Earlier in 0.40.1

- The NPS page now shows the **daily gain / loss** (amount and %, with its NAV date) for NPS accounts; APY accounts, being a fixed pension, don't show it.

### Earlier in 0.40.0

- SIP installments are now **added automatically** on their date when the app opens or resumes (at that day's NAV; a purchase already there is linked, not doubled). Closed schedule periods are hidden (a small link shows them), and adding a period closes every open one and restarts a stopped SIP.

### Earlier in 0.39.2

- Mutual funds: **charges now come out of the amount** on a purchase or SIP (Rs 1,000 with Rs 5 charges invests Rs 995 and still shows Rs 1,000 paid), and any transaction can now be **deleted** from its menu, reversing its units and invested amount. A SIP schedule that starts in the past (say 2 Dec when today is 10 Dec) now records the dates already due at once, at that day's NAV, instead of skipping to the next month.

### Earlier in 0.39.1

- Settings → About now thanks **Pradeep R** for being a huge part of FinBalance.
- An NPS / APY account can now be **renamed**: menu → "Edit name / split". Each financial-year header (NPS contributions and the FD/PPF/SSS ledgers) shows how many entries it holds, e.g. "FY 2026-27 (4)", and so does the year filter.

### Earlier in 0.39.0

- Deposits has its **All** chip back and shows a chip only for the deposit types you hold. The **+ Add** button always lists every deposit type (FD, RD, PPF, SSS, NSC, Bonds, NPS / APY). Detail and form pages now leave room for the phone's navigation bar so the last items are not hidden.
- NPS is now **NPS / APY**. Add an APY account by naming it APY and turning on "Add the same amount every month": the amount is added automatically on the same day each month using that day's NAV (past months filled in). The NPS page has a new Totals tab with each scheme's invested amount, units, NAV, value and gain.

- Import an NPS Transaction Statement PDF (NPS page menu or Settings → Import): choose the account, match each scheme in the statement to your account's schemes, and the amounts, dates, NAVs and units are added. A ? explains the steps. Sync Now in Settings also updates NPS NAVs and shows their status. Backup and restore include NPS.

- NPS accounts under Deposits: several schemes with percentages totalling 100, contributions added by hand (past dates allowed) and split into units by NAV on the date; NAVs refresh with the mutual fund refresh. Changing the split affects only new contributions.

- Deposit pages (PPF, SSS, Bonds, FD, RD, NSC) show transactions with invested and interest in two columns, financial-year separators with totals, and a type and year filter. Family overview has a compact header and an eye icon to hide amounts.

- The FD tab's + offers FD, NSC and Bonds. NSC works like an FD; Bonds is the RBI Floating Rate Savings Bond 2020 (min ₹1,000, 7 years, interest entered by hand like SSS).

- Lend more / Borrow more on the same person's record (one history, many amounts). Lent, borrowed and loan cards show the date and repayment/end date.

- PPF/SSS monthly deduction plans (to a date or by installments, stop and replace, past dates back-filled). Status cards for lent, borrowed and loan interest per month. Edge-to-edge display (app draws behind the status bar). Maturity dates on deposit cards, Investment tag in Activity, no All chip in Deposits.
- Deposits use the right ledger categories (PPF, SSS, Fixed & Recurring Deposits). PPF/SSS monthly deductions can start on any past date and can repeat the opening deposit. One deposit type. Deposits are sorted by nearest maturity.
- PPF and SSS accounts with deposits, voluntary deposits, interest and an optional monthly deduction. Any mutual fund transaction can be edited. FD/RD tenure can be entered in days. The All Assets tab is hidden; unbuilt deposit types say "Coming soon".
- SIP installment Edit is on the SIP details screen; unused code removed.
- SIP installments can be edited; weekend SIP dates move to Monday. Deposits add buttons are per FD / RD chip.

- Fixed and recurring deposits can be added and edited with rate, compounding, tenure and maturity estimates. Deposit details show estimated interest and maturity amounts; FD deposits and RD installments update the ledger/cash flow, and non-cumulative FD interest posts as income.
- Lent to Others and Other Assets can be switched when editing a record; EPF, Bonds, Gold and NPS are grouped under Deposits.
- Android release builds use the supported optimized ProGuard configuration, keeping release builds compatible with current Android Gradle Plugin versions.
- Mutual Funds page: A to Z, Active / Redeemed sections with totals, name filter and sorting. Deposits sub-categories (FD, RD, PPF, SSS, NSC, Tax Saving Bond, KVP, EPF, Bonds, Gold, NPS). Other Assets can be added from the lent form.

- Lent / borrowed records can be edited and have an optional end date; the CAS import button stays pinned and a dimmed loader shows progress.
- CAS import reads the KFintech statement layout; the import screen links to the KFintech and CAMS statement pages.

- Loan liability tracking with lender, loan type, outstanding balance, sanctioned amount, EMI, tenure, interest rate, start date, and notes.
- Active loan list with total outstanding debt, edit/delete/close actions, compact Indian-number formatting, and dated repayment history.
- NAV auto-refresh runs app-wide (on open, on resume, at the next due time) and handles being offline; Settings shows why a refresh failed.
- CAS import also reads holdings-only "Consolidated Account Summary" files and lets you pick the profile to import into.
- CAS imports confirm that a holdings-only summary creates one opening entry per investment without transaction history.
- The profile menu lists up to 3 profiles to switch to, plus "Show more" to the home screen (it also works from Settings opened on the start page).
- Backup & Restore, fixed release signing and in-app updates from earlier releases remain.

---

## 1. Product Overview & Architecture

FinBalance models the entire balance sheet of an individual or multi-member household:

1. **Assets (+):** Mutual funds, SIPs, stocks, ETFs, gold, fixed deposits, PPF, EPF, GPF, NPS, bonds, bank balances, and other investments.
2. **Liabilities (−):** Home, car, business, loan-against-property, term and education loans, other loans, and other borrowings.
3. **Cash Flow & Activity:** Scheduled SIP installments, loan EMI payments, income, expenses, deposits, withdrawals, and adjustments.

### Unified Wealth Overview

$$\text{Net Worth} = \text{Total Assets} - \text{Total Liabilities}$$

### Core Tenets

- **100% Offline-First:** All financial balances, liabilities, and records reside locally in SQLite storage via Drift.
- **Multi-Profile Family Finance:** Full data isolation for multiple people (Self, Spouse, Father, Mother, Children) within a single installation. Switching profiles instantly updates all dashboards.
- **Privacy by Design:** Zero bank credentials, broker accounts, or cloud logins required.
- **High-Precision Financial Arithmetic:** Absolute zero floating-point error using integer paise ($10^{-2}$ INR), micro-units ($10^{-6}$ units), and micro-paise ($10^{-6}$ INR).
- **Dual-Platform SQLite (Android & Web):** Native SQLite with isolate sharing on Android; SQLite3 WebAssembly (`sqlite3.wasm`) with dedicated web worker (`drift_worker.js`) on Flutter Web.
- **Replaceable NAV Providers:** Fetches public mutual fund NAVs (MFapi.in, TIGZIG, AMFI) with local SQLite caching and automatic holdings valuation updates.
- **Import & Backup:** Import mutual fund history from a CAMS + KFintech CAS PDF (parsed on-device) and export/restore all data as JSON.
- **In-App Updates:** Checks GitHub Releases and installs newer APKs from inside the app.
- **Scheduled NAV Refresh:** Daily refreshes are eligible at 3:00 AM local time after the previous sync; the existing launch-time check, weekly policy, and manual Sync Now action remain available.

---

## 2. Technology Stack & Platform Strategies

| Layer                     | Technology                                                                             |
| ------------------------- | -------------------------------------------------------------------------------------- |
| **Framework**             | Flutter 3.47+ (Android & Web)                                                          |
| **Language**              | Dart 3.13+ (Strict typing & null safety)                                               |
| **State Management**      | Riverpod (`flutter_riverpod: ^2.6.1`)                                                  |
| **Persistence (Android)** | Local SQLite via `drift`, `drift_flutter`, `sqlite3_flutter_libs` with isolate sharing |
| **Persistence (Web)**     | SQLite Wasm via `drift/wasm.dart`, `sqlite3.wasm`, `drift_worker.js`                   |
| **Networking**            | Dio (`dio: ^5.7.0`)                                                                    |
| **Visualizations**        | FL Chart (`fl_chart: ^0.70.2`)                                                         |
| **Reminders**             | Flutter Local Notifications (`flutter_local_notifications: ^18.0.1`)                   |
| **Formatting**            | Intl (`intl: ^0.20.2`)                                                                 |
| **Links & QR**            | `url_launcher`, `qr_flutter` (support links, UPI QR)                                   |
| **Import / Backup**       | `syncfusion_flutter_pdf` (CAS PDF text), `file_picker`                                 |
| **In-app updates**        | `package_info_plus`, `open_filex`, GitHub Releases API                                 |
| **Android build**         | Gradle 9.3.1, Android Gradle Plugin 9.1.0, Kotlin 2.4.0 (built-in Kotlin), JDK 17      |

### Database Platform Strategies

- **Android:** Uses `DriftNativeOptions(shareAcrossIsolates: true)` with database stored in the local application documents directory (`finbalance.sqlite`).
- **Web:** Uses `DriftWebOptions(sqlite3Wasm: Uri.parse('sqlite3.wasm'), driftWorker: Uri.parse('drift_worker.js'))` utilizing browser Origin Private File System (OPFS) and IndexedDB fallbacks.

---

## 3. Directory Structure

```text
lib/
├── main.dart                     # App entry point with ProviderScope
├── app.dart                      # Root MaterialApp & theme configuration
├── core/
│   ├── calculations/             # FinancialCalculator (XIRR Newton-Raphson, P&L, returns) & InvestmentLifecycleSummary (timeline + overview)
│   ├── scheduling/               # InvestmentScheduleService (8 frequencies, zero-drift dates) & RecurringDateCalculator
│   ├── constants/                # AppConstants (INR, sync intervals, keys)
│   ├── formatting/               # CurrencyFormatter & DateFormatter
│   ├── providers/                # Global state providers (theme, database, DAOs, profiles)
│   ├── theme/                    # AppColors, AppTypography, AppSpacing, AppTheme
│   └── widgets/                  # FinCard, StatCard, StatusBadge, SectionHeader, EmptyStateView, FinBalanceLogo, IndianFlag, WavingFlag
├── data/
│   ├── backup/                   # BackupService: JSON export / validated restore of all tables
│   ├── cas/                      # CAS PDF import (statement + summary): pdf text, parser, ISIN lookup, import service
│   ├── update/                   # UpdateService: GitHub Releases check, APK download and install
│   └── nav/                      # NAV provider layer (MFapi, TIGZIG, AMFI) & sync coordinator
│       ├── models/               # MutualFundSearchResult, NavRecord, MutualFundSchemeDetail
│       ├── nav_provider.dart     # Provider-independent abstract interface
│       ├── mfapi_provider.dart   # Primary MFapi.in REST adapter
│       ├── tigzig_provider.dart  # Secondary TIGZIG adapter with Cloudflare 1006 handling
│       ├── amfi_provider.dart    # Tertiary AMFI text parser fallback
│       └── nav_sync_service.dart # Failover, caching, and valuation propagation orchestrator
├── database/
│   ├── app_database.dart         # Drift AppDatabase with schema version 6 & safe migrations
│   ├── connection/               # Multi-platform Drift connection (Native SQLite & Web WASM)
│   ├── precision/                # FinancialPrecision (Paise, micro-units, micro-paise)
│   ├── tables/                   # Drift table definitions (17 normalized tables incl. SIP & SWP plans/periods/installments)
│   └── daos/                     # Data Access Objects (11 specialized DAOs)
├── features/
│   ├── navigation/               # Responsive MainScaffold (NavigationBar on mobile, NavigationRail on desktop)
│   ├── profile/                  # Multi-profile management & switching
│   │   ├── widgets/              # ProfileAvatar, ProfileSelectorButton, ProfileSwitcherSheet, ProfileFormDialog
│   │   └── screens/              # ProfileManagementScreen
│   ├── overview/                 # Net Worth hero dashboard dynamically scoped to active profile
│   ├── assets/                   # Profile holdings, mutual fund catalogue search, details, and full-screen forms
│   │   ├── widgets/              # HoldingCard, SipCard (minimal), MutualFundCard, SchemeDetailsSheet, HoldingDetailsSheet, AddToProfileDialog, AddSipDialog, InvestmentLifecycleCard
│   │   └── screens/              # AssetsScreen, SipDetailsScreen (3 Tabs), EditHoldingScreen, EditSipScheduleScreen, AddSipSchedulePeriodScreen, AddInvestmentTransactionScreen, MutualFundSearchScreen
│   ├── liabilities/              # Loans, credit card dues, and EMI tracking
│   ├── activity/                 # Transaction ledger, simulated SIPs, EMI flows
│   └── settings/                 # Preferences, profile management shortcut, sync configuration
└── web/                          # Web scaffolding, index.html, manifest.json, sqlite3.wasm, drift_worker.js
```

---

## 4. Development Commands

The repository provides a `Makefile` configured to use the verified system Flutter binary (`FLUTTER := /snap/bin/flutter`):

```bash
# Display available commands
make help

# Install dependencies
make get

# Run static code analysis
make analyze

# Format Dart code
make format

# Run automated tests
make test

# Build Android debug APK (/snap/bin/flutter build apk --debug)
make build-debug

# Build Android release APK (/snap/bin/flutter build apk --release)
# With our NPS price service on: copy prices.env.example to prices.env (git-ignored), fill in the key, then
#   (make build-release adds it by itself when prices.env exists)
# Signed with android/key.properties + keystore (git-ignored); copy both to every build machine
# and raise the number after "+" in pubspec.yaml before each release.
make build-release

# Build Flutter Web application (/snap/bin/flutter build web)
make build-web

# Run application locally in Chrome
make run-web

# Clean build artifacts
make clean
```

---

## 5. Implementation Roadmap

- [x] **Milestone 1 — Project Foundation:** Scaffolding, Riverpod, Design System, Theme Tokens, Responsive Navigation (`Overview`, `Assets`, `Liabilities`, `Activity`, `Settings`), Makefile, Documentation.
- [x] **Milestone 2 — Drift Database Layer:** Schema definition (8 normalized tables: Profiles, Categories, Accounts, Items, Transactions, Valuations, Recurring Schedules, Settings), multi-profile family finance data isolation, specialized DAOs with reactive streams, integer precision engine (Paise/micro-units/micro-paise), foreign keys with cascade/restrict, default profile & category seeding, and in-memory test suite.
- [x] **Milestone 3 — Mutual Fund & NAV Integration:** Provider-independent NAV integration layer (`NavProvider`), primary `MFapiProvider`, secondary `TigzigProvider` with Cloudflare 1006 detection, tertiary `AmfiProvider` semicolon text parser, `NavSyncService` coordinator, global master catalog (`MutualFundSchemes` & `NavHistory`), debounced scheme search, favourites stream, scheme details sheet, and profile asset addition modal.
- [x] **Corrective Task — Multi-Profile Management, Holdings Workflow & Flutter Web Support:**
  - Implemented end-to-end profile creation dialog, relationship picker, avatar color palette, and description notes.
  - Implemented interactive profile selector button in header and modal profile switcher sheet.
  - Implemented dedicated Profile Management screen with edit, archive/restore, default toggle, and deletion protection for profiles with financial history.
  - Connected `AssetsScreen` to live profile holdings (`FinancialItems`) with category filters and `HoldingCard` displaying current value, invested value, gains, and units.
  - Connected `OverviewScreen` to calculate dynamic Net Worth, Total Assets, and Total Liabilities scoped to active profile.
  - Enabled Flutter Web compilation with `DriftWebOptions`, `sqlite3.wasm`, and `drift_worker.js`.
  - Added responsive layout with `NavigationRail` for desktop/tablet screens (>= 720px) and bottom `NavigationBar` for mobile screens.
- [x] **Milestone 4 — Flexible SIP Scheduling, NAV Caching Policy & Profile Startup:**
  - Flexible multi-period SIP architecture (`SipPlans`, `SipSchedulePeriods`, `SipInstallments`) supporting step-up, step-down, and changing deduction days over time.
  - Zero-drift month-end clamping with `RecurringDateCalculator` handling leap years (Feb 28/29) and 30-day months without progressive drift.
  - Bulk historical SIP entry with distinction between actual confirmed past investments and simulated projections.
  - Startup `ProfileSelectionScreen` providing cold-boot profile picking, "Quick Continue", and on-demand lazy loading.
  - Configurable NAV synchronization policy (`Daily`, `Weekly`, `Manual Only`) with next-eligible sync timestamp calculation and cache-first scheme viewing.
  - Profile-isolated favourite schemes with atomic toggle and reactive Drift streams.
- [x] **Mobile UX, Navigation, Activity Ledger & Cash Flow Analysis:**
  - Redesigned mobile form layout for adding mutual funds and liabilities with persistent top AppBar Save buttons and keyboard-friendly scroll views.
  - Top-left return to profile picker (`ReturnToProfilesButton`) across all primary sections.
  - Context-aware circular Floating Action Button (`+`) customized across Overview, Assets, Liabilities, and Activity tabs.
  - Centralized NAV synchronization in Settings only with granular status and error details.
  - Real database-driven Activity Ledger with multi-dimension filtering (type, category, date range) and transaction deletion.
  - Dedicated Cash Flow analysis view with period selectors, savings rate calculation, and proportional category progress breakdowns (with strict internal transfer exclusion).
- [x] **SIP Cascade Deletion, Data Consistency & Milestone Scope Control:**
  - Atomic cascade deletion for SIP investment schedules (`deleteSip` in `SipsDao`) inside Drift transactions: cleans up master plans, schedule periods, installments (recorded, upcoming, simulated, pending valuation), and linked ledger transactions.
  - Holding recalculation & cleanup: automatically updates or deletes the holding (`FinancialItems`) without leaving orphaned records, while strictly preserving shared master schemes (`MutualFundSchemes`) and historical NAV records (`NavHistory`).
  - Granular installment actions: individual installment deletion with transaction cleanup, status skipping, and future installment cancellation without affecting past recorded investments.
  - Enabled loan liability tracking with a polished add-loan workflow, active loan list, total outstanding summary, and profile-scoped persistence for home, car, business, loan-against-property, term, education, and other loans.
  - Transaction scope control: restricted transaction creation strictly to investment workflows (SIPs), removing manual entry dialogs and quick action buttons.
  - Local theme persistence: integrated `ThemeModeNotifier` backed by `AppSettingsDao` for persistent System, Light, and Dark mode preferences across application launches.
- [x] **Profile Overview, Dashboard Redesign, Navigation & SIP Cash Flow Fixes:**
  - Redesigned startup profile picker (`ProfileSelectionScreen`) with top Family-Wide Financial Overview aggregating Total Family Assets, Liabilities (`₹0 • Upcoming`), and Family Net Worth ($Assets - Liabilities$) across all member profiles.
  - Replaced redundant "Quick Continue as" card and "Last Used" / "Default" badges with clean, scannable profile cards showing initials avatar, display name, relationship label, profile assets, liabilities, and profile net worth.
  - Global Android Back Navigation Flow in `MainScaffold` with `PopScope`: Android Back navigates to Overview (tab 0) before returning to the Profile Selection screen, while nested modals, search, and settings pop to previous screens.
  - Clickable FinBalance Logo Header Shortcut: Removed redundant `ReturnToProfilesButton` and `ProfileSelectorButton` in app headers, making the main `FinBalanceLogo` in headers a one-tap shortcut with tooltip "Switch Family Profile" to return to profile selection, with active `ProfileAvatar` in the actions.
  - Standardized `ProfileAvatar` displaying the profile's first letter initial with deterministic color palette across all screen sizes and themes.
  - Profile Overview Dashboard with FL Chart Asset Allocation donut chart, percentage badges, readable legend, and Recent Investment Activity stream (removed redundant "Active Assets" / "Liabilities" stat cards and holdings list).
  - Fixed critical SIP Cash Flow integration: included confirmed SIP contributions (`investment_purchase`) as investment outflows ($Total Outflow = Expenses + Investment Outflows$, $Net Cash Movement = Income - Total Outflow$).
  - Granular asset categories replacing generic "Retirement" with specific categories (PPF, EPF, GPF, NPS, Bonds, Other Assets) and non-destructive automated migration routine in `AppDatabase`.
  - SIP detail popup layout fixes with responsive `Wrap` layouts and post-save redirect popping back to root workspace with success SnackBar.
- [x] **Category Charts, Profile Menu, Privacy Policy & UI Polish ([0.9.0]):**
  - **Asset & Liability Distribution:** Added dedicated distribution section on individual profile dashboard with an FL Chart donut chart for actual assets (Mutual Funds, Stocks, Gold, FDs, NPS, PPF, EPF, GPF, Bonds, Cash & Bank, Other) with complete legend (names, INR formatted valuations, and percentages). Visually isolated liability breakdown with ₹0 indicator and "Coming in a future milestone" status without combining assets and liabilities or fabricating dummy values.
  - **Profile Avatar Popup Menu (`ProfileMenuButton`):** Tapping the profile avatar in headers opens an anchored popover menu with avatar, profile name, relationship, Switch Profile, Manage Profiles, and Add Family Member. The clickable `FinBalanceLogo` shortcut remains dedicated to instant family profile switching.
  - **Comprehensive Privacy Policy:** Added 15-section in-app `PrivacyPolicyScreen` accessible from Settings, detailing the local-first architecture, zero analytics, sandboxed on-device database, and public AMFI NAV network usage with zero personal data transmission. Created canonical markdown file at `docs/privacy-policy.md` for hosting at `https://amruthlp.vercel.app/finbalance_policy`.
  - **Developer Information:** Added "Built by Amruth L P", app version, portfolio link (`https://amruthlp.vercel.app`), and Privacy Policy link in the Settings About card.
  - **Provider Neutrality:** Removed all user-facing mentions of `MFapi` in settings, sync statuses, and search views in favor of neutral terminology ("Live Market NAV", "market data service"), while strictly preserving underlying `MFapiProvider` implementation and API adapters.
  - **Search & UI Refinements:** Enforced minimum 3 characters for mutual fund search with helpful hint state and instant timer cancellation on query reset. Removed redundant second favourite star in `SchemeDetailsSheet`. Converted "+ Add Profile" text button on `ProfileSelectionScreen` into a compact icon button with tooltip.
- [x] **Unified Financial Category Chart, Privacy Policy Revisions & Support ([0.9.1]):**
  - **Three Switchable Dashboard Charts (`OverviewScreen`):** Retained existing `Cash Flow` and `Portfolio Assets` charts, adding a third unified `Assets & Liabilities by Category` distribution chart as the default dashboard view. Persisted selection to Drift database (`AppSettingsDao`).
  - **Standardized Financial Categories:** Integrated canonical asset and liability categories (`Mutual Funds / SIP`, `Stocks`, `ETFs`, `Fixed Deposits (FD)`, `Recurring Deposits (RD)`, `PPF`, `EPF`, `GPF`, `NPS`, `Gold`, `Bonds`, `Bank Balance`, `Cash`, `Other Assets`; and for liabilities: `Home Loan`, `Personal Loan`, `Vehicle Loan`, `Education Loan`, `Credit Card Dues`, `EMI / Other Loan Dues`, `Other Liabilities`). Zero-value slices are omitted from the pie chart while maintaining non-zero breakdown legends and ₹0 empty liability previews.
  - **Dedicated Support Section (`SettingsScreen`):** Added a dedicated Support section before About containing developer portfolio link (`https://amruthlp.vercel.app`), direct Privacy Policy navigation, and placeholder `"Contact details will be provided here."`.
  - **Revised Privacy Policy:** Removed Section 13 (Open Source) and standalone Section 14 (Contact Info); removed CHANGELOG.md point 3 under Section 11; added Financial Data Accuracy & Market Delays section; updated Advertising disclosures; renumbered cleanly (1 to 14 + Support); and ensured 100% word-for-word synchronization between `docs/privacy-policy.md` and `PrivacyPolicyScreen`.
- [x] **SIP/SWP Details Polish, Lifecycle Timeline & Form Logic ([0.13.0]):**
  - **Minimal SIP Schedules:** `SipCard` shows only name, scheme, status and `SIP · ₹ · Next: date`; edit and delete live on the details page.
  - **SIP Details:** floating `+` for adding transactions on every tab; SIP/SWP sections use a single `⋯` menu instead of many buttons.
  - **Investment Lifecycle:** status and totals overview plus a dated timeline (`InvestmentLifecycleCard`), with SIP installments rolled up per schedule period.
  - **Form logic:** transaction NAV follows the transaction date and is never invented; SIP-type transactions tick off the matching installment; the Add SIP dialog now uses the start-date-based `createInvestmentSchedule` flow with historical-NAV valuation of past installments.
  - **Privacy policy:** Section 4 wording updated (historical NAV rates used to value past installments) in both `docs/privacy-policy.md` and the in-app screen; no new data collected.
  - **Fixes & cleanup:** daily end-date schedules no longer truncated at 360 dates; no ₹100 fallback NAV (holdings fall back to cost); shared holding-update helper and single XIRR implementation.
- [x] **Android Toolchain Upgrade ([0.13.1]):** removed ignored duplicate `*.gradle.kts` files under `android/`; upgraded to Gradle 9.3.1, AGP 9.1.0 and Kotlin 2.4.0 (built-in Kotlin); debug and release APKs verified.
- [x] **Recurring Transactions from the Form & Market-Aware Hints ([0.14.0]):** SIP Investment and SWP Withdrawal on the transaction form take a frequency and number of installments (first one recorded, rest planned, SIP/SWP created or extended); SWP withdrawals tick off schedule installments; charges, NAV cut-off and units hints follow Indian mutual fund rules; overflow fixes for long SIP names and narrow screens. Not yet: STP, bonus units, tax reporting.
- [x] **Portfolio Summary Card ([0.15.0]):** the profile Overview shows invested, current value, profit/loss, return % and XIRR for all active assets above the charts.
- [x] **Holdings List, Working Links & NAV Cache Fixes ([0.16.0]):** Overview shows assets/liabilities grouped by category (MF, stocks, FD, loans...) with totals and opens that section; portfolio/policy links open in the browser; NAV history is downloaded once per scheme and cached per the refresh policy; NAVs auto-refresh once per launch when due; search keeps locally known (old/closed) schemes.
- [x] **Support, Swipe Tabs & Full Category List ([0.17.0]):** optional Ko-fi/PayPal/UPI (with on-device QR) support card, Settings shortcut on the start page, swipe between Assets categories, Overview lists all categories (empty ones included), privacy policy updated for voluntary support and the ad-free/free intent.
- [x] **More Categories & Merged Overview Card ([0.18.0]):** PPF/EPF/NPS/PLI/Bonds/RD/Other tabs; All Assets first and tabs auto-scroll into view; net worth card now holds assets, liabilities and the invested/current/P&L/XIRR figures.
- [x] **Karnataka Flag, Fixed Income & Loan Types ([0.19.0]):** waving Karnataka flag beside the app name; Fixed Income group (PPF, NSC, KVP, SSS, POSS, FD, FRD, RD); loan types Home/Car/Business/LAP/Term/Education/Other plus Other Borrowings.
- [x] **In-App Updates ([0.20.0]):** checks GitHub Releases on launch and from Settings, shows release notes, downloads the APK with progress and opens the Android installer.
- [x] **CAS PDF Import ([0.21.0]):** import mutual fund history from a CAMS + KFintech statement, matched by ISIN and reconciled against closing units, all parsed on-device.
- [x] **Branding, Family Overview & NAV Timing ([0.22.0]):** Added the Indian flag beside the FinBalance name, retained the Karnataka flag, reordered the family overview metrics, applied red liability styling, and moved daily NAV eligibility to 3:00 AM local time while preserving launch, weekly, and manual sync behavior.
- [x] **Stable Release Signing ([0.22.1]):** releases signed with one key so updates install over the existing app on any build machine.
- [x] **Backup/Restore & Fixes ([0.23.0]):** JSON export/import of all data, waving Indian flag, mutual funds filed under the right category, SIPs counted in cash flow, context-aware + button.
- [x] **NAV Auto-Refresh, CAS Summary & Profile Menu ([0.24.0]):** refresh on open/resume/due time with offline retry, holdings-only CAS summaries, profile choice for CAS import, in-menu profile switching.
- [x] **Borrowed & Lent Money ([0.29.0]):** simple person-to-person borrowing and lending with optional interest on the remaining amount, swipeable Loans / Other Borrowings tabs, a Lent to Others asset tab, K/L/Cr amounts, future-dated SIPs only planned, PLI removed.
- [x] **Personal Debt History Fixes ([0.29.3]):** editable and deletable interest/principal entries, LIFO history, opening amounts synchronized into Activity, complete removal of deleted debt records, and category-specific Lent to Others summaries.
- [x] **Category and Ledger Fixes ([0.29.4]):** overview uses Other Deposits, zero/closed assets and liabilities sort last, Mutual Funds hides SIP schedules, and lent/borrowed amount edits stay synchronized with Activity.
- [x] **Interest Reminders ([0.29.5]):** lent and borrowed records support an editable interest due date and amount, Android reminders on the due date, and Record interest actions that prefill the saved details.
- [x] **SIP Lifecycle Controls ([0.29.6]):** installment skip/unmark/delete, SIP transaction edit/delete, separate schedule edit/pause/resume/close actions, and planned future funds sorted at the bottom.
- [x] **CAS Import Fixes & Daily P&L ([0.28.0]):** watermark-tolerant CAS rows, twin SIPs imported, lakh/crore toggle, Today's P&L instead of Return/XIRR, stable active profile.
- [x] **Loan Schedule & Cash Flow Fixes ([0.27.2]):** first EMI on the start date, months left from balance/EMI, Preclosed status, loan repayments in cash flow.
- [x] **Loan Backfill & Support Shortcut ([0.27.1]):** past EMIs of a new loan are marked paid, Support the Developer moved to the top of Settings with a heart shortcut on both overviews.
- [x] **Overview Cleanup & Auto EMI ([0.27.0]):** lakh/crore amounts, simple assets-vs-liabilities chart, single Fixed Income/Loans rows, EMI auto-deduction and EMI/tenure calculation, centred family net worth, no currency setting.
- [x] **Loan Cards, Tabbed Details & Filters ([0.26.0]):** SIP-style loan cards and Overview/Payments/Schedule details, Ongoing/Closed/All filter, remaining-balance totals only, family overview excludes archived profiles.
- [x] **Loan Liability Tracking ([0.25.0]):** added profile-scoped loan entry and persistence with lender, loan type, outstanding balance, sanctioned amount, EMI, tenure, interest rate, start date, notes, active-loan summaries, and a working Liabilities add flow.
- [ ] **Milestone 5 — Transaction & Valuation Engine:** Simulated installments, lump-sum purchases, redemptions, unit calculations.
- [ ] **Milestone 6 — Dashboard & Overview:** Real-time net worth calculation, active SIPs, upcoming EMIs.
- [ ] **Milestone 7 — Financial Analytics:** Dated-cashflow XIRR (Newton-Raphson), asset allocation, historical charts.
- [ ] **Milestone 8 — Backup, Restore & Reminders:** Portable JSON export/import with validation (done in 0.23.0); local notification reminders still to do.
- [ ] **Milestone 9 — Verification & Release Build:** Automated test suite, static checks, release APK build.

---

## 6. Developer, Support & Privacy Information

- **Built by:** Amruth L P
- **Special thanks:** Pradeep R, for being a huge part of making FinBalance what it is (also shown in-app under `Settings` $\rightarrow$ `About`).
- **Developer Portfolio:** [https://amruthlp.vercel.app](https://amruthlp.vercel.app)
- **Application Version:** `v0.29.11` (read from the installed app in Settings > About)
- **Support & Inquiries:** Accessible in-app under `Settings` $\rightarrow$ `Support` (`Contact details will be provided here.`).
- **In-App Privacy Policy:** Open `Settings` $\rightarrow$ `Support` $\rightarrow$ `Privacy Policy`.
- **Privacy Policy Markdown File:** Located in the repository at [`docs/privacy-policy.md`](docs/privacy-policy.md).
- **Public Privacy Policy URL:** Hosted at [https://nakshara.vercel.app/finbalance/privacy](https://nakshara.vercel.app/finbalance/privacy).

### Privacy Policy Hosting Instructions

To host the policy document publicly:

1. The page is served by the Nakshara Astro site (`/finbalance/privacy`); copy `docs/privacy-policy.md` into its `src/pages/finbalance/privacy.md` whenever the policy changes.
2. Public URL: `https://nakshara.vercel.app/finbalance/privacy`.
3. The content matches the in-app `PrivacyPolicyScreen` identically, detailing the 14 privacy clauses, local-first on-device database architecture, financial data accuracy and market delays disclosures, and network usage limited to public mutual fund NAV data, GitHub release checks for app updates, and links you open, with zero user data transmission.
