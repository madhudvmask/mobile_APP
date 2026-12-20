const fs = require('node:fs');
const path = require('node:path');
// Load .env before any module that reads process.env at import time (auth JWT, FCM, PORT).
require('./loadEnv');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const bcrypt = require('bcryptjs');
const {
  DB_PATH,
  getDb,
  initDatabase,
  formatMediaRow,
  formatResidentDirectory,
  formatResidentPublic,
  formatTenantPublic,
  formatHelpRequestRow,
  formatLocalHelperRow,
  getSettingsMap,
  getPollsWithTallies,
  exportWorkbookBuffer,
} = require('./sqliteStore');
const { generateReceiptPdfStream } = require('./receiptPdf');
const {
  signToken,
  verifyToken,
  requireAdmin,
  requireResident,
  requireResidentOrAdmin,
} = require('./auth');
const {
  initFirebase,
  seedDefaultNotificationsIfEmpty,
  registerDeviceToken,
  unregisterDeviceToken,
  createAndSendNotification,
  getResidentNotifications,
  markNotificationRead,
  markAllNotificationsRead,
  getAdminNotificationsSummary,
} = require('./notifications');

const app = express();
const PORT = Number(process.env.PORT) || 4100;
const UPLOADS_DIR = path.join(__dirname, '..', 'uploads');
const PRIVATE_UPLOADS_DIR = path.join(UPLOADS_DIR, 'private');
fs.mkdirSync(UPLOADS_DIR, { recursive: true });
fs.mkdirSync(PRIVATE_UPLOADS_DIR, { recursive: true });

app.set('trust proxy', 1);
app.disable('x-powered-by');
app.use(
  helmet({
    contentSecurityPolicy: false,
    crossOriginResourcePolicy: { policy: 'cross-origin' },
  }),
);

const allowedOrigins = String(process.env.ALLOWED_ORIGINS || '')
  .split(',')
  .map((o) => o.trim())
  .filter(Boolean);

app.use(
  cors({
    origin(origin, callback) {
      // Allow native mobile apps (no Origin header) and same-origin requests
      if (!origin) return callback(null, true);
      if (allowedOrigins.length > 0) {
        return callback(null, allowedOrigins.includes(origin));
      }
      if (process.env.NODE_ENV !== 'production') {
        return callback(null, true);
      }
      // In production without explicit ALLOWED_ORIGINS, allow only HTTPS origins from same host or explicitly configured
      return callback(null, false);
    },
    credentials: true,
  }),
);

const apiLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 400,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Too many requests. Please try again shortly.' },
});

const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 15,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Too many login or registration attempts. Please wait 15 minutes and try again.' },
});

const uploadLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Too many file uploads. Please try again later.' },
});

app.use('/api/', apiLimiter);
app.use(express.json({ limit: '12mb' }));

// Never serve private proof files statically via /uploads/private
app.use('/uploads/private', (_req, res) => res.status(403).json({ error: 'Forbidden' }));
app.use('/uploads', express.static(UPLOADS_DIR, { dotfiles: 'deny' }));

const MAX_UPLOAD_BYTES = 8 * 1024 * 1024; // 8 MB decoded max

function hasValidMagicBytes(buf, ext) {
  if (!buf || buf.length < 4) return false;
  if (ext === 'png') return buf[0] === 0x89 && buf[1] === 0x50 && buf[2] === 0x4e && buf[3] === 0x47;
  if (ext === 'jpg') return buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff;
  if (ext === 'gif') return buf[0] === 0x47 && buf[1] === 0x49 && buf[2] === 0x46;
  if (ext === 'webp') {
    return (
      buf.length >= 12 &&
      buf.subarray(0, 4).toString('ascii') === 'RIFF' &&
      buf.subarray(8, 12).toString('ascii') === 'WEBP'
    );
  }
  if (ext === 'pdf') return buf.subarray(0, 4).toString('ascii') === '%PDF';
  return false;
}

function saveDataUrlAsset(dataUrl, prefix = 'img', allowPdf = false, isPrivate = false) {
  const pattern = allowPdf
    ? /^data:(image\/(png|jpeg|jpg|webp|gif)|application\/pdf);base64,(.+)$/i
    : /^data:(image\/(png|jpeg|jpg|webp|gif));base64,(.+)$/i;
  const match = String(dataUrl || '').match(pattern);
  if (!match) {
    throw Object.assign(
      new Error(
        allowPdf
          ? 'Please select a valid PNG, JPG, WebP, GIF, or PDF file'
          : 'Please select a valid image file (PNG, JPG, WebP, or GIF)',
      ),
      { status: 400 },
    );
  }
  const mime = match[1].toLowerCase();
  const ext = mime === 'application/pdf' ? 'pdf' : (match[2] || 'png').toLowerCase().replace('jpeg', 'jpg');
  const buf = Buffer.from(match[3], 'base64');
  if (buf.length > MAX_UPLOAD_BYTES) {
    throw Object.assign(new Error('File is too large (max 8 MB).'), { status: 413 });
  }
  if (!hasValidMagicBytes(buf, ext)) {
    throw Object.assign(new Error('Invalid or corrupted file content.'), { status: 400 });
  }
  const safePrefix = String(prefix).replace(/[^a-z0-9_-]/gi, '') || 'asset';
  const filename = `${safePrefix}-${Date.now()}-${Math.floor(Math.random() * 10000)}.${ext}`;
  const targetDir = isPrivate ? PRIVATE_UPLOADS_DIR : UPLOADS_DIR;
  fs.writeFileSync(path.join(targetDir, filename), buf);
  return isPrivate ? `/api/private-files/${filename}` : `/uploads/${filename}`;
}

function getOptionalResidentSite(req) {
  try {
    const auth = req.headers.authorization || '';
    const token = auth.startsWith('Bearer ') ? auth.slice(7) : '';
    if (!token) return '';
    const payload = verifyToken(token);
    return payload.type === 'resident' ? String(payload.siteNo || '') : '';
  } catch {
    return '';
  }
}

function computeLedgerSummary(rows) {
  let totalIncome = 0;
  let totalExpense = 0;
  for (const r of rows) {
    const amt = Number(r.amount) || 0;
    if (r.type === 'income') totalIncome += amt;
    else totalExpense += amt;
  }
  return { totalIncome, totalExpense, netBalance: totalIncome - totalExpense };
}

function formatDateBadge() {
  return new Date().toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' });
}

function normalizeSiteKey(siteNo) {
  return String(siteNo || '')
    .trim()
    .toUpperCase()
    .replace(/[\s-]+/g, '');
}

function getSecretaryContactText(conn) {
  const sec = conn
    .prepare("SELECT name, phone FROM members WHERE LOWER(role) = 'secretary' LIMIT 1")
    .get();
  if (sec && sec.phone) {
    return `Association Secretary (${sec.name}: ${sec.phone})`;
  }
  return 'the Association Secretary';
}

// Serve Admin Dashboard & Resident Mobile Web App (iPhone / Safari / PWA)
const adminDir = path.join(__dirname, '..', 'public', 'admin');
const webAppDir = path.join(__dirname, '..', 'public', 'app');
app.use('/admin', express.static(adminDir));
app.use('/app', express.static(webAppDir));
app.get('/app', (_req, res) => res.redirect('/app/'));
app.get('/', (_req, res) => res.redirect('/admin'));

// Public Privacy Policy & Account Deletion Pages (Required for Google Play Store listing)
app.get('/privacy', (_req, res) => {
  const settings = getSettingsMap();
  const assocName = settings.associationName || 'Arkavathi Layout Residents Association (BDA)';
  const email = settings.email || 'secretary@arkavathi7.org';
  const phone = settings.officePhone || 'Association Secretary';
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  return res.send(`<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Privacy Policy — ${assocName}</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; max-width: 780px; margin: 0 auto; padding: 28px 20px; line-height: 1.65; color: #142033; background: #f6f8fc; }
    .card { background: #fff; border: 1px solid #e1e8f2; border-radius: 16px; padding: 28px; }
    h1 { color: #173054; margin-top: 0; font-size: 1.6rem; }
    h2 { color: #1e4273; font-size: 1.1rem; margin-top: 22px; }
    a { color: #1e4273; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Privacy Policy</h1>
    <p><strong>${assocName}</strong> ("we", "our") operates the Arkavathi Connect mobile and web application exclusively for verified BDA plot owners and approved rental tenants of Arkavathi Layout, North Bengaluru.</p>
    <h2>1. Information We Collect</h2>
    <ul>
      <li><strong>Account &amp; Plot Details:</strong> Name, BDA Site Number, plot status/dimensions, floor/unit (for tenants), phone number, email address, and optional vehicle/family details.</li>
      <li><strong>Profile &amp; Community Media:</strong> Optional profile photo and photos you voluntarily attach to civic complaints or marketplace listings. We <strong>do not</strong> collect Sale Deeds, Khata, Aadhaar, or Rental Agreement documents during registration.</li>
      <li><strong>Community Submissions:</strong> Civic issue reports, poll votes, marketplace posts, local help requests, and content moderation reports.</li>
      <li><strong>Push Notification Tokens:</strong> Firebase Cloud Messaging (FCM) device token used solely to deliver layout notices, BDA circulars, and account alerts.</li>
    </ul>
    <h2>2. How We Use &amp; Protect Your Information</h2>
    <p>Your information is used strictly for resident verification, civic issue tracking, association communications, and community services. We <strong>never sell or share</strong> personal data with third-party advertisers. Payment receipts (if uploaded) are restricted to the account owner and authorized Association Committee admins.</p>
    <h2>3. Account &amp; Data Deletion</h2>
    <p>You may permanently delete your account and personal profile directly inside the app via <strong>Profile → Delete Account</strong>, or view instructions at <a href="/delete-account">/delete-account</a>.</p>
    <h2>4. Contact Us</h2>
    <p>For privacy questions or data requests, contact the Association Committee at <strong>${email}</strong> (${phone}).</p>
    <p><small>Last updated: December 2026</small></p>
  </div>
</body>
</html>`);
});

app.get('/delete-account', (_req, res) => {
  const settings = getSettingsMap();
  const assocName = settings.associationName || 'Arkavathi Layout Residents Association (BDA)';
  const email = settings.email || 'secretary@arkavathi7.org';
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  return res.send(`<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Delete Account — ${assocName}</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; max-width: 720px; margin: 0 auto; padding: 28px 20px; line-height: 1.65; color: #142033; background: #f6f8fc; }
    .card { background: #fff; border: 1px solid #e1e8f2; border-radius: 16px; padding: 28px; }
    h1 { color: #173054; margin-top: 0; font-size: 1.55rem; }
    h2 { color: #1e4273; font-size: 1.05rem; margin-top: 20px; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Delete Your Arkavathi Connect Account</h1>
    <p>You can permanently delete your resident or tenant account at any time:</p>
    <h2>Option 1: Instant In-App Deletion (Recommended)</h2>
    <ol>
      <li>Open the <strong>Arkavathi Connect</strong> app and sign in.</li>
      <li>Tap your <strong>Profile</strong> icon in the top-right corner of the Home screen.</li>
      <li>Scroll to the bottom and tap <strong>Delete Account</strong>.</li>
      <li>Confirm with your password to permanently erase your account, profile details, push tokens, and active listings.</li>
    </ol>
    <h2>Option 2: Request Deletion via Association Secretary</h2>
    <p>If you can no longer access the app, email <strong>${email}</strong> from your registered email or contact the Secretary with your Site No. / registered mobile number. Requests are processed within 7 days.</p>
    <h2>What Data Is Deleted</h2>
    <p>Your login credentials, personal contact details, profile photo, push notification tokens, and active marketplace/help posts are permanently deleted. Official association financial ledger records (if any) are retained solely for statutory audit compliance.</p>
  </div>
</body>
</html>`);
});

app.get('/api/health', (_req, res) => {
  res.json({ ok: true, datastore: 'sqlite', db: 'data/arkavathi7.db', excelExport: true });
});

/* ============================================================================
 * RESIDENT AUTH & PROFILE
 * ========================================================================== */

function normalizePhoneKey(raw) {
  const digits = String(raw || '').replace(/\D/g, '');
  return digits.length > 10 ? digits.slice(-10) : digits;
}

function formatLeaseValidUntil(monthsAhead = 11) {
  const dt = new Date();
  dt.setMonth(dt.getMonth() + monthsAhead);
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return `${String(dt.getDate()).padLeft ? String(dt.getDate()).padStart(2, '0') : String(dt.getDate()).padStart(2, '0')} ${months[dt.getMonth()]} ${dt.getFullYear()}`;
}

const DUMMY_BCRYPT_HASH = '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy';

app.post('/api/auth/login', authLimiter, async (req, res) => {
  try {
    const identifier = String(req.body.siteNo || req.body.identifier || '').trim();
    const password = String(req.body.password || '');
    if (!identifier || !password) {
      return res.status(400).json({ error: 'Site No (Owner) or Mobile No (Tenant) and password are required' });
    }

    const conn = getDb();
    const upperId = identifier.toUpperCase();
    const owner = conn.prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?').get(upperId);

    if (owner) {
      const valid = await bcrypt.compare(password, owner.passwordHash);
      if (!valid) return res.status(401).json({ error: 'Invalid site number / mobile or password.' });

      const status = String(owner.approvalStatus || 'Approved');
      if (status === 'Pending') {
        const secContact = getSecretaryContactText(conn);
        return res.status(403).json({
          code: 'PENDING_APPROVAL',
          error: `Your owner registration is awaiting Admin approval. For help, contact ${secContact}.`,
        });
      }
      if (status === 'Rejected') {
        const secContact = getSecretaryContactText(conn);
        const reason = String(owner.rejectionReason || '').trim();
        return res.status(403).json({
          code: 'REJECTED_APPROVAL',
          error: reason
            ? `Your registration was not approved: ${reason}. Contact ${secContact}.`
            : `Your registration was not approved by the Admin. Contact ${secContact}.`,
        });
      }

      const token = signToken({ type: 'resident', role: 'owner', siteNo: owner.siteNo, name: owner.name });
      return res.json({ token, resident: formatResidentPublic(owner) });
    }

    // Try Tenant login by 10-digit mobile number
    const phoneKey = normalizePhoneKey(identifier);
    const tenant = phoneKey.length >= 10
      ? conn.prepare('SELECT * FROM tenants WHERE phone = ?').get(phoneKey)
      : null;

    if (!tenant) {
      await bcrypt.compare(password, DUMMY_BCRYPT_HASH);
      return res.status(401).json({
        error: 'Invalid site number / mobile or password.',
      });
    }

    const valid = await bcrypt.compare(password, tenant.passwordHash);
    if (!valid) return res.status(401).json({ error: 'Invalid site number / mobile or password.' });

    const tStatus = String(tenant.approvalStatus || 'Pending');
    if (tStatus === 'Pending') {
      const secContact = getSecretaryContactText(conn);
      return res.status(403).json({
        code: 'PENDING_APPROVAL',
        error: `Your tenant registration for Site ${tenant.siteNo} is awaiting approval from the Plot Owner or Admin. For help, contact ${secContact}.`,
      });
    }
    if (tStatus === 'Vacated') {
      return res.status(403).json({
        code: 'TENANT_VACATED',
        error: `Your tenant access for Site ${tenant.siteNo} has been marked Vacated / deactivated by the Plot Owner or Admin.`,
      });
    }
    if (tStatus === 'Rejected') {
      const reason = String(tenant.rejectionReason || '').trim();
      return res.status(403).json({
        code: 'REJECTED_APPROVAL',
        error: reason
          ? `Your tenant request was not approved: ${reason}.`
          : `Your tenant registration for Site ${tenant.siteNo} was not approved.`,
      });
    }

    const token = signToken({
      type: 'resident',
      role: 'tenant',
      tenantId: tenant.id,
      siteNo: tenant.siteNo,
      floorUnit: tenant.floorUnit || '',
      name: tenant.name,
    });
    return res.json({ token, resident: formatTenantPublic(tenant) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.post('/api/auth/register', authLimiter, async (req, res) => {
  try {
    const accountType = String(req.body.accountType || 'owner').trim().toLowerCase() === 'tenant'
      ? 'tenant'
      : 'owner';
    const name = String(req.body.name || '').trim();
    const siteNo = String(req.body.siteNo || '').trim().toUpperCase();
    const phone = String(req.body.phone || '').trim();
    const alternatePhone = String(req.body.alternatePhone || '').trim();
    const email = String(req.body.email || '').trim();
    const password = String(req.body.password || '');
    const plotStatus = String(req.body.plotStatus || 'House Built · Owner').trim();
    const plotDimension = String(req.body.plotDimension || '').trim();
    const currentAddress = String(req.body.currentAddress || '').trim();
    const vehicleNo = String(req.body.vehicleNo || '').trim().toUpperCase();
    const familyMembers = String(req.body.familyMembers || '').trim();
    const floorUnit = String(req.body.floorUnit || '').trim();
    const ownerNameInput = String(req.body.ownerName || '').trim();

    if (!name || !siteNo || !phone || password.length < 6) {
      return res.status(400).json({
        error: 'Full name, site number, phone, and password (6+ chars) are required',
      });
    }

    const conn = getDb();
    const secContact = getSecretaryContactText(conn);

    // --- RENTAL TENANT REGISTRATION ---
    if (accountType === 'tenant') {
      const phoneKey = normalizePhoneKey(phone);
      if (phoneKey.length < 10) {
        return res.status(400).json({ error: 'Please enter a valid 10-digit mobile number for tenant login.' });
      }
      if (!floorUnit) {
        return res.status(400).json({ error: 'Floor / Unit (e.g. 1st Floor, Unit 2B) is required for tenants.' });
      }
      const existingTenant = conn.prepare('SELECT * FROM tenants WHERE phone = ?').get(phoneKey);
      if (existingTenant && existingTenant.approvalStatus === 'Approved') {
        return res.status(409).json({
          error: `Mobile ${phoneKey} already has active tenant access for Site ${existingTenant.siteNo}. Please sign in.`,
        });
      }
      if (existingTenant && existingTenant.approvalStatus === 'Pending') {
        return res.status(409).json({
          error: `A tenant request for mobile ${phoneKey} is already pending approval from the Owner or Admin.`,
        });
      }

      const siteKey = normalizeSiteKey(siteNo);
      const linkedOwner = conn
        .prepare("SELECT siteNo, name FROM residents WHERE REPLACE(REPLACE(UPPER(siteNo), '-', ''), ' ', '') = ?")
        .get(siteKey);

      let photoUrl = String(req.body.photoUrl || '').trim();
      if (req.body.photoDataUrl) {
        photoUrl = saveDataUrlAsset(req.body.photoDataUrl, `tenant-photo-${phoneKey}`, false);
      }
      // Do not collect sensitive ID or rental agreement documents during registration
      const rentalProofUrl = '';

      const passwordHash = await bcrypt.hash(password, 8);
      const now = new Date().toISOString();
      const validUntil = formatLeaseValidUntil(11);
      const resolvedSite = linkedOwner ? linkedOwner.siteNo : siteNo;
      const resolvedOwnerName = ownerNameInput || (linkedOwner ? linkedOwner.name : '');

      if (existingTenant) {
        conn
          .prepare(
            `UPDATE tenants
             SET siteNo = ?, ownerName = ?, floorUnit = ?, name = ?, email = ?, vehicleNo = ?,
                 familyMembers = ?, passwordHash = ?, approvalStatus = 'Pending', approvedBy = '',
                 validUntil = ?, rentalProofUrl = ?, photoUrl = ?, registeredAt = ?, reviewedAt = '', rejectionReason = ''
             WHERE id = ?`,
          )
          .run(
            resolvedSite, resolvedOwnerName, floorUnit, name, email, vehicleNo, familyMembers,
            passwordHash, validUntil, rentalProofUrl || existingTenant.rentalProofUrl || '',
            photoUrl || existingTenant.photoUrl || '', now, existingTenant.id,
          );
        const updated = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(existingTenant.id);
        return res.status(201).json({
          pendingApproval: true,
          message: `Tenant registration submitted for Site ${resolvedSite} (${floorUnit})! The Plot Owner or Admin needs to approve before you can sign in using mobile ${phoneKey}.`,
          resident: formatTenantPublic(updated),
        });
      }

      const id = `tnt-${Date.now()}`;
      conn
        .prepare(
          `INSERT INTO tenants
            (id, siteNo, ownerName, floorUnit, name, phone, email, vehicleNo, familyMembers,
             passwordHash, approvalStatus, approvedBy, validUntil, rentalProofUrl, photoUrl,
             registeredAt, reviewedAt, rejectionReason)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Pending', '', ?, ?, ?, ?, '', '')`,
        )
        .run(
          id, resolvedSite, resolvedOwnerName, floorUnit, name, phoneKey, email, vehicleNo,
          familyMembers, passwordHash, validUntil, rentalProofUrl, photoUrl, now,
        );
      const createdTenant = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(id);
      if (linkedOwner) {
        createAndSendNotification({
          audience: `SITE:${resolvedSite}`,
          category: 'tenant',
          title: `New Tenant Request for Site ${resolvedSite}`,
          body: `${name} (${floorUnit}) requested tenant access for your plot. Review under My Tenants.`,
          route: 'tenants',
          refId: id,
          priority: 'high',
        });
      }
      return res.status(201).json({
        pendingApproval: true,
        message: `Tenant registration submitted for Site ${resolvedSite} (${floorUnit})! Once the Plot Owner or Admin approves, sign in using your mobile number ${phoneKey}.`,
        resident: formatTenantPublic(createdTenant),
      });
    }

    // --- PLOT OWNER REGISTRATION ---
    const siteKey = normalizeSiteKey(siteNo);
    const existing = conn
      .prepare("SELECT * FROM residents WHERE REPLACE(REPLACE(UPPER(siteNo), '-', ''), ' ', '') = ?")
      .get(siteKey);

    if (existing) {
      const existingStatus = String(existing.approvalStatus || 'Approved');
      if (existingStatus === 'Approved') {
        return res.status(409).json({
          error: `Site ${existing.siteNo} is already registered and approved. Please sign in or contact ${secContact}.`,
        });
      }
      if (existingStatus === 'Pending') {
        return res.status(409).json({
          error: `A registration for Site ${existing.siteNo} is already pending Admin approval. If this is your plot, please contact ${secContact}.`,
        });
      }
    }

    let photoUrl = String(req.body.photoUrl || '').trim();
    if (req.body.photoDataUrl) {
      photoUrl = saveDataUrlAsset(req.body.photoDataUrl, `reg-photo-${siteNo}`, false);
    }

    // Do not collect sensitive ownership/property documents during registration
    const ownershipProofUrl = '';

    const passwordHash = await bcrypt.hash(password, 8);
    const now = new Date().toISOString();

    if (existing) {
      conn
        .prepare(
          `UPDATE residents
           SET name = ?, phone = ?, alternatePhone = ?, email = ?, passwordHash = ?,
               plotStatus = ?, plotDimension = ?, currentAddress = ?, vehicleNo = ?,
               familyMembers = ?, photoUrl = ?, ownershipProofUrl = ?,
               approvalStatus = 'Pending', registeredAt = ?, reviewedAt = '', rejectionReason = ''
           WHERE siteNo = ?`,
        )
        .run(
          name,
          phone,
          alternatePhone,
          email,
          passwordHash,
          plotStatus,
          plotDimension,
          currentAddress,
          vehicleNo,
          familyMembers,
          photoUrl || existing.photoUrl || '',
          ownershipProofUrl || existing.ownershipProofUrl || '',
          now,
          existing.siteNo,
        );
    } else {
      const settings = getSettingsMap();
      conn
        .prepare(
          `INSERT INTO residents (
             siteNo, name, phone, alternatePhone, email, passwordHash,
             isPaid, amount, year, paidOn, photoUrl, plotStatus, plotDimension,
             currentAddress, vehicleNo, familyMembers, ownershipProofUrl,
             approvalStatus, registeredAt, reviewedAt, rejectionReason
           )
           VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, 'Pending', ?, ?, ?, ?, ?, ?, ?, 'Pending', ?, '', '')`,
        )
        .run(
          siteNo,
          name,
          phone,
          alternatePhone,
          email,
          passwordHash,
          Number(settings.maintenanceAmount) || 1000,
          Number(settings.maintenanceYear) || 2026,
          photoUrl,
          plotStatus,
          plotDimension,
          currentAddress,
          vehicleNo,
          familyMembers,
          ownershipProofUrl,
          now,
        );
    }

    const created = conn.prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?').get(siteNo);
    return res.status(201).json({
      pendingApproval: true,
      message:
        'Registration submitted successfully! To log in, an Association Admin needs to approve your account first.',
      resident: formatResidentPublic(created),
    });
  } catch (err) {
    return res.status(err.status || 500).json({ error: err.message });
  }
});

app.get('/api/auth/me', requireResident, (req, res) => {
  const conn = getDb();
  if (req.resident.role === 'tenant' && req.resident.tenantId) {
    const tenant = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(req.resident.tenantId);
    if (!tenant) return res.status(404).json({ error: 'Tenant profile not found' });
    if (tenant.approvalStatus === 'Vacated') {
      return res.status(403).json({ code: 'TENANT_VACATED', error: 'Tenant access has been deactivated.' });
    }
    return res.json({ resident: formatTenantPublic(tenant) });
  }
  const user = conn
    .prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?')
    .get(req.resident.siteNo.toUpperCase());
  if (!user) return res.status(404).json({ error: 'Resident not found' });
  return res.json({ resident: formatResidentPublic(user) });
});

app.patch('/api/auth/me', requireResident, (req, res) => {
  try {
    const conn = getDb();
    if (req.resident.role === 'tenant' && req.resident.tenantId) {
      const tenant = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(req.resident.tenantId);
      if (!tenant) return res.status(404).json({ error: 'Tenant profile not found' });

      const name = req.body.name !== undefined && String(req.body.name).trim()
        ? String(req.body.name).trim()
        : tenant.name;
      const email = req.body.email !== undefined ? String(req.body.email).trim() : (tenant.email || '');
      const photoUrl = req.body.photoUrl !== undefined ? String(req.body.photoUrl) : (tenant.photoUrl || '');
      const vehicleNo = req.body.vehicleNo !== undefined ? String(req.body.vehicleNo).trim().toUpperCase() : (tenant.vehicleNo || '');
      const familyMembers = req.body.familyMembers !== undefined ? String(req.body.familyMembers).trim() : (tenant.familyMembers || '');
      const floorUnit = req.body.floorUnit !== undefined && String(req.body.floorUnit).trim()
        ? String(req.body.floorUnit).trim()
        : tenant.floorUnit;

      conn
        .prepare(
          `UPDATE tenants
           SET name = ?, email = ?, photoUrl = ?, vehicleNo = ?, familyMembers = ?, floorUnit = ?
           WHERE id = ?`,
        )
        .run(name, email, photoUrl, vehicleNo, familyMembers, floorUnit, tenant.id);

      const updated = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(tenant.id);
      return res.json({ resident: formatTenantPublic(updated) });
    }

    const user = conn
      .prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?')
      .get(req.resident.siteNo.toUpperCase());
    if (!user) return res.status(404).json({ error: 'Resident not found' });

    const name = req.body.name !== undefined && String(req.body.name).trim()
      ? String(req.body.name).trim()
      : user.name;
    const phone = req.body.phone !== undefined ? String(req.body.phone).trim() : user.phone;
    const alternatePhone = req.body.alternatePhone !== undefined ? String(req.body.alternatePhone).trim() : (user.alternatePhone || '');
    const email = req.body.email !== undefined ? String(req.body.email).trim() : (user.email || '');
    const photoUrl = req.body.photoUrl !== undefined ? String(req.body.photoUrl) : user.photoUrl;
    const plotStatus = req.body.plotStatus !== undefined ? String(req.body.plotStatus).trim() : user.plotStatus;
    const plotDimension = req.body.plotDimension !== undefined ? String(req.body.plotDimension).trim() : (user.plotDimension || '');
    const currentAddress = req.body.currentAddress !== undefined ? String(req.body.currentAddress).trim() : (user.currentAddress || '');
    const vehicleNo = req.body.vehicleNo !== undefined ? String(req.body.vehicleNo).trim().toUpperCase() : (user.vehicleNo || '');
    const familyMembers = req.body.familyMembers !== undefined ? String(req.body.familyMembers).trim() : (user.familyMembers || '');

    conn
      .prepare(
        `UPDATE residents
         SET name = ?, phone = ?, alternatePhone = ?, email = ?, photoUrl = ?,
             plotStatus = ?, plotDimension = ?, currentAddress = ?, vehicleNo = ?, familyMembers = ?
         WHERE siteNo = ?`,
      )
      .run(
        name, phone, alternatePhone, email, photoUrl,
        plotStatus, plotDimension, currentAddress, vehicleNo, familyMembers,
        user.siteNo,
      );

    const updated = conn.prepare('SELECT * FROM residents WHERE siteNo = ?').get(user.siteNo);
    return res.json({ resident: formatResidentPublic(updated) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// --- Owner Tenant Management (Plot Owner only) ---
app.get('/api/owner/tenants', requireResident, (req, res) => {
  if (req.resident.role === 'tenant') {
    return res.status(403).json({ error: 'Only verified Plot Owners can manage rental tenants.' });
  }
  const rows = getDb()
    .prepare('SELECT * FROM tenants WHERE UPPER(siteNo) = ? ORDER BY registeredAt DESC')
    .all(req.resident.siteNo.toUpperCase());
  return res.json({ tenants: rows.map(formatTenantPublic) });
});

app.post('/api/owner/tenants', requireResident, async (req, res) => {
  try {
    if (req.resident.role === 'tenant') {
      return res.status(403).json({ error: 'Only verified Plot Owners can add rental tenants.' });
    }
    const name = String(req.body.name || '').trim();
    const phoneKey = normalizePhoneKey(req.body.phone);
    const floorUnit = String(req.body.floorUnit || '').trim();
    const email = String(req.body.email || '').trim();
    const vehicleNo = String(req.body.vehicleNo || '').trim().toUpperCase();
    const familyMembers = String(req.body.familyMembers || '').trim();
    const password = String(req.body.password || '123456');

    if (!name || phoneKey.length < 10 || !floorUnit) {
      return res.status(400).json({ error: 'Tenant full name, 10-digit mobile number, and floor/unit are required.' });
    }
    if (password.length < 6) {
      return res.status(400).json({ error: 'Initial password must be at least 6 characters.' });
    }

    const conn = getDb();
    const existing = conn.prepare('SELECT * FROM tenants WHERE phone = ?').get(phoneKey);
    if (existing && existing.approvalStatus === 'Approved') {
      return res.status(409).json({
        error: `Mobile ${phoneKey} is already registered as an active tenant for Site ${existing.siteNo}.`,
      });
    }

    const owner = conn
      .prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?')
      .get(req.resident.siteNo.toUpperCase());
    const ownerName = owner ? owner.name : req.resident.name;
    const siteNo = owner ? owner.siteNo : req.resident.siteNo;
    const now = new Date().toISOString();
    const validUntil = String(req.body.validUntil || '').trim() || formatLeaseValidUntil(11);
    const passwordHash = await bcrypt.hash(password, 8);

    if (existing) {
      conn
        .prepare(
          `UPDATE tenants
           SET siteNo = ?, ownerName = ?, floorUnit = ?, name = ?, email = ?, vehicleNo = ?,
               familyMembers = ?, passwordHash = ?, approvalStatus = 'Approved', approvedBy = 'Owner',
               validUntil = ?, registeredAt = ?, reviewedAt = ?, rejectionReason = ''
           WHERE id = ?`,
        )
        .run(siteNo, ownerName, floorUnit, name, email, vehicleNo, familyMembers, passwordHash, validUntil, now, now, existing.id);
      const updated = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(existing.id);
      return res.status(201).json({ tenant: formatTenantPublic(updated) });
    }

    const id = `tnt-${Date.now()}`;
    conn
      .prepare(
        `INSERT INTO tenants
          (id, siteNo, ownerName, floorUnit, name, phone, email, vehicleNo, familyMembers,
           passwordHash, approvalStatus, approvedBy, validUntil, rentalProofUrl, photoUrl,
           registeredAt, reviewedAt, rejectionReason)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Approved', 'Owner', ?, '', '', ?, ?, '')`,
      )
      .run(id, siteNo, ownerName, floorUnit, name, phoneKey, email, vehicleNo, familyMembers, passwordHash, validUntil, now, now);

    const created = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(id);
    return res.status(201).json({ tenant: formatTenantPublic(created) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.patch('/api/owner/tenants/:id', requireResident, (req, res) => {
  try {
    if (req.resident.role === 'tenant') {
      return res.status(403).json({ error: 'Only verified Plot Owners can update tenant access.' });
    }
    const conn = getDb();
    const tenant = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(req.params.id);
    if (!tenant) return res.status(404).json({ error: 'Tenant record not found' });
    if (tenant.siteNo.toUpperCase() !== req.resident.siteNo.toUpperCase()) {
      return res.status(403).json({ error: 'You can only manage tenants linked to your own BDA site.' });
    }

    const now = new Date().toISOString();
    let nextStatus = tenant.approvalStatus;
    let nextApprovedBy = tenant.approvedBy || '';
    let nextValidUntil = tenant.validUntil || formatLeaseValidUntil(11);
    let nextRejection = tenant.rejectionReason || '';

    if (req.body.approvalStatus) {
      const requested = String(req.body.approvalStatus);
      if (['Approved', 'Rejected', 'Vacated', 'Pending'].includes(requested)) {
        nextStatus = requested;
        if (requested === 'Approved') {
          nextApprovedBy = 'Owner';
          nextRejection = '';
        }
        if (requested === 'Rejected' && req.body.rejectionReason !== undefined) {
          nextRejection = String(req.body.rejectionReason).trim();
        }
      }
    }
    if (req.body.renew === true) {
      nextStatus = 'Approved';
      nextApprovedBy = 'Owner';
      nextValidUntil = formatLeaseValidUntil(11);
    } else if (req.body.validUntil) {
      nextValidUntil = String(req.body.validUntil).trim();
    }

    const floorUnit = req.body.floorUnit !== undefined && String(req.body.floorUnit).trim()
      ? String(req.body.floorUnit).trim()
      : tenant.floorUnit;

    conn
      .prepare(
        `UPDATE tenants
         SET approvalStatus = ?, approvedBy = ?, validUntil = ?, floorUnit = ?, reviewedAt = ?, rejectionReason = ?
         WHERE id = ?`,
      )
      .run(nextStatus, nextApprovedBy, nextValidUntil, floorUnit, now, nextRejection, tenant.id);

    const updated = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(tenant.id);
    if (nextStatus !== tenant.approvalStatus || req.body.renew === true) {
      const statusMsg =
        nextStatus === 'Approved'
          ? `Your tenant access for Site ${tenant.siteNo} (${floorUnit}) is approved until ${nextValidUntil}.`
          : `Your tenant access for Site ${tenant.siteNo} was updated to ${nextStatus}.${nextRejection ? ` Note: ${nextRejection}` : ''}`;
      createAndSendNotification({
        audience: `TENANT:${tenant.id}`,
        category: 'tenant',
        title: `Tenant Access ${nextStatus}`,
        body: statusMsg,
        route: 'home',
        refId: tenant.id,
        priority: 'high',
      });
    }
    return res.json({ tenant: formatTenantPublic(updated) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.post('/api/upload', requireResident, uploadLimiter, (req, res) => {
  try {
    const prefix = String(req.body.prefix || 'resident');
    const isPrivate = /proof|receipt|kyc|agreement/i.test(prefix);
    const url = saveDataUrlAsset(req.body.dataUrl, prefix, isPrivate, isPrivate);
    return res.status(201).json({ url });
  } catch (err) {
    return res.status(err.status || 500).json({ error: err.message });
  }
});

// Protected download route for private ownership proofs, rental agreements & payment screenshots
app.get('/api/private-files/:filename', requireResidentOrAdmin, (req, res) => {
  const safeName = path.basename(String(req.params.filename || ''));
  if (!safeName || !/^[a-zA-Z0-9._-]+$/.test(safeName)) {
    return res.status(400).json({ error: 'Invalid filename' });
  }
  const fullPath = path.join(PRIVATE_UPLOADS_DIR, safeName);
  if (!fs.existsSync(fullPath)) {
    return res.status(404).json({ error: 'File not found' });
  }

  if (!req.admin) {
    const refUrl = `/api/private-files/${safeName}`;
    const conn = getDb();
    const site = String(req.resident.siteNo || '').toUpperCase();
    let allowed = false;
    if (req.resident.role === 'tenant' && req.resident.tenantId) {
      const t = conn
        .prepare('SELECT 1 FROM tenants WHERE id = ? AND rentalProofUrl = ?')
        .get(req.resident.tenantId, refUrl);
      allowed = Boolean(t);
    } else {
      const ownerMatch = conn
        .prepare('SELECT 1 FROM residents WHERE UPPER(siteNo) = ? AND ownershipProofUrl = ?')
        .get(site, refUrl);
      const tenantMatch = conn
        .prepare('SELECT 1 FROM tenants WHERE UPPER(siteNo) = ? AND rentalProofUrl = ?')
        .get(site, refUrl);
      const payMatch = conn
        .prepare('SELECT 1 FROM payments WHERE UPPER(siteNo) = ? AND proofUrl = ?')
        .get(site, refUrl);
      allowed = Boolean(ownerMatch || tenantMatch || payMatch);
    }
    if (!allowed) {
      return res.status(403).json({ error: 'You do not have permission to view this document.' });
    }
  }

  res.setHeader('Cache-Control', 'private, no-store');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  return res.sendFile(fullPath);
});

/* ============================================================================
 * RESIDENT APP DATA ENDPOINTS
 * ========================================================================== */

app.get('/api/bootstrap', requireResident, (req, res) => {
  try {
    const conn = getDb();
    const siteNo = String(req.resident.siteNo || '');
    const settings = getSettingsMap();
    const bdaUpdates = conn.prepare('SELECT * FROM bda_updates ORDER BY createdAt DESC').all();
    const notices = conn.prepare('SELECT * FROM notices').all();
    const members = conn.prepare('SELECT * FROM members').all();
    const contacts = conn
      .prepare('SELECT id, grp AS "group", title, detail, phone, note FROM contacts')
      .all();
    const rules = conn.prepare('SELECT * FROM rules').all();
    const paidList = conn
      .prepare("SELECT * FROM residents WHERE COALESCE(approvalStatus, 'Approved') = 'Approved'")
      .all()
      .map(formatResidentDirectory);
    const ledger = conn.prepare('SELECT * FROM ledger ORDER BY rowid DESC').all();
    const documents = conn.prepare('SELECT * FROM documents ORDER BY rowid DESC').all();
    const events = conn.prepare('SELECT * FROM events ORDER BY rowid DESC').all();
    const polls = getPollsWithTallies(siteNo);
    const propertyListings = (
      siteNo
        ? conn
            .prepare("SELECT * FROM property_listings WHERE status = 'Approved' OR UPPER(siteNo) = ? ORDER BY createdAt DESC")
            .all(siteNo.toUpperCase())
        : conn.prepare("SELECT * FROM property_listings WHERE status = 'Approved' ORDER BY createdAt DESC").all()
    ).map(formatMediaRow);
    const communityItems = conn
      .prepare('SELECT * FROM community_items ORDER BY createdAt DESC')
      .all()
      .map(formatMediaRow);
    const helpRequests = conn
      .prepare('SELECT * FROM help_requests ORDER BY createdAt DESC')
      .all()
      .map(formatHelpRequestRow);
    const localHelpers = conn
      .prepare('SELECT * FROM local_helpers ORDER BY createdAt DESC')
      .all()
      .map((r) => formatLocalHelperRow(r, siteNo))
      .sort((a, b) => b.vouchCount - a.vouchCount);

    return res.json({
      settings,
      bdaUpdates,
      notices,
      members,
      contacts,
      rules,
      paidList,
      ledger,
      ledgerSummary: computeLedgerSummary(ledger),
      documents,
      events,
      polls,
      propertyListings,
      communityItems,
      helpRequests,
      localHelpers,
    });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.get('/api/paid-list', requireResident, (req, res) => {
  const q = String(req.query.search || '').trim().toLowerCase();
  let list = getDb()
    .prepare("SELECT * FROM residents WHERE COALESCE(approvalStatus, 'Approved') = 'Approved'")
    .all()
    .map(formatResidentDirectory);
  if (q) {
    list = list.filter(
      (r) =>
        r.siteNo.toLowerCase().includes(q) ||
        r.name.toLowerCase().includes(q) ||
        r.plotStatus.toLowerCase().includes(q),
    );
  }
  return res.json({ paidList: list });
});

// --- Complaints (Resident) ---
app.get('/api/complaints/mine', requireResident, (req, res) => {
  const list = getDb()
    .prepare('SELECT * FROM complaints WHERE UPPER(siteNo) = ? ORDER BY createdAt DESC')
    .all(req.resident.siteNo.toUpperCase())
    .map((c) => ({ ...c, hasPhoto: Boolean(c.hasPhoto) }));
  return res.json({ complaints: list });
});

app.post('/api/complaints', requireResident, (req, res) => {
  try {
    const category = String(req.body.category || 'Other').trim();
    const subject = String(req.body.subject || '').trim();
    const description = String(req.body.description || '').trim();
    const photoUrl = String(req.body.photoUrl || '').trim();
    const hasPhoto = Boolean(req.body.hasPhoto) || photoUrl.length > 0;
    if (!subject || !description) {
      return res.status(400).json({ error: 'Subject and description are required' });
    }

    const conn = getDb();
    const resident = conn
      .prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?')
      .get(req.resident.siteNo.toUpperCase());
    const existingIds = conn.prepare('SELECT id FROM complaints').all();
    const maxNum = existingIds.reduce((acc, row) => {
      const m = String(row.id).match(/(\d+)$/);
      return Math.max(acc, m ? Number(m[1]) : 1041);
    }, 1041);
    const now = new Date().toISOString();
    const item = {
      id: `CG-${maxNum + 1}`,
      siteNo: req.resident.siteNo,
      residentName: resident ? resident.name : req.resident.name,
      phone: resident ? resident.phone : '',
      category,
      subject,
      description,
      status: 'Submitted',
      adminRemark: '',
      hasPhoto: hasPhoto ? 1 : 0,
      photoUrl,
      createdAt: now,
      updatedAt: now,
    };

    conn
      .prepare(
        `INSERT INTO complaints
          (id, siteNo, residentName, phone, category, subject, description, status, adminRemark, hasPhoto, photoUrl, createdAt, updatedAt)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      )
      .run(
        item.id, item.siteNo, item.residentName, item.phone, item.category,
        item.subject, item.description, item.status, item.adminRemark,
        item.hasPhoto, item.photoUrl, item.createdAt, item.updatedAt,
      );

    return res.status(201).json({ complaint: { ...item, hasPhoto: Boolean(item.hasPhoto) } });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// --- Payment Proofs & Official PDF Receipt (Resident) ---
app.get('/api/payments/mine', requireResident, (req, res) => {
  const list = getDb()
    .prepare('SELECT * FROM payments WHERE UPPER(siteNo) = ? ORDER BY createdAt DESC')
    .all(req.resident.siteNo.toUpperCase());
  return res.json({ payments: list });
});

app.post('/api/payments/submit', requireResident, (req, res) => {
  try {
    const conn = getDb();
    const resident = conn
      .prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?')
      .get(req.resident.siteNo.toUpperCase());
    if (!resident) return res.status(404).json({ error: 'Resident not found' });

    const paymentMode = String(req.body.paymentMode || 'UPI').trim();
    const utr = String(req.body.utr || '').trim();
    const proofUrl = String(req.body.proofUrl || '').trim();
    const settings = getSettingsMap();
    const year = Number(req.body.year || resident.year || settings.maintenanceYear || 2026);
    const amount = Number(req.body.amount || resident.amount || settings.maintenanceAmount || 1000);

    if (!utr && !proofUrl) {
      return res.status(400).json({ error: 'Please enter a UTR / Reference number or attach a payment screenshot' });
    }

    const id = `PAY-${year}-${String(Date.now()).slice(-5)}`;
    const now = new Date().toISOString();
    conn
      .prepare(
        `INSERT INTO payments
          (id, receiptNo, siteNo, residentName, year, amount, paymentMode, utr, proofUrl, status, adminNote, createdAt, reviewedAt)
         VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, 'Pending', '', ?, '')`,
      )
      .run(id, resident.siteNo, resident.name, year, amount, paymentMode, utr, proofUrl, now);

    const created = conn.prepare('SELECT * FROM payments WHERE id = ?').get(id);
    return res.status(201).json({ payment: created });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// Official PDF Receipt (by payment ID or siteNo — restricted to owning site or Admin)
app.get('/api/payments/:id/receipt', requireResidentOrAdmin, (req, res) => {
  const conn = getDb();
  const settings = getSettingsMap();
  const payment = conn.prepare('SELECT * FROM payments WHERE id = ?').get(req.params.id);
  if (!payment || payment.status !== 'Approved') {
    return res.status(404).json({ error: 'Approved payment receipt not found' });
  }
  if (!req.admin && String(payment.siteNo || '').toUpperCase() !== String(req.resident.siteNo || '').toUpperCase()) {
    return res.status(403).json({ error: 'You can only download receipts for your own site.' });
  }
  return generateReceiptPdfStream(res, { payment, settings });
});

app.get('/api/receipt/site/:siteNo', requireResidentOrAdmin, (req, res) => {
  const conn = getDb();
  const settings = getSettingsMap();
  const siteNo = String(req.params.siteNo || '').trim().toUpperCase();
  if (!req.admin && siteNo !== String(req.resident.siteNo || '').toUpperCase()) {
    return res.status(403).json({ error: 'You can only download receipts for your own site.' });
  }
  const resident = conn.prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?').get(siteNo);
  if (!resident || !resident.isPaid) {
    return res.status(404).json({ error: 'No verified paid record found for this site yet' });
  }
  const approvedPay = conn
    .prepare("SELECT * FROM payments WHERE UPPER(siteNo) = ? AND status = 'Approved' ORDER BY createdAt DESC LIMIT 1")
    .get(siteNo);

  const payment = approvedPay || {
    id: `REC-${resident.siteNo}`,
    receiptNo: `CG-RCP-${resident.year || 2026}-${resident.siteNo}`,
    siteNo: resident.siteNo,
    residentName: resident.name,
    year: resident.year || 2026,
    amount: resident.amount || 1000,
    paymentMode: 'Verified by Association',
    utr: resident.paidOn || 'Recorded in Ledger',
    status: 'Approved',
    adminNote: `Recorded paid on ${resident.paidOn || 'Association Register'}`,
    reviewedAt: new Date().toISOString(),
  };
  return generateReceiptPdfStream(res, { payment, settings });
});

// --- Accounts Ledger, Documents, Events, Polls (Resident) ---
app.get('/api/ledger', requireResident, (_req, res) => {
  const entries = getDb().prepare('SELECT * FROM ledger ORDER BY rowid DESC').all();
  res.json({ entries, summary: computeLedgerSummary(entries) });
});

app.get('/api/documents', requireResident, (_req, res) => {
  const documents = getDb().prepare('SELECT * FROM documents ORDER BY rowid DESC').all();
  res.json({ documents });
});

app.get('/api/events', requireResident, (_req, res) => {
  const events = getDb().prepare('SELECT * FROM events ORDER BY rowid DESC').all();
  res.json({ events });
});

app.get('/api/polls', requireResident, (req, res) => {
  const siteNo = String(req.resident.siteNo || '');
  res.json({ polls: getPollsWithTallies(siteNo) });
});

app.post('/api/polls/:id/vote', requireResident, (req, res) => {
  try {
    if (req.resident.role === 'tenant') {
      return res.status(403).json({
        error: 'Community polls are 1 vote per BDA site (verified Plot Owners only).',
      });
    }
    const conn = getDb();
    const poll = conn.prepare('SELECT * FROM polls WHERE id = ?').get(req.params.id);
    if (!poll) return res.status(404).json({ error: 'Poll not found' });
    if (poll.status !== 'Open') return res.status(400).json({ error: 'This poll is closed' });

    const options = JSON.parse(poll.optionsJson || '[]');
    const optionIndex = Number(req.body.optionIndex);
    if (!Number.isInteger(optionIndex) || optionIndex < 0 || optionIndex >= options.length) {
      return res.status(400).json({ error: 'Invalid poll option' });
    }

    const siteKey = req.resident.siteNo.toUpperCase();
    const hasCommentField = Object.prototype.hasOwnProperty.call(req.body, 'comment');
    const existingVote = conn
      .prepare('SELECT comment, upvotesJson FROM poll_votes WHERE pollId = ? AND UPPER(siteNo) = ?')
      .get(poll.id, siteKey);

    const nextComment = hasCommentField
      ? String(req.body.comment || '').trim().slice(0, 240)
      : existingVote
        ? String(existingVote.comment || '')
        : '';
    const nextUpvotes = existingVote && existingVote.comment === nextComment
      ? existingVote.upvotesJson || '[]'
      : '[]';

    conn
      .prepare(
        `INSERT INTO poll_votes (pollId, siteNo, optionIndex, comment, upvotesJson, votedAt)
         VALUES (?, ?, ?, ?, ?, ?)
         ON CONFLICT(pollId, siteNo) DO UPDATE SET
           optionIndex = excluded.optionIndex,
           comment = excluded.comment,
           upvotesJson = excluded.upvotesJson,
           votedAt = excluded.votedAt`,
      )
      .run(poll.id, siteKey, optionIndex, nextComment, nextUpvotes, new Date().toISOString());

    const updated = getPollsWithTallies(req.resident.siteNo).find((p) => p.id === poll.id);
    return res.json({ poll: updated });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.post('/api/polls/:id/comments/:siteNo/agree', requireResident, (req, res) => {
  try {
    const conn = getDb();
    const poll = conn.prepare('SELECT id FROM polls WHERE id = ?').get(req.params.id);
    if (!poll) return res.status(404).json({ error: 'Poll not found' });

    const targetSite = String(req.params.siteNo || '').trim().toUpperCase();
    const vote = conn
      .prepare('SELECT siteNo, comment, upvotesJson FROM poll_votes WHERE pollId = ? AND UPPER(siteNo) = ?')
      .get(poll.id, targetSite);
    if (!vote || !String(vote.comment || '').trim()) {
      return res.status(404).json({ error: 'Neighbor comment not found' });
    }

    const me = req.resident.siteNo.toUpperCase();
    let upvotes = [];
    try {
      const parsed = JSON.parse(vote.upvotesJson || '[]');
      if (Array.isArray(parsed)) upvotes = parsed.map((s) => String(s).toUpperCase());
    } catch {
      upvotes = [];
    }

    if (upvotes.includes(me)) {
      upvotes = upvotes.filter((s) => s !== me);
    } else {
      upvotes.push(me);
    }

    conn
      .prepare('UPDATE poll_votes SET upvotesJson = ? WHERE pollId = ? AND UPPER(siteNo) = ?')
      .run(JSON.stringify(upvotes), poll.id, targetSite);

    const updated = getPollsWithTallies(req.resident.siteNo).find((p) => p.id === poll.id);
    return res.json({ poll: updated });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// --- Gate / Visitor / Construction Pass (Resident) ---
app.get('/api/gate-passes/mine', requireResident, (req, res) => {
  const passes = getDb()
    .prepare('SELECT * FROM gate_passes WHERE UPPER(siteNo) = ? ORDER BY createdAt DESC')
    .all(req.resident.siteNo.toUpperCase());
  res.json({ passes });
});

app.post('/api/gate-passes', requireResident, (req, res) => {
  try {
    const passType = String(req.body.passType || 'Visitor').trim();
    const visitorName = String(req.body.visitorName || '').trim();
    const visitorPhone = String(req.body.visitorPhone || '').trim();
    const vehicleNo = String(req.body.vehicleNo || '').trim().toUpperCase();
    const validDate = String(req.body.validDate || '').trim() || formatDateBadge();
    const notes = String(req.body.notes || '').trim();

    if (!visitorName) {
      return res.status(400).json({ error: 'Visitor / Vendor name is required' });
    }

    const conn = getDb();
    const resident = conn
      .prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?')
      .get(req.resident.siteNo.toUpperCase());
    const id = `gp-${Date.now()}`;
    const passCode = `ARK7B-${Math.floor(1000 + Math.random() * 9000)}`;
    const now = new Date().toISOString();

    conn
      .prepare(
        `INSERT INTO gate_passes
          (id, passCode, siteNo, residentName, passType, visitorName, visitorPhone, vehicleNo, validDate, notes, status, createdAt)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Active', ?)`,
      )
      .run(
        id, passCode, req.resident.siteNo, resident ? resident.name : req.resident.name,
        passType, visitorName, visitorPhone, vehicleNo, validDate, notes, now,
      );

    const created = conn.prepare('SELECT * FROM gate_passes WHERE id = ?').get(id);
    return res.status(201).json({ pass: created });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.patch('/api/gate-passes/:id/cancel', requireResident, (req, res) => {
  const conn = getDb();
  const pass = conn
    .prepare('SELECT * FROM gate_passes WHERE id = ? AND UPPER(siteNo) = ?')
    .get(req.params.id, req.resident.siteNo.toUpperCase());
  if (!pass) return res.status(404).json({ error: 'Gate pass not found' });
  conn.prepare("UPDATE gate_passes SET status = 'Cancelled' WHERE id = ?").run(pass.id);
  return res.json({ pass: conn.prepare('SELECT * FROM gate_passes WHERE id = ?').get(pass.id) });
});

function normalizePhotoList(body) {
  const arr = Array.isArray(body?.photos)
    ? body.photos.map((u) => String(u || '').trim()).filter(Boolean)
    : [];
  const primary = String(body?.photoUrl || '').trim();
  if (primary && !arr.includes(primary)) {
    arr.unshift(primary);
  }
  return Array.from(new Set(arr)).slice(0, 8);
}

// --- Rent & Sell Property Board (Resident) ---
app.get('/api/listings', requireResident, (req, res) => {
  const conn = getDb();
  const siteNo = String(req.resident.siteNo || '');
  const listings = (
    siteNo
      ? conn
          .prepare("SELECT * FROM property_listings WHERE status = 'Approved' OR UPPER(siteNo) = ? ORDER BY createdAt DESC")
          .all(siteNo.toUpperCase())
      : conn.prepare("SELECT * FROM property_listings WHERE status = 'Approved' ORDER BY createdAt DESC").all()
  ).map(formatMediaRow);
  return res.json({ listings });
});

app.post('/api/listings', requireResident, (req, res) => {
  try {
    if (req.resident.role === 'tenant') {
      return res.status(403).json({
        error: 'Only verified Plot Owners can post property Rent & Sale listings.',
      });
    }
    const listingType = req.body.listingType === 'For Sale' ? 'For Sale' : 'For Rent';
    const propertyType = String(req.body.propertyType || (listingType === 'For Sale' ? 'Residential Plot' : 'House / Floor')).trim();
    const title = String(req.body.title || '').trim();
    const price = String(req.body.price || '').trim();
    const dimensions = String(req.body.dimensions || '').trim();
    const description = String(req.body.description || '').trim();
    const photos = normalizePhotoList(req.body);
    const photoUrl = photos[0] || '';

    if (!title || !description) {
      return res.status(400).json({ error: 'Title and description are required' });
    }

    const conn = getDb();
    const resident = conn
      .prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?')
      .get(req.resident.siteNo.toUpperCase());
    const contactPhone = String(req.body.contactPhone || (resident ? resident.phone : '') || '').trim();
    const id = `lst-${Date.now()}`;
    const now = new Date().toISOString();

    conn
      .prepare(
        `INSERT INTO property_listings
          (id, siteNo, ownerName, contactPhone, listingType, propertyType, title, price, dimensions, description, photoUrl, photosJson, status, adminNote, createdAt, reviewedAt)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Pending', '', ?, '')`,
      )
      .run(
        id,
        resident ? resident.siteNo : req.resident.siteNo,
        resident ? resident.name : req.resident.name,
        contactPhone,
        listingType,
        propertyType,
        title,
        price,
        dimensions,
        description,
        photoUrl,
        JSON.stringify(photos),
        now,
      );

    const created = conn.prepare('SELECT * FROM property_listings WHERE id = ?').get(id);
    return res.status(201).json({ listing: formatMediaRow(created) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.patch('/api/listings/:id', requireResident, (req, res) => {
  const conn = getDb();
  const item = conn
    .prepare('SELECT * FROM property_listings WHERE id = ? AND UPPER(siteNo) = ?')
    .get(req.params.id, req.resident.siteNo.toUpperCase());
  if (!item) return res.status(404).json({ error: 'Listing not found' });

  const nextStatus = req.body.status === 'Closed' ? 'Closed' : item.status;
  conn.prepare('UPDATE property_listings SET status = ? WHERE id = ?').run(nextStatus, item.id);
  return res.json({ listing: formatMediaRow(conn.prepare('SELECT * FROM property_listings WHERE id = ?').get(item.id)) });
});

app.delete('/api/listings/:id', requireResident, (req, res) => {
  const conn = getDb();
  const item = conn
    .prepare('SELECT * FROM property_listings WHERE id = ? AND UPPER(siteNo) = ?')
    .get(req.params.id, req.resident.siteNo.toUpperCase());
  if (!item) return res.status(404).json({ error: 'Listing not found' });
  conn.prepare('DELETE FROM property_listings WHERE id = ?').run(item.id);
  return res.json({ deleted: item.id });
});

// --- Community Buy & Sell (Instant Publish + Owner/Admin Delete) ---
app.get('/api/items', requireResident, (_req, res) => {
  const items = getDb().prepare('SELECT * FROM community_items ORDER BY createdAt DESC').all().map(formatMediaRow);
  return res.json({ items });
});

app.post('/api/items', requireResident, (req, res) => {
  try {
    const category = String(req.body.category || 'Other').trim();
    const condition = String(req.body.condition || 'Gently Used').trim();
    const title = String(req.body.title || '').trim();
    const price = String(req.body.price || (condition === 'Free' ? 'Free' : '')).trim();
    const description = String(req.body.description || '').trim();
    const photos = normalizePhotoList(req.body);
    const photoUrl = photos[0] || '';

    if (!title || !description) {
      return res.status(400).json({ error: 'Item title and description are required' });
    }

    const conn = getDb();
    const resident = conn
      .prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?')
      .get(req.resident.siteNo.toUpperCase());
    const contactPhone = String(req.body.contactPhone || (resident ? resident.phone : '') || '').trim();
    const id = `itm-${Date.now()}`;
    const now = new Date().toISOString();

    conn
      .prepare(
        `INSERT INTO community_items
          (id, siteNo, ownerName, contactPhone, category, condition, title, price, description, photoUrl, photosJson, status, createdAt)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Available', ?)`,
      )
      .run(
        id,
        resident ? resident.siteNo : req.resident.siteNo,
        resident ? resident.name : req.resident.name,
        contactPhone,
        category,
        condition,
        title,
        price,
        description,
        photoUrl,
        JSON.stringify(photos),
        now,
      );

    return res.status(201).json({ item: formatMediaRow(conn.prepare('SELECT * FROM community_items WHERE id = ?').get(id)) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.patch('/api/items/:id', requireResident, (req, res) => {
  const conn = getDb();
  const item = conn
    .prepare('SELECT * FROM community_items WHERE id = ? AND UPPER(siteNo) = ?')
    .get(req.params.id, req.resident.siteNo.toUpperCase());
  if (!item) return res.status(404).json({ error: 'Item not found' });

  const status = req.body.status === 'Sold' ? 'Sold' : 'Available';
  conn.prepare('UPDATE community_items SET status = ? WHERE id = ?').run(status, item.id);
  return res.json({ item: formatMediaRow(conn.prepare('SELECT * FROM community_items WHERE id = ?').get(item.id)) });
});

app.delete('/api/items/:id', requireResident, (req, res) => {
  const conn = getDb();
  const item = conn
    .prepare('SELECT * FROM community_items WHERE id = ? AND UPPER(siteNo) = ?')
    .get(req.params.id, req.resident.siteNo.toUpperCase());
  if (!item) return res.status(404).json({ error: 'Item not found' });
  conn.prepare('DELETE FROM community_items WHERE id = ?').run(item.id);
  return res.json({ deleted: item.id });
});

/* ============================================================================
 * LOCAL HELP & JOBS (Need Help Requirements + Trusted Helpers Directory)
 * Instant publish for verified Owners & Tenants; Admin can delete after 15 days
 * ========================================================================== */

app.get('/api/help-requests', requireResident, (req, res) => {
  const rows = getDb()
    .prepare('SELECT * FROM help_requests ORDER BY createdAt DESC')
    .all()
    .map(formatHelpRequestRow);
  return res.json({ helpRequests: rows });
});

app.post('/api/help-requests', requireResident, (req, res) => {
  try {
    const title = String(req.body.title || '').trim();
    const description = String(req.body.description || '').trim();
    const category = String(req.body.category || 'Other').trim();
    const jobType = String(req.body.jobType || 'One-time').trim();
    const urgency = String(req.body.urgency || 'This Week').trim();
    const budget = String(req.body.budget || '').trim();

    if (!title || !description) {
      return res.status(400).json({ error: 'Title and requirement details are required.' });
    }

    const conn = getDb();
    let contactPhone = String(req.body.contactPhone || '').trim();
    if (!contactPhone) {
      if (req.resident.role === 'tenant' && req.resident.tenantId) {
        const t = conn.prepare('SELECT phone FROM tenants WHERE id = ?').get(req.resident.tenantId);
        contactPhone = t ? t.phone : '';
      } else {
        const r = conn.prepare('SELECT phone FROM residents WHERE UPPER(siteNo) = ?').get(req.resident.siteNo.toUpperCase());
        contactPhone = r ? r.phone : '';
      }
    }

    const id = `hlp-${Date.now()}`;
    const now = new Date().toISOString();
    conn
      .prepare(
        `INSERT INTO help_requests
          (id, siteNo, postedByName, postedByRole, contactPhone, category, jobType, urgency,
           title, budget, description, status, recommendationsJson, createdAt)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Open', '[]', ?)`,
      )
      .run(
        id, req.resident.siteNo, req.resident.name || 'Resident',
        req.resident.role === 'tenant' ? 'tenant' : 'owner',
        contactPhone, category, jobType, urgency, title, budget, description, now,
      );

    const created = conn.prepare('SELECT * FROM help_requests WHERE id = ?').get(id);
    return res.status(201).json({ helpRequest: formatHelpRequestRow(created) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.post('/api/help-requests/:id/recommend', requireResident, (req, res) => {
  try {
    const conn = getDb();
    const existing = conn.prepare('SELECT * FROM help_requests WHERE id = ?').get(req.params.id);
    if (!existing) return res.status(404).json({ error: 'Requirement not found' });

    const helperName = String(req.body.helperName || '').trim();
    const helperPhone = String(req.body.helperPhone || '').trim();
    const note = String(req.body.note || '').trim().slice(0, 220);
    if (!helperName || !helperPhone) {
      return res.status(400).json({ error: 'Helper name and phone number are required.' });
    }

    let recs = [];
    try {
      recs = JSON.parse(existing.recommendationsJson || '[]');
      if (!Array.isArray(recs)) recs = [];
    } catch {
      recs = [];
    }

    recs.unshift({
      id: `rec-${Date.now()}`,
      siteNo: req.resident.siteNo,
      residentName: req.resident.name || 'Resident',
      helperName,
      helperPhone,
      note,
      createdAt: new Date().toISOString(),
    });

    conn
      .prepare('UPDATE help_requests SET recommendationsJson = ? WHERE id = ?')
      .run(JSON.stringify(recs), existing.id);

    const updated = conn.prepare('SELECT * FROM help_requests WHERE id = ?').get(existing.id);
    if (String(existing.siteNo || '').toUpperCase() !== String(req.resident.siteNo || '').toUpperCase()) {
      createAndSendNotification({
        audience: `SITE_ALL:${String(existing.siteNo || '').toUpperCase()}`,
        category: 'help',
        title: `New Neighbor Recommendation`,
        body: `${req.resident.name || 'A neighbor'} recommended ${helperName} for "${existing.title}".`,
        route: 'help',
        refId: existing.id,
        priority: 'normal',
      });
    }
    return res.status(201).json({ helpRequest: formatHelpRequestRow(updated) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.patch('/api/help-requests/:id', requireResident, (req, res) => {
  const conn = getDb();
  const row = conn
    .prepare('SELECT * FROM help_requests WHERE id = ? AND UPPER(siteNo) = ?')
    .get(req.params.id, req.resident.siteNo.toUpperCase());
  if (!row) return res.status(404).json({ error: 'Requirement not found' });

  const status = req.body.status === 'Filled' ? 'Filled' : 'Open';
  conn.prepare('UPDATE help_requests SET status = ? WHERE id = ?').run(status, row.id);
  const updated = conn.prepare('SELECT * FROM help_requests WHERE id = ?').get(row.id);
  return res.json({ helpRequest: formatHelpRequestRow(updated) });
});

app.delete('/api/help-requests/:id', requireResident, (req, res) => {
  const conn = getDb();
  const row = conn
    .prepare('SELECT * FROM help_requests WHERE id = ? AND UPPER(siteNo) = ?')
    .get(req.params.id, req.resident.siteNo.toUpperCase());
  if (!row) return res.status(404).json({ error: 'Requirement not found' });
  conn.prepare('DELETE FROM help_requests WHERE id = ?').run(row.id);
  return res.json({ deleted: row.id });
});

app.get('/api/local-helpers', requireResident, (req, res) => {
  const siteNo = String(req.resident.siteNo || '');
  const rows = getDb()
    .prepare('SELECT * FROM local_helpers ORDER BY createdAt DESC')
    .all()
    .map((r) => formatLocalHelperRow(r, siteNo))
    .sort((a, b) => b.vouchCount - a.vouchCount);
  return res.json({ localHelpers: rows });
});

app.post('/api/local-helpers', requireResident, (req, res) => {
  try {
    const name = String(req.body.name || '').trim();
    const phone = String(req.body.phone || '').trim();
    const category = String(req.body.category || 'Other').trim();
    const availability = String(req.body.availability || 'On-Call').trim();
    const experience = String(req.body.experience || '').trim();
    const area = String(req.body.area || 'Arkavathi Layout & Jakkur').trim();
    const notes = String(req.body.notes || '').trim();

    if (!name || !phone) {
      return res.status(400).json({ error: 'Helper name and phone number are required.' });
    }

    const id = `lhp-${Date.now()}`;
    const now = new Date().toISOString();
    const initialVouch = [req.resident.siteNo.toUpperCase()];
    getDb()
      .prepare(
        `INSERT INTO local_helpers
          (id, category, name, phone, availability, experience, area, notes,
           addedBySiteNo, addedByName, vouchedByJson, createdAt)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      )
      .run(
        id, category, name, phone, availability, experience, area, notes,
        req.resident.siteNo, req.resident.name || 'Resident', JSON.stringify(initialVouch), now,
      );

    const created = getDb().prepare('SELECT * FROM local_helpers WHERE id = ?').get(id);
    return res.status(201).json({ localHelper: formatLocalHelperRow(created, req.resident.siteNo) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.post('/api/local-helpers/:id/vouch', requireResident, (req, res) => {
  const conn = getDb();
  const helper = conn.prepare('SELECT * FROM local_helpers WHERE id = ?').get(req.params.id);
  if (!helper) return res.status(404).json({ error: 'Helper not found' });

  let vouched = [];
  try {
    vouched = JSON.parse(helper.vouchedByJson || '[]');
    if (!Array.isArray(vouched)) vouched = [];
  } catch {
    vouched = [];
  }

  const voterKey = req.resident.role === 'tenant' && req.resident.tenantId
    ? `${req.resident.siteNo.toUpperCase()}-T-${req.resident.tenantId}`
    : req.resident.siteNo.toUpperCase();
  const exists = vouched.some((v) => String(v).toUpperCase() === voterKey);
  const next = exists
    ? vouched.filter((v) => String(v).toUpperCase() !== voterKey)
    : [...vouched, voterKey];

  conn
    .prepare('UPDATE local_helpers SET vouchedByJson = ? WHERE id = ?')
    .run(JSON.stringify(next), helper.id);

  const updated = conn.prepare('SELECT * FROM local_helpers WHERE id = ?').get(helper.id);
  return res.json({ localHelper: formatLocalHelperRow(updated, voterKey) });
});

app.delete('/api/local-helpers/:id', requireResident, (req, res) => {
  const conn = getDb();
  const row = conn
    .prepare('SELECT * FROM local_helpers WHERE id = ? AND UPPER(addedBySiteNo) = ?')
    .get(req.params.id, req.resident.siteNo.toUpperCase());
  if (!row) return res.status(404).json({ error: 'Helper entry not found' });
  conn.prepare('DELETE FROM local_helpers WHERE id = ?').run(row.id);
  return res.json({ deleted: row.id });
});

/* ============================================================================
 * ADMIN AUTH & DASHBOARD ENDPOINTS
 * ========================================================================== */

app.post('/api/admin/login', authLimiter, async (req, res) => {
  try {
    const username = String(req.body.username || '').trim().toLowerCase();
    const password = String(req.body.password || '');
    const admin = getDb().prepare('SELECT * FROM admins WHERE LOWER(username) = ?').get(username);
    if (!admin) return res.status(401).json({ error: 'Invalid username or password' });
    const valid = await bcrypt.compare(password, admin.passwordHash);
    if (!valid) return res.status(401).json({ error: 'Invalid username or password' });

    const token = signToken({
      type: 'admin',
      id: admin.id,
      username: admin.username,
      name: admin.name,
      role: admin.role,
    });
    return res.json({
      token,
      admin: { id: admin.id, username: admin.username, name: admin.name, role: admin.role },
    });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.get('/api/admin/me', requireAdmin, (req, res) => {
  res.json({ admin: req.admin });
});

app.get('/api/admin/overview', requireAdmin, (_req, res) => {
  const conn = getDb();
  const allResidents = conn.prepare('SELECT * FROM residents').all().map(formatResidentPublic);
  const residents = allResidents.filter((r) => r.approvalStatus === 'Approved');
  const pendingRegistrations = allResidents.filter((r) => r.approvalStatus === 'Pending').length;
  const complaints = conn.prepare('SELECT * FROM complaints ORDER BY createdAt DESC').all();
  const notices = conn.prepare('SELECT * FROM notices').all();
  const members = conn.prepare('SELECT * FROM members').all();
  const payments = conn.prepare('SELECT * FROM payments').all();
  const ledger = conn.prepare('SELECT * FROM ledger').all();
  const passes = conn.prepare('SELECT * FROM gate_passes').all();
  const polls = conn.prepare('SELECT * FROM polls').all();
  const listings = conn.prepare('SELECT * FROM property_listings').all();
  const allTenants = conn.prepare('SELECT * FROM tenants').all();
  const activeTenants = allTenants.filter((t) => t.approvalStatus === 'Approved').length;
  const pendingTenants = allTenants.filter((t) => t.approvalStatus === 'Pending').length;
  const helpRequests = conn.prepare('SELECT * FROM help_requests').all().map(formatHelpRequestRow);
  const openHelpRequests = helpRequests.filter((h) => h.status === 'Open').length;
  const expiredHelpRequests = helpRequests.filter((h) => h.isExpired15Days).length;

  const paidCount = residents.filter((r) => r.isPaid).length;
  const dueCount = residents.length - paidCount;
  const openComplaints = complaints.filter((c) => c.status !== 'Resolved').length;
  const pendingPayments = payments.filter((p) => p.status === 'Pending').length;
  const pendingListings = listings.filter((l) => l.status === 'Pending').length;
  const activeGatePasses = passes.filter((g) => g.status === 'Active' || g.status === 'Checked In').length;
  const openPolls = polls.filter((p) => p.status === 'Open').length;
  const ledgerSummary = computeLedgerSummary(ledger);

  return res.json({
    stats: {
      totalSites: residents.length,
      paidCount,
      dueCount,
      pendingRegistrations,
      totalComplaints: complaints.length,
      openComplaints,
      totalNotices: notices.length,
      totalMembers: members.length,
      pendingPayments,
      pendingListings,
      activeGatePasses,
      openPolls,
      activeTenants,
      pendingTenants,
      openHelpRequests,
      expiredHelpRequests,
      ...ledgerSummary,
    },
    recentComplaints: complaints.slice(0, 5),
  });
});

app.post('/api/admin/upload', requireAdmin, uploadLimiter, (req, res) => {
  try {
    const url = saveDataUrlAsset(req.body.dataUrl, req.body.prefix || 'admin', Boolean(req.body.allowPdf));
    return res.status(201).json({ url });
  } catch (err) {
    return res.status(err.status || 500).json({ error: err.message });
  }
});

// Live Excel Export generated straight from SQLite
app.get('/api/admin/export-excel', requireAdmin, async (_req, res) => {
  try {
    const buf = await exportWorkbookBuffer();
    res.setHeader(
      'Content-Type',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
    res.setHeader('Content-Disposition', 'attachment; filename="arkavathi-block7-data.xlsx"');
    res.send(Buffer.from(buf));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// --- Registration Approvals Admin ---
app.get('/api/admin/registrations', requireAdmin, (_req, res) => {
  const list = getDb()
    .prepare(
      `SELECT * FROM residents
       WHERE COALESCE(approvalStatus, 'Approved') IN ('Pending', 'Rejected')
          OR (registeredAt IS NOT NULL AND registeredAt != '')
       ORDER BY
         CASE COALESCE(approvalStatus, 'Approved')
           WHEN 'Pending' THEN 0
           WHEN 'Rejected' THEN 1
           ELSE 2
         END,
         registeredAt DESC`,
    )
    .all()
    .map(formatResidentPublic);
  res.json({ registrations: list });
});

app.patch('/api/admin/registrations/:siteNo', requireAdmin, (req, res) => {
  try {
    const target = String(req.params.siteNo).trim().toUpperCase();
    const status = String(req.body.status || '').trim();
    const rejectionReason = String(req.body.rejectionReason || '').trim();
    if (!['Approved', 'Rejected', 'Pending'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status. Must be Approved, Rejected, or Pending.' });
    }
    const conn = getDb();
    const entry = conn.prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?').get(target);
    if (!entry) return res.status(404).json({ error: 'Registration not found' });

    const now = new Date().toISOString();
    conn
      .prepare(
        `UPDATE residents
         SET approvalStatus = ?, reviewedAt = ?, rejectionReason = ?
         WHERE siteNo = ?`,
      )
      .run(status, now, status === 'Rejected' ? rejectionReason : '', entry.siteNo);

    const updated = conn.prepare('SELECT * FROM residents WHERE siteNo = ?').get(entry.siteNo);
    return res.json({ resident: formatResidentPublic(updated) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// --- Residents CRUD ---
app.get('/api/admin/residents', requireAdmin, (_req, res) => {
  const list = getDb()
    .prepare("SELECT * FROM residents WHERE COALESCE(approvalStatus, 'Approved') = 'Approved'")
    .all()
    .map(formatResidentPublic);
  res.json({ residents: list });
});

app.post('/api/admin/residents', requireAdmin, async (req, res) => {
  try {
    const siteNo = String(req.body.siteNo || '').trim().toUpperCase();
    const name = String(req.body.name || '').trim();
    const phone = String(req.body.phone || '').trim();
    const alternatePhone = String(req.body.alternatePhone || '').trim();
    const email = String(req.body.email || '').trim();
    const password = String(req.body.password || '123456');
    const isPaid = Boolean(req.body.isPaid);
    const amount = Number(req.body.amount) || 1000;
    const year = Number(req.body.year) || 2026;
    const paidOn = String(req.body.paidOn || '').trim() || (isPaid ? formatDateBadge() : 'Pending');
    const photoUrl = String(req.body.photoUrl || '');
    const plotStatus = String(req.body.plotStatus || 'Owner Occupied').trim();
    const plotDimension = String(req.body.plotDimension || '').trim();
    const currentAddress = String(req.body.currentAddress || '').trim();
    const vehicleNo = String(req.body.vehicleNo || '').trim().toUpperCase();
    const familyMembers = String(req.body.familyMembers || '').trim();

    if (!siteNo || !name) {
      return res.status(400).json({ error: 'Site number and owner name are required' });
    }
    const conn = getDb();
    if (conn.prepare('SELECT 1 FROM residents WHERE UPPER(siteNo) = ?').get(siteNo)) {
      return res.status(409).json({ error: `Site ${siteNo} already exists` });
    }
    const passwordHash = await bcrypt.hash(password, 8);
    conn
      .prepare(
        `INSERT INTO residents (
           siteNo, name, phone, alternatePhone, email, passwordHash,
           isPaid, amount, year, paidOn, photoUrl, plotStatus, plotDimension,
           currentAddress, vehicleNo, familyMembers, approvalStatus
         )
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Approved')`,
      )
      .run(
        siteNo, name, phone, alternatePhone, email, passwordHash,
        isPaid ? 1 : 0, amount, year, paidOn, photoUrl, plotStatus, plotDimension,
        currentAddress, vehicleNo, familyMembers,
      );

    const created = conn.prepare('SELECT * FROM residents WHERE siteNo = ?').get(siteNo);
    return res.status(201).json({ resident: formatResidentPublic(created) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.patch('/api/admin/residents/:siteNo', requireAdmin, async (req, res) => {
  try {
    const target = String(req.params.siteNo).trim().toUpperCase();
    const conn = getDb();
    const entry = conn.prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?').get(target);
    if (!entry) return res.status(404).json({ error: 'Resident not found' });

    const name = req.body.name !== undefined ? String(req.body.name).trim() : entry.name;
    const phone = req.body.phone !== undefined ? String(req.body.phone).trim() : entry.phone;
    const alternatePhone = req.body.alternatePhone !== undefined ? String(req.body.alternatePhone).trim() : (entry.alternatePhone || '');
    const email = req.body.email !== undefined ? String(req.body.email).trim() : (entry.email || '');
    const amount = req.body.amount !== undefined ? Number(req.body.amount) || 1000 : entry.amount;
    const year = req.body.year !== undefined ? Number(req.body.year) || 2026 : entry.year;
    const photoUrl = req.body.photoUrl !== undefined ? String(req.body.photoUrl) : entry.photoUrl;
    const plotStatus = req.body.plotStatus !== undefined ? String(req.body.plotStatus).trim() : entry.plotStatus;
    const plotDimension = req.body.plotDimension !== undefined ? String(req.body.plotDimension).trim() : (entry.plotDimension || '');
    const currentAddress = req.body.currentAddress !== undefined ? String(req.body.currentAddress).trim() : (entry.currentAddress || '');
    const vehicleNo = req.body.vehicleNo !== undefined ? String(req.body.vehicleNo).trim().toUpperCase() : (entry.vehicleNo || '');
    const familyMembers = req.body.familyMembers !== undefined ? String(req.body.familyMembers).trim() : (entry.familyMembers || '');

    let isPaid = entry.isPaid;
    let paidOn = entry.paidOn;
    if (req.body.isPaid !== undefined) {
      isPaid = req.body.isPaid ? 1 : 0;
      if (req.body.paidOn !== undefined) {
        paidOn = String(req.body.paidOn).trim() || (isPaid ? formatDateBadge() : 'Pending');
      } else {
        paidOn = isPaid ? formatDateBadge() : 'Pending';
      }
    } else if (req.body.paidOn !== undefined) {
      paidOn = String(req.body.paidOn).trim();
    }

    let passwordHash = entry.passwordHash;
    if (req.body.newPassword && String(req.body.newPassword).length >= 4) {
      passwordHash = await bcrypt.hash(String(req.body.newPassword), 8);
    }

    conn
      .prepare(
        `UPDATE residents
         SET name = ?, phone = ?, alternatePhone = ?, email = ?, passwordHash = ?,
             isPaid = ?, amount = ?, year = ?, paidOn = ?, photoUrl = ?, plotStatus = ?,
             plotDimension = ?, currentAddress = ?, vehicleNo = ?, familyMembers = ?
         WHERE siteNo = ?`,
      )
      .run(
        name, phone, alternatePhone, email, passwordHash,
        isPaid, amount, year, paidOn, photoUrl, plotStatus,
        plotDimension, currentAddress, vehicleNo, familyMembers,
        entry.siteNo,
      );

    const updated = conn.prepare('SELECT * FROM residents WHERE siteNo = ?').get(entry.siteNo);
    return res.json({ resident: formatResidentPublic(updated) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.delete('/api/admin/residents/:siteNo', requireAdmin, (req, res) => {
  const target = String(req.params.siteNo).trim().toUpperCase();
  const info = getDb().prepare('DELETE FROM residents WHERE UPPER(siteNo) = ?').run(target);
  if (!info.changes) return res.status(404).json({ error: 'Resident not found' });
  return res.json({ deleted: target });
});

// --- Payment Approvals Admin ---
app.get('/api/admin/payments', requireAdmin, (_req, res) => {
  const payments = getDb().prepare('SELECT * FROM payments ORDER BY createdAt DESC').all();
  res.json({ payments });
});

app.patch('/api/admin/payments/:id', requireAdmin, (req, res) => {
  try {
    const conn = getDb();
    const pay = conn.prepare('SELECT * FROM payments WHERE id = ?').get(req.params.id);
    if (!pay) return res.status(404).json({ error: 'Payment record not found' });

    const status = String(req.body.status || pay.status);
    const adminNote = req.body.adminNote !== undefined ? String(req.body.adminNote).trim() : pay.adminNote;
    const now = new Date().toISOString();
    let receiptNo = pay.receiptNo;

    if (status === 'Approved') {
      if (!receiptNo) {
        const count = Number(
          conn.prepare("SELECT COUNT(*) AS c FROM payments WHERE receiptNo != ''").get().c || 0,
        );
        receiptNo = `CG-RCP-${pay.year}-${String(count + 1).padStart(4, '0')}`;
      }
      // Automatically mark resident Paid!
      conn
        .prepare('UPDATE residents SET isPaid = 1, paidOn = ?, amount = ?, year = ? WHERE UPPER(siteNo) = ?')
        .run(formatDateBadge(), pay.amount, pay.year, String(pay.siteNo).toUpperCase());

      // Record into Accounts Ledger if not already logged for this payment
      const ledId = `led-${pay.id}`;
      const existingLed = conn.prepare('SELECT 1 FROM ledger WHERE id = ?').get(ledId);
      if (!existingLed) {
        const month = new Date().toLocaleDateString('en-GB', { month: 'short', year: 'numeric' });
        conn
          .prepare(
            `INSERT INTO ledger (id, type, category, title, amount, month, date, notes, receiptUrl)
             VALUES (?, 'income', 'Maintenance Collection', ?, ?, ?, ?, ?, ?)`,
          )
          .run(
            ledId,
            `Maintenance ${pay.year} — Site ${pay.siteNo} (${pay.residentName})`,
            pay.amount,
            month,
            formatDateBadge(),
            `${pay.paymentMode}${pay.utr ? ' · UTR ' + pay.utr : ''} · Receipt ${receiptNo}`,
            pay.proofUrl || '',
          );
      }
    }

    conn
      .prepare('UPDATE payments SET status = ?, adminNote = ?, receiptNo = ?, reviewedAt = ? WHERE id = ?')
      .run(status, adminNote, receiptNo, now, pay.id);

    if (status !== pay.status && (status === 'Approved' || status === 'Rejected')) {
      createAndSendNotification({
        audience: `SITE:${String(pay.siteNo || '').toUpperCase()}`,
        category: 'payment',
        title: status === 'Approved' ? `Maintenance Payment Approved` : `Payment Proof Rejected`,
        body:
          status === 'Approved'
            ? `Your ₹${pay.amount} payment for Site ${pay.siteNo} (${pay.year}) is verified. Receipt ${receiptNo} is ready.`
            : `Your payment submission for Site ${pay.siteNo} was rejected.${adminNote ? ` Note: ${adminNote}` : ''}`,
        route: 'accounts',
        refId: pay.id,
        priority: 'high',
      });
    }

    return res.json({ payment: conn.prepare('SELECT * FROM payments WHERE id = ?').get(pay.id) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// --- Complaints Admin ---
app.get('/api/admin/complaints', requireAdmin, (_req, res) => {
  const complaints = getDb().prepare('SELECT * FROM complaints ORDER BY createdAt DESC').all();
  res.json({ complaints });
});

app.patch('/api/admin/complaints/:id', requireAdmin, (req, res) => {
  const conn = getDb();
  const item = conn.prepare('SELECT * FROM complaints WHERE id = ?').get(req.params.id);
  if (!item) return res.status(404).json({ error: 'Complaint not found' });

  const status = req.body.status !== undefined ? String(req.body.status) : item.status;
  const adminRemark = req.body.adminRemark !== undefined ? String(req.body.adminRemark) : item.adminRemark;
  conn
    .prepare('UPDATE complaints SET status = ?, adminRemark = ?, updatedAt = ? WHERE id = ?')
    .run(status, adminRemark, new Date().toISOString(), item.id);

  if (status !== item.status || (adminRemark && adminRemark !== item.adminRemark)) {
    createAndSendNotification({
      audience: `SITE_ALL:${String(item.siteNo || '').toUpperCase()}`,
      category: 'complaint',
      title: `Civic Issue ${status}: ${item.subject}`,
      body: adminRemark
        ? `Committee update on #${item.id}: ${adminRemark}`
        : `Your civic issue (#${item.id}) status changed to ${status}.`,
      route: 'complaints',
      refId: item.id,
      priority: 'high',
    });
  }

  return res.json({ complaint: conn.prepare('SELECT * FROM complaints WHERE id = ?').get(item.id) });
});

// --- Notices CRUD ---
app.get('/api/admin/notices', requireAdmin, (_req, res) => {
  res.json({ notices: getDb().prepare('SELECT * FROM notices').all() });
});

app.post('/api/admin/notices', requireAdmin, (req, res) => {
  const title = String(req.body.title || '').trim();
  const body = String(req.body.body || '').trim();
  if (!title || !body) return res.status(400).json({ error: 'Title and body are required' });
  const id = `n-${Date.now()}`;
  const summary = String(req.body.summary || '').trim() || body.slice(0, 90);
  const category = String(req.body.category || 'general');
  const location = String(req.body.location || '');
  const date = String(req.body.date || '').trim() || formatDateBadge();

  getDb()
    .prepare('INSERT INTO notices (id, title, summary, body, category, location, date) VALUES (?, ?, ?, ?, ?, ?, ?)')
    .run(id, title, summary, body, category, location, date);
  createAndSendNotification({
    audience: 'ALL',
    category: 'notice',
    title: `Notice: ${title}`,
    body: summary,
    route: 'notices',
    refId: id,
    priority: category === 'urgent' || category === 'meeting' ? 'high' : 'normal',
  });
  res.status(201).json({ notice: { id, title, summary, body, category, location, date } });
});

app.delete('/api/admin/notices/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM notices WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Members CRUD ---
app.get('/api/admin/members', requireAdmin, (_req, res) => {
  res.json({ members: getDb().prepare('SELECT * FROM members').all() });
});

app.post('/api/admin/members', requireAdmin, (req, res) => {
  const { role, name, phone, description, photoUrl } = req.body;
  if (!role || !name || !phone) {
    return res.status(400).json({ error: 'Role, name, and phone are required' });
  }
  const id = `m-${Date.now()}`;
  getDb()
    .prepare('INSERT INTO members (id, role, name, phone, description, photoUrl) VALUES (?, ?, ?, ?, ?, ?)')
    .run(id, String(role).trim(), String(name).trim(), String(phone).trim(), String(description || '').trim(), String(photoUrl || '').trim());
  res.status(201).json({ member: getDb().prepare('SELECT * FROM members WHERE id = ?').get(id) });
});

app.patch('/api/admin/members/:id', requireAdmin, (req, res) => {
  const conn = getDb();
  const item = conn.prepare('SELECT * FROM members WHERE id = ?').get(req.params.id);
  if (!item) return res.status(404).json({ error: 'Member not found' });
  conn
    .prepare('UPDATE members SET role = ?, name = ?, phone = ?, description = ?, photoUrl = ? WHERE id = ?')
    .run(
      req.body.role !== undefined ? String(req.body.role).trim() : item.role,
      req.body.name !== undefined ? String(req.body.name).trim() : item.name,
      req.body.phone !== undefined ? String(req.body.phone).trim() : item.phone,
      req.body.description !== undefined ? String(req.body.description).trim() : item.description,
      req.body.photoUrl !== undefined ? String(req.body.photoUrl).trim() : item.photoUrl,
      item.id,
    );
  res.json({ member: conn.prepare('SELECT * FROM members WHERE id = ?').get(item.id) });
});

app.delete('/api/admin/members/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM members WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Contacts CRUD ---
app.get('/api/admin/contacts', requireAdmin, (_req, res) => {
  const contacts = getDb()
    .prepare('SELECT id, grp AS "group", title, detail, phone, note FROM contacts')
    .all();
  res.json({ contacts });
});

app.post('/api/admin/contacts', requireAdmin, (req, res) => {
  const { group, title, detail, phone, note } = req.body;
  if (!group || !title || !phone) {
    return res.status(400).json({ error: 'Group, title, and phone are required' });
  }
  const id = `c-${Date.now()}`;
  getDb()
    .prepare('INSERT INTO contacts (id, grp, title, detail, phone, note) VALUES (?, ?, ?, ?, ?, ?)')
    .run(id, String(group).trim(), String(title).trim(), String(detail || '').trim(), String(phone).trim(), String(note || '').trim());
  res.status(201).json({ contact: { id, group, title, detail: detail || '', phone, note: note || '' } });
});

app.delete('/api/admin/contacts/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM contacts WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Rules CRUD ---
app.get('/api/admin/rules', requireAdmin, (_req, res) => {
  res.json({ rules: getDb().prepare('SELECT * FROM rules').all() });
});

app.post('/api/admin/rules', requireAdmin, (req, res) => {
  const text = String(req.body.text || '').trim();
  if (!text) return res.status(400).json({ error: 'Rule text is required' });
  const id = `r-${Date.now()}`;
  getDb().prepare('INSERT INTO rules (id, text) VALUES (?, ?)').run(id, text);
  res.status(201).json({ rule: { id, text } });
});

app.delete('/api/admin/rules/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM rules WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Accounts Ledger Admin ---
app.get('/api/admin/ledger', requireAdmin, (_req, res) => {
  const entries = getDb().prepare('SELECT * FROM ledger ORDER BY rowid DESC').all();
  res.json({ entries, summary: computeLedgerSummary(entries) });
});

app.post('/api/admin/ledger', requireAdmin, (req, res) => {
  const type = req.body.type === 'income' ? 'income' : 'expense';
  const category = String(req.body.category || 'General').trim();
  const title = String(req.body.title || '').trim();
  const amount = Number(req.body.amount);
  if (!title || !Number.isFinite(amount) || amount <= 0) {
    return res.status(400).json({ error: 'Title and a positive amount are required' });
  }
  const id = `led-${Date.now()}`;
  const date = String(req.body.date || '').trim() || formatDateBadge();
  const month =
    String(req.body.month || '').trim() ||
    new Date().toLocaleDateString('en-GB', { month: 'short', year: 'numeric' });
  const notes = String(req.body.notes || '').trim();
  const receiptUrl = String(req.body.receiptUrl || '').trim();

  getDb()
    .prepare(
      'INSERT INTO ledger (id, type, category, title, amount, month, date, notes, receiptUrl) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
    )
    .run(id, type, category, title, amount, month, date, notes, receiptUrl);
  res.status(201).json({ entry: getDb().prepare('SELECT * FROM ledger WHERE id = ?').get(id) });
});

app.delete('/api/admin/ledger/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM ledger WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Documents Vault Admin ---
app.get('/api/admin/documents', requireAdmin, (_req, res) => {
  res.json({ documents: getDb().prepare('SELECT * FROM documents ORDER BY rowid DESC').all() });
});

app.post('/api/admin/documents', requireAdmin, (req, res) => {
  const title = String(req.body.title || '').trim();
  if (!title) return res.status(400).json({ error: 'Document title is required' });
  const id = `doc-${Date.now()}`;
  const category = String(req.body.category || 'General').trim();
  const description = String(req.body.description || '').trim();
  const fileUrl = String(req.body.fileUrl || '').trim();
  const uploadedAt = formatDateBadge();

  getDb()
    .prepare(
      'INSERT INTO documents (id, title, category, description, fileUrl, uploadedAt) VALUES (?, ?, ?, ?, ?, ?)',
    )
    .run(id, title, category, description, fileUrl, uploadedAt);
  createAndSendNotification({
    audience: 'ALL',
    category: 'document',
    title: `New Document: ${title}`,
    body: description || `A new ${category} document has been added to Docs & Guides.`,
    route: 'accounts',
    refId: id,
    priority: 'normal',
  });
  res.status(201).json({ document: getDb().prepare('SELECT * FROM documents WHERE id = ?').get(id) });
});

app.delete('/api/admin/documents/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM documents WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Polls Admin ---
app.get('/api/admin/polls', requireAdmin, (_req, res) => {
  res.json({ polls: getPollsWithTallies() });
});

app.post('/api/admin/polls', requireAdmin, (req, res) => {
  const question = String(req.body.question || '').trim();
  const rawOptions = Array.isArray(req.body.options)
    ? req.body.options
    : String(req.body.options || '').split('\n');
  const options = rawOptions.map((o) => String(o).trim()).filter(Boolean);
  if (!question || options.length < 2) {
    return res.status(400).json({ error: 'Question and at least 2 options are required' });
  }
  const id = `poll-${Date.now()}`;
  const description = String(req.body.description || '').trim();
  const category = String(req.body.category || 'Community').trim() || 'Community';
  const quorumTarget = Math.max(1, Number(req.body.quorumTarget) || 10);
  const hideResultsUntilVoted = req.body.hideResultsUntilVoted === false || req.body.hideResultsUntilVoted === 'false' || req.body.hideResultsUntilVoted === 0 ? 0 : 1;
  const closesOn = String(req.body.closesOn || '').trim() || '31 Dec 2026';
  const now = new Date().toISOString();

  getDb()
    .prepare(
      `INSERT INTO polls (id, question, description, category, quorumTarget, hideResultsUntilVoted, outcomeSummary, optionsJson, status, closesOn, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, '', ?, 'Open', ?, ?)`,
    )
    .run(id, question, description, category, quorumTarget, hideResultsUntilVoted, JSON.stringify(options), closesOn, now);
  createAndSendNotification({
    audience: 'OWNERS',
    category: 'poll',
    title: `New Poll Open: ${question}`,
    body: description || `Cast your site vote before ${closesOn}.`,
    route: 'polls',
    refId: id,
    priority: 'normal',
  });
  res.status(201).json({ poll: getPollsWithTallies().find((p) => p.id === id) });
});

app.patch('/api/admin/polls/:id', requireAdmin, (req, res) => {
  const existingPoll = getDb().prepare('SELECT * FROM polls WHERE id = ?').get(req.params.id);
  const status = req.body.status === 'Closed' ? 'Closed' : 'Open';
  const hasOutcome = Object.prototype.hasOwnProperty.call(req.body, 'outcomeSummary');
  if (hasOutcome) {
    const outcomeSummary = String(req.body.outcomeSummary || '').trim();
    getDb()
      .prepare('UPDATE polls SET status = ?, outcomeSummary = ? WHERE id = ?')
      .run(status, outcomeSummary, req.params.id);
  } else {
    getDb().prepare('UPDATE polls SET status = ? WHERE id = ?').run(status, req.params.id);
  }
  const updatedPoll = getPollsWithTallies().find((p) => p.id === req.params.id);
  if (existingPoll && existingPoll.status !== 'Closed' && status === 'Closed' && updatedPoll) {
    createAndSendNotification({
      audience: 'ALL',
      category: 'poll',
      title: `Poll Closed: ${updatedPoll.question}`,
      body: updatedPoll.outcomeSummary || 'Voting has closed. View the final community decision in Polls & Events.',
      route: 'polls',
      refId: req.params.id,
      priority: 'normal',
    });
  }
  res.json({ poll: updatedPoll });
});

app.delete('/api/admin/polls/:id', requireAdmin, (req, res) => {
  const conn = getDb();
  conn.prepare('DELETE FROM poll_votes WHERE pollId = ?').run(req.params.id);
  conn.prepare('DELETE FROM polls WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Events / Gallery Admin ---
app.get('/api/admin/events', requireAdmin, (_req, res) => {
  res.json({ events: getDb().prepare('SELECT * FROM events ORDER BY rowid DESC').all() });
});

app.post('/api/admin/events', requireAdmin, (req, res) => {
  const title = String(req.body.title || '').trim();
  if (!title) return res.status(400).json({ error: 'Event title is required' });
  const id = `evt-${Date.now()}`;
  const eventDate = String(req.body.eventDate || '').trim() || formatDateBadge();
  const location = String(req.body.location || '').trim();
  const category = String(req.body.category || 'Upcoming').trim();
  const description = String(req.body.description || '').trim();
  const photoUrl = String(req.body.photoUrl || '').trim();

  getDb()
    .prepare(
      'INSERT INTO events (id, title, eventDate, location, category, description, photoUrl) VALUES (?, ?, ?, ?, ?, ?, ?)',
    )
    .run(id, title, eventDate, location, category, description, photoUrl);
  createAndSendNotification({
    audience: 'ALL',
    category: 'event',
    title: `Event: ${title}`,
    body: `${eventDate}${location ? ` · ${location}` : ''}${description ? ` — ${description.slice(0, 100)}` : ''}`,
    route: 'events',
    refId: id,
    priority: 'normal',
  });
  res.status(201).json({ event: getDb().prepare('SELECT * FROM events WHERE id = ?').get(id) });
});

app.delete('/api/admin/events/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM events WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Gate Passes Admin ---
app.get('/api/admin/gate-passes', requireAdmin, (_req, res) => {
  res.json({ passes: getDb().prepare('SELECT * FROM gate_passes ORDER BY createdAt DESC').all() });
});

app.patch('/api/admin/gate-passes/:id', requireAdmin, (req, res) => {
  const status = String(req.body.status || 'Checked In');
  getDb().prepare('UPDATE gate_passes SET status = ? WHERE id = ?').run(status, req.params.id);
  res.json({ pass: getDb().prepare('SELECT * FROM gate_passes WHERE id = ?').get(req.params.id) });
});

app.delete('/api/admin/gate-passes/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM gate_passes WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Property Board (Rent & Sell) Admin ---
app.get('/api/admin/listings', requireAdmin, (_req, res) => {
  const listings = getDb()
    .prepare('SELECT * FROM property_listings ORDER BY createdAt DESC')
    .all()
    .map(formatMediaRow);
  res.json({ listings });
});

app.post('/api/admin/listings', requireAdmin, (req, res) => {
  const siteNo = String(req.body.siteNo || '').trim().toUpperCase();
  const title = String(req.body.title || '').trim();
  const description = String(req.body.description || '').trim();
  if (!siteNo || !title) {
    return res.status(400).json({ error: 'Site number and title are required' });
  }
  const conn = getDb();
  const resident = conn.prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?').get(siteNo);
  const id = `lst-${Date.now()}`;
  const now = new Date().toISOString();
  const listingType = req.body.listingType === 'For Sale' ? 'For Sale' : 'For Rent';
  const propertyType = String(req.body.propertyType || (listingType === 'For Sale' ? 'Residential Plot' : 'House / Floor')).trim();
  const photos = normalizePhotoList(req.body);
  const photoUrl = photos[0] || '';

  conn
    .prepare(
      `INSERT INTO property_listings
        (id, siteNo, ownerName, contactPhone, listingType, propertyType, title, price, dimensions, description, photoUrl, photosJson, status, adminNote, createdAt, reviewedAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Approved', 'Posted by Committee Office', ?, ?)`,
    )
    .run(
      id,
      siteNo,
      String(req.body.ownerName || (resident ? resident.name : 'Plot Owner')).trim(),
      String(req.body.contactPhone || (resident ? resident.phone : '')).trim(),
      listingType,
      propertyType,
      title,
      String(req.body.price || '').trim(),
      String(req.body.dimensions || '').trim(),
      description,
      photoUrl,
      JSON.stringify(photos),
      now,
      now,
    );
  res.status(201).json({ listing: formatMediaRow(conn.prepare('SELECT * FROM property_listings WHERE id = ?').get(id)) });
});

app.patch('/api/admin/listings/:id', requireAdmin, (req, res) => {
  const conn = getDb();
  const existing = conn.prepare('SELECT * FROM property_listings WHERE id = ?').get(req.params.id);
  if (!existing) return res.status(404).json({ error: 'Listing not found' });

  const allowed = ['Pending', 'Approved', 'Rejected', 'Closed'];
  const status = allowed.includes(req.body.status) ? req.body.status : existing.status;
  const adminNote = req.body.adminNote !== undefined ? String(req.body.adminNote).trim() : existing.adminNote;
  const reviewedAt = status !== 'Pending' ? new Date().toISOString() : existing.reviewedAt;

  conn
    .prepare('UPDATE property_listings SET status = ?, adminNote = ?, reviewedAt = ? WHERE id = ?')
    .run(status, adminNote, reviewedAt, existing.id);
  if (status !== existing.status && (status === 'Approved' || status === 'Rejected')) {
    createAndSendNotification({
      audience: `SITE_ALL:${String(existing.siteNo || '').toUpperCase()}`,
      category: 'listing',
      title: `Property Listing ${status}`,
      body:
        status === 'Approved'
          ? `Your listing "${existing.title}" is now live on the Rent & Sell Board.`
          : `Your listing "${existing.title}" was rejected.${adminNote ? ` Note: ${adminNote}` : ''}`,
      route: 'listings',
      refId: existing.id,
      priority: 'normal',
    });
  }
  res.json({ listing: formatMediaRow(conn.prepare('SELECT * FROM property_listings WHERE id = ?').get(existing.id)) });
});

app.delete('/api/admin/listings/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM property_listings WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Community Buy & Sell Admin (Moderation / Delete Inappropriate) ---
app.get('/api/admin/items', requireAdmin, (_req, res) => {
  const items = getDb().prepare('SELECT * FROM community_items ORDER BY createdAt DESC').all().map(formatMediaRow);
  res.json({ items });
});

app.patch('/api/admin/items/:id', requireAdmin, (req, res) => {
  const conn = getDb();
  const existing = conn.prepare('SELECT * FROM community_items WHERE id = ?').get(req.params.id);
  if (!existing) return res.status(404).json({ error: 'Item not found' });
  const status = req.body.status === 'Sold' ? 'Sold' : 'Available';
  conn.prepare('UPDATE community_items SET status = ? WHERE id = ?').run(status, existing.id);
  res.json({ item: formatMediaRow(conn.prepare('SELECT * FROM community_items WHERE id = ?').get(existing.id)) });
});

app.delete('/api/admin/items/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM community_items WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- BDA Updates (Resident + Admin) ---
app.get('/api/bda-updates', requireResident, (_req, res) => {
  const bdaUpdates = getDb().prepare('SELECT * FROM bda_updates ORDER BY createdAt DESC').all();
  res.json({ bdaUpdates });
});

app.get('/api/admin/bda-updates', requireAdmin, (_req, res) => {
  const bdaUpdates = getDb().prepare('SELECT * FROM bda_updates ORDER BY createdAt DESC').all();
  res.json({ bdaUpdates });
});

app.post('/api/admin/bda-updates', requireAdmin, (req, res) => {
  const title = String(req.body.title || '').trim();
  const body = String(req.body.body || '').trim();
  if (!title || !body) {
    return res.status(400).json({ error: 'Title and details are required' });
  }
  const id = `bda-${Date.now()}`;
  const circularNo = String(req.body.circularNo || '').trim();
  const category = String(req.body.category || 'e-Khata & BBMP').trim();
  const summary = String(req.body.summary || body.slice(0, 140)).trim();
  const issuedDate = String(req.body.issuedDate || formatDateBadge()).trim();
  const sourceUrl = String(req.body.sourceUrl || 'https://bdabangalore.org/').trim();
  const priority = String(req.body.priority || 'Normal').trim();
  const now = new Date().toISOString();

  getDb()
    .prepare(
      `INSERT INTO bda_updates
        (id, circularNo, title, category, summary, body, issuedDate, sourceUrl, priority, status, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'Active', ?)`,
    )
    .run(id, circularNo, title, category, summary, body, issuedDate, sourceUrl, priority, now);

  const created = getDb().prepare('SELECT * FROM bda_updates WHERE id = ?').get(id);
  createAndSendNotification({
    audience: 'ALL',
    category: 'bda',
    title: `BDA Update: ${title}`,
    body: summary,
    route: 'bda',
    refId: id,
    priority: priority === 'High' || priority === 'Urgent' ? 'high' : 'normal',
  });
  res.status(201).json({ bdaUpdate: created });
});

app.delete('/api/admin/bda-updates/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM bda_updates WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Admin Rental Tenants Management ---
app.get('/api/admin/tenants', requireAdmin, (_req, res) => {
  const rows = getDb()
    .prepare('SELECT * FROM tenants ORDER BY CASE approvalStatus WHEN \'Pending\' THEN 0 WHEN \'Approved\' THEN 1 ELSE 2 END, registeredAt DESC')
    .all();
  res.json({ tenants: rows.map(formatTenantPublic) });
});

app.patch('/api/admin/tenants/:id', requireAdmin, (req, res) => {
  const conn = getDb();
  const tenant = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(req.params.id);
  if (!tenant) return res.status(404).json({ error: 'Tenant not found' });

  const now = new Date().toISOString();
  let nextStatus = tenant.approvalStatus;
  let nextApprovedBy = tenant.approvedBy || '';
  let nextValidUntil = tenant.validUntil || formatLeaseValidUntil(11);
  let nextRejection = tenant.rejectionReason || '';

  if (req.body.approvalStatus && ['Approved', 'Rejected', 'Vacated', 'Pending'].includes(String(req.body.approvalStatus))) {
    nextStatus = String(req.body.approvalStatus);
    if (nextStatus === 'Approved') {
      nextApprovedBy = 'Admin';
      nextRejection = '';
    }
  }
  if (req.body.renew === true) {
    nextStatus = 'Approved';
    nextApprovedBy = 'Admin';
    nextValidUntil = formatLeaseValidUntil(11);
  }
  if (req.body.rejectionReason !== undefined) {
    nextRejection = String(req.body.rejectionReason).trim();
  }

  conn
    .prepare(
      `UPDATE tenants
       SET approvalStatus = ?, approvedBy = ?, validUntil = ?, reviewedAt = ?, rejectionReason = ?
       WHERE id = ?`,
    )
    .run(nextStatus, nextApprovedBy, nextValidUntil, now, nextRejection, tenant.id);

  const updated = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(tenant.id);
  if (nextStatus !== tenant.approvalStatus || req.body.renew === true) {
    createAndSendNotification({
      audience: `TENANT:${tenant.id}`,
      category: 'tenant',
      title: `Tenant Access ${nextStatus}`,
      body:
        nextStatus === 'Approved'
          ? `Your tenant access for Site ${tenant.siteNo} (${tenant.floorUnit}) is approved until ${nextValidUntil}.`
          : `Your tenant access status for Site ${tenant.siteNo} is now ${nextStatus}.${nextRejection ? ` Note: ${nextRejection}` : ''}`,
      route: 'home',
      refId: tenant.id,
      priority: 'high',
    });
  }
  res.json({ tenant: formatTenantPublic(updated) });
});

app.delete('/api/admin/tenants/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM tenants WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Admin Local Help & Jobs Moderation (with 15-day cleanup) ---
app.get('/api/admin/help-requests', requireAdmin, (_req, res) => {
  const rows = getDb()
    .prepare('SELECT * FROM help_requests ORDER BY createdAt DESC')
    .all()
    .map(formatHelpRequestRow);
  res.json({ helpRequests: rows });
});

app.delete('/api/admin/help-requests/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM help_requests WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

app.post('/api/admin/help-requests/cleanup-expired', requireAdmin, (_req, res) => {
  const conn = getDb();
  const rows = conn.prepare('SELECT id, createdAt FROM help_requests').all().map(formatHelpRequestRow);
  const expiredIds = rows.filter((r) => r.isExpired15Days).map((r) => r.id);
  const del = conn.prepare('DELETE FROM help_requests WHERE id = ?');
  for (const id of expiredIds) del.run(id);
  res.json({ deletedCount: expiredIds.length, deletedIds: expiredIds });
});

app.get('/api/admin/local-helpers', requireAdmin, (_req, res) => {
  const rows = getDb()
    .prepare('SELECT * FROM local_helpers ORDER BY createdAt DESC')
    .all()
    .map((r) => formatLocalHelperRow(r, ''))
    .sort((a, b) => b.vouchCount - a.vouchCount);
  res.json({ localHelpers: rows });
});

app.delete('/api/admin/local-helpers/:id', requireAdmin, (req, res) => {
  getDb().prepare('DELETE FROM local_helpers WHERE id = ?').run(req.params.id);
  res.json({ deleted: req.params.id });
});

// --- Resident Self-Service Account Deletion (Google Play Store requirement) ---
app.delete('/api/auth/me', requireResident, async (req, res) => {
  try {
    const password = String(req.body?.password || '');
    if (!password) {
      return res.status(400).json({ error: 'Please enter your current password to confirm account deletion.' });
    }
    const conn = getDb();

    if (req.resident.role === 'tenant' && req.resident.tenantId) {
      const tenant = conn.prepare('SELECT * FROM tenants WHERE id = ?').get(req.resident.tenantId);
      if (!tenant) return res.status(404).json({ error: 'Account not found.' });
      const valid = await bcrypt.compare(password, tenant.passwordHash);
      if (!valid) return res.status(401).json({ error: 'Incorrect password.' });

      const recipientKey = `TENANT:${tenant.id}`;
      conn.prepare('DELETE FROM device_tokens WHERE recipientKey = ?').run(recipientKey);
      conn.prepare('DELETE FROM notification_reads WHERE recipientKey = ?').run(recipientKey);
      conn.prepare('DELETE FROM tenants WHERE id = ?').run(tenant.id);
      return res.json({ deleted: true, message: 'Your tenant account has been permanently deleted.' });
    }

    const siteUpper = String(req.resident.siteNo || '').toUpperCase();
    const owner = conn.prepare('SELECT * FROM residents WHERE UPPER(siteNo) = ?').get(siteUpper);
    if (!owner) return res.status(404).json({ error: 'Account not found.' });
    const valid = await bcrypt.compare(password, owner.passwordHash);
    if (!valid) return res.status(401).json({ error: 'Incorrect password.' });

    const recipientKey = `OWNER:${owner.siteNo.toUpperCase()}`;
    conn.prepare('DELETE FROM device_tokens WHERE recipientKey = ?').run(recipientKey);
    conn.prepare('DELETE FROM notification_reads WHERE recipientKey = ?').run(recipientKey);
    conn.prepare('DELETE FROM property_listings WHERE UPPER(siteNo) = ?').run(siteUpper);
    conn.prepare('DELETE FROM community_items WHERE UPPER(siteNo) = ?').run(siteUpper);
    conn.prepare('DELETE FROM help_requests WHERE UPPER(siteNo) = ?').run(siteUpper);
    conn.prepare('DELETE FROM gate_passes WHERE UPPER(siteNo) = ?').run(siteUpper);
    conn.prepare('DELETE FROM residents WHERE siteNo = ?').run(owner.siteNo);
    return res.json({ deleted: true, message: 'Your account and personal data have been permanently deleted.' });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

// --- Content Moderation / Report Post (Google Play UGC requirement) ---
app.post('/api/reports', requireResident, (req, res) => {
  try {
    const contentType = String(req.body.contentType || '').trim();
    const contentId = String(req.body.contentId || '').trim();
    const contentTitle = String(req.body.contentTitle || '').trim().slice(0, 160);
    const reason = String(req.body.reason || '').trim().slice(0, 120);
    const details = String(req.body.details || '').trim().slice(0, 400);

    if (!contentType || !contentId || !reason) {
      return res.status(400).json({ error: 'Content type, item ID, and reason are required.' });
    }
    const id = `rpt-${Date.now()}`;
    const now = new Date().toISOString();
    getDb()
      .prepare(
        `INSERT INTO content_reports
          (id, contentType, contentId, contentTitle, reportedBySiteNo, reportedByName, reason, details, status, createdAt)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Open', ?)`,
      )
      .run(
        id,
        contentType,
        contentId,
        contentTitle,
        String(req.resident.siteNo || ''),
        String(req.resident.name || 'Resident'),
        reason,
        details,
        now,
      );
    return res.status(201).json({
      report: getDb().prepare('SELECT * FROM content_reports WHERE id = ?').get(id),
      message: 'Thank you. Your report has been sent to the Association Committee for review.',
    });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.get('/api/admin/reports', requireAdmin, (_req, res) => {
  const reports = getDb()
    .prepare('SELECT * FROM content_reports ORDER BY createdAt DESC')
    .all();
  return res.json({ reports });
});

app.patch('/api/admin/reports/:id', requireAdmin, (req, res) => {
  const status = ['Open', 'Reviewed', 'Dismissed'].includes(String(req.body.status))
    ? String(req.body.status)
    : 'Reviewed';
  getDb().prepare('UPDATE content_reports SET status = ? WHERE id = ?').run(status, req.params.id);
  return res.json({ report: getDb().prepare('SELECT * FROM content_reports WHERE id = ?').get(req.params.id) });
});

// --- Notifications & Push Alerts (Resident + Admin) ---
app.get('/api/notifications', requireResident, (req, res) => {
  try {
    const data = getResidentNotifications(req.resident, req.query.limit);
    return res.json(data);
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.patch('/api/notifications/read-all', requireResident, (req, res) => {
  try {
    const marked = markAllNotificationsRead(req.resident);
    return res.json({ marked });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.patch('/api/notifications/:id/read', requireResident, (req, res) => {
  try {
    markNotificationRead(req.params.id, req.resident);
    return res.json({ read: req.params.id });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.post('/api/notifications/token', requireResident, async (req, res) => {
  try {
    const token = String(req.body.token || '').trim();
    const platform = String(req.body.platform || 'android').trim();
    if (!token) return res.status(400).json({ error: 'Device token is required' });
    const result = await registerDeviceToken({ token, resident: req.resident, platform });
    return res.json(result);
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.delete('/api/notifications/token', requireResident, async (req, res) => {
  try {
    const token = String(req.body?.token || req.query?.token || '').trim();
    if (token) await unregisterDeviceToken(token);
    return res.json({ unregistered: Boolean(token) });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.get('/api/admin/notifications', requireAdmin, (req, res) => {
  try {
    return res.json(getAdminNotificationsSummary(req.query.limit));
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.post('/api/admin/notifications/send', requireAdmin, (req, res) => {
  try {
    const title = String(req.body.title || '').trim();
    const body = String(req.body.body || '').trim();
    if (!title || !body) {
      return res.status(400).json({ error: 'Title and message body are required' });
    }
    let audience = String(req.body.audience || 'ALL').trim().toUpperCase();
    const siteNo = String(req.body.siteNo || '').trim().toUpperCase();
    if (audience === 'SITE' && siteNo) {
      audience = `SITE_ALL:${siteNo}`;
    } else if (!['ALL', 'OWNERS', 'TENANTS'].includes(audience) && !audience.startsWith('SITE')) {
      audience = 'ALL';
    }
    const category = String(req.body.category || 'broadcast').trim();
    const route = String(req.body.route || 'notices').trim();
    const priority = req.body.priority === 'high' ? 'high' : 'normal';

    const notification = createAndSendNotification({
      audience,
      category,
      title,
      body,
      route,
      priority,
    });
    return res.status(201).json({ notification });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
});

app.delete('/api/admin/notifications/:id', requireAdmin, (req, res) => {
  const conn = getDb();
  conn.prepare('DELETE FROM notification_reads WHERE notificationId = ?').run(req.params.id);
  conn.prepare('DELETE FROM notifications WHERE id = ?').run(req.params.id);
  return res.json({ deleted: req.params.id });
});

// --- Settings ---
app.get('/api/admin/settings', requireAdmin, (_req, res) => {
  res.json({ settings: getSettingsMap() });
});

app.put('/api/admin/settings', requireAdmin, (req, res) => {
  const incoming = req.body.settings || req.body || {};
  const conn = getDb();
  const stmt = conn.prepare(
    'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value',
  );
  for (const [k, v] of Object.entries(incoming)) {
    if (v !== undefined) stmt.run(k, String(v));
  }
  res.json({ settings: getSettingsMap() });
});

initDatabase()
  .then(() => {
    seedDefaultNotificationsIfEmpty();
    initFirebase();
    app.listen(PORT, '0.0.0.0', () => {
      console.log(`Arkavathi Connect (BDA) server running at http://0.0.0.0:${PORT}`);
      console.log(`Admin Dashboard: http://localhost:${PORT}/admin`);
      console.log(`Resident Web App (PWA): http://localhost:${PORT}/app/`);
      console.log(`SQLite database: ${DB_PATH}`);
    });
  })
  .catch((err) => {
    console.error('Failed to initialize SQLite database:', err);
    process.exit(1);
  });
