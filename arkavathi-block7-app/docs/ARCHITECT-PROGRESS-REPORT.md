# Arkavathi Connect (BDA Layout) — Progress & Production Readiness Report

**Prepared for:** Solution / Technical Architect  
**Date:** 20 December 2026  
**Overall Status:** Feature-Complete, Security-Hardened, Privacy-First & Release APK Built · **Pending Infrastructure, Credentials & Play Store Sign-Off**

---

## 1. Executive Summary

**Arkavathi Connect** is a cross-platform civic & residents community platform built for **Arkavathi Layout (BDA, North Bengaluru)** — structured to support all blocks of the layout — consisting of a **Flutter mobile/web app**, a **Node.js + SQLite REST API**, and a **Committee Admin Web Portal**.

All core community features, privacy-first registration (zero sensitive document collection), direct official BDA/BBMP/BWSSB/BESCOM portal grievance escalation, in-app + FCM push notification plumbing, major security remediations, Google Play Store technical requirements, and a release Android APK have been implemented and verified locally:

| Area | Status | Verification |
| :--- | :--- | :--- |
| **Flutter App (`arkavathi-block7-app`)** | Code Complete & APK Built | `flutter analyze` → **0 issues** · `flutter test` → **7/7 passing** · `app-release.apk` built |
| **Backend API (`arkavathi-block7-backend`)** | Code Complete | `node --check` passing · `npm audit --omit=dev` → **0 vulnerabilities** |
| **Notifications (In-App + FCM)** | Wired & Ready | Graceful in-app fallback active; awaiting Firebase JSON keys for live push |
| **Security & Privacy Hardening (#9, #11–#15)** | Implemented | Auth lockdown, PII stripping, no registration doc uploads, Helmet, rate limiting, safe uploads, zero-dep XLSX |
| **Google Play Store Tech Fixes (#1–#8)** | Implemented | Signing config, HTTPS-only, account deletion, privacy policy, UGC reporting, R8 shrinking |
| **Production Hosting & Store Submission** | **Pending** | Needs hosting/HTTPS, prod secrets, Firebase keys, upload keystore, Play Console |

---

## 2. System Architecture Snapshot

| Layer | Repository / Location | Technology Stack |
| :--- | :--- | :--- |
| **Mobile & Web App** | `arkavathi-block7-app/` | Flutter 3.50.1 · Dart 3.14 · Provider · `material_ui` · `firebase_core` / `firebase_messaging` / `flutter_local_notifications` |
| **Android Package & APK** | `android/app/build.gradle.kts` | `com.arkavathiconnect.app` · Display Name: **Arkavathi Connect** · R8 minification & resource shrinking enabled · Custom adaptive icon (API 26+) · Release APK generated |
| **Backend API** | `arkavathi-block7-backend/` | Node.js + Express 4 (`port 4100`) · `node:sqlite` (WAL mode) · JWT (`HS256`) · `bcryptjs` · `helmet` · `express-rate-limit` · `pdfkit` · `firebase-admin` |
| **Database** | `data/arkavathi7.db` | **25 SQLite tables** (residents, tenants, admins, notices, BDA updates, complaints, payments, ledger, documents, polls, poll_votes, events, help_requests, local_helpers, gate_passes, property_listings, community_items, notifications, notification_reads, device_tokens, content_reports, members, contacts, rules, settings) |
| **File Storage** | `uploads/` & `uploads/private/` | Public community/profile media in `uploads/`; payment receipts (if uploaded) isolated in `uploads/private/` behind authenticated `/api/private-files/:filename` |
| **Committee Admin Portal** | `public/admin/` (served at `/admin`) | Vanilla HTML/CSS/JS dashboard with 15 management sections + 1-click `.xlsx` export |

---

## 3. What Has Been Completed

### A. Core Product Features (App + API + Admin Portal)
- **Role-Based Privacy-First Resident Onboarding & Auth:**
  - Plot Owners sign in via **Site No. + Password** (e.g., `7B-218`); Rental Tenants sign in via **Mobile No. + Password** with owner/committee approval workflow.
  - **No Sensitive Document Collection:** Registration strictly collects basic contact/plot details and an optional profile photo only — **no Sale Deeds, Khata, Aadhaar, or Rental Agreement uploads** are requested or stored. Verification is performed directly by the Committee or Plot Owner.
  - Bilingual UI toggle (**English / ಕನ್ನಡ**).
- **Civic & Association Modules:**
  - **BDA Updates** tab with Layout Civic Infra Tracker (*Roads, Cauvery, UGD, Streetlights*) & Notices/Meetings feed.
  - **Civic Issues / Complaints + Direct Official Portal Escalation:** Photo uploads, ticket tracking, committee responses, plus 1-tap **"Raise on Official BDA Website"** (along with Karnataka Janaspandana, BBMP, BWSSB, and BESCOM) that auto-copies the formatted complaint text to clipboard and opens the official portal with a Play Store non-affiliation disclaimer.
  - **Interactive Polls & Events** (strictly 1 vote per Site No.; Tenants have view-only access to polls).
  - **Accounts & Documents Vault** (income/expense ledger, bylaws, AGM minutes, PDF receipts).
  - **My Tenants** management for plot owners (add, approve/reject, revoke rental tenants).
  - **About Arkavathi Layout** (Then & Now gallery, history, amenities, layout map, helpful civic numbers, committee directory, rules).
- **Community & Marketplace Modules:**
  - **Rent & Sell Board** (committee-moderated to prevent broker spam).
  - **Neighbor Buy & Sell** marketplace.
  - **Local Help & Jobs** (*Need Help* requests + *Trusted Helpers* community vouching).
- **Committee Admin Portal (`/admin`):**
  - Overview dashboard, Registration Approvals, Site Owners Directory, Rental Tenants, Docs & Funds, Civic Issues Inbox, Polls & Events, Rent & Sell Board, Neighbor Buy & Sell, Local Help & Jobs, Notices & Meetings, Notifications & Alerts, Association Committee, Civic Numbers, Settings, and 1-click multi-sheet Excel export (`.xlsx`).

### B. Notifications & Push Infrastructure (In-App + FCM)
- **Backend (`src/notifications.js`, `src/sqliteStore.js`, `src/server.js`):**
  - Added `notifications`, `notification_reads`, and `device_tokens` tables.
  - Implemented resident endpoints (`/api/notifications`, read / read-all, token register/unregister) and admin broadcast endpoints (`GET/POST/DELETE /api/admin/notifications`).
  - Wired automatic alert triggers across notices, BDA updates, polls, events, documents, complaints, payments, listings, tenant registrations/updates, and local help recommendations.
  - Integrated `firebase-admin` (topic push to `all_residents`, `owners`, `tenants` + token multicast) with graceful degradation to in-app notifications when Firebase credentials are not yet mounted.
  - Added **Notifications & Alerts** composer & history tab in the Admin Portal.
- **Flutter (`push_notification_service.dart`, `notification_provider.dart`, `notifications_screen.dart`):**
  - Integrated `firebase_core`, `firebase_messaging` (v17), and `flutter_local_notifications` (v23) with Android notification channel `arkavathi_alerts` (`Arkavathi Connect Alerts`) and `POST_NOTIFICATIONS` permission.
  - Conditional Gradle application of `com.google.gms.google-services` when `android/app/google-services.json` is present.
  - Bell icon with unread badge on Home, unread indicators in navigation, deep-linking via `appNavigatorKey`, and token cleanup on logout.

### C. Security & Privacy Hardening Completed
- **#9 Authenticated Endpoints & PII Protection:**
  - Locked down resident data endpoints (`/api/bootstrap`, `/api/paid-list`, `/api/ledger`, `/api/documents`, `/api/events`, `/api/polls`, `/api/listings`, `/api/items`, `/api/help-requests`, `/api/local-helpers`, `/api/bda-updates`) with `requireResident`.
  - Stripped sensitive PII (`phone`, `email`, `address`, `vehicleNo`, `ownershipProofUrl`) from shared directory responses via `formatResidentDirectory()`.
  - Protected PDF receipts (`/api/payments/:id/receipt`, `/api/receipt/site/:siteNo`) with `requireResidentOrAdmin` + site ownership check.
  - Removed ownership/ID/rental document uploads from `POST /api/auth/register` and the Flutter Registration screen; updated `/privacy` and `/delete-account` disclosures accordingly.
- **#11 JWT Hardening (`src/auth.js`):** Pinned `HS256` algorithm; server refuses to boot in `NODE_ENV=production` unless `JWT_SECRET` is configured (32+ chars, non-default).
- **#12 Rate Limiting & Upload Validation:** Added `express-rate-limit` (Auth: 15/15m, Uploads: 30/15m, General API: 400/15m), 8 MB payload cap, and magic-byte verification (`PNG`, `JPG`, `GIF`, `WebP`, `PDF`) in `saveDataUrlAsset()`.
- **#13 HTTP Security Headers & CORS:** Added `helmet`, disabled `X-Powered-By`, and added `ALLOWED_ORIGINS` CORS allowlist enforcement for production.
- **#14 Account Enumeration Mitigation:** Unified resident login error messages + dummy bcrypt verification on missing accounts.
- **#15 Dependency Vulnerability Remediation:** Removed vulnerable `exceljs` (8 audit findings) and replaced it with a zero-dependency `src/xlsxWriter.js` using Node's built-in `zlib` (including Excel formula-injection neutralization). `npm audit --omit=dev` now reports **0 vulnerabilities**.

### D. Google Play Store Technical Readiness Completed
- **#1 Release Keystore Signing:** `build.gradle.kts` configured to load `android/key.properties`; added `android/key.properties.example` and `.gitignore` entries for keystores/properties.
- **#2 HTTPS-Only in Release:** Replaced `usesCleartextTraffic="true"` with `network_security_config.xml` (`cleartextTrafficPermitted="false"` globally; localhost/emulator cleartext only) and set `android:allowBackup="false"`.
- **#3 In-App & Web Account Deletion:** Added password-verified `DELETE /api/auth/me`, public web deletion page `GET /delete-account`, and in-app **Delete Account** dialog in `profile_screen.dart`.
- **#4 Public Privacy Policy:** Added public HTML page `GET /privacy` (explicitly stating zero property/ID document collection) and linked it from `terms_screen.dart`.
- **#5 Clean Release Login UI:** Removed 1-tap demo chips; in `kReleaseMode`, login fields start empty and demo hints are hidden.
- **#6 Disabled Offline Auth Fallback in Release:** `AuthProvider.signIn()` throws on unreachable backend in `kReleaseMode` instead of falling back to mock offline login.
- **#7 User-Generated Content (UGC) Moderation:** Added `content_reports` table + `POST /api/reports`, `GET/PATCH /api/admin/reports` + reusable **Report Post** dialog (migrated to Flutter 3.50 `RadioGroup`) wired into Property Listings, Community Buy & Sell, and Local Help posts.
- **#8 App Size, Multi-Block Branding & Release APK:** Enabled R8 shrinking (`isMinifyEnabled`, `isShrinkResources`, `proguard-rules.pro`), renamed app & package ID to **Arkavathi Connect** (`com.arkavathiconnect.app`), and built verified release APK (`docs/Arkavathi-Connect-v1.0.0.apk`).

---

## 4. What Still Needs to Be Done (Remaining Action Plan)

### P0 — Required Before Production / Google Play Store Launch

| # | Task | Owner | Details / Acceptance Criteria |
| :---: | :--- | :--- | :--- |
| **1** | **Production Hosting, Domain & HTTPS** | Infra / Arch | Provision cloud VM / container (e.g., AWS Lightsail/EC2, GCP, Railway, Render, DigitalOcean) with a custom domain + TLS certificate (Nginx/Caddy reverse proxy). Mount persistent disk for `data/arkavathi7.db`, `uploads/`, and `uploads/private/`. |
| **2** | **Production Environment Variables** | Infra / Dev | Set `NODE_ENV=production`, strong random `JWT_SECRET` (32+ chars), `ALLOWED_ORIGINS` (admin/web origins), and `PORT`. |
| **3** | **Rotate Default Seed Passwords & Clean Admin Login (#10)** | Dev / Security | Replace default passwords (`admin123`, `123456` — intentionally kept during local dev/testing), remove pre-filled `value="admin"` / `value="admin123"` and password hints from `public/admin/index.html`, and purge demo seed data before real resident onboarding. |
| **4** | **Wire Firebase Credentials (FCM Push)** | Dev / Project Owner | Register Android package `com.arkavathiconnect.app` in Firebase: (a) download `google-services.json` → `arkavathi-block7-app/android/app/`, (b) Service Account JSON → `arkavathi-block7-backend/firebase-service-account.json` (or `FIREBASE_SERVICE_ACCOUNT_JSON` env var). Verify live push delivery on a physical Android device. |
| **5** | **Generate Upload Keystore & Build Signed `.aab`** | Release / Dev | Run `keytool` to create `upload-keystore.jks` (store backup securely in password manager/vault), configure `android/key.properties`, and run `flutter build appbundle --release --dart-define=API_URL=https://<domain>/api`. |
| **6** | **Google Play Console Submission** | Project Owner / Dev | Register Play Developer account, upload signed `.aab`, configure Privacy Policy URL (`https://<domain>/privacy`), Account Deletion URL (`https://<domain>/delete-account`), complete Data Safety & Content Rating forms, provide a reviewer test account under *App Access*, and complete closed testing (if using a personal Play account: 12 testers × 14 days). |

### P1 — Recommended Engineering Follow-Ups (Pre-GA or v1.1)

| # | Task | Details |
| :---: | :--- | :--- |
| **1** | **Admin Portal UI Tab for UGC Content Reports** | Backend endpoints (`GET /api/admin/reports`, `PATCH /api/admin/reports/:id`) are already built; add a **Reported Posts** moderation view in `public/admin/index.html` & `app.js` so committee admins can review/resolve flagged posts from the browser. |
| **2** | **Automated SQLite Backup & Monitoring** | Schedule daily SQLite online backups (`VACUUM INTO` / `.backup`) + `uploads/` snapshots to cloud object storage (S3/GCS), add uptime monitoring against `GET /api/health`, and centralize server error logs. |
| **3** | **Password Reset / Self-Service Recovery** | Currently no "Forgot Password" flow exists in the app. Decide between Admin-assisted reset vs. SMS/Email OTP reset. |
| **4** | **Legacy Android (< 8.0) Launcher PNG Icons** | Android 8+ (API 26+) uses the custom Arkavathi adaptive vector icon. Regenerate fallback `mipmap-*/ic_launcher.png` assets if older Android 7 devices need to be supported. |
| **5** | **Web PWA / iOS Strategy** | If supporting iPhone users immediately without Apple Developer fees ($99/yr), rebuild Flutter Web (`flutter build web --release --base-href /app/ --dart-define=API_URL=https://<domain>/api`) and serve at `/app/`. If native iOS App Store is planned, provision macOS/Xcode build + Apple Developer account + APNs key in Firebase. |
| **6** | **Git Hygiene & CI/CD** | Confirm git repository hosting, branch protection, and CI checks (`flutter analyze`, `flutter test`, `npm audit`) are set up for both repos (ensuring keystores, `.db`, and Firebase JSON keys remain gitignored). |

---

## 5. Decisions Needed From Architect

1. **Hosting & Infrastructure:** Confirm target cloud provider/runtime (single VM + Nginx/Caddy vs. managed container) and domain name (e.g., `api.arkavathiconnect.org`) so `API_URL`, CORS, and Play Console URLs can be finalized.
2. **Database & Storage Scale:** Confirm whether **SQLite (WAL) + local persistent volume + daily S3/GCS backups** is approved for v1 (expected scale: ~500–2,500 plots across Arkavathi Layout blocks), or if migration to **PostgreSQL + S3/R2** is required before launch.
3. **Authentication & Password Recovery:** Approve either **Admin-assisted password reset** (zero cost, simple) or **Email/SMS OTP** (requires SMTP/SMS provider like MSG91/SES) for resident onboarding & forgotten passwords.
4. **Admin Moderation Workflow:** Confirm whether the **Reported Posts UI tab** in the Admin Portal is required for v1 launch or can ship immediately after initial Play Store closed testing.
5. **iOS Release Path:** Confirm **Web PWA (`/app/`)** for iOS users in v1 vs. full native **Apple App Store** release.

---

## 6. Local Verification & Build Commands

```powershell
# Backend syntax & dependency audit
cd c:\Users\madr\Documents\arkavathi-block7-backend
node --check src/server.js
npm audit --omit=dev
npm start   # Runs on http://localhost:4100 (Admin: /admin, Health: /api/health)

# Flutter static analysis, widget test suite & Release APK
cd c:\Users\madr\Documents\arkavathi-block7-app
flutter analyze   # 0 issues
flutter test      # 7/7 passing
flutter build apk --release   # Outputs build/app/outputs/flutter-apk/app-release.apk

# Production Android App Bundle (after key.properties + live HTTPS domain are ready)
flutter build appbundle --release --dart-define=API_URL=https://<your-domain>/api
```
