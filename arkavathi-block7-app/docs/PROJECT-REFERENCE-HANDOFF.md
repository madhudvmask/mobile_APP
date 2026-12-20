# Chamundi Greens Association Platform — Project Reference & Handoff

**Last Updated:** 10 Dec 2026  
**Project Status:** Paused for ~2 days · Fully working, tested, and demo-ready (Android APK + iPhone Web App + Committee Admin Portal + SQLite Backend)  
**Layout:** Chamundi Greens Layout Welfare Association · 45 Acres · 827 Plots · M Hosahalli, Bengaluru 562149 · `cglwa0625@gmail.com`

---

## 1. Workspace Folder Map

| Component | Path | Tech Stack |
| :--- | :--- | :--- |
| **Flutter Mobile & Web App** | `c:\Users\madr\Documents\chamundi-greens-app` | Flutter 3.50.1 · Dart 3.14.0 · Provider · `material_ui` · `image_picker` · `url_launcher` |
| **Node.js Backend & Admin Portal** | `c:\Users\madr\Documents\chamundi-greens-backend` | Node 24 (`node:sqlite`) · Express · JWT · bcrypt · `exceljs` · `pdfkit` |
| **Live SQLite Database** | `c:\Users\madr\Documents\chamundi-greens-backend\data\chamundi.db` | SQLite WAL mode (auto-imports legacy `chamundi-data.xlsx` if present) |
| **Uploaded Images & PDFs** | `c:\Users\madr\Documents\chamundi-greens-backend\uploads\` | Served statically at `/uploads/*` |
| **Deployed iPhone Web App (PWA)** | `c:\Users\madr\Documents\chamundi-greens-backend\public\app\` | Built from Flutter Web (`--base-href /app/`), served at `/app/` |
| **Committee Admin Web Portal** | `c:\Users\madr\Documents\chamundi-greens-backend\public\admin\` | Vanilla HTML/CSS/JS dashboard served at `/admin` |
| **Built Android Release APK** | `c:\Users\madr\Documents\chamundi-greens-app\build\app\outputs\flutter-apk\app-release.apk` | 54.5 MB · Verified on `Chamundi_Pixel` (`emulator-5554`) |

---

## 2. Quick Start Commands (When You Resume)

### A. Start the Backend Server (Required for App + Admin Portal)
```powershell
cd c:\Users\madr\Documents\chamundi-greens-backend
npm start
```
Server binds to **`0.0.0.0:4000`**:
- **Admin Portal:** `http://localhost:4000/admin`
- **Resident Web App (Chrome / iPhone Safari):** `http://localhost:4000/app/`
- **Health Check:** `http://localhost:4000/api/health`

### B. Open on a Real iPhone (Same Wi-Fi)
1. Find your laptop's current Wi-Fi IP (`ipconfig` — last known IP was `10.216.80.142`).
2. Open Safari on iPhone → `http://<YOUR-WIFI-IP>:4000/app/`
3. Tap **Share → Add to Home Screen** to install as a full-screen app icon.
4. **If iPhone times out (Windows Firewall):** Run once in PowerShell (**Run as Administrator**):
   ```powershell
   New-NetFirewallRule -DisplayName "Chamundi Greens App (Port 4000)" -Direction Inbound -Protocol TCP -LocalPort 4000 -Action Allow
   ```

### C. Boot Android Emulator & Run / Install App
- **AVD Name:** `Chamundi_Pixel` (Android 15 / API 35, `emulator-5554`)
```powershell
# Launch emulator
& "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd Chamundi_Pixel

# Run in debug mode (live reload)
cd c:\Users\madr\Documents\chamundi-greens-app
flutter run -d emulator-5554

# Or install the built release APK
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" -s emulator-5554 install -r "build\app\outputs\flutter-apk\app-release.apk"
```

### D. Verify & Rebuild Everything After Future Edits
```powershell
cd c:\Users\madr\Documents\chamundi-greens-app
flutter analyze
flutter test

# Rebuild iPhone / Web PWA and copy into backend
flutter build web --release --base-href /app/
Remove-Item "c:\Users\madr\Documents\chamundi-greens-backend\public\app" -Recurse -Force -ErrorAction SilentlyContinue
Copy-Item "build\web" "c:\Users\madr\Documents\chamundi-greens-backend\public\app" -Recurse

# Rebuild Android Release APK
flutter build apk --release
```

---

## 3. Demo Login Credentials

| Portal / Role | Username / Site No. | Password | Notes |
| :--- | :--- | :--- | :--- |
| **Resident App (Due Status)** | `A-42` | `123456` | Ramesh Kumar · Good for demoing Pay Bill, Payment Proof Upload, Pending Listing |
| **Resident App (Paid Status)** | `A-40` | `123456` | Ramesh Kumar · Good for demoing Official PDF Receipt download |
| **Admin Portal — Super Admin** | `admin` | `admin123` | Full Committee Dashboard access |
| **Admin Portal — Treasurer** | `treasurer` | `admin123` | Payments, Receipts, Accounts Ledger |
| **Admin Portal — Secretary** | `secretary` | `admin123` | Notices, Complaints, Polls, Moderation |

---

## 4. Complete Feature Inventory (What Is Built & Working)

### Mobile App (`chamundi-greens-app/lib/`)
- **Upgraded Home Dashboard (`screens/home_screen.dart`):**
  - Greeting (`Hi, Ramesh · Site A-42`) + instant **`EN / ಕನ್ನಡ`** toggle pill.
  - **Maintenance 2026 Hero Card** (`Paid` / `Due`, `₹1,000`, `Pay now` / `View`).
  - **3×3 Layout Services Grid:** `Pay`, `Paid list`, `Complaint`, `Numbers`, `Gate Pass`, `Accounts`, `Polls` *(with live open count badge)*, `Layout Map`, `Association`.
  - **Community Marketplace Highlight Cards:** `Rent & Sell` *(live verified count)* & `Buy & Sell` *(live neighbor items count)*.
  - **Latest Notice Card** with `View all`.
- **Payments & Receipts (`screens/pay_bill_screen.dart`):**
  - 1-tap UPI ID copy, SBI Bank details, **Submit Payment Proof / UTR + screenshot upload**, and **Download Official PDF Receipt** once approved.
- **Paid List & Plot Status (`screens/paid_list_screen.dart`, `screens/profile_screen.dart`):**
  - Search by Site No., Owner Name, or Plot Status (*Owner Occupied, Vacant Plot, Under Construction, Rented*), tap any owner for profile card with photo + 1-tap Call.
- **Complaints (`screens/register_complaint_screen.dart`, `screens/my_complaints_screen.dart`):**
  - Photo upload, ticket ID (`CG-1042+`), status tracking (*Submitted → In Progress → Resolved*), and live Committee replies.
- **Accounts & Documents (`screens/accounts_docs_screen.dart`):**
  - Monthly Income / Expense Ledger summary + itemized entries with bill photos, plus Documents Vault (Bylaws, AGM Minutes, Forms, Legal).
- **Polls & Events (`screens/polls_events_screen.dart`):**
  - Strictly **1 vote per Site Number** with live tallies/percentages + Events & Photo Gallery.
- **Gate & Visitor Pass (`screens/gate_pass_screen.dart`):**
  - Generate pass codes (`CG-GP-xxxx`) for Family Visitors, Construction Material Trucks, Deliveries, and Workers; cancel anytime.
- **Rent & Sell Board (`screens/property_board_screen.dart`):**
  - **Committee Approval Required** before going live (keeps brokers out).
  - Owners post `For Rent` / `For Sale` with photo, price, dimensions; track status under *My Posts*; one-tap **Call Owner** & **WhatsApp**; mark **Rented / Sold**.
- **Community Buy & Sell (`screens/community_market_screen.dart`):**
  - **Instant Publish + Admin Delete** (neighborhood OLX/Quikr for cycles, tables, appliances, garden saplings, free giveaways).
  - Search bar, category chips, photo upload, condition selector (*Like New / Used / Free*), one-tap **Call Neighbor** & **WhatsApp**, mark **Sold / Remove**.
- **English + ಕನ್ನಡ (Kannada) Support (`providers/locale_provider.dart`):**
  - Toggle from Home header pill or More screen.
- **Helpful Numbers, Association Committee, Rules & Zoomable Layout Map** with image uploads everywhere.

### Backend (`chamundi-greens-backend/src/`) & Admin Portal (`public/admin/`)
- **SQLite Tables (`sqliteStore.js`):** `admins`, `residents`, `complaints`, `notices`, `members`, `contacts`, `rules`, `settings`, `payments`, `ledger`, `documents`, `polls`, `poll_votes`, `events`, `gate_passes`, `property_listings`, `community_items`.
- **1-Click Multi-Sheet Excel Export:** `GET /api/admin/export-excel` generates `chamundi-greens-data.xlsx` with all 13 sheets live from SQLite.
- **Official PDF Receipts (`receiptPdf.js`):** `GET /api/payments/:id/receipt` and `GET /api/receipt/site/:siteNo`.
- **Admin Portal Tabs:**
  1. **Overview** (live KPIs + recent complaints + sidebar pending badges)
  2. **Residents & Paid List** (search, Paid/Due & Plot Status filters, photo upload, PDF receipt link, **green WhatsApp Due Reminder modal** with pre-filled message)
  3. **Payment Approvals** (pending badge, screenshot preview, Approve auto-marks Paid + logs income in Ledger + unlocks PDF receipt)
  4. **Accounts & Docs** (income/expense ledger + PDF/image document upload)
  5. **Complaints Inbox** (status update + official reply)
  6. **Polls & Events** (create/close polls + upload event/gallery photos)
  7. **Gate Passes** (Check In / Complete / Delete)
  8. **Rent & Sell Board** (pending approval badge, Approve & Publish, Reject with reason, Mark Rented/Sold, Post directly from Office)
  9. **Community Buy & Sell** (filter by category/status, Mark Sold, **Delete inappropriate/spam posts**)
  10. **Notices & Meetings**, **Association Committee**, **Helpful Numbers**, **Rules & Settings** (includes custom Layout Map upload)

---

## 5. Key Architecture Decisions Made

1. **Moderation Policy Split:**
   - **Rent & Sell (Plots/Houses)** → **Admin Approval required** before publishing (high-value transactions, prevents outside real-estate broker spam).
   - **Community Buy & Sell (Household Items)** → **Instant Publish + Admin Delete** (zero committee bottleneck for everyday items, full accountability via verified Site No., instant Admin removal if inappropriate).
2. **Smart Web API Auto-Detection (`lib/services/api_service.dart`):**
   - On Flutter Web, `ApiService.baseUrl` automatically uses `${Uri.base.origin}/api` when hosted on the backend (so it works seamlessly on `localhost:4000`, Wi-Fi IP `10.x.x.x:4000`, or any future HTTPS cloud URL without rebuilding).
   - On Android Emulator, it defaults to `http://10.0.2.2:4000/api` (override for cloud/physical Android builds using `--dart-define=API_URL=https://your-server.com/api`).
3. **Database & Ownership:**
   - Uses Node 24's built-in `node:sqlite` (`data/chamundi.db`) for safe concurrent writes at 827+ plots, while keeping **1-click Excel export** so committee members always have a familiar spreadsheet backup.

---

## 6. Presentation & Walkthrough Docs (Ready to Share)

| File | Path | Purpose |
| :--- | :--- | :--- |
| **Non-Technical Committee Walkthrough PDF (Latest)** | `c:\Users\madr\Documents\chamundi-greens-app\docs\Chamundi-Greens-Association-Walkthrough-v2.pdf` | Plain-language guide + 5-min meeting demo script (includes Rent & Sell + Buy & Sell) |
| **Walkthrough Markdown & HTML Source** | `docs\Chamundi-Greens-Association-Walkthrough.md` & `.html` | Edit & re-export to PDF anytime via headless Chrome |
| **Visual 17-Screen App Showcase PDF** | `c:\Users\madr\Documents\chamundi-greens-app\docs\app-snapshots\Chamundi-Greens-App-Showcase.pdf` | 7-page landscape screenshot deck captured live from `emulator-5554` |

---

## 7. Next Steps When You Return

1. **Committee Walkthrough Meeting:**
   - Share `Chamundi-Greens-Association-Walkthrough-v2.pdf` + `Chamundi-Greens-App-Showcase.pdf` with committee members and walk through the live app on Android Emulator / iPhone Safari.
2. **Cloud Hosting (Make App Work on 4G/5G Everywhere):**
   - Deploy `chamundi-greens-backend` using the existing `Dockerfile` / `render.yaml` (set persistent disk for `data/` + `uploads/` and configure `JWT_SECRET` in `.env`).
   - Rebuild Android APK pointing to the cloud URL:
     ```powershell
     flutter build apk --release --dart-define=API_URL=https://<your-cloud-url>/api
     ```
   - *(Note: The iPhone Web App at `https://<your-cloud-url>/app/` will auto-connect to the cloud API with zero code changes!)*
3. **Import Real 827-Plot Owner Data:**
   - Replace demo residents with the verified Chamundi Greens Excel list (Site No., Owner Name, Mobile No., Plot Status, Paid/Due status) and set default onboarding passwords / password-change flow.
4. **Optional Polish Before Full Rollout:**
   - Add **Change Password** screen in `ProfileScreen` for residents.
   - Add **custom Chamundi Greens app launcher icon** (Android & iOS/Web) via `flutter_launcher_icons`.
   - Add **Push Notifications** (Firebase Cloud Messaging) for new notices, payment approvals, and complaint replies.
   - Prepare signed Android `.aab` for Google Play Store ($25 one-time fee) and optional Apple App Store / TestFlight build via Codemagic if native iOS is requested beyond the Safari PWA.
