# FinBalance Privacy Policy

**Effective Date:** November 2026  
**Application Version:** 1.1.0  
**Hosted URL:** [https://nakshara.vercel.app/finbalance/privacy](https://nakshara.vercel.app/finbalance/privacy)

FinBalance ("we", "our", or "the application") is committed to protecting your privacy. This Privacy Policy explains our principles and practices regarding the handling of your information when you use the FinBalance application on Android, Web, or desktop platforms.

FinBalance is engineered with a **local-first, privacy-by-design architecture**. Your personal financial portfolio records, profile configurations, and transaction history are stored entirely on your local device.

---

## 1. Introduction & Overview

FinBalance is a multi-profile personal finance management application that helps individuals and families track assets, liabilities, mutual funds, systematic investment plans (SIPs), cash flow, and overall net worth.

Unlike traditional cloud-based financial services that require personal registration and store sensitive financial details on external remote servers, FinBalance operates directly on your device. We believe your financial data belongs exclusively to you.

---

## 2. Information We Collect

**We do not collect, harvest, store, or transmit any personal financial data or identifiers.**

Specifically:
- **No Personal Identifiers:** We do not collect your name, phone number, email address, physical address, PAN, Aadhaar, bank account numbers, or government IDs.
- **No Financial Account Credentials:** FinBalance does not connect to bank accounts via screen scraping, Open Banking APIs, or SMS reading.
- **No Analytics or Telemetry:** FinBalance does not include third-party analytics SDKs, user behavior tracking, session recording, or tracking pixels.
- **No Unique Device Identifiers:** We do not log or track device IDs (IMEI, advertising ID, MAC address).

Any financial figures, profile details, asset values, and transaction notes you enter into the application exist solely in your device's local application storage.

---

## 3. How We Store Your Data

All data entered into FinBalance is stored in a private, sandboxed **on-device local database** managed directly by your operating system.

- **Local Storage:** All profiles, financial items, holdings, investment schedules, cash flow records, and preferences reside locally within the application sandbox.
- **No Cloud Sync:** FinBalance does not operate remote database servers, cloud synchronization backends, or hosted user accounts.
- **Operating System Sandboxing:** Your application database is shielded by standard operating system sandboxing mechanisms (such as Android app sandboxing and browser origin boundaries), preventing unauthorized access from other applications on your device unless the device security is explicitly compromised.

---

## 4. Mutual Fund Market Data & Network Usage

FinBalance requires an active internet connection **exclusively** to fetch publicly available mutual fund and NPS market data.

To provide up-to-date valuations and scheme details:
- **Public Market Rates:** The application connects to public, AMFI-compliant mutual fund market data services to download daily Net Asset Value (NAV) updates, historical NAV rates (used to value past investment dates), and scheme master catalogs. NPS accounts also download public NPS scheme lists and NAVs, from FinBalance's own public price service (which keeps the official NPS NAV file) and also from npsnav.in, using whichever NAV is newer, asking only for public NPS scheme codes and dates. Mutual fund NAVs are also asked from the same price service, which receives only the public AMFI scheme codes of the funds you hold or favourite. Stocks and ETFs are searched and priced from the same price service, which receives only the stock symbols you search for or hold (for example TCS) and dates, and returns public end-of-day NSE and BSE closing prices.
- **No Personal Data Sent:** When fetching market data, the application only requests public scheme identifiers (such as AMFI scheme codes). **Zero personal data, portfolio amounts, transaction histories, unit balances, or profile information are ever transmitted over the network.**
- **Local Offline Caching:** Fetched NAV rates and historical mutual fund data are cached in your local on-device database so that your portfolio valuation remains accessible offline.

---

## 5. Financial Data Accuracy & Market Delays

Financial information displayed by FinBalance is intended strictly for personal tracking and informational purposes.

- **Market Data Delays:** Mutual fund Net Asset Values (NAVs) and other externally retrieved financial information may be delayed and might not reflect the most recent available market value.
- **Difference from Transaction Prices:** Displayed values may differ from actual execution, settlement, purchase, or redemption prices provided by your fund house, broker, or depository participant.
- **Subject to Market Schedules:** Market prices, NAVs, unit balances, and calculated portfolio valuations are subject to provider availability, market operating schedules, update frequency, and data feed accuracy.
- **Verification Recommended:** Users should independently verify all critical financial records and valuations directly with their official financial institutions, asset management companies, or registered intermediaries before making investment or borrowing decisions.
- **No Financial Execution:** FinBalance is a personal record-keeping application. It does not execute purchases, redemptions, deposits, withdrawals, transfers, or any financial transactions merely by recording or displaying them.

---

## 6. Multi-Profile & Family Privacy

FinBalance supports multiple financial profiles to help users manage family members' finances independently.

- **Local Profile Isolation:** Each profile maintains its own isolated holdings, asset allocations, SIP schedules, and transactions within your device's local database.
- **Zero Inter-Profile Sharing Over Network:** Profiles are not linked across devices and are never synced to any server. Switching between profiles is entirely an on-device operation.

---

## 7. Third-Party Services, Advertising & Voluntary Support

FinBalance maintains a transparent approach to third-party integrations, advertising, and voluntary support:

- **Current Advertising State:** The application currently does not display advertisements and has no paid features, subscriptions, or in-app purchases. We intend to keep FinBalance ad-free and free of charge for as long as community support allows. This describes current behaviour and intent only and is not a promise or guarantee that advertising or pricing will never be introduced or changed in the future.
- **Future Disclosures:** If advertising or additional third-party services are introduced at a later stage, the applicable privacy disclosures will be updated accordingly. Advertisers do not receive your financial records or balance sheet information.
- **Voluntary Support:** Settings includes optional links to support the developer through Ko-fi, PayPal, and UPI. Supporting is entirely optional and unlocks nothing in the application. These links open in your browser or payment app only when you tap them. Payments are handled entirely by those third-party services under their own terms and privacy policies; FinBalance does not collect, see, or store any payment details and does not know who has supported it. The UPI QR code is generated on your device from the developer's public UPI ID.
- **External Public Feeds:** Apart from links you choose to open, the only network requests initiated by the application are directed to public market data services over secure HTTPS/TLS connections to retrieve scheme lists and NAV figures. Separately, the application contacts GitHub (api.github.com and github.com) over HTTPS to check whether a newer release is available and, only when you tap Download & install, to download the update file. These requests contain no personal or financial data. The optional CAS and NPS statement imports read the PDF you choose entirely on your device; the file, its password and its contents are never uploaded, and matching funds only uses the public AMFI NAV file. Backups are written only to the location you choose, or to this phone's app folder or your own Google Drive if you switch on automatic backup; they are not encrypted, so keep them private.

---

## 8. Security

We take the security of your financial records seriously:
- **Transport Security:** All network requests for public mutual fund NAV rates use encrypted HTTPS/TLS connections.
- **OS-Level Protection:** Your local database relies on your device's operating system security sandbox.
- **Saved Logins:** The optional Saved logins section (Settings > Security) keeps the names, websites, usernames and passwords you type in a file on your device, encrypted with AES-256-GCM. The key is held in the Android Keystore, the section opens only after your fingerprint, face or phone PIN, and screenshots are blocked while it is open. It is never uploaded and is not part of a backup file, so it cannot be restored on another phone.
- **User Responsibility:** Because data is stored locally without external password gates, your device security is paramount. We strongly recommend protecting your device with a strong passcode, biometric authentication (fingerprint/face recognition), full-disk encryption, and keeping your operating system up to date.

---

## 9. Data Retention & Deletion

Because FinBalance stores all data locally on your device:
- **Full User Control:** You maintain complete control over data retention.
- **Record Deletion:** You can delete individual transactions, SIP schedules, mutual fund holdings, or entire profiles at any time from within the application interface.
- **Permanent Purge:** Deleting a profile or tapping "Clear All Data" in Settings permanently purges the respective records from your device's local database.
- **App Uninstall:** Uninstalling FinBalance completely removes the application and its local database from your device operating system. Because we do not maintain server backups, uninstalled data cannot be recovered by us.

---

## 10. Backup & Export

FinBalance provides local data export and backup utilities to allow you to safeguard your records:
- **Local File Control:** When you generate an export file or database backup, the file is saved directly to your local file system or shared storage destination chosen by you.
- **Automatic backup (optional, off by default):** Settings > Backup & Restore can save a backup to this phone on a schedule you choose. If you also sign in with Google, a copy is uploaded to a hidden app-only folder in your own Google Drive (the drive.appdata permission: FinBalance cannot see any other file in your Drive). The upload goes directly from your phone to Google over HTTPS; the developer never receives it. Backup files are not encrypted, so protect your Google account. You can sign out, switch backups off, or delete the files in Drive at any time.
- **No other uploads:** Backup files are never uploaded to any server or cloud service other than your own Google Drive when you choose that. You retain full control over where backup files are stored and how they are transferred.

---

## 11. Children's Privacy

FinBalance is designed for general audiences and personal finance tracking. We do not knowingly target or collect any personal information from children under the age of 13. Because no personal data is collected or transmitted by the application, FinBalance complies with child privacy protections by default.

---

## 12. Changes to This Privacy Policy

We may update this Privacy Policy from time to time to reflect application improvements, new features, or regulatory requirements. Any updates will be:
1. Reflected in this document with a revised "Effective Date".
2. Included in the application's in-app Privacy Policy screen.

Continued use of FinBalance following policy updates signifies your acknowledgment and acceptance of the revised terms.

---

## 13. Governing Law & Compliance

FinBalance is developed in accordance with the principles of data minimization, local processing, and user consent set forth in:
- The **Information Technology Act, 2000** (India) and applicable amendments.
- The **Digital Personal Data Protection Act, 2023** (DPDP Act, India).

By confining all personal financial information to on-device processing and transmitting zero user identifiers, FinBalance inherently adheres to privacy-by-design standards.

---

## 14. Effective Date & Version

- **Effective Date:** November 2026
- **Version:** 1.1.0
- **Hosted Policy:** [https://nakshara.vercel.app/finbalance/privacy](https://nakshara.vercel.app/finbalance/privacy)

---

## Support

For technical support, feedback, and application inquiries:

- **Developer Portfolio:** [https://amruthlp.vercel.app](https://amruthlp.vercel.app)
- **Hosted Policy Document:** [https://nakshara.vercel.app/finbalance/privacy](https://nakshara.vercel.app/finbalance/privacy)
- **Contact Details:** [naksharatech@gmail.com](mailto:naksharatech@gmail.com)
