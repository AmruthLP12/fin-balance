# Changelog

All notable changes to the FinBalance application will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.59.0] - 2027-01-01

### Added

- An All / NSE / BSE filter on the stocks list. BSE means the stock is not listed on NSE; stocks listed on both use NSE prices. The price service says which is which, so the filter appears once the API has the new `/symbols/exchange` endpoint deployed and prices have refreshed.
- The share's market price (latest close and its date) on each stock card, and a price card with the day's change at the top of the stock page. The card and page also name the exchange.

## [0.58.0] - 2027-01-01

### Added

- Full-screen view of the fund and stock performance charts: pinch to zoom, drag to move, tap or long-press to read a day, double tap to reset. Switch between NAV / price and returns %, show the High / Low lines and your average buy price, and pick 1M to 5Y or ALL. The return, low, average and high of what is on screen are shown below the chart.

## [0.57.1] - 2026-12-31

### Changed

- Fund and stock performance charts show the dates on screen, the first and last value, and how far back the data goes. Date labels carry the year (day and month for short ranges, month for long ones), and value labels no longer overlap.
- The "Performance History" tab is now "Performance", so it fits on a phone.

### Fixed

- The chart's touch label stays inside the screen.

## [0.57.0] - 2026-12-31

### Added

- A sort button on the Overview charts: name (A–Z), percent (largest first) or closing soon (nearest maturity or loan end date, shown under each name; slices without a date go last). The choice is remembered.

### Changed

- The Portfolio chart shows all loans as one "Loans" slice instead of one per loan type. The Assets and Liabilities charts are unchanged.

## [0.56.3] - 2026-12-31

### Changed

- Mutual fund and stock cards show whole numbers: amounts, P&L, ATP, IRR and percentages drop their decimals (rounded down, not to the nearest). Stored values and totals are unchanged.

## [0.56.2] - 2026-12-29

### Added

- When MFapi cannot give a fund's history, the app takes it from the price service (as far back as has been loaded there) and asks MFapi again another time.

## [0.56.1] - 2026-12-29

### Fixed

- **Mutual fund NAVs stuck on an old date.** MFapi can lag by days and its answer used to end the search. Every source (MFapi, TIGZIG, AMFI) is now asked and the newest NAV is used. The AMFI file is downloaded once per refresh, not once per fund.
- **NPS NAVs stuck on an old date.** The price service and npsnav.in are both asked and the newer NAV is used, for today's NAVs and for past dates. The NPS page says when npsnav.in had the newer one. The privacy policy says both are asked.

### Changed

- Mutual fund NAVs are also asked from the price service, which now stores AMFI's latest NAVs. The app downloads AMFI's whole file only when the service has no NAV for a fund or an old one. The privacy policy says the service receives your funds' scheme codes.
- Current value and ATP on mutual fund and stock cards are rounded to whole rupees.

## [0.56.0] - 2026-12-29

### Added

- A one-time support card on Overview, shown about 14 days after the app is first opened. "Support" opens the existing Ko-fi / PayPal / UPI options and "Not now" closes it; after either button it never appears again. The state is kept in app settings only.

## [0.55.1] - 2026-12-29

### Changed

- Contact details in Settings and the privacy policy now show naksharatech@gmail.com instead of a placeholder.
- The privacy policy is now hosted at https://nakshara.vercel.app/finbalance/privacy (the policy text and the in-app link point there).

## [0.55.0] - 2026-12-29

### Added

- **BSE-only stocks** (about 2,300 companies that are not on NSE) in the stock search and prices. The price service has a new job that loads BSE's daily file for companies whose ISIN is not on NSE. NSE-listed stocks keep their NSE price. The stock page shows "NSE / BSE closing prices" instead of a fixed NSE label.

## [0.54.0] - 2026-12-29

### Added

- **Automatic & Google Drive backup** (Settings > Backup & Restore). Choose Daily, Weekly or Monthly; it runs when the app is opened after that time. Back up to this phone (newest 5 kept in the app folder) and/or to your own Google Drive, in a hidden app-only folder (`drive.appdata` scope, newest 5 kept). Back up now, and restore from the phone list or from Drive.
- Google account is asked for once (kept while the app runs, shown from a saved email); automatic backup no longer starts twice when Google's picker pauses and resumes the app.
- Test that every table (insurance, schedules, term policies) survives export and restore.

### Setup needed for Google Drive (once)

1. Google Cloud Console: create a project, enable the **Google Drive API**.
2. OAuth consent screen: External, add the scope `.../auth/drive.appdata`, add your Google accounts as test users (or publish).
3. Credentials: create an **OAuth client ID, type Android**, package `com.finbalance.app`, with the SHA-1 of the key that signs the APK (debug and release keys are different: add both).
4. Credentials: create an **OAuth client ID, type Web application**. Put it in `prices.env` as `GOOGLE_SERVER_CLIENT_ID=<that web client id>`; `make run`, `make build-debug` and `make build-release` pass the file to Flutter (or use `--dart-define-from-file=prices.env`).

### Privacy

- Privacy policy (docs and in-app) now describes the optional automatic backup and Google Drive upload.

## [0.53.0] - 2026-12-29

### Added

- **ATP** (average trading price: invested amount divided by units held) on mutual fund and stock cards, in the first row after Current value. Overall P&L moved to the second row with Today's P&L and IRR.

## [0.52.3] - 2026-12-29

### Fixed

- **Mutual fund and stock lists** no longer share their filter, sort and sold/redeemed toggle. Each tab keeps its own and remembers it when you switch back.

## [0.52.2] - 2026-12-29

### Changed

- **Overview charts** (Portfolio, Assets, Liabilities) list their categories in alphabetical order instead of by size.

## [0.52.1] - 2026-12-28

### Fixed

- **Term insurance** shows its numbers again on the Assets tab (invested and value are the premiums paid, no profit or loss) but is still left out of net worth, the Overview totals and charts, and the family totals. Policies saved by 0.49.0 are filled in when the app opens.

## [0.52.0] - 2026-12-28

### Added

- **Number of refunds** for insurance money back (in the Add insurance form and the Money back plan dialog). The plan stops after that many refunds and no longer needs a valid-until date. Leave it empty to end on the valid-until date as before.

## [0.51.0] - 2026-12-25

### Added

- **Stocks list** has a name filter, sort (name, cost, value, 1 day P&L %, return %) and a Sold section behind a button, like mutual funds. Active holdings come first. The filter text clears when you change tab.

## [0.50.0] - 2026-12-25

### Added

- **Font and text size** in Settings > Preferences. Fonts: System default, Sans, Serif, Monospace (built into the phone, nothing downloaded). Sizes: Small, Normal, Large, on top of the phone's own text size. **Reset to default** puts both back.

## [0.49.1] - 2026-12-25

### Changed

- **Overview Assets chart** now groups like the Portfolio chart: all mutual funds as one slice, all stocks as one, deposits by type, other assets as one.

## [0.49.0] - 2026-12-25

### Added

- **Term insurance** policy type in the Add insurance form. Premiums are still added automatically, but the policy is cover only: it is not counted in assets, net worth or the overview. The details page shows a "Term insurance" tag and the premiums paid.

## [0.48.1] - 2026-12-25

### Fixed

- **Insurance money back** is no longer added to the policy total. "Premiums paid + bonus" now counts premiums and bonus only; "Money back received so far" stays as its own line. Policies saved by earlier versions are corrected automatically when the app opens. Money back still counts as income in Activity.

## [0.48.0] - 2026-12-24

### Changed

- **Assets summary card** (mutual funds, stocks, PPF, NPS, insurance and the other categories) now shows Invested, Current value, Overall P&L (with %), Today's P&L (with %) and Overall IRR, in larger type that is easier to read. Today's P&L shows for holdings that have a daily price (mutual funds, stocks) and a dash otherwise.
- Amounts show short from ten thousand up (₹12K, ₹1.3L, ₹2.4Cr). The expand button beside the title switches to full amounts, the same switch as on the Overview.
- **Mutual fund and stock cards** in the list now spell out **Overall P&L**, **Today's P&L** (with %) and **IRR**, next to Invested and Current value. Labels are slightly larger.
- The summary card is no longer shown for **NSC**, as for FD and RD, which have their own details pages.

## [0.47.0] - 2026-12-24

### Added

- **Stock dividends.** The + button on a stock page now offers **Add dividend**: date received, dividend per share (optional, fills in the amount from the shares you held that day), amount received, tax deducted and notes. Dividends can be edited and deleted.
- A separate **Dividends** card on the stock's Overview: total received, last 12 months, yield on value and yield on cost (last 12 months of dividends), number of dividends and the last one. Transactions has a **Dividends** filter. Dividends are counted in the stock's IRR; they do not change shares or cost.

## [0.46.0] - 2026-12-24

### Added

- **Capital gains, for mutual funds and stocks.** The Overview tab now shows **Units in hand** (cost, value, P&L, average price, units held more than a year), **Units redeemed** (cost, proceeds, P&L) and **Capital gains**: short term (held 365 days or less) and long term (more than 365 days), each with units held, unrealised gain and realised gain. Sales use the oldest units first.
- **Stock page like the mutual fund page.** Overview, Transactions (All / Purchases / Sales, edit and delete) and Performance History (closing price chart with 1M / 3M / 6M / 1Y / ALL and trailing returns). The + button adds a trade; the menu removes the holding.

### Changed

- The mutual fund Overview value card is now the same card the stock page uses.
- Gains by the oldest-units-first rule can differ slightly from the holding's average-cost P&L after a partial sale.

## [0.45.0] - 2026-12-22

### Added

- **Stocks & ETFs.** The Stocks tab now works like Mutual Funds:
  - **Search** NSE stocks and ETFs by symbol or name (the search icon or the + button on the Stocks tab).
  - **Buy and sell** with date, quantity, price per share and charges. The price is filled in from the close on that date (or the last trading day before it) and can be changed. Trades can be edited or deleted.
  - **Holding page:** current price and today's change, quantity, average price, invested, current value, profit / loss and IRR, plus the list of trades.
  - **Prices** come from the FinBalance price service (NSE end-of-day closes, not live) and refresh with the NAVs. Holdings keep their last value offline. Stocks count in the Overview charts, lists and today's change like mutual funds.
  - Needs a build with the price service set (`PRICES_API_URL`, `PRICES_API_KEY`), as for NPS. Prices are not adjusted for splits and bonuses.
- Privacy policy: states that stock symbols and dates are sent to the price service.

## [0.44.7] - 2026-12-22

### Changed

- **Overview donut.** A soft shadow under the ring, the slice you touch pops out, and the centre of the donut shows the total: Net worth on Portfolio, Assets total on Assets, Liabilities total on Liabilities.

## [0.44.6] - 2026-12-22

### Changed

- **Portfolio chart** now combines assets and liabilities in one donut, grouped by type: Mutual Funds and Stocks & ETFs as one total each, every deposit type (FD, RD, PPF...) and loan type (Home Loan...) as its own slice, Other Assets and Other Borrowings as one total each. Assets are blues and greens, liabilities reds and oranges, each as a share of assets plus liabilities. The Assets and Liabilities tabs keep the per-holding split. A small key shows which colours are assets and which are liabilities.
- **Overview lists follow the chart tab.** Under the chart, the Assets tab shows only the assets list, the Liabilities tab only the liabilities list, and Portfolio shows both.

## [0.44.4] - 2026-12-22

### Changed

- **Overview charts.** The "Assets & Liabilities" tab is removed, and "Portfolio Assets" is now just **Portfolio**. The tabs are Portfolio (default), Assets and Liabilities.

## [0.44.3] - 2026-12-22

### Changed

- **Overview Assets chart:** every mutual fund, stock / ETF and deposit (FD, RD, PPF, NPS, Insurance...) is its own slice. Lent to Others and Other Assets are one total slice each. The **Liabilities** chart works the same way: every loan is its own slice (by its title) and Other Borrowings is one total.

## [0.44.2] - 2026-12-18

### Changed

- **Overview charts.** The Cash Flow chart is removed from Distribution & Analytics (cash flow stays in Activity). Two new charts: **Assets** (each holding, top 8 plus Others) and **Liabilities** (by category). The tabs are now Assets & Liabilities, Portfolio Assets, Assets, Liabilities.

## [0.44.1] - 2026-12-18

### Changed

- **Family overview cards.** Each member card now reads left to right as Assets, Liabilities, Net Worth (assets minus liabilities). Figures and labels are 2 sizes larger, and "P&L" is now "Overall P&L".

## [0.44.0] - 2026-12-18

### Added

- **Money back insurance.** The insurance form has a new **Policy type** dropdown: **Normal** (as before) or **Money back**. For money back you enter:
  - **Refund from**: the date of the first refund (any date; past refunds up to today are added automatically).
  - **Every**: a number and **Days / Months / Years** (for example every 5 years, every 6 months, every 90 days).
  - **Money back amount**: what you get back each time.
  - The refunds **end on the policy's valid-until date**, which is required for a money back policy. Changing the valid-until date later also ends the running refund plan.
- **Policy page:** a "Money back plans" section (add a plan to an existing policy, stop a running one), a **Money back** button for a refund you add by hand, and "Money back received so far". Every refund can be edited or deleted like any other entry.
- Money back received counts as income in Activity and adds to the policy's value, like bonus and interest.

## [0.43.2] - 2026-12-17

### Fixed

- **NPS contribution on an old date**: the NAV is looked up in FinBalance's price service first, but if the service only holds a few recent days (a NAV much older than the date is a gap, not the NAV in force) the app now asks npsnav.in instead of leaving the field empty.

- The **Add contribution** dialog now says so when a scheme has no NAV on or before the chosen date (for example the new "Direct" schemes, whose NAVs start on 28 Nov 2026), instead of just leaving the field empty.

- **No more "Could not fetch NAVs" for a scheme that didn't exist yet.** When FinBalance's price service holds a scheme's whole history and it starts after the chosen date, the app takes that as the answer and no longer asks npsnav.in (which could fail on some networks). It needs the price service's new `/nps/first` (deploy the Worker).

### Changed

- The family overview and member cards show **short amounts** (₹34L, ₹55.2K) everywhere, including each member's net worth, so all figures match.

## [0.43.1] - 2026-12-16

### Changed

- The **FD** and **RD** chips in Deposits no longer show the all-FD / all-RD summary card. Each deposit's own details page keeps its overview.

## [0.43.0] - 2026-12-16

### Added

- **Insurance** in Deposits (+ > Insurance, and the Insurance chip): a simple policy record like an RD. Fields: **name of the company**, **policy number**, **premium amount**, **how often** (monthly, quarterly, half-yearly, yearly), the **first premium date** and an optional **valid-until** date (it must not be before the first premium).
- **Premiums are added automatically** on their date. The first premium date can be any date: premiums from then up to today are added at once, then one each period on the same day (31st clamps to the month's last day), up to and including the valid-until date. Changing the valid-until date later also ends the running premium plan.
- **Policy page:** every entry (premiums, interest, bonus) can be **edited or deleted**, and you can add **interest** and **bonus received** entries. A premium plan can be stopped and another added with a different amount or frequency. The policy's value is premiums paid plus bonus and interest, so bonus and interest show as the gain.
- Bonus received is counted as income in Activity.

### Changed

- The Add / premium plan dialog asks how often the premium is paid; PPF / SSS deductions stay monthly.

## [0.42.0] - 2026-12-15

### Added

- **NPS NAVs now come from our own price service first, npsnav.in second.** The fin-balance-prices service keeps the official NPS CRA NAV file (and a copy of npsnav's days, so no day is missing). The app asks it for the scheme list, the latest and previous NAV (daily gain / loss) and the NAV on a past date, and only goes to npsnav.in directly when the service is not set up, offline, or has nothing. This is the first step of moving off npsnav.in (its data is CC BY-NC 4.0).
- The NPS page now has a **NAV source** line saying who answered the last refresh: "FinBalance price service", "npsnav.in (price service unavailable)" (the service is set up but failed or had nothing) or "npsnav.in (price service not set up in this build)" (the build has no URL / key).
- Set it at build time: `flutter build apk --release --dart-define=PRICES_API_URL=https://... --dart-define=PRICES_API_KEY=...`. Without them the app behaves as before (npsnav.in only).

### Changed

- Privacy policy (both copies) now says NPS NAVs come from FinBalance's price service first. Nothing personal is sent: only public scheme codes and dates.

## [0.41.4] - 2026-12-15

### Fixed

- **NPS "NAV as of" showed the day you refreshed, not the NAV's own date.** On 15 Dec it said "NAV as of 15 Dec" while the newest NAV published was Friday 11 Dec's, which made the daily gain / loss (correctly dated 11 Dec) look stale. "NAV as of" now shows the date of the newest NAV for the schemes you hold, so both lines agree. Until the next NAV is published (the NPS NAV for a day usually appears that evening or the next day) the daily gain / loss stays on the last published day.
- Refreshing NPS NAVs now also clears the NAV history held in memory, so a long-running app never shows an old day.

## [0.41.3] - 2026-12-15

### Added

- **Profit / Loss and Today's P&L on the family overview** (the profile selection page): the Family-Wide Financial Overview card shows the whole family's profit / loss on holdings and today's change, and each member's card shows their own. Profit / loss is current value minus invested across their assets; today's change is the units held times the latest NAV minus the previous NAV (shown as a dash until a fund has two NAVs). Amounts follow the hide-amounts eye.

## [0.41.2] - 2026-12-14

### Fixed

- **Saturday (and Sunday, Monday) NAV stayed one day behind.** A refresh early on Saturday found only Thursday's NAV (Friday's is published late) and the app then waited until the next morning. The app now knows the newest NAV it should have (yesterday, or Friday when yesterday was a weekend). If a fund is behind that, it asks again, at most every 3 hours, on app open, on opening a fund's NAV, when recording SIP installments and on the auto-refresh timer. Anything dated on a weekend uses Friday's NAV.

## [0.41.1] - 2026-12-11

### Fixed

- **"Lent this month" counted entries dated in a later month.** Anything dated after this calendar month (for example a ₹2,500 entry dated next month) showed up as lent / borrowed this month. It now counts only entries dated within the current month.
- Interest figures on the Assets and Lent to Others pages were worked out from only the latest 50 transactions, so they could be too low once you had more. They now use every transaction.

### Added

- Lent to Others and Other Borrowings top card: **Interest earned this month** and **Interest earned overall** (**Interest paid** on the borrowing side), from the interest entries you recorded.

- **Other Borrowings top card** now shows the whole picture: **Ongoing borrowing** (what is still owed, with the count), **Borrowed till now**, **Repaid till now**, plus interest paying / month, **Borrowed this month**, **Interest paid this month** and **overall**. The separate "Total remaining" card is gone from this tab (Loans keeps it).

### Changed

- The add / edit login form in Saved logins is a full screen with roomy outlined fields (not a cramped popup).

## [0.41.0] - 2026-12-10

### Added

- **Saved logins** (Settings > Security) for the usernames, passwords and sites of your MF, stocks, NPS, loan and bank accounts. Unlock with fingerprint, face or the phone PIN; it locks again when the app goes to the background or you tap the lock. Username and password are hidden behind an eye button (hidden again after 15 s) with a copy button that clears the clipboard after 30 s. Screenshots, screen recording and the recent-apps preview are blocked while it is open (Android).
- Entries are encrypted with AES-256-GCM in their own file; the key is kept in the Android Keystore. They are not in the database, so they are **not** included in backups and cannot be restored on another phone.

### Changed

- Android: the activity is now a fragment activity with AppCompat themes (needed for the biometric prompt). Privacy policy updated in both copies.

## [0.40.1] - 2026-12-10

### Added

- **Daily gain / loss on the NPS page**, for each NPS account: how much it moved on the latest NAV day (units x newest NAV minus the NAV before it), as an amount and a percentage with the NAV date. It is worked out from the scheme's NAV history, downloaded once a day per scheme you hold and kept, so it still shows offline. Accounts named APY don't show it.

## [0.40.0] - 2026-12-10

### Added

- **SIP installments are added automatically.** When the app opens or resumes, every installment whose date has come is recorded at that day's NAV (units and invested amount update). One already bought near that date for about the same amount (for example from a CAS import) is linked instead of bought twice. If the NAV history can't be downloaded (offline) it tries again next time.

### Changed

- **Closed SIP schedule periods are hidden** in the SIP schedule card and in Edit SIP Schedule; "Show N closed periods" reveals them. The edit screen's title now counts active periods.
- **Adding a schedule period closes every open one** (not only the latest) and restarts a stopped SIP, so two periods are never "ongoing" at once and a stopped plan runs again.

## [0.39.2] - 2026-12-10

### Changed

- **Charges on a mutual fund purchase or SIP** now come out of the amount you enter: Rs 1,000 with Rs 5 charges invests Rs 995 (units are worked out from Rs 995) and the cash paid stays Rs 1,000. The hint under the field shows this as you type. The one-time investment form (add a fund) works the same way.

### Added

- **A SIP schedule that starts in the past now takes its already-due dates.** Adding a schedule or schedule period from, say, 2 Dec when today is 10 Dec records the 2 Dec installment immediately at that day's NAV (later dates stay planned); before, only the next future date was shown. If the NAV for a date isn't available yet it stays upcoming and shows as due.
- **Delete any mutual fund transaction** (not only SIP ones) from its menu. Its units and invested amount are reversed; a sale gives the units back at the average cost.

## [0.39.1] - 2026-12-09

### Added

- **Rename an NPS / APY account.** The menu item "Change split" is now "Edit name / split" and the form lets you change the account name as well as the split.
- **Thank-you credit** in Settings → About (and the README) for Pradeep R, for being a huge part of making FinBalance what it is.
- **Entry count next to each financial year**, e.g. "FY 2026-27 (4)", in the NPS contributions list, the FD/RD/PPF/SSS/Bond ledgers and the year filter.

## [0.39.0] - 2026-12-08

### Changed

- **Deposits chips:** the **All** chip is back and is the default. Other chips (FD, RD, PPF, ...) appear only for the deposit types you hold.
- **+ Add in Deposits** (button and floating +) always opens a list of every deposit type (FD, RD, PPF, SSS, NSC, Bonds, NPS / APY), whichever chip is selected, and then shows the type you added.

### Fixed

- Content at the bottom of detail and form pages (NPS, FD/RD, PPF/SSS/Bonds, loans, SIP, lent money, Settings, imports) was hidden under the phone's navigation bar; they now keep clear of it.

## [0.38.0] - 2026-12-08

### Added

- **Totals tab** on the NPS page (next to Contributions and Cumulative): for each scheme, the amount invested, units held, latest NAV, current value and gain or loss.
- **Same amount every month** option in the NPS / APY form (also when changing the split): enter the monthly amount and the first date, and the contribution is added automatically on the same day each month, split by your percentages, using that day's NAV. Past months are filled in. It runs when the app opens or resumes, needs internet, and tries again if offline. Turn it off in the same form.

### Changed

- NPS is now called **NPS / APY** (Deposits chip, Add button, holding cards). The account name field is empty with a hint for NPS Tier I or APY, and explains that APY accounts should be named APY.
- The Cumulative units tab is shortened to Cumulative so three tabs fit.

## [0.37.0] - 2026-12-07

### Added

- **Import NPS statement (PDF)**: from the NPS page menu or Settings → Import. Choose the NPS account you added, select the PDF and type its password. For each scheme in the statement you choose which of your account's schemes it belongs to (a first guess is made from the fund manager), and every contribution is added with the statement's own amount, date, NAV and units. Importing the same statement twice skips what is already there. A **?** button explains how it works.
- Settings → Data Synchronization shows an **NPS NAVs** line with the last update time and any error from Sync Now.

### Changed

- Sync Now updates NPS NAVs even when the mutual fund part fails, and says which part worked.

### Fixed

- Restoring a backup made before 0.36.0 converts its NPS percentages to the new decimal format. Backup and restore already included the NPS tables; tests now cover it.

## [0.36.1] - 2026-12-07

### Fixed

- NPS Cumulative units tab showed units 100 times too small (e.g. 0.33 instead of 33.0000); display only, values were already correct.

## [0.36.0] - 2026-12-07

### Added

- **NPS percentages accept decimals** (for example 33.5 and 66.5). They must still total exactly 100. Existing whole-number splits are converted automatically.
- **Edit an NPS contribution** (amount, date, NAVs) from the menu on each contribution. The money keeps the split it was added with and the units are recalculated.
- NPS page ledger now has two tabs: **Contributions** (by financial year, with Edit and Delete) and **Cumulative units** (for each scheme, the units added by every contribution and the running total). The All / Interest filter is gone because NPS has no interest entries.

### Changed

- **NPS NAVs now follow the mutual fund refresh setting**: same daily/weekly/manual policy, and when it is set to manual they update only when you press Sync Now. Sync Now in Settings refreshes mutual fund and NPS NAVs together; the NPS page also has its own Refresh button. There is no separate timer, and the NPS refresh never touches mutual fund data.

## [0.35.3] - 2026-12-04

### Fixed

- **NPS scheme search** no longer slides off the top of the screen when the keyboard opens, and the scheme list fills in as soon as it loads (it used to stay empty if it opened before the list arrived). It shows "Loading schemes…" and a Try again button when offline.
- **NPS contribution NAVs** are fetched together for the chosen date and shown automatically; the request now identifies the app properly (the NAV service refused the default one), and if it still fails you see a message and can type the NAVs. Each scheme's name sits above its NAV box so it is readable.
- The mutual fund **search icon** at the top of Assets now shows only on the Mutual Funds tab.

## [0.35.2] - 2026-12-04

### Fixed

- Phones that already installed 0.35.0 stayed on a blank NPS screen; the NPS tables are now checked and created every time the app opens.
- Deposit chips now list the built ones first (FD, RD, PPF, SSS, NSC, Bonds, NPS), so NPS and Bonds no longer need a long scroll.
- Opening NPS (the + Add NPS button) showed a blank screen on phones that already had the app, because the NPS tables were only created on fresh installs. Existing installs now get them on first launch; no data is lost.

## [0.35.0] - 2026-12-04

### Added

- **NPS** under Deposits. Create an NPS account, pick several schemes and give each a percentage (must total exactly 100). Nothing is credited automatically: add each contribution by hand (amount and date, past dates allowed). It is split by the percentages, each part is converted to units using that scheme's NAV on that date (fetched, or typed in if offline), and the account shows invested, current value and gain.
- Changing the split affects only contributions added afterwards; earlier ones keep the split and NAV they were made with. Contributions are listed by financial year and can be deleted.
- NPS NAVs refresh with the mutual fund NAV refresh (app open / resume after 3:00 AM) and with a Refresh button on the NPS page. Source: npsnav.in (data licensed CC BY-NC 4.0).
- Privacy policy updated to mention NPS NAV downloads (still no personal data sent).

## [0.34.0] - 2026-12-04

### Added

- **Transactions section on every deposit page** (PPF, SSS, Bonds, FD, RD, NSC): money paid in and interest earned sit in two side-by-side columns, grouped under **financial year** headings (April to March) that show that year's totals. A **All / Invested / Interest** filter and a **year filter** (when there is more than one year) narrow the list. PPF/SSS/Bond entries keep their edit and delete menu.
- **Hide amounts.** An eye icon on the family overview screen masks every amount (₹ ••••••) and shows them again; the choice is remembered.

### Changed

- **Family overview screen is more compact.** The logo moved into the top bar next to the icons, removing the empty space above, so the overview card and more profiles are visible without scrolling.

## [0.33.1] - 2026-12-01

### Changed

- **Bonds (RBI Floating Rate Savings Bond 2020)** now work like SSS: minimum ₹1,000 with no upper limit, always 7 years (maturity follows the purchase date), and interest is entered by hand with its own date and amount on the bond page. No rate tracking, no automatic or half-yearly posting, no monthly deduction. "Buy more" adds another purchase; every entry shows in the Activity ledger and cash flow.

### Fixed

- Holding cards no longer overflow on narrow phones with large amounts (the Invested / Current Value / P&L row shrinks to fit).

## [0.33.0] - 2026-12-01

### Added

- **FD tab + now offers FD, NSC and Bonds.** Pick one and the form opens; the chip switches to it so the new record is visible.
- **NSC** works exactly like an FD (own chip, own cards, maturity date, cumulative or interest payout).
- **RBI Floating Rate Savings Bond 2020** under **Bonds** (see 0.33.1 for the final behaviour).

### Changed

- Ledger wording for deposit entries is now "Deposit" / "Interest" (it said "FD" for every kind).

## [0.32.0] - 2026-12-01

### Added

- **Lend more / Borrow more.** On a person's page in Lent to Others and Other Borrowings, add another amount on any date to the same record. One history per person; the total and the outstanding amount grow, and each addition shows in the Activity ledger and this-month status cards. Added entries can be edited or deleted from the history.
- **Dates on cards.** Lent to Others and Other Borrowings cards show the lend/borrow date and the repayment date if entered. Loan cards show the date taken and the end date.

### Changed

- Editing a lent/borrowed record changes only its first amount; later amounts are managed on its page.

## [0.31.0] - 2026-11-30

### Added

- **PPF / SSS monthly deduction plans.** Add a plan with an amount, a first date (any date, including years ago) and how it ends: no end, **to a date**, or after a **number of installments**. Deductions from the first date up to today are added automatically and then one each month. **Stop** a plan and add another with a different amount or day; deductions already added stay. Plans are managed on the account page and can be set up when adding the account ("Same as the opening deposit" fills the amount and next month's date). They update the Activity ledger, cash flow and balance.
- **Status cards** at the top of **Lent to Others** (interest receiving per month, lent this month), **Other Borrowings** (interest paying per month, borrowed this month) and **Loans** (interest paying per month, total EMI per month, loans taken this month).
- **Edge-to-edge display**: the app now extends behind the phone's status bar (transparent, still visible) so it uses the full screen.
- Deposit cards (FD, RD, PPF, SSS) show their **maturity date** and the time left.
- Activity: every asset transaction carries an **Investment** tag, and the category filter groups all asset categories under **Investment** (with "All Investments").

### Changed

- The **All** chip is gone from Deposits; it opens on FD.
- Fixed the cash flow breakdown showing "General" for loan and lending entries other than repayments.

## [0.30.1] - 2026-11-27

### Fixed

- **Ledger category for deposits.** PPF and SSS entries were filed under "Bonds". They now use their own PPF and SSS categories, and FD and RD use "Fixed & Recurring Deposits". Existing PPF, SSS, FD and RD records, their ledger entries and schedules are corrected automatically when the app opens.

### Changed

- **Monthly deduction can start on any date**, including years ago. Deductions from that date up to today are added automatically, then one each month. A **"Same amount and day as the opening deposit"** option repeats the opening deposit monthly without entering the details again.
- **One deposit type** on PPF and SSS: the separate "Voluntary deposit" button is gone. Older voluntary entries show as Deposit and still count.
- **Deposits are ordered by nearest maturity date**, then deposits without a date, then matured ones.

## [0.30.0] - 2026-11-27

### Added

- **PPF and SSS accounts** under Deposits. Add an account with its opening date, an optional opening amount, bank, maturity date (defaults to 15 years for PPF and 21 for SSS) and an optional **regular monthly deduction** that posts a deposit automatically on that day. On the account page add **deposits**, **voluntary deposits** and **interest credited** (amount and date each); every entry can be edited or deleted and the balance is recalculated.
- **Edit any mutual fund transaction** from its menu on the Transactions tab, not just SIP installments. Cost and units follow the change; a sale keeps the average cost per unit and cannot exceed the units held.
- **Days** as a tenure unit for FD and RD (next to Years and Months). Estimates and the maturity date use the exact days.
- **Insurance** in the Deposits categories.

### Changed

- The **All Assets** tab is hidden (swiping no longer lands on it).
- Deposits chips without a feature yet (NSC, Tax Saving Bond, KVP, EPF, Bonds, Gold, NPS, Insurance) show "Coming soon" instead of "No deposits added".
- **+ Add PPF** / **+ Add SSS** appear only inside their own chips, like FD and RD.

## [0.29.13] - 2026-11-26

### Fixed

- **SIP installment editing now appears in the app**: Edit (date and amount) is in each installment's menu on the SIP details screen. In 0.29.12 it had been added to a screen the app never opened.

### Removed

- Unused code: 9 unreferenced widgets/dialogs (old SIP, holding and profile widgets) and 21 unused helper methods in the account, category, valuation, SWP, NAV and formatting code.

## [0.29.12] - 2026-11-26

### Added

- **SIP installments can be edited** (date and amount) from the installments sheet. Recorded installments also update their linked investment; units follow the saved NAV.
- SIP installment dates that fall on a **Saturday or Sunday move to the following Monday** when a schedule is created or an installment is edited. Existing installments are not changed.

### Changed

- **Deposits**: no add button under "All". The FD chip shows **+ Add FD** (opens only the FD form) and the RD chip shows **+ Add RD** (only the RD form); other deposit chips have no add button for now.

## [0.29.11] - 2026-11-24

### Changed

- Fixed and recurring deposits can now be edited; their forms follow the app's standard save-button and field layout.
- Deposit details now include estimated interest and maturity amount.

## [0.29.10] - 2026-11-24

### Added

- Fixed and recurring deposit forms with maturity estimates, rate/compounding, tenure, tax-saving, bank and account-holder details.
- FD deposits and RD installments are recorded as investment outflows; non-cumulative FD interest is posted as income. Due RD entries catch up when the app is next opened or resumed.

## [0.29.9] - 2026-11-24

### Changed

- Lent to Others and Other Assets can now be switched when editing a record.
- EPF, Bonds, Gold and NPS are grouped under Deposits in the Assets tab.

## [0.29.8] - 2026-11-24

### Fixed

- Android release builds now use the supported optimized ProGuard configuration, while preserving the notification library rules required by release builds.

## [0.29.7] - 2026-11-23

### Added

- **Mutual Funds page**: funds are listed A to Z. Funds you still hold are under **Active** with a total (cost and value); fully redeemed funds go to a **Redeemed** section with its own total, hidden behind a Show / Hide button. A name filter and a sort dialog (Name, Cost, Value, 1 Day P&L %, Return %; ascending or descending) sit above the list.
- **Deposits** tab: sub-category chips for FD, RD, PPF, SSS, NSC, Tax Saving Bond and KVP. The Overview still shows just **Deposits**.
- Adding from the Lent to Others / Other Assets tabs lets you choose **Lent to Others** (default) or **Other Assets** (a plain record with name, amount, date and notes). Other assets can be edited by tapping them.

### Changed

- "Other Deposits" is now **Deposits**; FRD and POSS are no longer offered (existing FRD / POSS records stay under Deposits).

### Fixed

- Saving an edit to a lent / borrowed record showed "Missing type parameter" (the reminder library failing in release builds). Release builds now keep the library's type information (new `proguard-rules.pro`), and a reminder problem can no longer make a save look like it failed.

## [0.29.6] - 2026-11-21

### Added

- SIP installments can be marked skipped, unmarked, or deleted.
- SIP transaction rows can be edited or deleted from the Mutual Fund details page.
- Future mutual-fund holdings are shown as Planned and placed after active holdings.
- SIP schedules have separate add, edit, pause/resume, and close controls.
- SIP details show recent/current installment status and the number through the lifecycle card.

## [0.29.5] - 2026-11-21

### Added

- Lent and borrowed records can now store an interest due date and interest amount.
- The details screen shows the saved due date and amount, and the Record interest action prefills both values.
- Android reminders are scheduled on the interest due date for lent and borrowed money records.
- Reminder settings and due-date details can be edited from the existing lent/borrowed Edit form.

## [0.29.4] - 2026-11-20

### Fixed

- **Personal overview**: fixed-deposit naming is replaced by **Other Deposits** in the grouped category view.
- **Asset and liability lists**: active and non-zero records stay first; closed, settled or fully redeemed records move to the end.
- **Mutual Funds page**: removed the SIP schedules section.
- **Lent/borrowed amount edits**: the opening Activity ledger transaction is now updated or created when an existing record has no opening entry.

## [0.29.3] - 2026-11-20

### Fixed

- **Lent / borrowed money history**: interest and principal entries can now be edited or deleted; LIFO history puts the newest record first.
- **Opening amount updates**: editing a lent or borrowed amount now updates the original Activity ledger entry as well as the outstanding balance.
- **Deleting records**: deleting a lent or borrowed record removes all of its linked entries from Activity, instead of leaving unlinked transactions behind.
- **Lent-to-others summary**: the Assets category now shows interest recorded, outstanding amount and total lent, instead of investment P&L / IRR cards.

## [0.29.2] - 2026-11-18

### Changed

- **CAS import**: the Import button is pinned at the bottom of the screen, and while a file is being read or imported the whole screen dims with a loader in the centre.
- **Overview**: the Assets list shows EPF, NPS, Bonds, Gold, Lent to Others and Other Assets as a single "Other Assets" row (categories elsewhere are unchanged).
- **Lent / borrowed money**: optional end date ("Expected back by" / "To be repaid by"), and a clearer interest choice (None / % per month / % per year, then the rate).

### Added

- Edit for lent / borrowed money records (name, amount, date, end date, interest, notes), from the details page menu.

## [0.29.1] - 2026-11-18

### Fixed

- **CAS import** now reads the KFintech statement layout (`Folio No : …`, `Opening Unit Balance` without a colon, `Closing <date> Unit Balance`, `Total Cost Value : INR …`, and a previous row's date printed in front of the next row). All folios of the failing statement now reconcile.

### Added

- Links to the KFintech and CAMS statement request pages on the CAS import screen.

## [0.29.0] - 2026-11-18

### Added

- **Money you borrowed from or lent to a person**, with a simple form (name, amount, date, optional interest) and no EMI, maturity or tenure. Interest can be per month or per year and is worked out on the amount still outstanding, so after a part payment it drops. The details page lets you record money returned / repaid (reduces the amount) and interest paid / received (does not), and shows the monthly interest and the interest paid so far. Interest-only payments with the principal untouched are supported for as long as you like.
- **Liabilities has two swipeable tabs, Loans and Other Borrowings**, each with its own Ongoing / Closed / All filter and Add button; tapping a row of the Overview category list opens the matching tab.
- **Assets has a new "Lent to Others" tab** (with its own + button) for money you gave to someone.
- **All of these appear in Activity and Cash Flow:** money borrowed and interest/principal received count as inflow, repayments and interest paid as expenses, and money lent as an outflow, each with a readable name.

### Changed

- **Amounts show as K / L / Cr from ten thousand** (₹10K, ₹1.5L, ₹2.4Cr) by default everywhere they were compact, including the profile's invested and current values; the arrows button on the Overview shows full amounts for all of them.
- **PLI / Insurance category removed** (existing PLI items appear under Other Assets).
- The loan form is for loans only; Other Borrowings use the new simple form.

### Fixed

- **A SIP starting in the future no longer deducts this month.** Entering a SIP with a future start date (for example 3 Dec while it is November) now only plans the installments; nothing is recorded until each date arrives.
- **CAS import:** a folio that does not reconcile now says how many units were read against the statement, so a missing row is easy to spot.

### Testing

- Lending and borrowing flows, cash flow classification, K / L / Cr formatting.

## [0.28.0] - 2026-11-17

### Fixed

- **CAS import: "Units do not match the statement closing balance, skipped".** The statement's page watermark leaks stray characters onto some rows (for example "ive- L" or ".5" after the balance), so those rows were not read and the units no longer added up. Such rows are now read, and every folio in the 13-page CAMS statement reconciles.
- **CAS import dropped genuine twin rows.** Two SIPs on the same day with the same units (common when two SIPs share a date) were treated as duplicates; both are now imported, while re-importing the same file still skips what you already have.
- **Active profile no longer jumps to another account.** The saved profile is loaded at launch (not on first use), a profile you pick while it loads is not overwritten, and an archived or missing saved profile falls back to the default. The CAS import screen now imports into exactly the profile it shows.

### Changed

- **Personal Overview:** the totals show in lakh / crore with a toggle (arrows icon on the net worth card) to show full amounts.
- **Return and XIRR are replaced by Today's P&L** (units x the change between the latest and previous NAV of each fund).

### Testing

- Rows with watermark text, twin SIPs, and the daily P&L calculation.

## [0.27.2] - 2026-11-17

### Fixed

- **The first EMI is due on the loan's start date.** A loan starting 3 Jan 2026 now shows January as paid (it used to start a month late and show "Not recorded"). Existing auto-deducting loans pick up the missing first month on the next launch.
- **Months left follows the balance and EMI:** ₹5,000 left at ₹2,500 a month shows 2 months, not the months to the end of the term.
- **Loan repayments count in Cash Flow and Activity.** They are outflows (listed as "Loan Repayments" in the expense breakdown, in Total Outflow and in the Overview cash flow chart) and are listed as "Loan Repayment", not "Credit Card Dues". They also show under the Expenses filter.
- **Schedule months after an early payoff** show **Preclosed** instead of "Upcoming" or "Not recorded".

### Testing

- First EMI on the start date, month-end clamping and months left.

## [0.27.1] - 2026-11-17

### Changed

- **New loans backfill their past EMIs.** Add a loan with a start date in the past (e.g. 1 Jan 2026, ₹30,000, ₹2,500 a month) and every EMI since then is marked paid in Payments and Schedule, the balance is reduced to match, and the EMI keeps deducting automatically on the same day each month. Enter the full amount as the balance for a new loan. If you enter a balance lower than the sanctioned amount it is treated as already current and only future EMIs are deducted.
- **Other Borrowings** (money lent to a friend and the like) are never auto-deducted; use Record payment.
- **Support the Developer is now at the top of Settings.**

### Added

- **Support button** (heart icon) on the personal Overview and the family overview; it opens Settings, where the support card is first.

## [0.27.0] - 2026-11-16

### Changed

- **Overview amounts use lakh / crore** (₹1.5L, ₹2.4Cr) above one lakh, like the family overview.
- **Assets & Liabilities chart** now shows just total assets against total liabilities (no per-category slices).
- **Category list on Overview:** "Fixed Income" and "Loans" are single rows; the sub-categories under them are gone.
- **Family net worth is centred** on the profile picker.
- **Settings > Preferences:** removed the Display Currency option (the app is rupees only).

### Added

- **Loans deduct their EMI automatically** every month on the start-date day (not for Other Borrowings, which you record yourself with amount and date). Only EMIs falling after the loan was added to the app are deducted, because the balance you enter is already current.
- **EMI and tenure fill each other:** leave EMI blank and it is calculated from amount, rate and tenure; leave tenure blank and it is calculated from the EMI.

### Testing

- EMI/tenure maths and the auto-EMI posting; widget tests updated for the simpler Overview.

## [0.26.0] - 2026-11-17

### Changed

- **Loan cards now match the SIP cards:** each card shows only the main facts (name, type and lender, EMI and months left, the remaining amount and a status badge). Tapping the card opens the details; the three-dot menu on the card is gone.
- **Loan details match the SIP details:** actions (Edit, Close, Delete) are in the app bar menu, Record payment is the + button, and the page has **Overview**, **Payments** and **Schedule** tabs. Overview shows the remaining balance, a repaid progress bar and all loan facts; Payments lists recorded repayments; Schedule shows each month's EMI against what was paid (Paid, Partial, Not recorded, Upcoming).

### Added

- **Ongoing / Closed / All filter** on the Liabilities screen (Ongoing by default, with counts). Closed loans are now viewable instead of disappearing.

### Fixed

- **A loan whose term ended but still has a balance was labelled "Closed" and counted in full.** It is now "Term ended" and stays in the totals with its **remaining** amount only; only loans that are closed or fully repaid are labelled Closed and leave every total (home overview, profile cards, Overview, Liabilities summary).
- **Family-wide overview included archived profiles**; totals now cover visible profiles only.
- Removed the leftover "Upcoming Milestone" badge from the Overview liabilities block.

### Testing

- Loan status and total rules, archived-profile exclusion, and a widget test for the card, filter and tabbed details.

## [0.25.5] - 2026-11-16

### Fixed

- The Liabilities header ("Loans & Borrowings" + Add Loan button) overflowed on narrow screens; the title now shrinks with an ellipsis.

### Testing

- Updated four stale widget tests that still expected the old liabilities placeholder, "Upcoming" labels and no Add button on Liabilities. All 197 tests pass.

## [0.25.4] - 2026-11-15

### Fixed

- Fixed family-wide overview and per-profile cards showing zero liabilities.
- Added Indian compact amount formatting for lakh and crore values.
- Added loan term status, maturity, remaining-month, pending-balance, and month-by-month repayment details.
- Added a selectable payment date when recording repayments; payments reduce the loan balance and close it when fully paid.

## [0.25.3] - 2026-11-15

### Fixed

- Made Android release builds reliable on memory-constrained machines by disabling the Gradle daemon and limiting Gradle workers to one.

### Testing

- Verified with `make build-release`; release APK generated successfully.

## [0.25.2] - 2026-11-15

### Fixed

- Fixed home and profile liability summaries not updating because the home screen watched assets only.
- Added loan editing, repayment recording with balance updates, monthly payment history, close, and delete actions.
- Loan repayment transactions now use their recorded date for profile activity and monthly totals.

### Testing

- Verified with `flutter analyze` and targeted liability/database tests.

## [0.25.1] - 2026-11-13

### Changed

- CAS imports now ask for confirmation before importing a holdings-only Consolidated Account Summary, which is recorded as one opening entry per investment without transaction history.
- Synchronized the application version across the package metadata, Settings > About, README, and changelog.

### Testing

- Verified the changed Flutter screen with `flutter analyze`.

## [0.25.0] - 2026-11-13

### Added

- **Loan liability tracking:** Add and manage active loans from the Liabilities tab or the context-aware add button.
- **Loan details:** Record the loan name, loan type, bank or finance institution, outstanding balance, sanctioned amount, start date, interest rate, interest rate type, EMI, tenure, and notes.
- **Liability summary:** View total outstanding debt and a list of active loans with lender, interest, EMI, and tenure details.

### Changed

- Enabled liability persistence in the Drift database with schema version 6 and a safe migration for existing installations.
- Replaced the Liabilities milestone placeholder with the working loan list and add-loan workflow while preserving the existing application styling.

### Testing

- Regenerated Drift database code and verified the affected Flutter files with `flutter analyze`.

## [0.24.0] - 2026-11-12

### Fixed

- **NAV did not refresh after 3:00 AM.** The check only ran when the app was cold-started (and only after a profile was opened), so an app that stayed open or in the background never refreshed. It now runs app-wide: when the app opens, every time it returns to the foreground, and at the next due time while it stays open. Android does not let an idle app run at 3:00 AM, so "due" means the first moment the app is opened or resumed after 3:00 AM.
- **Offline handling:** when two schemes in a row cannot be fetched the run stops instead of waiting out timeouts for every scheme, retries after 10 minutes while the app is open, and does not advance the "last sync" marker when nothing was updated. Settings > NAV shows the outcome ("failed at 03:05: no internet connection ... will retry").
- **Switch Profile did nothing** when Settings was opened from the start page (the app was already on the profile picker underneath). The profile menu now also closes any screen opened on top.
- **CAS import said "No mutual fund folios found"** for a CAMS **Consolidated Account Summary** (a holdings list without transactions). Both statement types are now read.

### Changed

- **Profile menu:** shows up to 3 profiles to switch to directly (the active one first, with a check mark). With more than 3, "Show more (N)" opens the home screen listing everyone. The old "Switch Profile" entry is gone.
- **CAS import:** choose the profile to import into (defaults to the current profile). A summary statement imports each folio as one opening lot (units and cost as printed, dated the "as on" date); it is skipped for a holding that already has transactions so numbers are never doubled.

### Testing

- Summary parser and import, offline NAV sync (stops after two failures, marker not advanced), updated profile menu test.

## [0.23.0] - 2026-11-10

### Added

- **Backup & Restore now work** (Settings > Backup & Restore). Export writes every profile, holding, transaction and setting to one JSON file at a place you choose; Import replaces all current data after a confirmation. The file is validated first (app name, schema version, foreign keys), so a wrong file changes nothing. Backups are not encrypted.
- The Indian flag now waves like the Karnataka flag (same lightweight painter, still when system animations are off). This replaces the static flag added in 0.22.0.

### Fixed

- Mutual funds added by the CAS import, the add-investment dialog and SIP installments were filed under **Bonds** (the alphabetically first asset category). They now use **Mutual Funds & SIPs**, and existing misfiled funds are corrected once at app start.
- Cash flow (Activity and Overview) ignored SIP lines (`sip_investment`), so imported SIPs did not appear as investment outflow. They are counted now.
- The **+** button on Assets shows only on All Assets and Mutual Funds; other categories have no add flow yet, so it no longer opens the mutual fund search there.

## [0.22.1] - 2026-11-10

### Fixed

- Release builds are signed with one fixed key (`android/key.properties` + keystore, both git-ignored) instead of each machine's own debug key. Android refuses to update an app signed with a different key, which broke updating a build made on another computer. Without `key.properties` the build still falls back to the debug key.
- Version bumped to `0.22.1+22` (built and installed as `0.21.1+22` before the 0.22.0 changes were merged; the git commit message still says 0.21.1); the number after `+` must increase for every release or Android rejects the update.

### Notes

- Copy `android/key.properties` and `android/finbalance.keystore` to any computer that builds releases, and back them up outside the repository. Losing the key means testers must reinstall.

## [0.22.0] - 2026-11-07

### Added

- **Indian flag branding:** Added a static Indian tricolor to the left of the FinBalance name while retaining the waving Karnataka flag on the right.

### Changed

- **Family overview layout:** Family assets and liabilities now appear above Family Net Worth on the profile selection screen.
- **Liability styling:** Family liabilities use the application liability red color for clearer balance-sheet grouping.
- **Daily NAV refresh timing:** Daily refreshes are now eligible at the next local 3:00 AM after the previous sync. The existing sync-on-launch behavior remains, and weekly/manual policies are unchanged.
- **Settings copy:** Daily NAV policy labels now show `3:00 AM` instead of `24 Hours`.

### Testing

- Updated NAV policy coverage for the 3:00 AM schedule.
- Branding widget tests and `flutter analyze` pass.

## [0.21.0] - 2026-11-06

### Added

- **Import from CAS PDF** (Settings > Import). Pick a CAMS + KFintech Consolidated Account Statement; it is opened and parsed on the device (password prompt for protected files, never stored). Each folio is parsed into its transactions, matched to an AMFI scheme by ISIN, and shown in a preview with opening/closing units and cost. A folio is imported only when opening units plus the statement's movements equal its printed closing balance and its scheme is found.
- Mapping: SIP/systematic lines to `sip_investment`, purchases to `investment_purchase`, redemptions, switch in/out, SWP, dividend payout/reinvestment accordingly; stamp duty and STT lines are added to the charges of the line above, so amounts match what you paid.
- Units held before the statement period are added as one opening lot, costed from the statement's printed total cost.
- Re-importing is safe: rows with the same date and units on a holding are skipped.
- Dependencies: `syncfusion_flutter_pdf`, `file_picker`. Tests: parser, merge across folios, repeat import.

### Notes

- FinBalance keeps one holding per scheme, so several folios of the same fund (for example demat and non-demat) are combined into one holding; the folio is kept in each transaction's note.
- If the statement contains redemptions, the cost of the opening lot cannot be derived and is imported as 0; edit the holding if you know it.
- SIP schedules are not created; only the history is imported.
- Privacy policy (docs and in-app, identical): states that the CAS file stays on the device.

## [0.20.0] - 2026-11-05

### Added

- **In-app updates for testers.** On launch (silently) and from **Settings > Support > Check for Updates**, the app asks the GitHub Releases API of `AmruthLP12/fin-balance` for the latest release. If its tag is newer than the installed version, a dialog shows the version, size and release notes with **Remind me later** and **Download & install**. The first `.apk` asset is downloaded with a progress bar, its size is checked, and Android's installer is opened. "Last checked" is shown in Settings.
- Android permission `REQUEST_INSTALL_PACKAGES` (Android asks the user to allow installs from FinBalance once).
- Dependencies: `package_info_plus`, `open_filex`.
- Test: version comparison.

### Changed

- `pubspec.yaml` version is now `0.20.0+20` and matches the release tag; the Settings version label reads the installed version instead of a hard-coded `1.0.0`.
- Privacy policy (docs and in-app, identical): states the GitHub update check and download.

### Notes

- Releases must keep an `.apk` asset and a `vX.Y.Z` tag, and must be signed with the same key as the installed app or Android refuses the update. The release build currently uses the debug key, so build every release on the same machine (or set up a release keystore).

## [0.19.0] - 2026-11-05

### Added

- **Waving Karnataka flag** (yellow over red) next to the FinBalance name wherever the full logo is shown (app bars, profile selection page, Settings > About). It is drawn with a lightweight painter (about 20 strips, one repaint boundary) and stands still when the system "remove animations" setting is on.
- **Fixed Income category** grouping PPF, NSC, KVP, SSS (Sukanya Samriddhi), POSS (Post Office Savings), FD, FRD (Flexi Recurring Deposit) and RD. It is one tab on the Assets screen and one expandable-style block on the Overview (the group row plus a row for each instrument, empty ones included). Existing `fixed_deposit` and `recurring_deposit` holdings are included automatically.
- **Loan types:** Home, Car, Business, Loan Against Property, Term, Education and Other loans grouped under **Loans**, plus a separate **Other Borrowings** entry. The add-liability form offers the same options. Older liabilities with other types (e.g. credit card) are shown under Other Borrowings.
- Tests: a `flutter_test_config.dart` that turns the flag animation off so `pumpAndSettle` still settles.

### Changed

- Category definitions now live in `asset_categories.dart` as groups (`assetGroups`, `liabilityGroups`, `groupOf`); standalone Fixed Deposits, Recurring Deposits and PPF tabs are replaced by Fixed Income.

## [0.18.0] - 2026-11-04

### Added

- **More asset categories:** PPF, EPF, NPS, PLI / Insurance, Bonds, Recurring Deposits and Other Assets join Mutual Funds, Stocks & ETFs, Fixed Deposits and Gold. They appear as tabs on the Assets screen and as rows in the Overview category list (single shared list in `asset_categories.dart`). Only mutual funds can be added today; the others show a "planned" empty state.

### Changed

- **Assets tabs:** "All Assets" is now the first tab, and the tab row scrolls so the selected tab (by tap, swipe or an Overview shortcut) is always in view.
- **Overview net worth card merged with the portfolio summary:** one card now shows Net Worth, Total Assets and Total Liabilities side by side (real liabilities total, no "Upcoming" label), then Invested, Current value, Profit / Loss, Return and XIRR beneath. Nothing was dropped; the separate summary card is gone.

## [0.17.0] - 2026-11-04

### Added

- **Support the Developer (Settings):** optional Ko-fi, PayPal and UPI support. UPI opens a sheet with an on-device generated QR code (`qr_flutter`), the UPI ID with a copy button, and an "Open UPI app" button. The card states that FinBalance is free with no ads or paid features and that we will try to keep it that way for as long as community support allows. Nothing is unlocked by supporting.
- **Settings button on the profile selection (start) page.** The Settings screen shows a back button when opened this way.
- **Swipe between Assets categories:** swipe left/right on the Assets tab to move between Mutual Funds, Stocks & ETFs, Fixed Deposits, Gold and All Assets.
- **Tests:** `holdings_list_card_test.dart`.

### Changed

- **Overview category list now shows every category, including empty ones** ("Nothing added yet", no amount), in a fixed order: Mutual Funds, Stocks & ETFs, Fixed Deposits, Recurring Deposits, Gold; Home Loan, Vehicle / Auto Loan, Personal Loan, Education Loan, Credit Card Due, Other Borrowing.
- **Removed the "Total Liabilities ₹0 • Upcoming" block** from the Overview net worth card.
- **Privacy policy (docs and in-app, identical):** Section 7 is now "Third-Party Services, Advertising & Voluntary Support". It states there are no ads, paid features or in-app purchases, the intent to stay ad-free and free as long as support allows (not a guarantee), that support links open externally, that no payment data is seen or stored, and that the UPI QR is generated on-device.
- Android: `<queries>` entry for the `upi` scheme.

## [0.16.0] - 2026-11-04

### Added

- **Category breakdown on the profile Overview:** below the charts, active assets and liabilities are grouped by category (Mutual Funds, Stocks & ETFs, Fixed Deposits, Gold, Home Loan, Personal Loan, ...) with item count and total per category, plus a total for Assets and for Liabilities. Tapping an asset category opens the Assets tab on that category; a liability category opens the Liabilities tab (shared `mainTabProvider` / `assetsCategoryRequestProvider`).
- **Automatic NAV refresh once per launch** when due under the NAV refresh setting (daily / weekly / manual). Previously the setting only controlled the manual button and no automatic refresh ran.
- **Tests:** `nav_cache_test.dart` (history downloaded once, fresh cache never hits the network, manual policy).

### Fixed

- **Developer Portfolio and Hosted Policy links** (Settings and Privacy Policy screens) now open in the browser via `url_launcher` instead of only showing a toast; a toast is shown only if the link cannot be opened. Added the Android `https` `<queries>` entry.
- **Missing NAV for old SIPs / back-dated transactions:** the scheme cache was returned whenever a latest NAV existed, so full history was never downloaded for a scheme first cached through search, the transaction form or a refresh. Full history is now downloaded once per scheme (tracked in app settings) whenever a caller needs it, including the transaction form and the "Retry" valuation button on SIP details.
- **Stale detail cache:** scheme details were served from cache forever; they now respect the refresh policy (fresh cache is served without any network call, a due cache is refreshed with the latest NAV only, and a failed refresh falls back to the cache).
- **Android build warning:** `compileSdk` raised from 35 to 36 (required by `url_launcher_android`); `targetSdk` stays 35.
- **Scheme search** now keeps locally known schemes (e.g. old or closed funds) that the online provider does not list, instead of dropping them whenever the provider returns any result.

## [0.15.0] - 2026-11-04

### Added

- **Portfolio summary card on the profile Overview:** a card above the charts shows, for all active assets of the selected profile, Invested, Current value, Profit / Loss, Return % and XIRR, so the profile can be read at a glance without opening each asset. Computed on-device from existing holdings and transactions (no new data or network use).

## [0.14.0] - 2026-11-04

### Added

- **Frequency & Number of Installments on the Transaction Form (`AddInvestmentTransactionScreen`):** choosing _SIP Investment_ or _SWP Withdrawal_ now shows Frequency (all frequencies except One Time) and Number of Installments, with a live summary such as "Records this installment now and plans 11 more monthly SIP installments, the last on 04 Oct 2027".
  - 1 installment records just this entry.
  - More than 1 records the entry as installment #1 and plans the rest: it adds a schedule period to the linked SIP (or the holding's active SWP), or creates a new SIP / SWP for the holding when none exists. Everything is saved in one database transaction.
- **SWP withdrawals update the schedule (`SwpsDao.linkTransactionToInstallment`):** a recorded SWP withdrawal ticks off the nearest upcoming SWP installment (within 31 days) and the transaction carries the SWP plan id, mirroring the SIP behaviour from 0.13.0.
- **Market-aware transaction form for Indian mutual funds:**
  - Charges hint per type: stamp duty is typically 0.005% on purchases, SIP and switch-in (with the computed amount); exit load, STT (0.001% on equity funds) and TDS on redemption, SWP and switch-out; TDS on IDCW payout.
  - NAV helper reminds that the applicable NAV follows the fund cut-off (usually 3 PM).
  - "All" button on the units field for redemption, SWP and switch-out fills the exact units held.
  - Auto-calculated units now use 3 decimals, as allotted by registrars.
- **Tests:** `sip_swp_transaction_form_test.dart` (frequency/installment fields, long SIP name, 3-installment SIP, 2-installment SWP).

### Fixed

- **Long SIP names overflowed** the "Linked SIP" dropdown; it now expands to the field width with an ellipsis. The dropdown label is shortened to "Linked SIP".
- **"Transaction Type" row overflowed** on narrow phones (about 360 px wide).
- Help text for SIP and SWP types now describes frequency and installments.

### Notes

- Not added: STP (systematic transfer between schemes), bonus units and capital-gains tax reporting. STP would need its own schedule model; see the README roadmap.

## [0.13.1] - 2026-11-04

### Changed

- **Android toolchain upgrade:** Gradle 8.14 -> 9.3.1, Android Gradle Plugin 8.11.1 -> 9.1.0, Kotlin 2.2.20 -> 2.4.0 (the versions shipped by the installed Flutter 3.47 template). This clears Flutter's "support will soon be dropped" warnings.
- **Built-in Kotlin:** `android/app/build.gradle` no longer applies `kotlin-android`; `kotlinOptions` replaced by `kotlin { compilerOptions { jvmTarget = JVM_17 } }`; the `android.builtInKotlin=false` opt-out was removed from `android/gradle.properties`.

### Removed

- Unused Kotlin-DSL duplicates `android/build.gradle.kts`, `android/settings.gradle.kts` and `android/app/build.gradle.kts` (Gradle already ignored them in favour of the Groovy files, which carry the real config: `com.finbalance.app`, desugaring). This clears the "Both build.gradle and build.gradle.kts exist" warning.

### Testing

- Verified with a clean `make build-debug` (no warnings) and `make build-release`. `android.newDsl=false` and `android.enableJetifier=true` are still set in `gradle.properties`; revisit when AGP drops them. No app code changed in this version.

## [0.13.0] - 2026-11-04

### Added

- **Investment Lifecycle Overview & Timeline (`InvestmentLifecycleCard`):**
  - Overview strip with status (`SIP running`, `SWP running`, `SIP + SWP running`, `Holding`, `Fully redeemed`), held-for duration, and key totals (invested, value, units; SIP installments, withdrawn and dividends when present).
  - Dated timeline with icons and clearer wording: `SIP started`, `SIP revised`, `SIP stopped / completed`, `SWP started`, `Redemption`, `Dividend received`, `Switched in / out`.
  - SIP installments roll up into one line per schedule period (count, amount, units) instead of being listed as "One-time investment". A period revised the next day no longer shows a separate "stopped" event.
  - New `InvestmentLifecycleSummary.buildTimeline` and `buildOverview`; `generateLifecycleEvents` and `generateSummary` now build on them.
- **SIP Transactions Update the Schedule (`SipsDao.linkTransactionToInstallment`):** recording a SIP Investment in the transaction form marks the nearest upcoming installment (within 31 days) of the chosen SIP as recorded, in the same database transaction.
- **Historical NAV Prefill on the Transaction Form:** NAV follows the transaction date (NAV on or before that date, falling back to the latest cached NAV) with an "NAV as of …" note. A NAV the user typed is never overwritten.
- **Privacy Policy wording (`docs/privacy-policy.md` and `PrivacyPolicyScreen`, kept word-for-word identical):** Section 4 now states that historical NAV rates are downloaded to value past investment dates. No new data is collected or transmitted; requests still carry only public scheme codes.
- **Regression tests:** `schedule_range_cap_test.dart` and `sip_transaction_link_test.dart`.

### Changed

- **Minimal SIP Schedule Cards (`SipCard`):** name, scheme, status and one line `SIP · ₹1,000.00 · Next: 05 Dec 2026`. Edit, Delete, Details buttons and installment/valuation metrics removed; tapping opens the details page.
- **Floating `+` on SIP Details:** the Add Transaction button (Transactions tab and app-bar menu) is replaced by a floating `+` available on all three tabs, with bottom padding so it never covers content.
- **Less Imposing Overview:** SIP and SWP sections each use a single `⋯` menu (New/Set up, Edit, Close period) instead of several buttons; large "Set Up…" buttons removed; the app-bar menu keeps only Edit Holding and Delete. Retry for installments awaiting a historical NAV moved into the SIP section.
- **Add SIP Dialog (`AddSipDialog`) Rebuilt:** one form (scheme, amount, frequency, start date, installments) on the same `createInvestmentSchedule` flow as "Add to profile". The start date is the first deduction date; past installments are valued from the historical NAV and added to the holding; NAV history is fetched first and anything without a NAV stays `pending_valuation`. Replaces the Ongoing / Bulk Historical tabs, which created SIPs with no holding link and no units.
- **Transaction Form:** no invented defaults (amount, NAV and units start empty); single Save button.

### Fixed

- **Daily schedules with only an end date** were truncated at 360 dates; they now run to the end date.
- **Invented NAV:** the ₹100 fallback in `TransactionsDao` and the ₹0 / mixed fallbacks in `SipsDao` are gone. With no known NAV a holding is valued at cost.
- **`deleteSwpCascade`** relied on redundant manual steps (and relabelled skipped/cancelled installments as recorded); it now deletes the plan and lets foreign keys cascade.

### Refactored

- One `_applyToHolding` helper replaces five copies of the holding units/invested/valuation update in `SipsDao`.
- `calculateHoldingXirr` and `calculatePortfolioXirr` share one implementation (portfolio skips linked switches).
- `InvestmentScheduleService` uses a single step-based occurrence helper for all frequencies.
- Removed unused `getSipsByFinancialItem`, `getUpcomingInstallmentsForProfile`, `getInstallmentsByPlan` (tests use `getInstallments`) and an unreachable branch in `deleteSip`.

### Testing

- Updated widget and lifecycle tests for the new UI and wording. Full suite: **180 tests passing**, `flutter analyze` clean.

## [0.12.0] - 2026-11-03

### Added

- **Standardized 8 Frequency Options Across SIP and SWP (`ScheduleFrequency`):**
  - Unified enum: One Time (`oneTime`), Daily (`daily`), Weekly (`weekly`), Fortnightly (`fortnightly`), Monthly (`monthly`), Quarterly (`quarterly`), Half-Yearly (`halfYearly`), and Yearly (`yearly`).
  - High-precision date range calculation in `InvestmentScheduleService.generateScheduleDatesRange` with month-end clamping (Jan 31 $\to$ Feb 28 $\to$ Mar 31) and leap-year preservation (Feb 29 $\to$ Feb 28 $\to$ Feb 29) eliminating progressive date drift.
- **Derived Deduction Date from Start / Effective Date:**
  - Removed duplicate deduction day input fields from `AddSipSchedulePeriodScreen`, `EditSipScheduleScreen`, and `AddSwpSchedulePeriodScreen`.
  - Start Date serves as the authoritative first scheduled deduction date, clearly indicated with dedicated UI banner info.
- **Explicit Separation of One-Time Investment vs. SIP Investment:**
  - Added segmented selection to `AddToProfileDialog`.
  - One-time investments record a single authoritative purchase transaction with zero recurring schedule overhead.
  - SIP investments enforce mandatory installment count or end date, strictly isolating planned future installments from current capital, units, and cash flow.
- **Systematic Withdrawal Plan (SWP) Management:**
  - SQLite schema expansion (Schema Version 5): Added `swp_plans`, `swp_schedule_periods`, and `swp_installments` tables with cascading deletion and migration safety.
  - Implemented `SwpsDao` with multi-period lifecycle management (`createSwpWithPeriod`, `addSchedulePeriod`, `closeSchedulePeriod`, `deleteSwpCascade`).
  - Added `AddSwpSchedulePeriodScreen` supporting both Amount per installment and Units per installment modes across all 8 frequencies.
  - Future planned SWP withdrawals never reduce units or current holding valuation until confirmed as transactions.
- **Minimal SIP & SWP Schedule Card Display:**
  - Replaced verbose cards with concise, distraction-free cards: `SIP · ₹1,000 · Next: 05 Dec 2026` or `SWP · 25.0000 Units · Next: 05 Dec 2026`.
  - Removed frequency text, total installment counts, and card-level delete buttons.
  - Dedicated header actions: Add New Period, Edit Period, and Close Period.
- **Contextual Help on Transaction Form:**
  - Added "Explain Types" (`?`) button on `AddInvestmentTransactionScreen`.
  - Responsive modal bottom sheet providing concise, financially accurate explanations for all 8 supported transaction types: One-time Investment, SIP Investment, IDCW Reinvestment, IDCW Payout, Redemption, SWP Withdrawal, Switch Out, and Switch In.
- **Two Distinct Overview Sections (Investment Lifecycle & My Remarks):**
  - **Investment Lifecycle:** Point-wise, chronological event narrative of initial investment, schedule revisions, SWP start/close, redemptions, switches, and dividends (`InvestmentLifecycleSummary.generateLifecycleEvents`).
  - **My Remarks:** Dedicated point-wise user notes with subtle empty prompt (`No remarks added. Tap to add notes.`) and independent editing dialog.
- **Switch Transaction Destination Scheme Search & Catalog Integration:**
  - Live mutual fund catalog search modal (`_SchemePickerSearchDialog`) in `AddInvestmentTransactionScreen`.
  - Displays selected scheme name, fund house, latest NAV, and portfolio holding status.
  - Automatically links to existing holding or creates a new active holding record with ₹0 initial capital contribution (preventing double-counting).
  - Atomically generates linked Switch Out and Switch In transaction legs with clear "Switched out to [Scheme]" and "Switched in from [Scheme]" notes.

## [0.11.0] - 2026-11-03

### Added

- **Dedicated Investment Details Page with 3 Separate Tabs (`SipDetailsScreen`):**
  - **Tab 1: Overview:**
    - Live financial summary: Total Invested, Current Valuation, Profit/Loss, Absolute Return (%), and annualized XIRR/IRR.
    - Investment information card: Scheme Name, AMC/Fund House, Category, Units Held, Latest NAV with date, Start Date, and Owning Profile.
    - SIP Schedule Periods section displaying multi-period investment history, ongoing frequency, and active/closed period statuses.
    - Investment Remarks & Lifecycle Narrative: Distinguishable auto-generated lifecycle summary (`InvestmentLifecycleSummary`) and independently editable user notes dialog.
  - **Tab 2: Transactions:**
    - Complete authoritative transaction log supporting 9 investment transaction types: One-time Purchase (`investment_purchase`), SIP Investment (`sip_investment`), IDCW Reinvestment (`dividend_reinvestment`), IDCW Payout (`dividend_payout`), Redemption (`redemption`), SWP Withdrawal (`swp_withdrawal`), Switch In (`switch_in`), Switch Out (`switch_out`), and Adjustments.
    - Inflow and outflow directional badges and indicators, execution NAV, units allotted/redeemed, charges, and net cash flow amount.
    - Horizontal transaction filter pills (`ALL`, `PURCHASES`, `SIP`, `DIVIDENDS`, `REDEMPTIONS`, `SWP`, `SWITCHES`).
    - Direct shortcut button to record a new transaction.
  - **Tab 3: Performance History:**
    - Dedicated valuation trajectory chart ($\text{units at date} \times \text{NAV at date}$) using FL Chart.
    - Time-range selector chips (`1M`, `3M`, `6M`, `1Y`, `ALL`).
    - Touch-responsive tooltips displaying formatted date and valuation in INR.
    - Clean empty state view when fewer than 2 NAV data points exist.
- **Full-Screen Edit Holding Page (`EditHoldingScreen`):**
  - Replaces modal dialog with full-screen route including AppBar, dismiss confirmation, and Save action.
  - Form validation with two-way sync: Invested Cost $\leftrightarrow$ Units Held based on purchase NAV.
  - Financial calculations impact notice informing user that edits update portfolio valuation and cash flow metrics.
- **Full-Screen Edit SIP Schedule Page (`EditSipScheduleScreen`):**
  - Replaces modal dialog with full-screen route including original Add SIP form fields.
  - Effective date selector preserving past confirmed installments while adding new schedule periods.
- **Support for Multiple SIP Schedule Periods Under One Holding:**
  - Added `AddSipSchedulePeriodScreen` allowing multiple schedule periods (e.g. initial amount closed, new revised amount active).
  - Automatically closes previous period on the day prior to new effective date without duplicating holdings or modifying past records.
- **Full-Screen Add Investment Transaction Page (`AddInvestmentTransactionScreen`):**
  - Supports all 8+ investment transaction types with contextual fields and instructions.
  - Over-redemption guard blocking redemptions or withdrawals greater than current units held.
  - Switch pairing supporting atomic link between Switch Out and Switch In (`linkedTransactionId`).
  - Optional charges field supported across all transaction types with integer paise precision.
- **Transaction Charges & Cash Flow Engine:**
  - Upgraded Drift schema to version 4 adding `chargesPaise`, `netAmountPaise`, `sipPlanId`, and `linkedTransactionId`.
  - Updated `FinancialCalculator.calculateHoldingXirr` and `calculatePortfolioXirr` to account for charges and diverse transaction types.
- **Cleaned Profile Dashboard (`OverviewScreen`):**
  - Removed Recent Activity section from the individual profile dashboard, focusing the view on net worth, asset & liability charts, and cash flow projections.

## [0.10.0] - 2026-11-03

### Added

- **Investment List Redesign & Category Navigation (`AssetsScreen`):**
  - Added clean investment category filter navigation row (`Mutual Funds`, `Stocks & ETFs`, `Fixed Deposits`, `Gold`, `All Assets`) with dynamic item count badges and selected category highlighting.
  - Added compact portfolio summary card with live aggregate valuation, total invested cost, overall P&L (+/-%), and portfolio-wide IRR.
  - Replaced bulky cards with compact investment list cards (`HoldingCard`):
    - Prominent multiline scheme title with zero truncation or text clipping.
    - Category / fund house subtitle with colored return indicator badge.
    - Clean 3-metric row: `INVESTED`, `CURRENT VALUE`, and `IRR / P&L`.
    - Removed embedded transaction tables from cards; tapping any card now opens the dedicated full-screen details view.
  - Added compact search and filter toolbar with active profile indicator and contextual addition shortcut.
- **Dedicated Full-Screen SIP & Investment Details Page (`SipDetailsScreen`):**
  - Created dedicated full-screen page replacing cramped modal bottom sheets.
  - Custom AppBar featuring multiline scheme title, fund house subtitle, interactive favourite star toggle, and overflow actions (Edit Holding, Delete Investment).
  - **Section A — Investment Overview:**
    - Hero valuation display with overall P&L badge and cached NAV disclaimer.
    - 2x2 metric grid: Total Invested, Current Valuation, Absolute Return (%), and Current IRR / XIRR.
    - Holding details strip: Units held, latest NAV, NAV date, and owning profile.
  - **Section B — Historical Performance Chart:**
    - Interactive FL Chart `LineChart` showing portfolio value trajectory over time ($\text{units at } d \times \text{NAV at } d$) calculated from dated transactions.
    - Filter pills (`1M`, `3M`, `6M`, `1Y`, `ALL`) with responsive wrap layout.
    - Touch tooltips displaying formatted date and valuation in INR.
    - Graceful empty state when fewer than 2 NAV data points are available.
  - **Section C — Transaction History:**
    - Chronologically sorted transactions (newest first).
    - Distinct visual indicators and badges for purchase (`+`) and redemption (`-`).
    - Exact breakdown of transaction amount, NAV at execution, units allotted, and transaction date.
  - **Section D — SIP Investment Schedule:**
    - Master SIP schedule card with installment amount, deduction frequency, start date, next installment date, and owning profile.
    - Installment breakdown grouped into four distinct categories with dedicated badges:
      - Confirmed & valued installments (`asset` badge).
      - Historical installments pending NAV valuation (`warning` badge).
      - Planned future installments (`scheduled` badge, clearly isolated from net worth/valuation).
      - Skipped or cancelled installments (`neutral` badge).
    - Quick actions: Edit Schedule, Retry Pending Valuations, and Cancel Future Installments.
- **Shared Financial Calculation Engine (`FinancialCalculator`):**
  - High-precision calculation layer for investment analytics:
    - `calculateAbsoluteReturn`: Exact percentage gain/loss on invested capital.
    - `calculateProfitLossPaise`: Absolute profit or loss in integer paise.
    - `calculateXirr`: Newton-Raphson solver for Internal Rate of Return (IRR / XIRR) based on exact dated cash flows (`DatedCashFlow`).
    - `calculateHoldingXirr` & `calculatePortfolioXirr`: Real-world transaction cash flows combined with terminal valuation.
    - Strict mathematical preconditions: Returns `null` (displayed as `—`) for invalid cash flows or holding durations under 1 day.
- **Layout & Rendering Bug Fixes:**
  - Resolved Flutter debug layout overflow banner ("RenderFlex overflowed by 15 pixels") by wrapping flex children in `Expanded`, replacing oversized headline typography with `titleLarge`, and utilizing `Wrap` for metadata chips and action bars.
  - Fixed unbounded width constraint exceptions in `SectionHeader` and time range selectors.
  - Fixed reactive NAV history fetching by introducing Riverpod's `schemeNavHistoryRangeProvider`, preventing infinite rebuild loops during chart rendering.

### Testing

- Added `test/unit/financial_calculator_test.dart` verifying lump sum growth, SIP cash flows, zero-invested edge cases, and invalid cash flow handling.
- Added `test/widget/investment_redesign_and_sip_details_test.dart` testing the category navigation, portfolio summary, compact holding cards, and full-screen `SipDetailsScreen` with all 4 sections.
- Verified all 150 automated tests passing with 0 errors.

---

## [0.9.1] - 2026-11-03

### Added

- **Unified Financial Category Chart & Switcher (`OverviewScreen`):**
  - Added a third, unified financial category distribution chart (`Assets & Liabilities by Category`) combining assets and liabilities into one comprehensive chart view.
  - Made `Assets & Liabilities by Category` the default chart shown when opening the dashboard.
  - Added interactive 3-option chart switcher: `Assets & Liabilities` (0), `Cash Flow` (1), and `Portfolio Assets` (2), persisted to Drift database via `AppSettingsDao` (`dashboard_selected_chart`).
  - Standardized canonical financial category names via `FinancialCategoryConstants`:
    - **Asset Categories:** Mutual Funds / SIP, Stocks, ETFs, Fixed Deposits (FD), Recurring Deposits (RD), PPF, EPF, GPF, NPS, Gold, Bonds, Bank Balance, Cash, Other Assets.
    - **Liability Categories:** Home Loan, Personal Loan, Vehicle Loan, Education Loan, Credit Card Dues, EMI / Other Loan Dues, Other Liabilities.
  - Clear visual distinction between assets (emerald green) and liabilities (crimson rose).
  - Clean display of actual amounts and category names with automatic exclusion of zero-value slices from the pie chart.
  - Liabilities displayed with ₹0 totals and canonical category preview chips when empty, avoiding fake or placeholder balances.
  - Excluded future planned SIP installments and prevented double-counting.
- **Dedicated Support Section (`SettingsScreen`):**
  - Added dedicated "Support" section before "About" in Settings.
  - Provided direct link to Developer Portfolio (`https://amruthlp.vercel.app`).
  - Provided direct link to Privacy Policy screen.
  - Added contact placeholder: `"Contact details will be provided here."` without dead or fabricated links.
  - Preserved developer attribution ("Built by Amruth L P", `v1.0.0`) in the About card.
- **Privacy Policy Revisions & Synchronization (`docs/privacy-policy.md` & `PrivacyPolicyScreen`):**
  - Removed Section 13 (Open Source & Transparency) and standalone Section 14 (Contact Information).
  - Removed point 3 under Section 11 referencing CHANGELOG.md and release notes.
  - Removed all references to Git repositories, source code repositories, changelogs, and open-source contribution workflows.
  - Added "Financial Data Accuracy & Market Delays" section explaining informational purposes, market NAV delays, difference from transaction execution prices, and lack of transaction execution capabilities.
  - Revised Advertising disclosure to accurately reflect current application behavior without making promises about future advertising or services.
  - Added structured Support section with developer portfolio and hosted policy document links (`https://amruthlp.vercel.app/finbalance_policy`).
  - Renumbered remaining sections consistently from 1 to 14.
  - Maintained 100% word-for-word synchronization between `docs/privacy-policy.md` and `PrivacyPolicyScreen`.
- **UI Responsiveness:**
  - Resolved horizontal RenderFlex overflow issues across `OverviewScreen` headers and metric rows on narrow screens with `SingleChildScrollView` and `Wrap` layouts.

### Testing

- Updated `test/widget/category_charts_and_policy_test.dart` to verify the 3 switchable chart modes, default unified category chart, canonical category labels, revised 14-section Privacy Policy structure, and Settings Support section.
- Updated `test/widget/profile_overview_and_cashflow_test.dart` to verify default `Assets & Liabilities by Category` chart and mode switching to `Portfolio Assets`.
- Total automated test suite passing with **143 tests** (0 failures).

---

## [0.9.0] - 2026-11-03

### Added

- **Asset & Liability Distribution Dashboard (`OverviewScreen`):**
  - Added dedicated "Asset & Liability Distribution" section on the individual profile dashboard with an interactive segmented switch (`[Assets | Liabilities]`).
  - Donut chart visualization powered by `fl_chart` for profile assets grouped by category (Mutual Funds, Stocks, Gold, Fixed Deposits, NPS, PPF, EPF, GPF, Bonds, Cash & Bank, Other Assets).
  - Clear, responsive legend with colored category indicators, category names, INR-formatted amounts (`CurrencyFormatter.formatPaise`), and percentage allocations.
  - Interactive touch response scaling tapped slice radius for inspection.
  - Visually isolated liability distribution card showing `Total Liabilities: ₹0`, StatusBadge "Coming in a future milestone", and planned liability category preview tags (Home Loans, Personal Loans, Vehicle Loans, Education Loans, Credit Card Dues, Other Liabilities). Zero dummy values or combined positive percentages.
  - Preserved independent Cash Flow graph completely unchanged.
- **Profile Avatar Popup Menu (`ProfileMenuButton`):**
  - Created reusable `ProfileMenuButton` replacing immediate navigation on avatar tap across Overview, Assets, Liabilities, Activity, Settings, and desktop NavigationRail.
  - Displays compact anchored popover menu with avatar initials, profile name, relationship badge, and actions: "Switch Profile", "Manage Profiles", and "Add Family Member".
  - Tapping outside cleanly dismisses the menu without unintended navigation.
  - Clickable `FinBalanceLogo` header shortcut remains dedicated to instant family profile switching.
- **In-App Privacy Policy Page (`PrivacyPolicyScreen`):**
  - Added dedicated, comprehensive 15-section Privacy Policy screen accessible from Settings.
  - Formatted without any mentions of SQLite or specific API provider names.
  - Clearly explains local-first on-device database architecture, zero telemetry/analytics SDKs, zero user tracking, and network usage strictly limited to public AMFI mutual fund NAV rates with zero personal data transmission.
- **Standalone Markdown Privacy Policy Document (`docs/privacy-policy.md`):**
  - Created canonical markdown policy document at `docs/privacy-policy.md` matching in-app wording.
  - Added developer and hosting documentation in `README.md` for public deployment at `https://amruthlp.vercel.app/finbalance_policy`.
- **Developer Information in Settings (`SettingsScreen`):**
  - Added "Built by Amruth L P", version `v1.0.0`, developer portfolio link `https://amruthlp.vercel.app`, and Privacy Policy navigation tile to Settings About card.
  - Removed internal SQLite references from user-facing About card copy.
- **Mutual Fund Search Minimum 3 Characters & Reset:**
  - Enforced minimum 3 characters threshold in `schemeSearchResultsProvider` and `MutualFundSearchScreen` before issuing search requests.
  - Displayed informative hint state "Enter at least 3 characters to search" when query length is 1-2 characters.
  - Clearing search input immediately cancels debounce timer and resets results to empty.
- **UI Polish & Provider Neutrality:**
  - Removed duplicate favourite star icon button beside "Add to Portfolio Assets" button in `SchemeDetailsSheet`, keeping the single prominent star in the header.
  - Converted `+ Add Profile` text button on `ProfileSelectionScreen` into a compact icon button (`IconButton(icon: Icon(Icons.add_rounded), tooltip: 'Add Profile')`).
  - Removed all user-facing mentions of `MFapi` from search screens, sync subtitles, and snackbars in favor of neutral terminology ("Live Market NAV", "market data service").

---

## [0.8.0] - 2026-11-02

### Added

- **Family-Wide Financial Overview on Profile Selection (`ProfileSelectionScreen`):**
  - Redesigned opening startup/profile switching screen with a top family-wide financial overview card aggregating Total Family Assets, Liabilities (`₹0 • Upcoming`), and Family Net Worth ($Assets - Liabilities$) across all member profiles.
  - Replaced redundant "Quick Continue as" card and "Last Used" / "Default" badges with clean, scannable profile cards showing initials avatar, display name, relationship label, profile assets, liabilities, and profile net worth.
  - Completely removed unnecessary top-right close `X` icon to preserve navigation hierarchy.
- **Global Android Back Navigation Flow (`MainScaffold`):**
  - Integrated `PopScope` on `MainScaffold` ensuring Android Back switches to Overview (tab 0) before returning to the Profile Selection screen.
  - Preserved standard stack popping from nested modals, search, holding details, and settings back to previous screens; only root profile selection screen permits platform app exit.
- **Clickable FinBalance Logo Header Shortcut:**
  - Removed separate `ReturnToProfilesButton` / `ProfileSelectorButton` in app headers.
  - Transformed the `FinBalanceLogo` in the main header into an intuitive clickable shortcut with tooltip "Switch Family Profile" to immediately return to the profile switcher.
  - Added compact `ProfileAvatar` displaying the active profile's initial in the AppBar actions.
- **Standardized Profile Avatar (`ProfileAvatar`):**
  - Standardized `ProfileAvatar` to consistently display the uppercase first letter of the profile name across all screen sizes and themes.
  - Added deterministic high-contrast color palette generation based on profile name hash with custom `colorHex` fallback.
  - Added `ProfileAvatar.active({double radius = 18})` Consumer helper for displaying the active profile.
- **Individual Profile Dashboard Redesign (`OverviewScreen`):**
  - Added Asset Category Allocation donut chart powered by `fl_chart` with interactive percentage badges, readable sorted legend, and clean empty state.
  - Removed redundant "Active Assets" StatCard, "Liabilities" StatCard, and redundant "Holdings" list cards.
  - Added Recent Investment Activity ledger stream displaying the 5 most recent profile transactions.
- **SIP Cash Flow Integration (`ActivityScreen`):**
  - Fixed critical omission where Cash Flow analysis only tracked `income` and `expense` types, ignoring `investment_purchase`.
  - Added confirmed SIP contributions and mutual fund purchases as investment outflows ($Total Outflow = Expenses + Investment Outflow$, $Net Cash Movement = Income - Total Outflow$).
  - Added dedicated Investment Outflows summary card and categorized breakdown section in Cash Flow view.
- **Granular Asset Categories & Migration (`AppDatabase`):**
  - Replaced generic "Retirement" category with specific categories: PPF, EPF, GPF, NPS, Bonds, and Other Assets.
  - Implemented automatic non-destructive migration routine `_migrateRetirementCategory()` in `beforeOpen` remapping legacy retirement items by subType/name.
  - Updated category filter chips and holdings filters in `AssetsScreen`.
- **SIP Detail Popup Layout & Post-Save Redirect:**
  - Responsive `Wrap` layouts in `SchemeDetailsSheet` and `AddToProfileDialog` preventing horizontal overflow on long scheme names or NAV cards on narrow mobile screens.
  - Auto-switches active profile and pops back to the primary workspace root (`Navigator.popUntil((route) => route.isFirst)`) after saving an investment schedule with success SnackBar.

### Testing

- Added `test/widget/profile_overview_and_cashflow_test.dart` (4 tests verifying family overview calculation, category allocation chart, SIP cash flow integration, and asset category migration).
- Updated `test/widget/app_smoke_test.dart`, `test/widget/contextual_fab_and_navigation_test.dart`, `test/widget/profile_selection_startup_test.dart`, and `test/widget_test.dart`.
- Total automated test suite expanded to **138 passing tests** (0 failures).

## [0.7.0] - 2026-11-02

### Added

- **SIP Cascade Deletion & Financial Consistency Engine (`SipsDao`):**
  - Atomic `deleteSip(int sipPlanId)` executed inside a Drift database transaction (`transaction(() async { ... })`).
  - Completely cascades across SIP schedule periods, generated installments (historical, upcoming, simulated, and pending valuation), and exclusively linked investment transactions.
  - Recalculates or cleans up linked holdings (`FinancialItems`): decrements units and invested capital using `FinancialPrecision`. If no other SIPs or transactions exist, automatically removes the holding.
  - Added individual installment deletion `deleteInstallment(int installmentId)` removing linked transactions and updating holding units/valuation.
  - Added `cancelFutureInstallments(int sipPlanId)` cancelling upcoming occurrences and stopping the SIP plan while strictly preserving historical investments and accumulated units.
  - Added `deleteHoldingCascade(int holdingId)` in `FinancialItemsDao` cascading deletion across all linked SIPs, installments, and holding transactions.
  - Absolute preservation of shared reference data: never deletes master mutual fund schemes (`MutualFundSchemes`) or historical NAV entries (`NavHistory`).
  - Added confirmation dialogs across UI (`SipCard`, `SipInstallmentsSheet`, `HoldingDetailsSheet`, `AssetsScreen`) detailing scheme name, profile name, installment count, and confirmed transaction amounts.
- **Milestone Scope Control (Liabilities):**
  - Converted Liabilities section into a full-width, polished placeholder UI explaining liability tracking is planned for an upcoming milestone.
  - Showcases planned categories: Home Loans, Personal Loans, Vehicle Loans, Education Loans, Credit Card Dues, and Other Liabilities.
  - Excluded liabilities from Net Worth calculation across Overview dashboard and asset-only balance sheet calculations.
  - Removed liability addition forms and triggers from navigation and FAB.
- **Milestone Scope Control (Manual Transactions):**
  - Restricted transaction generation strictly to supported investment workflows (SIPs).
  - Removed manual transaction addition buttons and dialog triggers from `MainScaffold` and `ActivityScreen`.
  - Context-aware FAB restricted to investment workflows on Overview and Assets tabs; suppressed on Liabilities, Activity, and Settings tabs.
- **Persistent Theme Selection (`ThemeModeNotifier`):**
  - Implemented `ThemeModeNotifier` backed by Drift's `AppSettingsDao` (`'theme_mode'` key).
  - Connected Settings theme picker to switch between System, Light, and Dark modes with instant reactive update and persistent cold-start restoration.

### Testing

- Added `test/unit/sip_cascade_deletion_test.dart` (3 tests verifying atomic SIP deletion, multi-SIP holding retention, and profile isolation).
- Added `test/unit/installment_lifecycle_test.dart` (4 tests verifying individual installment deletion, upcoming deletion, skip/cancel status, and future installment cancellation).
- Added `test/unit/scope_control_and_theme_test.dart` (3 tests verifying theme persistence via `AppSettingsDao`, milestone net worth calculation, and holding cascade deletion).
- Updated `test/widget/contextual_fab_and_navigation_test.dart` to match milestone scope control rules.
- Total automated test suite expanded to **134 passing tests** (0 failures).

## [0.6.0] - 2026-11-02

### Added

- **Mobile UX Overhaul for Investment Addition Forms (`AddToProfileDialog`):**
  - Converted dialog to edge-to-edge mobile page (`Scaffold` with persistent top AppBar).
  - Placed Save action in persistent top-right AppBar header, maintaining accessibility when the soft keyboard is open or during long scrolls.
  - Enforced single-column layout on mobile viewports with zero cramped corner gaps or horizontal overflow.
  - Reorganized field hierarchy: Mutual Fund Scheme $\rightarrow$ Amount per installment $\rightarrow$ Start Date $\rightarrow$ Frequency $\rightarrow$ Number of Installments $\rightarrow$ Profile $\rightarrow$ Notes.
  - Real-time non-overlapping schedule calculation card with breakdown of past actual vs future planned capital.
  - Collapsible installment preview (`ExpansionTile`) showing upcoming deduction dates and amounts.
- **Top-Left Return to Profile Selection (`ReturnToProfilesButton`):**
  - Dedicated top-left action with `Icons.switch_account_rounded` integrated across Overview, Assets, Liabilities, Activity, and Settings screens.
  - Toggles `hasSelectedInitialProfileProvider.state = false` returning to the family member selector without deleting, disconnecting, or clearing active profile data.
  - Added dismiss button in `ProfileSelectionScreen` when an active profile exists, allowing users to return to dashboard immediately if opened accidentally.
- **Context-Aware Circular Floating Action Button (`+`):**
  - Replaced the large "Add Mutual Fund" text FAB with a compact circular `+` button in `MainScaffold`.
  - Contextual behavior based on current active tab:
    - Overview (0): Quick financial actions bottom sheet (Add Mutual Fund, Add Liability, Record Income, Record Expense).
    - Assets (1): Asset actions bottom sheet (Mutual Fund Schedule, Other Asset classes).
    - Liabilities (2): Direct launch of mobile-optimized `AddLiabilityDialog`.
    - Activity & Cash Flow (3): Transaction actions bottom sheet (Add Income, Add Expense, Add Transfer).
    - Settings (4): Suppressed (`floatingActionButton: null`).
- **Settings-Only Centralized NAV Synchronization:**
  - Removed all sync triggers and refresh icons from Overview AppBar, Assets AppBar, Mutual Fund cards, and detail sheets.
  - Consolidated all sync operations in Settings: Refresh Policy (`Daily`, `Weekly`, `Manual`), Sync Schedule Status (`Last sync: ... • Next eligible: ...`), and `Sync Now` manual trigger.
  - Detailed sync execution status: Displays updated schemes count, primary provider (`MFapi`), and granular error details on failure.
- **Unified Activity Ledger & Filter System (`ActivityScreen`):**
  - Connected directly to Drift database via `TransactionsDao`.
  - Multi-dimension filter bar: Type (All, Income, Expense, Investment, Transfer), Date Presets (All, Today, This Month, Last Month, Custom Date Range), and Category filter with quick Reset.
  - Live summary metrics: Total Income, Total Expenses, Investments, Net Cash Movement.
  - Detailed transaction card and drill-down bottom sheet with delete confirmation dialog.
- **Dedicated Cash Flow Analysis (`ActivityScreen` Tab 2):**
  - Period selector: This Month, Last Month, 3 Months, 6 Months, This Year, Custom Date Range.
  - Metric summary: Total Inflow, Total Outflow, Net Cash Flow, Savings Rate (`(Income - Expenses) / Income * 100%`).
  - Proportional category breakdown bars for Income Sources and Expense Breakdown (sorted descending by expenditure).
  - Quick action shortcuts: "Add Income" and "Add Expense".
  - Strict exclusion: Internal transfers between user accounts are strictly excluded from income and expense calculations.

### Testing

- Added `test/unit/mobile_form_ux_test.dart` (3 tests verifying persistent top Save buttons, field order, mobile scrollability, and form validation).
- Added `test/unit/activity_and_cash_flow_test.dart` (4 tests verifying income/expense calculations, savings rate, transfer exclusion, transaction deletion, and category grouping).
- Added `test/widget/contextual_fab_and_navigation_test.dart` (3 tests verifying contextual circular FAB, ReturnToProfilesButton navigation, and Settings-only NAV refresh).
- Total automated test suite expanded to **124 passing tests** (0 failures).

## [0.5.0] - 2026-11-02

### Added

- **Redesigned Mutual Fund Investment Schedule Form (`AddToProfileDialog`):**
  - Replaced manual single lumpsum entry with automated investment schedule generator.
  - Configurable fields: Mutual Fund Scheme header with latest NAV and date, Financial Profile selector, Amount per installment, Start Date picker, Frequency selector (Daily, Weekly, Monthly, Quarterly, Yearly, One-time), Number of Installments (automatically locked to 1 for One-time), Description/notes, and Confirmed vs Estimated toggle.
  - Live dynamic schedule calculation card: Real-time projection of schedule end date, total installments, past actual count and amount, future planned count and amount, and total scheduled capital.
- **Reusable Investment Schedule Service (`InvestmentScheduleService`):**
  - High-reliability recurring date calculator supporting daily, weekly, monthly, quarterly, yearly, and one-time schedules.
  - Zero progressive date drift with leap-year aware month-end clamping (e.g. Jan 31 -> Feb 28/29 -> Mar 31).
  - Dynamic local-date partitioning into Past ($\le \text{today}$) and Future ($> \text{today}$).
- **Historical NAV-Based Unit Calculation & Valuation Lifecycle:**
  - `MutualFundDao.getNavOnOrBefore`: Evaluates historical NAV applicable for each past installment date, with weekend (Saturday/Sunday $\rightarrow$ Friday) and market holiday fallbacks to the preceding trading day.
  - Missing historical NAVs are recorded as `pending_valuation` without inventing synthetic quotes.
  - Added `revaluePendingInstallments` to recover and value pending installments once historical NAV data is synced.
  - Guaranteed financial isolation: Future installments are strictly recorded as `upcoming` simulated occurrences with null units and null purchase NAV. Future amounts are never calculated using today's NAV and never added to current portfolio valuation or net worth.
  - Multi-schedule accumulation: Multiple investment schedules for the same scheme under the same profile accumulate units and invested capital into a unified holding without overwriting.
- **Investment Details & Schedule Editing:**
  - `SipCard`: Displays investment frequency, total installments, past vs future counts and amounts, confirmed invested capital, planned future investment, accumulated units, current valuation, and valuation status badge with one-tap retry for pending valuations.
  - `EditSipScheduleDialog`: Allows modifying frequency, amount per installment, and remaining installments starting on a user-specified effective date. Updates only future occurrences on or after the effective date, strictly preserving past confirmed transactions, recorded units, and historical purchase NAVs.
- **Complete Logo & Application Branding Redesign:**
  - Modern geometric fintech visual identity representing Assets (+) Emerald Green (`#10B981`), Liabilities (−) Cobalt Blue (`#2563EB`), and Net Worth Equilibrium Fulcrum Golden Amber (`#F59E0B`).
  - Android adaptive launcher vector drawables (`ic_launcher_foreground.xml`, `ic_launcher_background.xml`).
  - Generated all Android launcher mipmap densities (`mipmap-mdpi`, `hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi`).
  - Generated Web branding assets: `favicon.png`, `Icon-192.png`, `Icon-512.png`, `Icon-maskable-192.png`, and `Icon-maskable-512.png`.
  - In-app vector Flutter widget `FinBalanceLogo` with light/dark theme adaptation, scalable sizing, and optional tagline ("Assets • Liabilities • Balance").
  - Integrated `FinBalanceLogo` across `ProfileSelectionScreen`, `SettingsScreen`, and `MainScaffold`.

### Testing

- Added `test/unit/investment_schedule_calculator_test.dart` (9 tests for schedule rules, frequencies, month-end clamping, leap years, and past/future partitioning).
- Added `test/unit/historical_nav_unit_calculation_test.dart` (6 tests for exact NAV lookup, weekend fallback, holiday fallback, missing NAV graceful handling, future NAV isolation, and integer micro-precision units).
- Added `test/unit/investment_financial_accuracy_test.dart` (3 tests for past/future financial isolation, multi-schedule holding accumulation, and simulated vs confirmed status).
- Added `test/unit/schedule_editing_test.dart` (schedule updates from effective date with strict preservation of historical records and transactions).
- Added `test/unit/branding_assets_test.dart` (5 tests verifying Android mipmap files, adaptive XML drawables, web icons/favicon/manifest, and `FinBalanceLogo` widget rendering across themes).
- Total automated test suite expanded to **114 passing tests** (0 failures).

## [0.4.0] - 2026-11-02

### Added

- **Flexible SIP Scheduling & Schedule Periods:**
  - Implemented flexible SIP model separating master plans (`SipPlans`) from schedule periods (`SipSchedulePeriods`), supporting multiple periods with varying amounts and deduction dates across an investment's lifetime.
  - Enabled step-up and step-down adjustments (`EditSipScheduleDialog`): archives the prior schedule period and activates a new period on the effective date without manual installment recreation.
  - Added `SipCard` to `AssetsScreen` with real-time schedule information, deduction day ordinal display, monthly amount in Paise, status badges, and management actions.
  - Added `SipInstallmentsSheet`: drill-down ledger displaying all generated installments, simulation flags, and one-tap actions to record or skip.
- **Bulk Historical SIP Entry:**
  - Implemented `AddSipDialog` with dedicated tab for bulk historical SIP entry across custom date ranges (From Date to To Date, monthly amount, deduction day).
  - Supported toggling between confirmed actual past investments (records `SipInstallments` + `Transactions` in ledger) and simulated projections (records `isSimulated: true` without inflating verified transactions).
- **Zero-Drift Month-End Date Clamping:**
  - Implemented `RecurringDateCalculator`: strictly clamps 31st to 28/29th Feb (leap-year aware) and 30th on 30-day months while calculating strictly from original configured day to prevent progressive date drift.
- **Configurable NAV Caching & Refresh Policy:**
  - Configurable sync frequency policies in `SettingsScreen` and `AppSettings`: `Daily` (24 hours), `Weekly` (7 days), and `Manual Only` (on demand).
  - Cache-first NAV viewing: opening scheme details displays local SQLite cache immediately and avoids repeated remote provider hits when sync is not due.
  - Added Next Eligible Sync timestamp calculation and status display in Settings (`Last sync: ... • Next eligible: ...`).
  - Added 400ms search debounce and 10-minute in-memory query caching in `NavSyncService`.
- **Profile-Selection Startup Flow & Lazy Loading:**
  - Implemented `ProfileSelectionScreen` displayed on cold boot prior to loading dashboard data.
  - Displays all family profiles, avatars, relationship badges, and a prominent "Quick Continue as [Last Profile]" card.
  - Isolated memory and queries to active profile: zero eager loading of other profiles' portfolios or transaction history.
  - Paginated transaction fetching in `TransactionsDao` (`getPaginatedTransactionsForProfile`) for bounded lazy loading.
- **Profile-Isolated Favourites:**
  - Created `ProfileFavoriteSchemes` table enforcing unique constraint on `(profileId, schemeCode)`.
  - Added profile-scoped favourite methods in `MutualFundDao` with atomic toggling and immediate visual feedback via reactive Drift streams.

### Fixed

- **Duplicate Resource Merger Collision:**
  - Resolved Android debug APK build failure caused by duplicate `ic_launcher` in `res/mipmap-hdpi/`.
- **Foreign Key & Conflict Resolution in SipsDao:**
  - Added targeted conflict resolution `onConflict: DoNothing(target: [sipPlanId, scheduledDate])` guaranteeing zero duplicate installments during schedule generation or overlapping periods.

### Testing

- Added `test/unit/sip_scheduling_test.dart` (9 tests covering leap-year clamping, drift prevention, multiple periods, bulk historical generation, simulated vs actual flags, duplicate prevention, and skipping).
- Added `test/unit/favourites_test.dart` (4 tests covering toggle persistence, cross-profile isolation, unique key duplicate prevention, and reactive stream emission).
- Added `test/unit/caching_policy_test.dart` (4 tests covering search query caching, daily/weekly/manual policies, eligible sync calculation, and cache-first network avoidance).
- Added `test/widget/profile_selection_startup_test.dart` (validating cold boot profile picker and transition to main scaffold).
- Total automated test suite expanded to **90 passing tests** (0 failures).

## [0.3.2] - 2026-10-30

### Fixed

- **Mutual Fund Scheme Details Loading:**
  - Resolved loading failure when tapping mutual fund schemes by eliminating silent failure suppression in `MFapiProvider` and `NavSyncService`.
  - Added fallback from `/mf/{schemeCode}` (full history) to `/mf/{schemeCode}/latest` when history requests time out or fail.
  - Implemented offline-first cache fallback in `NavSyncService.getOrFetchSchemeDetails`: returns locally cached scheme metadata even if remote providers are unreachable or offline.
  - Excluded forbidden `User-Agent` HTTP header when executing on Flutter Web (`!kIsWeb`), resolving browser CORS/XHR preflight rejections.
  - Enhanced `SchemeDetailsSheet` with explicit loading, retry, and meaningful offline error states with one-tap retry.
- **Manual NAV Synchronization:**
  - Replaced placeholder SnackBar in `SettingsScreen` with live manual NAV synchronization.
  - Implemented single-scheme synchronization (`syncSchemeNav`) with direct sync button on `SchemeDetailsSheet` and `HoldingDetailsSheet`.
  - Implemented full portfolio synchronization (`syncAllPortfolioSchemes`) updating all held and bookmarked mutual funds across all financial profiles.
  - Added non-regression rule: prevents overwriting newer cached NAVs with older provider quotes.
  - Enforced SQLite duplicate prevention for identical `(schemeCode, navDate)` records in `NavHistory`.
  - Persisted `last_nav_sync_time` in `AppSettings` table and reported sync results with scheme counts and provider attribution.

### Added

- **Full Mutual Fund Holding Management:**
  - `HoldingDetailsSheet`: Tap any `HoldingCard` in `AssetsScreen` to open comprehensive investment metrics: current estimated valuation, net invested capital, absolute return (₹ and %), total units, latest NAV, transaction log, and scheme metadata.
  - `EditHoldingDialog`: Allows editing investment amount, units, purchase NAV, purchase date, and notes on existing holdings without creating duplicates.
  - Two-way interactive calculation: Editing amount calculates units (`Amount / Purchase NAV`), editing units calculates amount (`Units * Purchase NAV`).
  - Enhanced `AddToProfileDialog`: Added customizable purchase NAV, purchase date picker, and notes for historical purchase entry.
  - Manual sync button directly in `AssetsScreen` AppBar for rapid on-demand portfolio valuation refresh.

### Testing

- Added `test/unit/scheme_details_test.dart` (5 tests for parsing, missing metadata, malformed response handling, offline fallback, and endpoint fallback).
- Added `test/unit/nav_sync_test.dart` (5 tests for individual scheme sync, portfolio-wide sync, duplicate prevention, non-regression date protection, and offline reporting).
- Added `test/unit/holding_management_test.dart` (5 tests for adding with purchase NAV/date, editing without duplicates, two-way calculations, multiple purchase aggregation, and cross-profile isolation).
- Added `test/unit/portfolio_valuation_test.dart` (4 tests for current valuation, profit/loss, return %, zero-value handling, and portfolio-wide aggregation).
- Total test suite expanded to 71 passing tests.

### Added

- **Multi-Profile Management & Family Finance UI:**
  - `ProfileFormDialog`: Create and edit family members with name, relationship picker (Self, Spouse, Father, Mother, Child, Other), color avatar palette, optional description, and default profile toggle.
  - `ProfileSelectorButton`: Interactive, accessible header button in AppBar showing active profile avatar, name, and relationship badge.
  - `ProfileSwitcherSheet`: Bottom sheet displaying all available profiles with one-tap switching and persistence in local settings.
  - `ProfileManagementScreen`: Dedicated screen to view, edit, archive/restore, and change the default profile.
  - Accidental deletion protection: Enforced `hasFinancialHistory` check preventing permanent deletion of profiles with existing assets, accounts, or transactions, offering safe Archiving instead.
  - Cross-profile data isolation: Verified that switching profiles dynamically recalibrates `OverviewScreen`, `AssetsScreen`, and all dependent providers with zero stale data leakage.
- **Mutual Fund Holdings Reactive Management:**
  - `AssetsScreen` fully wired to `activeProfileAssetsProvider` with dynamic summary metrics (Total Asset Value, Invested Value, Gain/Loss, Returns %).
  - Category filter chips (`All`, `Mutual Funds`, `Stocks & ETFs`, `Fixed Deposits`, `Gold`, `Retirement`).
  - `HoldingCard`: Displays current value, invested value, gains, units, average cost, and options menu to remove or inspect holdings.
  - Enhanced `AddToProfileDialog` to check for existing holdings and aggregate additional purchases into the same scheme without duplicate records.
- **Flutter Web Support & Responsive UI:**
  - Configured `DriftWebOptions` with `sqlite3.wasm` and `drift_worker.js` for SQLite Wasm execution in browsers via OPFS and IndexedDB.
  - Responsive `MainScaffold`: Automatically adapts navigation layout using a side `NavigationRail` for desktop/tablet screens (>= 720px) and a bottom `NavigationBar` on mobile screens.
  - Updated web scaffolding (`index.html`, `manifest.json`) with official FinBalance branding.
  - Updated `Makefile` with `make build-web` and `make run-web`.
- **Testing:**
  - Added `test/database/profile_management_test.dart` (6 tests for profile creation, editing, default selection, archiving, financial history protection, and multi-profile data isolation).
  - Added `test/unit/mutual_fund_holdings_test.dart` (2 tests for profile-scoped holdings addition, cross-profile isolation, and multi-purchase holding aggregation).
  - Cleaned up widget smoke tests with proper in-memory database setup (52 total passing tests).

## [0.3.0] - 2026-10-30

### Added

- **Provider-Independent NAV Integration Layer:**
  - `NavProvider` abstract interface allowing pluggable provider switching without modifying application logic.
  - `MFapiProvider`: Primary REST adapter for `api.mfapi.in` with debounced search (`/mf/search`) and metadata/NAV retrieval (`/mf/{schemeCode}/latest`).
  - `TigzigProvider`: Secondary adapter with Cloudflare 1006 detection, graceful failure handling, and clear unavailable-provider reporting.
  - `AmfiProvider`: Tertiary fallback parser for official AMFI semicolon-delimited `NAVAll.txt` files with `DD-MMM-YYYY` date conversion.
  - `NavSyncService`: Central coordinator orchestrating multi-provider failover, local SQLite caching, and automatic portfolio valuation propagation.
- **Drift Database Schema Upgrade (Version 2):**
  - Added `MutualFundSchemes` master table: Global reference catalog storing scheme codes, fund houses, categories, plans (Direct/Regular), options (Growth/IDCW), latest NAV in micro-paise, and favourite bookmark state.
  - Added `NavHistory` table: Historical time-series with composite unique key constraint `(scheme_code, nav_date)`.
  - Added `MutualFundDao`: Local scheme search, favourites stream, historical NAV caching with deduplication, and automatic portfolio holdings recalculation.
  - Non-destructive `MigrationStrategy` safely upgrading databases from version 1 to 2.
- **Mutual Fund UI & Profile Asset Addition:**
  - `MutualFundSearchScreen`: Debounced search bar, provider status badge, tabs for "Search Schemes" and "Favourites".
  - `MutualFundCard`: Displays scheme name, AMC, Direct/Regular badge, Growth/IDCW badge, latest NAV, and star bookmark toggle.
  - `SchemeDetailsSheet`: Draggable bottom sheet with full scheme metadata, latest NAV hero card, historical NAV table, and quick actions.
  - `AddToProfileDialog`: Seamlessly links any global master scheme to an individual profile's asset portfolio with unit estimation and double-entry transaction recording.
- **Testing & Verification:**
  - Added unit test suite `test/unit/nav_models_test.dart` for plan/option heuristics, date parsers, and micro-paise conversion without float drift.
  - Added unit test suite `test/unit/nav_providers_test.dart` with mock HTTP adapters for MFapi, Tigzig (Cloudflare 1006 detection), and AMFI text parser.
  - Added database integration tests in `test/database/mutual_fund_dao_test.dart` covering scheme search, favourites, NAV deduplication, and multi-profile holdings valuation propagation (44 passing tests total).

## [0.2.0] - 2026-10-30

### Added

- **Multi-Profile & Family Finance Architecture:**
  - Implemented `FinancialProfiles` table and `ProfilesDao` enabling unlimited individual profiles (Self, Spouse, Father, Mother, Children) within a single installation.
  - Strict data separation: `FinancialAccounts`, `FinancialItems`, `Transactions`, and `RecurringTransactions` carry non-null `profile_id` foreign keys with cascading integrity.
  - Category scoping: Pre-seeded system baseline categories are global (`profile_id IS NULL`), while custom categories are scoped to individual profiles.
  - Cross-profile transaction integrity validation: Prevents transactions from referencing financial items or accounts belonging to different profiles.
  - Active profile state management: Riverpod `ActiveProfileNotifier`, `activeProfileIdProvider`, `allProfilesProvider`, and scoped derivative providers (`activeProfileAccountsProvider`, `activeProfileAssetsProvider`, etc.) with local persistence in `app_settings`.
  - Household overview preparation: Aggregate query capabilities (`calculateHouseholdNetWorth`, `watchHouseholdItems`, `watchHouseholdActiveSchedules`).
- **Drift SQLite Database Layer:**
  - Implemented offline-first local persistence using `drift: ^2.24.2` and `drift_flutter: ^0.2.4`.
  - Configured platform SQLite connection with foreign keys enabled (`PRAGMA foreign_keys = ON;`).
  - Automatic seeding of initial primary profile ("My Profile", `isDefault: true`), active profile preference, and 15 baseline categories.
- **Normalized Schema Architecture (8 Tables):**
  - `FinancialProfiles`: Multi-person profile registry with avatars, relationship labels, default markers, and soft-archive support.
  - `FinancialCategories`: Hierarchical category classification for assets, liabilities, income, and expenses.
  - `FinancialAccounts`: Bank accounts, cash reserves, Demat portfolios, and loan accounts.
  - `FinancialItems`: Unified storage for assets (mutual funds, stocks, FDs, gold) and liabilities (home loans, vehicle loans, credit cards).
  - `Transactions`: Immutable double-entry ledger tracking purchases, redemptions, loan payments, transfers, and cash flows.
  - `ValuationHistory`: Daily NAV and asset valuation time-series with composite unique constraint `(financial_item_id, valuation_date)`.
  - `RecurringTransactions`: Execution schedules for simulated SIP investments and loan EMI payments.
  - `AppSettings`: Typed key-value configuration store for application settings and synchronization states.
- **Data Access Objects (8 DAOs):**
  - `ProfilesDao`, `CategoriesDao`, `AccountsDao`, `FinancialItemsDao`, `TransactionsDao`, `ValuationsDao`, `RecurringTransactionsDao`, `AppSettingsDao`.
  - Reactive `Stream` watchers for UI consumption and atomic `Future` mutations.
  - Atomic upsert support for `ValuationHistory` using Drift `DoUpdate` targeting composite keys.
- **Financial Precision Engine:**
  - `FinancialPrecision` utility module preventing floating-point representation drift.
  - Currency stored as 64-bit integer Paise ($₹1 = 100\text{ paise}$).
  - Mutual fund / stock units stored as 64-bit integer micro-units ($1\text{ unit} = 1,000,000\text{ micro-units}$).
  - NAV stored as 64-bit integer micro-paise ($₹1 = 1,000,000\text{ micro-paise}$) for 4-decimal-place AMFI precision.
  - Interest rates stored in basis points ($1\% = 100\text{ bps}$).
- **Automated In-Memory Test Suite:**
  - Added unit test suite `test/unit/financial_precision_test.dart` for mathematical precision and edge-case conversions.
  - Added comprehensive database integration tests `test/database/app_database_test.dart` running against in-memory SQLite (`NativeDatabase.memory()`).
  - Verified default profile & category seeding, multi-profile switching, profile archiving, account & asset data separation, cross-profile integrity violations, transactions ledger, schedule updates, and valuation uniqueness constraints (26 passing tests).

## [0.1.0] - 2026-10-30

### Added

- **Project Scaffolding:** Initialized Flutter Android project for **FinBalance** (`com.finbalance.app`).
- **Comprehensive Personal Finance Architecture:**
  - Designed around three pillars: Assets (+), Liabilities (−), and Cash Flow / Activity.
  - Core equation: `Net Worth = Total Assets - Total Liabilities`.
  - Generic architecture ready to support mutual funds, SIPs, stocks, deposits, gold, loans, EMIs, and expenses.
- **Design System & Design Tokens:**
  - `AppColors`: Deep obsidian dark theme (`#090D16`), cool gray light theme (`#F8FAFC`), emerald green for assets/returns (`#10B981`), coral rose for debt/liabilities (`#F43F5E`), and warm amber for scheduled commitments (`#F59E0B`).
  - `AppTypography`: High-clarity tabular numerical figures (`FontFeature.tabularFigures()`) for accurate financial alignment.
  - `AppSpacing`: Centralized spacing scale, corner radii, and minimum 48px touch targets.
  - `AppTheme`: Polished Material 3 light and dark theme configurations.
- **Reusable Financial Components:**
  - `FinCard`: Material-based surface card providing subtle borders and ripple ink splashes.
  - `StatCard`: Financial summary card with delta indicators and semantic coloration.
  - `StatusBadge`: Clean status pill (Asset, Liability, Scheduled, Neutral, Brand).
  - `SectionHeader`: Standardized headers with optional action triggers.
  - `EmptyStateView`: Polished, context-aware empty state explaining the local-first engine.
- **Navigation & Core Screens:**
  - 5-tab `MainScaffold` with Material 3 `NavigationBar`:
    1. `OverviewScreen`: Total Net Worth hero card, Asset vs. Liability breakdown, Monthly Commitments (SIPs + EMIs), and Recent Financial Activity.
    2. `AssetsScreen`: Total Assets Value, category filter chips (All, Mutual Funds, Stocks, FDs, Gold, Retirement), and holdings empty state.
    3. `LiabilitiesScreen`: Total Outstanding Debt card, monthly EMI commitments, loan category filters (Home, Vehicle, Education, Credit Cards), and debt tracking empty state.
    4. `ActivityScreen`: Transaction timeline and cash flow ledger (simulated SIPs, loan payments, manual entries, redemptions).
    5. `SettingsScreen`: Theme mode selector (System / Dark / Light), currency picker (INR / USD / EUR), sync settings, backup/restore, privacy notice.
- **Formatting Utilities:**
  - `CurrencyFormatter`: Indian Rupee (`₹`) formatting with decimal control, whole numbers, compact notation (Lakhs/Crores), signed variants, and percentages.
- **State Management:**
  - Configured Riverpod (`flutter_riverpod: ^2.6.1`) with `themeModeProvider`.
- **Developer Workflow:**
  - `Makefile` with targets: `help`, `get`, `analyze`, `format`, `test`, `run`, `build-debug`, `build-release`, `clean`.
  - Strict static analysis rules in `analysis_options.yaml`.
- **Testing:**
  - Unit tests for `CurrencyFormatter` and `AppTheme`.
  - Widget smoke test verifying app launch and navigation across all 5 destinations: Overview, Assets, Liabilities, Activity, and Settings.
- **Build Verification:**
  - Built universal debug APK at `build/app/outputs/flutter-apk/app-debug.apk`.
