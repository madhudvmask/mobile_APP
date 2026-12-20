const TOKEN_KEY = 'cg_admin_token';
const ADMIN_KEY = 'cg_admin_user';

let state = {
  section: 'overview',
  registrations: [],
  residents: [],
  tenants: [],
  payments: [],
  ledger: [],
  ledgerSummary: { totalIncome: 0, totalExpense: 0, netBalance: 0 },
  documents: [],
  polls: [],
  events: [],
  gatePasses: [],
  listings: [],
  items: [],
  helpRequests: [],
  localHelpers: [],
  complaints: [],
  notices: [],
  members: [],
  contacts: [],
  rules: [],
  settings: {},
};

const $ = (id) => document.getElementById(id);

function getToken() {
  return localStorage.getItem(TOKEN_KEY) || '';
}

function showToast(msg) {
  const t = $('toast');
  t.textContent = msg;
  t.classList.remove('hidden');
  clearTimeout(window.__toastTimer);
  window.__toastTimer = setTimeout(() => t.classList.add('hidden'), 2800);
}

async function api(path, options = {}) {
  const headers = {
    'Content-Type': 'application/json',
    ...(options.headers || {}),
  };
  const token = getToken();
  if (token) headers.Authorization = `Bearer ${token}`;

  const res = await fetch(path, { ...options, headers });
  const data = await res.json().catch(() => ({}));
  if (res.status === 401 && path !== '/api/admin/login') {
    logout();
    throw new Error('Session expired');
  }
  if (!res.ok) {
    throw new Error(data.error || `Request failed (${res.status})`);
  }
  return data;
}

function escapeHtml(str) {
  return String(str ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

function formatInr(val) {
  return `₹${Number(val || 0).toLocaleString('en-IN')}`;
}

function fileToDataUrl(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result);
    reader.onerror = () => reject(new Error('Could not read selected file'));
    reader.readAsDataURL(file);
  });
}

async function uploadAdminAsset(file, prefix, allowPdf = false) {
  const dataUrl = await fileToDataUrl(file);
  const res = await api('/api/admin/upload', {
    method: 'POST',
    body: JSON.stringify({ dataUrl, prefix, allowPdf }),
  });
  return res.url;
}

function avatarHtml(photoUrl, name, sizeClass = 'avatar-sm') {
  if (photoUrl) {
    return `<span class="${sizeClass}"><img src="${escapeHtml(photoUrl)}" alt="${escapeHtml(name)}" /></span>`;
  }
  const initial = escapeHtml((name || '?').trim().charAt(0).toUpperCase() || '?');
  return `<span class="${sizeClass}">${initial}</span>`;
}

/* ==================== AUTH ==================== */
async function handleLogin(e) {
  e.preventDefault();
  $('loginError').classList.add('hidden');
  try {
    const username = $('loginUsername').value.trim();
    const password = $('loginPassword').value;
    const data = await api('/api/admin/login', {
      method: 'POST',
      body: JSON.stringify({ username, password }),
    });
    localStorage.setItem(TOKEN_KEY, data.token);
    localStorage.setItem(ADMIN_KEY, JSON.stringify(data.admin));
    enterDashboard(data.admin);
  } catch (err) {
    $('loginError').textContent = err.message;
    $('loginError').classList.remove('hidden');
  }
}

function logout() {
  localStorage.removeItem(TOKEN_KEY);
  localStorage.removeItem(ADMIN_KEY);
  $('dashboardView').classList.add('hidden');
  $('loginView').classList.remove('hidden');
}

function enterDashboard(admin) {
  $('adminName').textContent = admin.name || admin.username;
  $('adminRole').textContent = admin.role || 'Committee';
  $('loginView').classList.add('hidden');
  $('dashboardView').classList.remove('hidden');
  loadAllData();
}

/* ==================== NAVIGATION ==================== */
const SECTION_TITLES = {
  overview: 'Overview',
  registrations: 'User Registration Approvals',
  residents: 'Residents & Maintenance Paid List',
  payments: 'Payment Proof Approvals & PDF Receipts',
  accounts: 'Monthly Accounts Ledger & Documents Vault',
  complaints: 'Resident Complaints Inbox',
  polls: 'Community Polls & Events Gallery',
  gate: 'Visitor & Construction Gate Passes',
  listings: 'Rent & Sell Property Board (Committee Approval)',
  items: 'Community Buy & Sell (Neighborhood Items)',
  notices: 'Notices & Meetings',
  notifications: 'Notifications & Push Alerts',
  members: 'Association Committee',
  contacts: 'Helpful Numbers',
  settings: 'Rules & Layout Settings',
};

window.switchSection = function switchSection(name) {
  state.section = name;
  $('pageTitle').textContent = SECTION_TITLES[name] || 'Admin';
  document.querySelectorAll('.nav-item').forEach((btn) => {
    btn.classList.toggle('active', btn.dataset.section === name);
  });
  document.querySelectorAll('.section').forEach((sec) => {
    sec.classList.toggle('hidden', sec.id !== `section-${name}`);
  });
};

/* ==================== LOAD DATA ==================== */
async function loadAllData() {
  try {
    const [
      overview, regData, resData, tntData, payData, ledData, docData, pollData, evtData, gateData, listData, itemData,
      helpData, helperData, compData, notData, notifData, memData, conData, ruleData, setData,
    ] = await Promise.all([
      api('/api/admin/overview'),
      api('/api/admin/registrations'),
      api('/api/admin/residents'),
      api('/api/admin/tenants'),
      api('/api/admin/payments'),
      api('/api/admin/ledger'),
      api('/api/admin/documents'),
      api('/api/admin/polls'),
      api('/api/admin/events'),
      api('/api/admin/gate-passes'),
      api('/api/admin/listings'),
      api('/api/admin/items'),
      api('/api/admin/help-requests'),
      api('/api/admin/local-helpers'),
      api('/api/admin/complaints'),
      api('/api/admin/notices'),
      api('/api/admin/notifications'),
      api('/api/admin/members'),
      api('/api/admin/contacts'),
      api('/api/admin/rules'),
      api('/api/admin/settings'),
    ]);

    state.registrations = regData.registrations || [];
    state.residents = resData.residents;
    state.tenants = tntData.tenants || [];
    state.payments = payData.payments;
    state.ledger = ledData.entries;
    state.ledgerSummary = ledData.summary;
    state.documents = docData.documents;
    state.polls = pollData.polls;
    state.events = evtData.events;
    state.gatePasses = gateData.passes;
    state.listings = listData.listings || [];
    state.items = itemData.items || [];
    state.helpRequests = helpData.helpRequests || [];
    state.localHelpers = helperData.localHelpers || [];
    state.complaints = compData.complaints;
    state.notices = notData.notices;
    state.notifications = notifData.notifications || [];
    state.pushEnabled = Boolean(notifData.pushEnabled);
    state.registeredDevicesCount = Number(notifData.registeredDevicesCount || 0);
    state.members = memData.members;
    state.contacts = conData.contacts;
    state.rules = ruleData.rules;
    state.settings = setData.settings;

    renderOverview(overview);
    renderRegistrations();
    renderResidents();
    renderTenants();
    renderLocalHelp();
    renderPayments();
    renderAccountsAndDocs();
    renderComplaints();
    renderPollsAndEvents();
    renderGatePasses();
    renderListings();
    renderItems();
    renderNotices();
    renderNotifications();
    renderMembers();
    renderContacts();
    renderRulesAndSettings();
  } catch (err) {
    showToast(err.message);
  }
}

/* ==================== RENDERERS ==================== */
function statusPill(status) {
  const lower = String(status).toLowerCase();
  if (['resolved', 'paid', 'approved', 'open', 'completed'].includes(lower)) {
    return `<span class="status-badge status-paid">${escapeHtml(status)}</span>`;
  }
  if (['in progress', 'checked in', 'active'].includes(lower)) {
    return `<span class="status-badge status-progress">${escapeHtml(status)}</span>`;
  }
  return `<span class="status-badge status-due">${escapeHtml(status)}</span>`;
}

function renderOverview(overview) {
  const s = overview.stats;
  const regBadge = $('pendingRegistrationsBadge');
  if (regBadge) {
    regBadge.textContent = s.pendingRegistrations || 0;
    regBadge.classList.toggle('hidden', !s.pendingRegistrations);
  }

  const tntBadge = $('pendingTenantsBadge');
  if (tntBadge) {
    tntBadge.textContent = s.pendingTenants || 0;
    tntBadge.classList.toggle('hidden', !s.pendingTenants);
  }

  const helpBadge = $('expiredHelpBadge');
  if (helpBadge) {
    helpBadge.textContent = s.expiredHelpRequests || 0;
    helpBadge.classList.toggle('hidden', !s.expiredHelpRequests);
  }

  const compBadge = $('openComplaintsBadge');
  if (compBadge) {
    compBadge.textContent = s.openComplaints;
    compBadge.classList.toggle('hidden', s.openComplaints === 0);
  }

  const payBadge = $('pendingPaymentsBadge');
  if (payBadge) {
    payBadge.textContent = s.pendingPayments || 0;
    payBadge.classList.toggle('hidden', !s.pendingPayments);
  }

  const listBadge = $('pendingListingsBadge');
  if (listBadge) {
    listBadge.textContent = s.pendingListings || 0;
    listBadge.classList.toggle('hidden', !s.pendingListings);
  }

  $('kpiGrid').innerHTML = `
    <div class="kpi-card" style="cursor:pointer" onclick="switchSection('registrations')"><div class="kpi-label">Pending Owners</div><div class="kpi-value" style="color:var(--due-text)">${s.pendingRegistrations || 0}</div></div>
    <div class="kpi-card" style="cursor:pointer" onclick="switchSection('residents')"><div class="kpi-label">Verified Sites / Owners</div><div class="kpi-value">${s.totalSites}</div></div>
    <div class="kpi-card" style="cursor:pointer" onclick="switchSection('tenants')"><div class="kpi-label">Active Tenants</div><div class="kpi-value" style="color:var(--paid-text)">${s.activeTenants || 0}</div></div>
    <div class="kpi-card" style="cursor:pointer" onclick="switchSection('tenants')"><div class="kpi-label">Pending Tenants</div><div class="kpi-value" style="color:var(--due-text)">${s.pendingTenants || 0}</div></div>
    <div class="kpi-card" style="cursor:pointer" onclick="switchSection('complaints')"><div class="kpi-label">Open Civic Issues</div><div class="kpi-value" style="color:var(--due-text)">${s.openComplaints || 0}</div></div>
    <div class="kpi-card" style="cursor:pointer" onclick="switchSection('polls')"><div class="kpi-label">Open Polls</div><div class="kpi-value">${s.openPolls || 0}</div></div>
    <div class="kpi-card"><div class="kpi-label">Net Association Fund</div><div class="kpi-value">${formatInr(s.netBalance)}</div></div>
  `;

  if (!overview.recentComplaints.length) {
    $('recentComplaintsTable').innerHTML = '<p class="muted">No complaints submitted yet.</p>';
    return;
  }

  $('recentComplaintsTable').innerHTML = `
    <table>
      <thead><tr><th>Ref</th><th>Site</th><th>Category</th><th>Subject</th><th>Status</th><th>Action</th></tr></thead>
      <tbody>
        ${overview.recentComplaints
          .map(
            (c) => `
          <tr>
            <td><strong>${escapeHtml(c.id)}</strong></td>
            <td>${escapeHtml(c.siteNo)}</td>
            <td>${escapeHtml(c.category)}</td>
            <td>${escapeHtml(c.subject)}</td>
            <td>${statusPill(c.status)}</td>
            <td><button class="btn btn-outline btn-sm" onclick="openComplaintModal('${escapeHtml(c.id)}')">Reply</button></td>
          </tr>`,
          )
          .join('')}
      </tbody>
    </table>
  `;
}

function formatDateTimeShort(iso) {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return d.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function renderRegistrations() {
  const searchEl = $('registrationSearch');
  const filterEl = $('registrationStatusFilter');
  const container = $('registrationsTable');
  if (!container) return;

  const q = (searchEl ? searchEl.value : '').trim().toLowerCase();
  const statusFilter = filterEl ? filterEl.value : 'all';

  const list = (state.registrations || []).filter((r) => {
    const st = r.approvalStatus || 'Approved';
    if (statusFilter !== 'all' && st !== statusFilter) return false;
    if (!q) return true;
    return (
      (r.siteNo || '').toLowerCase().includes(q) ||
      (r.name || '').toLowerCase().includes(q) ||
      (r.phone || '').toLowerCase().includes(q) ||
      (r.email || '').toLowerCase().includes(q) ||
      (r.currentAddress || '').toLowerCase().includes(q) ||
      (r.plotStatus || '').toLowerCase().includes(q)
    );
  });

  if (!list.length) {
    container.innerHTML = '<p class="muted">No user registration requests match this filter.</p>';
    return;
  }

  container.innerHTML = `
    <table>
      <thead>
        <tr>
          <th>Site &amp; Plot</th>
          <th>Applicant</th>
          <th>Contact &amp; Address</th>
          <th>Extra Details &amp; Proof</th>
          <th>Status</th>
          <th>Actions</th>
        </tr>
      </thead>
      <tbody>
        ${list
          .map((r) => {
            const st = r.approvalStatus || 'Approved';
            return `
          <tr>
            <td>
              <strong>Site ${escapeHtml(r.siteNo)}</strong><br />
              <span class="plot-tag">${escapeHtml(r.plotStatus || 'Owner Occupied')}</span>
              ${r.plotDimension ? `<div class="muted" style="margin-top:4px">${escapeHtml(r.plotDimension)}</div>` : ''}
            </td>
            <td>
              <div class="owner-cell">
                ${avatarHtml(r.photoUrl, r.name)}
                <div>
                  <strong>${escapeHtml(r.name)}</strong>
                  <div class="muted" style="font-size:11.5px">Applied: ${escapeHtml(formatDateTimeShort(r.registeredAt))}</div>
                </div>
              </div>
            </td>
            <td>
              <div>📞 ${escapeHtml(r.phone || '—')}</div>
              ${r.alternatePhone ? `<div class="muted">Alt: ${escapeHtml(r.alternatePhone)}</div>` : ''}
              ${r.email ? `<div class="muted">✉️ ${escapeHtml(r.email)}</div>` : ''}
              ${r.currentAddress ? `<div class="muted" style="max-width:220px;margin-top:3px">📍 ${escapeHtml(r.currentAddress)}</div>` : ''}
            </td>
            <td>
              ${r.familyMembers ? `<div>Members: <strong>${escapeHtml(r.familyMembers)}</strong></div>` : ''}
              ${r.vehicleNo ? `<div class="muted">Vehicle: ${escapeHtml(r.vehicleNo)}</div>` : ''}
              ${
                r.ownershipProofUrl
                  ? `<button type="button" class="link-sm" style="background:none;border:none;padding:0;cursor:pointer" onclick="openProtectedFile('${escapeHtml(r.ownershipProofUrl)}')">View Ownership Proof</button>`
                  : '<span class="muted">No proof uploaded</span>'
              }
            </td>
            <td>
              ${statusPill(st)}
              ${
                st === 'Rejected' && r.rejectionReason
                  ? `<div class="muted" style="margin-top:4px;max-width:160px">${escapeHtml(r.rejectionReason)}</div>`
                  : ''
              }
            </td>
            <td class="actions-cell">
              <button class="btn btn-outline btn-sm" onclick="openRegistrationDetailsModal('${escapeHtml(r.siteNo)}')">Details</button>
              ${
                st !== 'Approved'
                  ? `<button class="btn btn-primary btn-sm" onclick="reviewRegistration('${escapeHtml(r.siteNo)}', 'Approved')">Approve</button>`
                  : ''
              }
              ${
                st === 'Pending'
                  ? `<button class="btn btn-danger-sm" onclick="reviewRegistration('${escapeHtml(r.siteNo)}', 'Rejected')">Reject</button>`
                  : ''
              }
              ${
                st !== 'Approved'
                  ? `<button class="btn btn-danger-sm" onclick="deleteResident('${escapeHtml(r.siteNo)}')">Delete</button>`
                  : ''
              }
            </td>
          </tr>`;
          })
          .join('')}
      </tbody>
    </table>
  `;
}

window.reviewRegistration = async function reviewRegistration(siteNo, status) {
  let rejectionReason = '';
  if (status === 'Rejected') {
    const input = prompt(`Optional reason for rejecting Site ${siteNo}:`, 'Details could not be verified');
    if (input === null) return;
    rejectionReason = input.trim();
  }
  await api(`/api/admin/registrations/${encodeURIComponent(siteNo)}`, {
    method: 'PATCH',
    body: JSON.stringify({ status, rejectionReason }),
  });
  showToast(
    status === 'Approved'
      ? `Site ${siteNo} approved — resident can now log in`
      : `Site ${siteNo} registration rejected`,
  );
  loadAllData();
};

window.openRegistrationDetailsModal = function openRegistrationDetailsModal(siteNo) {
  const r = (state.registrations || []).find((x) => x.siteNo === siteNo);
  if (!r) return;
  const st = r.approvalStatus || 'Approved';
  openModal(
    `Registration Details · Site ${r.siteNo}`,
    `
    <div class="stack-sm">
      <div class="owner-cell" style="gap:14px">
        ${avatarHtml(r.photoUrl, r.name, 'avatar-preview')}
        <div>
          <strong style="font-size:17px">${escapeHtml(r.name)}</strong><br />
          <span class="muted">Site ${escapeHtml(r.siteNo)} · ${escapeHtml(r.plotStatus || 'Owner Occupied')} ${r.plotDimension ? '· ' + escapeHtml(r.plotDimension) : ''}</span>
          <div style="margin-top:6px">${statusPill(st)}</div>
        </div>
      </div>
      <div class="card" style="padding:14px;background:var(--bg)">
        <div><strong>Mobile:</strong> ${escapeHtml(r.phone || '—')}</div>
        <div><strong>Alternate / WhatsApp:</strong> ${escapeHtml(r.alternatePhone || '—')}</div>
        <div><strong>Email:</strong> ${escapeHtml(r.email || '—')}</div>
        <div><strong>Current Address:</strong> ${escapeHtml(r.currentAddress || '—')}</div>
        <div><strong>Family Members:</strong> ${escapeHtml(r.familyMembers || '—')}</div>
        <div><strong>Vehicle Number(s):</strong> ${escapeHtml(r.vehicleNo || '—')}</div>
        <div><strong>Registered At:</strong> ${escapeHtml(formatDateTimeShort(r.registeredAt))}</div>
        ${r.reviewedAt ? `<div><strong>Reviewed At:</strong> ${escapeHtml(formatDateTimeShort(r.reviewedAt))}</div>` : ''}
        ${r.rejectionReason ? `<div style="color:var(--danger)"><strong>Rejection Reason:</strong> ${escapeHtml(r.rejectionReason)}</div>` : ''}
      </div>
      ${
        r.ownershipProofUrl
          ? `<div><strong>Ownership / Allotment Proof:</strong><br /><button type="button" class="link-sm" style="background:none;border:none;padding:0;cursor:pointer" onclick="openProtectedFile('${escapeHtml(r.ownershipProofUrl)}')">Open uploaded proof in new tab</button></div>`
          : '<div class="muted">No ownership proof document was attached.</div>'
      }
      <div class="actions-cell" style="margin-top:8px">
        ${
          st !== 'Approved'
            ? `<button class="btn btn-primary" onclick="closeModal(); reviewRegistration('${escapeHtml(r.siteNo)}', 'Approved')">Approve &amp; Allow Login</button>`
            : ''
        }
        ${
          st === 'Pending'
            ? `<button class="btn btn-danger-sm" onclick="closeModal(); reviewRegistration('${escapeHtml(r.siteNo)}', 'Rejected')">Reject</button>`
            : ''
        }
      </div>
    </div>
  `,
  );
};

function renderResidents() {
  const q = $('residentSearch').value.trim().toLowerCase();
  const filter = $('residentStatusFilter').value;
  const plotFilter = $('residentPlotFilter').value;

  const list = state.residents.filter((r) => {
    if (filter === 'paid' && !r.isPaid) return false;
    if (filter === 'due' && r.isPaid) return false;
    if (plotFilter !== 'all' && (r.plotStatus || 'Owner Occupied') !== plotFilter) return false;
    if (!q) return true;
    return (
      r.siteNo.toLowerCase().includes(q) ||
      r.name.toLowerCase().includes(q) ||
      r.phone.toLowerCase().includes(q) ||
      (r.plotStatus || '').toLowerCase().includes(q)
    );
  });

  if (!list.length) {
    $('residentsTable').innerHTML = '<p class="muted">No matching residents found.</p>';
    return;
  }

  $('residentsTable').innerHTML = `
    <table>
      <thead>
        <tr>
          <th>Site No.</th>
          <th>Owner Name</th>
          <th>Plot Status</th>
          <th>Phone</th>
          <th>Payment</th>
          <th>Paid Date</th>
          <th>Actions</th>
        </tr>
      </thead>
      <tbody>
        ${list
          .map(
            (r) => `
          <tr>
            <td><strong>${escapeHtml(r.siteNo)}</strong></td>
            <td>
              <div class="owner-cell">
                ${avatarHtml(r.photoUrl, r.name)}
                <span>${escapeHtml(r.name)}</span>
              </div>
            </td>
            <td><span class="plot-tag">${escapeHtml(r.plotStatus || 'Owner Occupied')}</span></td>
            <td>${escapeHtml(r.phone)}</td>
            <td>${statusPill(r.isPaid ? 'Paid' : 'Due')}</td>
            <td>${escapeHtml(r.paidOn)}</td>
            <td class="actions-cell">
              ${
                !r.isPaid
                  ? `<button class="btn btn-whatsapp btn-sm" onclick="openWhatsAppReminderModal('${escapeHtml(r.siteNo)}')" title="Send payment reminder via WhatsApp">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M20.52 3.48A11.86 11.86 0 0 0 12.06 0C5.49 0 .14 5.35.14 11.92c0 2.1.55 4.15 1.59 5.96L0 24l6.29-1.65a11.88 11.88 0 0 0 5.77 1.47h.01c6.57 0 11.92-5.35 11.92-11.92 0-3.18-1.24-6.17-3.47-8.42ZM12.06 21.8h-.01a9.9 9.9 0 0 1-5.05-1.38l-.36-.22-3.73.98 1-3.64-.24-.37a9.89 9.89 0 0 1-1.52-5.25c0-5.46 4.45-9.91 9.92-9.91 2.65 0 5.14 1.03 7.01 2.91a9.85 9.85 0 0 1 2.9 7.01c0 5.47-4.45 9.87-9.92 9.87Zm5.44-7.42c-.3-.15-1.76-.87-2.03-.97-.27-.1-.47-.15-.67.15-.2.3-.77.97-.94 1.17-.17.2-.35.22-.65.07-.3-.15-1.26-.46-2.4-1.48-.89-.79-1.49-1.77-1.66-2.07-.17-.3-.02-.46.13-.61.13-.13.3-.35.45-.52.15-.17.2-.3.3-.5.1-.2.05-.37-.02-.52-.08-.15-.67-1.61-.92-2.21-.24-.58-.49-.5-.67-.51h-.57c-.2 0-.52.08-.79.37-.27.3-1.04 1.02-1.04 2.48s1.07 2.88 1.22 3.08c.15.2 2.1 3.21 5.09 4.5.71.31 1.27.49 1.7.63.72.23 1.37.2 1.88.12.57-.09 1.76-.72 2.01-1.41.25-.7.25-1.29.17-1.41-.07-.12-.27-.2-.57-.35Z"/></svg>
                WhatsApp
              </button>`
                  : `<button type="button" class="btn btn-outline btn-sm" onclick="openProtectedFile('/api/receipt/site/${encodeURIComponent(r.siteNo)}')">PDF Receipt</button>`
              }
              <button class="btn btn-outline btn-sm" onclick="toggleResidentPaid('${escapeHtml(r.siteNo)}', ${!r.isPaid})">
                ${r.isPaid ? 'Mark Due' : 'Mark Paid'}
              </button>
              <button class="btn btn-primary btn-sm" onclick="openEditResidentModal('${escapeHtml(r.siteNo)}')">Edit</button>
              <button class="btn btn-danger-sm" onclick="deleteResident('${escapeHtml(r.siteNo)}')">Delete</button>
            </td>
          </tr>`,
          )
          .join('')}
      </tbody>
    </table>
  `;
}

function renderPayments() {
  if (!state.payments.length) {
    $('paymentsTable').innerHTML = '<p class="muted">No payment proofs submitted yet.</p>';
    return;
  }

  $('paymentsTable').innerHTML = `
    <table>
      <thead>
        <tr>
          <th>Site &amp; Resident</th>
          <th>Amount / Mode</th>
          <th>UTR / Proof</th>
          <th>Status</th>
          <th>Actions</th>
        </tr>
      </thead>
      <tbody>
        ${state.payments
          .map(
            (p) => `
          <tr>
            <td><strong>Site ${escapeHtml(p.siteNo)}</strong><br /><span class="muted">${escapeHtml(p.residentName)}</span></td>
            <td><strong>${formatInr(p.amount)}</strong> (${escapeHtml(p.year)})<br /><span class="muted">${escapeHtml(p.paymentMode)}</span></td>
            <td>
              ${p.utr ? `<code>${escapeHtml(p.utr)}</code>` : '<span class="muted">No UTR</span>'}
              ${p.proofUrl ? `<br /><button type="button" class="link-sm" style="background:none;border:none;padding:0;cursor:pointer" onclick="openProtectedFile('${escapeHtml(p.proofUrl)}')">View screenshot</button>` : ''}
            </td>
            <td>${statusPill(p.status)}${p.receiptNo ? `<div class="muted" style="margin-top:4px">${escapeHtml(p.receiptNo)}</div>` : ''}</td>
            <td class="actions-cell">
              ${
                p.status === 'Pending'
                  ? `<button class="btn btn-primary btn-sm" onclick="reviewPayment('${escapeHtml(p.id)}', 'Approved')">Approve &amp; Issue Receipt</button>
                     <button class="btn btn-danger-sm" onclick="reviewPayment('${escapeHtml(p.id)}', 'Rejected')">Reject</button>`
                  : p.status === 'Approved'
                    ? `<button type="button" class="btn btn-outline btn-sm" onclick="openProtectedFile('/api/payments/${encodeURIComponent(p.id)}/receipt')">Open PDF Receipt</button>`
                    : `<span class="muted">${escapeHtml(p.adminNote || 'Rejected')}</span>`
              }
            </td>
          </tr>`,
          )
          .join('')}
      </tbody>
    </table>
  `;
}

function renderAccountsAndDocs() {
  const s = state.ledgerSummary || { totalIncome: 0, totalExpense: 0, netBalance: 0 };
  $('ledgerKpiGrid').innerHTML = `
    <div class="kpi-card"><div class="kpi-label">Total Income</div><div class="kpi-value" style="color:var(--paid-text)">${formatInr(s.totalIncome)}</div></div>
    <div class="kpi-card"><div class="kpi-label">Total Expenses</div><div class="kpi-value" style="color:var(--due-text)">${formatInr(s.totalExpense)}</div></div>
    <div class="kpi-card"><div class="kpi-label">Net Balance</div><div class="kpi-value">${formatInr(s.netBalance)}</div></div>
  `;

  $('ledgerList').innerHTML = state.ledger.length
    ? state.ledger
        .map(
          (l) => `
      <div class="list-item">
        <div>
          <strong>${escapeHtml(l.title)}</strong>
          <div class="muted">${escapeHtml(l.category)} · ${escapeHtml(l.date || l.month)} ${l.notes ? '· ' + escapeHtml(l.notes) : ''}</div>
          ${l.receiptUrl ? `<a href="${escapeHtml(l.receiptUrl)}" target="_blank" class="link-sm">View bill</a>` : ''}
        </div>
        <div class="actions-cell" style="align-items:center">
          <strong style="color:${l.type === 'income' ? 'var(--paid-text)' : 'var(--danger)'}">${l.type === 'income' ? '+' : '-'}${formatInr(l.amount)}</strong>
          <button class="btn btn-danger-sm" onclick="deleteLedger('${escapeHtml(l.id)}')">Delete</button>
        </div>
      </div>`,
        )
        .join('')
    : '<p class="muted">No ledger entries yet.</p>';

  $('documentsList').innerHTML = state.documents.length
    ? state.documents
        .map(
          (d) => `
      <div class="list-item">
        <div>
          <strong>${escapeHtml(d.title)}</strong> <span class="plot-tag">${escapeHtml(d.category)}</span>
          <div class="muted">${escapeHtml(d.description || '')} · ${escapeHtml(d.uploadedAt)}</div>
          ${d.fileUrl ? `<a href="${escapeHtml(d.fileUrl)}" target="_blank" class="link-sm">Open attached file</a>` : ''}
        </div>
        <button class="btn btn-danger-sm" onclick="deleteDocument('${escapeHtml(d.id)}')">Delete</button>
      </div>`,
        )
        .join('')
    : '<p class="muted">No documents uploaded yet.</p>';
}

function renderPollsAndEvents() {
  $('pollsList').innerHTML = state.polls.length
    ? state.polls
        .map((p) => {
          const total = p.totalVotes || 0;
          const quorum = p.quorumTarget || 10;
          const voices = Array.isArray(p.comments) ? p.comments : [];
          const bars = (p.options || [])
            .map((opt, i) => {
              const c = (p.counts || [])[i] || 0;
              const pct = total ? Math.round((c / total) * 100) : 0;
              return `<div class="poll-bar-row">
                <div class="poll-bar-label"><span>${escapeHtml(opt)}</span><span>${c} (${pct}%)</span></div>
                <div class="poll-bar-track"><div class="poll-bar-fill" style="width:${pct}%"></div></div>
              </div>`;
            })
            .join('');
          const voicesHtml = voices.length
            ? `<div style="width:100%;margin-top:4px;padding:8px 10px;background:#f5f8f5;border-radius:8px;font-size:12px">
                <strong>Neighbor Voices (${voices.length}):</strong>
                ${voices
                  .slice(0, 3)
                  .map(
                    (v) =>
                      `<div style="margin-top:4px;color:#334155"><strong>${escapeHtml(v.siteNo)}</strong> (${escapeHtml(v.optionLabel)}): "${escapeHtml(v.comment)}" · 👍 ${v.upvotesCount || 0}</div>`,
                  )
                  .join('')}
              </div>`
            : '';
          const decisionHtml = p.outcomeSummary
            ? `<div style="width:100%;padding:8px 10px;background:#e6f4ec;border-left:3px solid #143e26;border-radius:6px;font-size:12px;color:#143e26">
                <strong>Committee Decision:</strong> ${escapeHtml(p.outcomeSummary)}
              </div>`
            : '';
          return `
          <div class="list-item" style="flex-direction:column;gap:8px">
            <div style="display:flex;justify-content:space-between;width:100%;align-items:center;gap:8px;flex-wrap:wrap">
              <div>
                <span class="plot-tag">${escapeHtml(p.category || 'Community')}</span>
                <strong>${escapeHtml(p.question)}</strong>
                <div class="muted" style="margin-top:2px">${total} / ${quorum} quorum · Closes ${escapeHtml(p.closesOn)}${p.hideResultsUntilVoted ? ' · Vote-to-reveal' : ''}</div>
              </div>
              <div class="actions-cell">
                ${statusPill(p.status)}
                <button class="btn btn-outline btn-sm" onclick="togglePollStatus('${escapeHtml(p.id)}', '${p.status === 'Open' ? 'Closed' : 'Open'}')">${p.status === 'Open' ? 'Close & Decide' : 'Reopen'}</button>
                <button class="btn btn-danger-sm" onclick="deletePoll('${escapeHtml(p.id)}')">Delete</button>
              </div>
            </div>
            <div style="width:100%">${bars}</div>
            ${decisionHtml}
            ${voicesHtml}
          </div>`;
        })
        .join('')
    : '<p class="muted">No polls created yet.</p>';

  $('eventsList').innerHTML = state.events.length
    ? state.events
        .map(
          (ev) => `
      <div class="list-item">
        <div class="owner-cell">
          ${ev.photoUrl ? `<img src="${escapeHtml(ev.photoUrl)}" class="event-thumb" alt="${escapeHtml(ev.title)}" />` : ''}
          <div>
            <strong>${escapeHtml(ev.title)}</strong> <span class="plot-tag">${escapeHtml(ev.category)}</span>
            <div class="muted">${escapeHtml(ev.eventDate)} ${ev.location ? '· ' + escapeHtml(ev.location) : ''}</div>
            <p class="muted" style="margin-top:3px">${escapeHtml(ev.description || '')}</p>
          </div>
        </div>
        <button class="btn btn-danger-sm" onclick="deleteEvent('${escapeHtml(ev.id)}')">Delete</button>
      </div>`,
        )
        .join('')
    : '<p class="muted">No events added yet.</p>';
}

function renderGatePasses() {
  if (!state.gatePasses.length) {
    $('gatePassesTable').innerHTML = '<p class="muted">No gate passes created yet.</p>';
    return;
  }
  $('gatePassesTable').innerHTML = `
    <table>
      <thead>
        <tr><th>Pass Code</th><th>Site</th><th>Type &amp; Visitor</th><th>Vehicle / Date</th><th>Status</th><th>Actions</th></tr>
      </thead>
      <tbody>
        ${state.gatePasses
          .map(
            (g) => `
          <tr>
            <td><strong>${escapeHtml(g.passCode)}</strong></td>
            <td><strong>Site ${escapeHtml(g.siteNo)}</strong><br /><span class="muted">${escapeHtml(g.residentName)}</span></td>
            <td><span class="plot-tag">${escapeHtml(g.passType)}</span><br /><strong>${escapeHtml(g.visitorName)}</strong> ${g.visitorPhone ? `<span class="muted">· ${escapeHtml(g.visitorPhone)}</span>` : ''}</td>
            <td>${escapeHtml(g.vehicleNo || '—')}<br /><span class="muted">${escapeHtml(g.validDate)}</span></td>
            <td>${statusPill(g.status)}</td>
            <td class="actions-cell">
              ${g.status === 'Active' ? `<button class="btn btn-primary btn-sm" onclick="updateGatePass('${escapeHtml(g.id)}', 'Checked In')">Check In</button>` : ''}
              ${g.status !== 'Completed' ? `<button class="btn btn-outline btn-sm" onclick="updateGatePass('${escapeHtml(g.id)}', 'Completed')">Complete</button>` : ''}
              <button class="btn btn-danger-sm" onclick="deleteGatePass('${escapeHtml(g.id)}')">Delete</button>
            </td>
          </tr>`,
          )
          .join('')}
      </tbody>
    </table>
  `;
}

function renderListings() {
  const statusFilter = $('listingStatusFilter')?.value || 'all';
  const typeFilter = $('listingTypeFilter')?.value || 'all';
  const list = state.listings.filter((l) => {
    if (statusFilter !== 'all' && l.status !== statusFilter) return false;
    if (typeFilter !== 'all' && l.listingType !== typeFilter) return false;
    return true;
  });

  if (!list.length) {
    $('listingsTable').innerHTML = '<p class="muted">No property listings in this view.</p>';
    return;
  }

  $('listingsTable').innerHTML = list
    .map(
      (l) => `
    <div class="list-item" style="flex-direction:column;gap:8px;align-items:stretch">
      <div style="display:flex;justify-content:space-between;gap:12px;align-items:flex-start">
        <div class="owner-cell" style="align-items:flex-start">
          ${l.photoUrl ? `<img src="${escapeHtml(l.photoUrl)}" class="event-thumb" alt="${escapeHtml(l.title)}" />` : ''}
          <div>
            <div style="display:flex;flex-wrap:wrap;gap:6px;align-items:center;margin-bottom:4px">
              <span class="plot-tag">${escapeHtml(l.listingType)}</span>
              <span class="plot-tag">${escapeHtml(l.propertyType || 'Property')}</span>
              ${statusPill(l.status)}
            </div>
            <strong>${escapeHtml(l.title)}</strong> ${l.price ? `· <strong style="color:var(--paid-text)">${escapeHtml(l.price)}</strong>` : ''}
            <div class="muted">Site <strong>${escapeHtml(l.siteNo)}</strong> · ${escapeHtml(l.ownerName)} ${l.contactPhone ? `· 📞 ${escapeHtml(l.contactPhone)}` : ''}</div>
            ${l.dimensions ? `<div class="muted">${escapeHtml(l.dimensions)}</div>` : ''}
            <p class="muted" style="margin-top:4px">${escapeHtml(l.description || '')}</p>
            ${l.adminNote ? `<div class="muted" style="margin-top:3px"><em>Committee note: ${escapeHtml(l.adminNote)}</em></div>` : ''}
          </div>
        </div>
      </div>
      <div class="actions-cell">
        ${l.status === 'Pending' || l.status === 'Rejected' ? `<button class="btn btn-primary btn-sm" onclick="reviewListing('${escapeHtml(l.id)}', 'Approved')">Approve &amp; Publish</button>` : ''}
        ${l.status === 'Pending' ? `<button class="btn btn-danger-sm" onclick="reviewListing('${escapeHtml(l.id)}', 'Rejected')">Reject</button>` : ''}
        ${l.status === 'Approved' ? `<button class="btn btn-outline btn-sm" onclick="reviewListing('${escapeHtml(l.id)}', 'Closed')">Mark Rented / Sold</button>` : ''}
        ${l.status === 'Closed' ? `<button class="btn btn-outline btn-sm" onclick="reviewListing('${escapeHtml(l.id)}', 'Approved')">Re-open</button>` : ''}
        <button class="btn btn-danger-sm" onclick="deleteListing('${escapeHtml(l.id)}')">Delete</button>
      </div>
    </div>`,
    )
    .join('');
}

function renderItems() {
  const catFilter = $('itemCategoryFilter')?.value || 'all';
  const statusFilter = $('itemStatusFilter')?.value || 'all';
  const list = state.items.filter((it) => {
    if (catFilter !== 'all' && it.category !== catFilter) return false;
    if (statusFilter !== 'all' && it.status !== statusFilter) return false;
    return true;
  });

  if (!list.length) {
    $('itemsTable').innerHTML = '<p class="muted">No community items posted in this view.</p>';
    return;
  }

  $('itemsTable').innerHTML = `
    <table>
      <thead>
        <tr>
          <th>Item</th>
          <th>Category &amp; Condition</th>
          <th>Price</th>
          <th>Posted By</th>
          <th>Status</th>
          <th>Moderation</th>
        </tr>
      </thead>
      <tbody>
        ${list
          .map(
            (it) => `
          <tr>
            <td>
              <div class="owner-cell" style="align-items:flex-start">
                ${it.photoUrl ? `<img src="${escapeHtml(it.photoUrl)}" class="event-thumb" alt="${escapeHtml(it.title)}" />` : ''}
                <div>
                  <strong>${escapeHtml(it.title)}</strong>
                  <div class="muted">${escapeHtml(it.description || '')}</div>
                </div>
              </div>
            </td>
            <td><span class="plot-tag">${escapeHtml(it.category)}</span><br /><span class="muted">${escapeHtml(it.condition)}</span></td>
            <td><strong>${escapeHtml(it.price || '—')}</strong></td>
            <td><strong>Site ${escapeHtml(it.siteNo)}</strong><br /><span class="muted">${escapeHtml(it.ownerName)} ${it.contactPhone ? '· ' + escapeHtml(it.contactPhone) : ''}</span></td>
            <td>${statusPill(it.status === 'Available' ? 'Approved' : 'Closed').replace('Approved', 'Available').replace('Closed', 'Sold')}</td>
            <td class="actions-cell">
              <button class="btn btn-outline btn-sm" onclick="toggleCommunityItemStatus('${escapeHtml(it.id)}', '${it.status === 'Sold' ? 'Available' : 'Sold'}')">
                ${it.status === 'Sold' ? 'Re-open' : 'Mark Sold'}
              </button>
              <button class="btn btn-danger-sm" onclick="deleteCommunityItem('${escapeHtml(it.id)}')">Delete</button>
            </td>
          </tr>`,
          )
          .join('')}
      </tbody>
    </table>
  `;
}

function renderComplaints() {
  const filter = $('complaintStatusFilter').value;
  const list = state.complaints.filter((c) => filter === 'all' || c.status === filter);
  if (!list.length) {
    $('complaintsTable').innerHTML = '<p class="muted">No complaints in this view.</p>';
    return;
  }
  $('complaintsTable').innerHTML = `
    <table>
      <thead><tr><th>Ref</th><th>Site &amp; Resident</th><th>Category &amp; Issue</th><th>Status</th><th>Committee Remark</th><th>Action</th></tr></thead>
      <tbody>
        ${list
          .map(
            (c) => `
          <tr>
            <td><strong>${escapeHtml(c.id)}</strong></td>
            <td><strong>Site ${escapeHtml(c.siteNo)}</strong><br /><span class="muted">${escapeHtml(c.residentName)} · ${escapeHtml(c.phone)}</span></td>
            <td><strong>${escapeHtml(c.category)}: ${escapeHtml(c.subject)}</strong><br /><span class="muted">${escapeHtml(c.description)}</span></td>
            <td>${statusPill(c.status)}</td>
            <td><span class="muted">${escapeHtml(c.adminRemark || 'No reply yet')}</span></td>
            <td><button class="btn btn-primary btn-sm" onclick="openComplaintModal('${escapeHtml(c.id)}')">Update / Reply</button></td>
          </tr>`,
          )
          .join('')}
      </tbody>
    </table>
  `;
}

function renderNotices() {
  $('noticesList').innerHTML = state.notices.length
    ? state.notices
        .map(
          (n) => `
        <div class="list-item">
          <div>
            <strong>${escapeHtml(n.title)}</strong>
            <div class="muted">${escapeHtml(n.date)} ${n.location ? '· ' + escapeHtml(n.location) : ''}</div>
            <p class="muted" style="margin-top:4px">${escapeHtml(n.summary)}</p>
          </div>
          <button class="btn btn-danger-sm" onclick="deleteNotice('${escapeHtml(n.id)}')">Delete</button>
        </div>`,
        )
        .join('')
    : '<p class="muted">No notices published yet.</p>';
}

function renderMembers() {
  $('membersList').innerHTML = state.members
    .map(
      (m) => `
      <div class="list-item">
        <div class="owner-cell">
          ${avatarHtml(m.photoUrl, m.name)}
          <div>
            <strong>${escapeHtml(m.name)}</strong> <span class="muted">(${escapeHtml(m.role)})</span>
            <div class="muted">${escapeHtml(m.phone)}</div>
          </div>
        </div>
        <div class="actions-cell">
          <button class="btn btn-outline btn-sm" onclick="openEditMemberModal('${escapeHtml(m.id)}')">Edit / Photo</button>
          <button class="btn btn-danger-sm" onclick="deleteMember('${escapeHtml(m.id)}')">Remove</button>
        </div>
      </div>`,
    )
    .join('');
}

function renderContacts() {
  $('contactsList').innerHTML = state.contacts
    .map(
      (c) => `
      <div class="list-item">
        <div>
          <strong>${escapeHtml(c.title)}</strong> <span class="muted">· ${escapeHtml(c.group)}</span>
          <div class="muted">${escapeHtml(c.phone)} ${c.detail ? '— ' + escapeHtml(c.detail) : ''}</div>
        </div>
        <button class="btn btn-danger-sm" onclick="deleteContact('${escapeHtml(c.id)}')">Remove</button>
      </div>`,
    )
    .join('');
}

function renderRulesAndSettings() {
  const form = $('settingsForm');
  for (const el of form.elements) {
    if (el.name && state.settings[el.name] !== undefined) {
      el.value = state.settings[el.name];
    }
  }
  const mapUrl = state.settings.layoutMapUrl;
  $('layoutMapPreview').innerHTML = mapUrl
    ? `<img src="${escapeHtml(mapUrl)}" alt="Layout map" />`
    : '<span class="muted">No custom layout map uploaded yet (app uses default map).</span>';

  $('rulesList').innerHTML = state.rules
    .map(
      (r, idx) => `
      <div class="list-item">
        <div><strong>${idx + 1}.</strong> ${escapeHtml(r.text)}</div>
        <button class="btn btn-danger-sm" onclick="deleteRule('${escapeHtml(r.id)}')">Delete</button>
      </div>`,
    )
    .join('');
}

/* ==================== MODAL HELPERS & WHATSAPP ==================== */
function openModal(title, html) {
  $('modalTitle').textContent = title;
  $('modalBody').innerHTML = html;
  $('modalOverlay').classList.remove('hidden');
}

function closeModal() {
  $('modalOverlay').classList.add('hidden');
}

function normalizeWhatsAppPhone(raw) {
  const digits = String(raw || '').replace(/\D/g, '');
  if (!digits) return '';
  if (digits.length === 10) return `91${digits}`;
  if (digits.length === 11 && digits.startsWith('0')) return `91${digits.slice(1)}`;
  return digits;
}

function buildPaymentReminderMessage(resident) {
  const s = state.settings || {};
  const assocName = s.associationName || 'Arkavathi Layout Residents Association';
  const year = resident.year || s.maintenanceYear || new Date().getFullYear();
  const amount = Number(resident.amount || s.maintenanceAmount || 1000).toLocaleString('en-IN');

  const lines = [
    `Namaste ${resident.name || 'Resident'},`,
    '',
    `This is a gentle reminder from *${assocName}* regarding your annual maintenance payment.`,
    '',
    `• *Site / Plot No.:* ${resident.siteNo}`,
    `• *Maintenance Year:* ${year}`,
    `• *Amount Due:* ₹${amount}`,
    '• *Status:* Due',
  ];

  const paymentLines = [];
  if (s.upiId) paymentLines.push(`• *UPI ID:* ${s.upiId}`);
  if (s.bankName || s.bankAccount) {
    const bankBits = [
      s.bankName,
      s.bankAccount ? `A/c: ${s.bankAccount}` : '',
      s.ifsc ? `IFSC: ${s.ifsc}` : '',
    ].filter(Boolean);
    paymentLines.push(`• *Bank:* ${bankBits.join(' · ')}`);
  }
  if (paymentLines.length) lines.push('', 'Payment details:', ...paymentLines);

  lines.push(
    '',
    'Thank you for staying connected with the Arkavathi Connect (BDA) Residents Portal.',
    '',
    'Thank you!',
    `— ${assocName}`,
  );
  return lines.join('\n');
}

window.openWhatsAppReminderModal = function openWhatsAppReminderModal(siteNo) {
  const r = state.residents.find((x) => x.siteNo === siteNo);
  if (!r) return;
  const normalizedPhone = normalizeWhatsAppPhone(r.phone);
  const year = r.year || state.settings.maintenanceYear || new Date().getFullYear();
  const amount = Number(r.amount || state.settings.maintenanceAmount || 1000).toLocaleString('en-IN');

  openModal(
    `WhatsApp Payment Reminder · Site ${r.siteNo}`,
    `
    <div class="stack-sm">
      <div class="wa-summary">
        <strong>${escapeHtml(r.name)}</strong> · Site <strong>${escapeHtml(r.siteNo)}</strong><br />
        Due Amount: <strong>₹${escapeHtml(amount)}</strong> (${escapeHtml(year)})
      </div>
      <div class="field">
        <label for="waPhoneInput">WhatsApp Phone Number</label>
        <input id="waPhoneInput" value="${escapeHtml(normalizedPhone)}" placeholder="e.g. 919876543210" />
      </div>
      <div class="field">
        <label for="waMessageInput">Reminder Message</label>
        <textarea id="waMessageInput" rows="10">${escapeHtml(buildPaymentReminderMessage(r))}</textarea>
      </div>
      <div class="wa-actions">
        <button type="button" id="waCopyBtn" class="btn btn-outline">Copy Message</button>
        <button type="button" id="waSendBtn" class="btn btn-whatsapp">Send on WhatsApp</button>
      </div>
    </div>
  `,
  );

  $('waCopyBtn').onclick = async () => {
    try {
      await navigator.clipboard.writeText($('waMessageInput').value);
      showToast('Reminder message copied');
    } catch {
      showToast('Select and copy manually');
    }
  };
  $('waSendBtn').onclick = () => {
    const phone = normalizeWhatsAppPhone($('waPhoneInput').value);
    if (!phone) return showToast('Enter a valid WhatsApp phone number');
    window.open(`https://wa.me/${phone}?text=${encodeURIComponent($('waMessageInput').value.trim())}`, '_blank', 'noopener,noreferrer');
    showToast(`Opened WhatsApp for Site ${r.siteNo}`);
  };
};

const PLOT_OPTIONS = ['Owner Occupied', 'Vacant Plot', 'Under Construction', 'Rented'];

window.openEditResidentModal = function openEditResidentModal(siteNo) {
  const r = state.residents.find((x) => x.siteNo === siteNo);
  if (!r) return;
  let pendingPhotoUrl = r.photoUrl || '';

  openModal(
    `Edit Resident · Site ${r.siteNo}`,
    `
    <form id="editResidentForm" class="stack-sm">
      <div class="photo-picker-row">
        <div id="editResPhotoPreview" class="avatar-preview">${
          r.photoUrl ? `<img src="${escapeHtml(r.photoUrl)}" alt="${escapeHtml(r.name)}" />` : escapeHtml((r.name || '?')[0].toUpperCase())
        }</div>
        <div class="field" style="flex:1">
          <label>Profile Photo</label>
          <input id="editResPhotoInput" type="file" accept="image/*" />
        </div>
      </div>
      <div class="field"><label>Owner Name</label><input name="name" value="${escapeHtml(r.name)}" required /></div>
      <div class="row-2">
        <div class="field"><label>Phone</label><input name="phone" value="${escapeHtml(r.phone)}" /></div>
        <div class="field"><label>Alternate / WhatsApp</label><input name="alternatePhone" value="${escapeHtml(r.alternatePhone || '')}" /></div>
      </div>
      <div class="row-2">
        <div class="field"><label>Email</label><input name="email" type="email" value="${escapeHtml(r.email || '')}" /></div>
        <div class="field">
          <label>Plot Status</label>
          <select name="plotStatus">
            ${PLOT_OPTIONS.map((o) => `<option ${r.plotStatus === o ? 'selected' : ''}>${o}</option>`).join('')}
          </select>
        </div>
      </div>
      <div class="row-2">
        <div class="field"><label>Plot Dimension</label><input name="plotDimension" value="${escapeHtml(r.plotDimension || '')}" placeholder="e.g. 30x40" /></div>
        <div class="field"><label>Family Members</label><input name="familyMembers" value="${escapeHtml(r.familyMembers || '')}" placeholder="e.g. 4" /></div>
      </div>
      <div class="row-2">
        <div class="field"><label>Current Address</label><input name="currentAddress" value="${escapeHtml(r.currentAddress || '')}" /></div>
        <div class="field"><label>Vehicle No.</label><input name="vehicleNo" value="${escapeHtml(r.vehicleNo || '')}" /></div>
      </div>
      <div class="row-2">
        <div class="field">
          <label>Maintenance Status</label>
          <select name="isPaid">
            <option value="true" ${r.isPaid ? 'selected' : ''}>Paid</option>
            <option value="false" ${!r.isPaid ? 'selected' : ''}>Due</option>
          </select>
        </div>
        <div class="field"><label>Amount (₹)</label><input name="amount" type="number" value="${r.amount}" /></div>
      </div>
      <div class="field"><label>Paid Date</label><input name="paidOn" value="${escapeHtml(r.paidOn)}" /></div>
      <div class="field"><label>Reset Password (optional)</label><input name="newPassword" type="password" placeholder="Leave blank to keep existing" /></div>
      <button type="submit" class="btn btn-primary">Save Changes</button>
    </form>
  `,
  );

  $('editResPhotoInput').onchange = async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      pendingPhotoUrl = await uploadAdminAsset(file, `resident-${r.siteNo}`);
      $('editResPhotoPreview').innerHTML = `<img src="${escapeHtml(pendingPhotoUrl)}" alt="preview" />`;
      showToast('Photo uploaded');
    } catch (err) {
      showToast(err.message);
    }
  };

  $('editResidentForm').onsubmit = async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api(`/api/admin/residents/${encodeURIComponent(r.siteNo)}`, {
      method: 'PATCH',
      body: JSON.stringify({
        name: fd.get('name'),
        phone: fd.get('phone'),
        alternatePhone: fd.get('alternatePhone'),
        email: fd.get('email'),
        plotStatus: fd.get('plotStatus'),
        plotDimension: fd.get('plotDimension'),
        familyMembers: fd.get('familyMembers'),
        currentAddress: fd.get('currentAddress'),
        vehicleNo: fd.get('vehicleNo'),
        photoUrl: pendingPhotoUrl,
        isPaid: fd.get('isPaid') === 'true',
        amount: Number(fd.get('amount')),
        paidOn: fd.get('paidOn'),
        newPassword: fd.get('newPassword') || undefined,
      }),
    });
    closeModal();
    showToast(`Updated Site ${r.siteNo}`);
    loadAllData();
  };
};

function openAddResidentModal() {
  let pendingPhotoUrl = '';
  openModal(
    'Add New Resident / Site',
    `
    <form id="addResidentForm" class="stack-sm">
      <div class="photo-picker-row">
        <div id="addResPhotoPreview" class="avatar-preview">👤</div>
        <div class="field" style="flex:1">
          <label>Profile Photo (optional)</label>
          <input id="addResPhotoInput" type="file" accept="image/*" />
        </div>
      </div>
      <div class="row-2">
        <div class="field"><label>Site / Plot No.</label><input name="siteNo" required placeholder="e.g. B-45" /></div>
        <div class="field"><label>Payment Status</label>
          <select name="isPaid"><option value="false">Due</option><option value="true">Paid</option></select>
        </div>
      </div>
      <div class="row-2">
        <div class="field"><label>Owner Name</label><input name="name" required placeholder="Full name" /></div>
        <div class="field"><label>Plot Status</label>
          <select name="plotStatus">${PLOT_OPTIONS.map((o) => `<option>${o}</option>`).join('')}</select>
        </div>
      </div>
      <div class="field"><label>Phone</label><input name="phone" placeholder="+91 98765 00000" /></div>
      <div class="field"><label>Initial Password</label><input name="password" value="123456" /></div>
      <button type="submit" class="btn btn-primary">Add Resident</button>
    </form>
  `,
  );

  $('addResPhotoInput').onchange = async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      pendingPhotoUrl = await uploadAdminAsset(file, 'resident');
      $('addResPhotoPreview').innerHTML = `<img src="${escapeHtml(pendingPhotoUrl)}" alt="preview" />`;
      showToast('Photo uploaded');
    } catch (err) {
      showToast(err.message);
    }
  };

  $('addResidentForm').onsubmit = async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    try {
      await api('/api/admin/residents', {
        method: 'POST',
        body: JSON.stringify({
          siteNo: fd.get('siteNo'),
          name: fd.get('name'),
          phone: fd.get('phone'),
          plotStatus: fd.get('plotStatus'),
          password: fd.get('password'),
          photoUrl: pendingPhotoUrl,
          isPaid: fd.get('isPaid') === 'true',
        }),
      });
      closeModal();
      showToast('Resident added');
      loadAllData();
    } catch (err) {
      showToast(err.message);
    }
  };
}

window.openEditMemberModal = function openEditMemberModal(id) {
  const m = state.members.find((x) => x.id === id);
  if (!m) return;
  let pendingPhotoUrl = m.photoUrl || '';

  openModal(
    `Edit Committee Member · ${m.name}`,
    `
    <form id="editMemberForm" class="stack-sm">
      <div class="photo-picker-row">
        <div id="editMemPhotoPreview" class="avatar-preview">${
          m.photoUrl ? `<img src="${escapeHtml(m.photoUrl)}" alt="${escapeHtml(m.name)}" />` : escapeHtml((m.name || '?')[0].toUpperCase())
        }</div>
        <div class="field" style="flex:1">
          <label>Profile Photo</label>
          <input id="editMemPhotoInput" type="file" accept="image/*" />
        </div>
      </div>
      <div class="field"><label>Role</label><input name="role" value="${escapeHtml(m.role)}" required /></div>
      <div class="field"><label>Full Name</label><input name="name" value="${escapeHtml(m.name)}" required /></div>
      <div class="field"><label>Phone</label><input name="phone" value="${escapeHtml(m.phone)}" required /></div>
      <div class="field"><label>Description</label><textarea name="description" rows="3">${escapeHtml(m.description || '')}</textarea></div>
      <button type="submit" class="btn btn-primary">Save Member</button>
    </form>
  `,
  );

  $('editMemPhotoInput').onchange = async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      pendingPhotoUrl = await uploadAdminAsset(file, 'member');
      $('editMemPhotoPreview').innerHTML = `<img src="${escapeHtml(pendingPhotoUrl)}" alt="preview" />`;
      showToast('Photo uploaded');
    } catch (err) {
      showToast(err.message);
    }
  };

  $('editMemberForm').onsubmit = async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api(`/api/admin/members/${encodeURIComponent(m.id)}`, {
      method: 'PATCH',
      body: JSON.stringify({
        role: fd.get('role'),
        name: fd.get('name'),
        phone: fd.get('phone'),
        description: fd.get('description'),
        photoUrl: pendingPhotoUrl,
      }),
    });
    closeModal();
    showToast('Committee member updated');
    loadAllData();
  };
};

window.openComplaintModal = function openComplaintModal(id) {
  const c = state.complaints.find((x) => x.id === id);
  if (!c) return;
  openModal(
    `Complaint ${c.id} · Site ${c.siteNo}`,
    `
    <div style="margin-bottom:14px">
      <strong>${escapeHtml(c.category)} — ${escapeHtml(c.subject)}</strong>
      <p class="muted" style="margin-top:6px">${escapeHtml(c.description)}</p>
      <p class="muted" style="margin-top:6px">Resident: ${escapeHtml(c.residentName)} (${escapeHtml(c.phone)})</p>
      ${c.photoUrl ? `<a href="${escapeHtml(c.photoUrl)}" target="_blank"><img class="complaint-thumb" src="${escapeHtml(c.photoUrl)}" alt="Complaint photo" /></a>` : ''}
    </div>
    <form id="updateComplaintForm" class="stack-sm">
      <div class="field">
        <label>Status</label>
        <select name="status">
          <option ${c.status === 'Submitted' ? 'selected' : ''}>Submitted</option>
          <option ${c.status === 'In Progress' ? 'selected' : ''}>In Progress</option>
          <option ${c.status === 'Resolved' ? 'selected' : ''}>Resolved</option>
        </select>
      </div>
      <div class="field">
        <label>Committee Reply (visible in resident app)</label>
        <textarea name="adminRemark" rows="3" placeholder="e.g. Technician assigned for tomorrow 10 AM">${escapeHtml(c.adminRemark || '')}</textarea>
      </div>
      <button type="submit" class="btn btn-primary">Save Update</button>
    </form>
  `,
  );

  $('updateComplaintForm').onsubmit = async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api(`/api/admin/complaints/${encodeURIComponent(c.id)}`, {
      method: 'PATCH',
      body: JSON.stringify({ status: fd.get('status'), adminRemark: fd.get('adminRemark') }),
    });
    closeModal();
    showToast(`Updated complaint ${c.id}`);
    loadAllData();
  };
};

/* ==================== ACTIONS ==================== */
window.toggleResidentPaid = async function toggleResidentPaid(siteNo, isPaid) {
  await api(`/api/admin/residents/${encodeURIComponent(siteNo)}`, { method: 'PATCH', body: JSON.stringify({ isPaid }) });
  showToast(`Site ${siteNo} marked ${isPaid ? 'Paid' : 'Due'}`);
  loadAllData();
};

window.deleteResident = async function deleteResident(siteNo) {
  if (!confirm(`Delete Site ${siteNo}?`)) return;
  await api(`/api/admin/residents/${encodeURIComponent(siteNo)}`, { method: 'DELETE' });
  showToast(`Deleted Site ${siteNo}`);
  loadAllData();
};

window.reviewPayment = async function reviewPayment(id, status) {
  const adminNote = status === 'Rejected' ? prompt('Reason for rejection (shown to resident):') || 'Payment could not be verified' : 'Verified by Treasurer';
  await api(`/api/admin/payments/${encodeURIComponent(id)}`, { method: 'PATCH', body: JSON.stringify({ status, adminNote }) });
  showToast(status === 'Approved' ? 'Payment approved & PDF receipt issued!' : 'Payment rejected');
  loadAllData();
};

window.deleteLedger = async function deleteLedger(id) {
  await api(`/api/admin/ledger/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Ledger entry deleted');
  loadAllData();
};

window.deleteDocument = async function deleteDocument(id) {
  await api(`/api/admin/documents/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Document deleted');
  loadAllData();
};

window.togglePollStatus = async function togglePollStatus(id, status) {
  const payload = { status };
  if (status === 'Closed') {
    const existing = state.polls.find((p) => p.id === id);
    const decision = window.prompt(
      'Enter Committee Final Decision (optional — displayed to all residents on this closed poll):',
      existing?.outcomeSummary || '',
    );
    if (decision === null) return;
    payload.outcomeSummary = decision.trim();
  }
  await api(`/api/admin/polls/${encodeURIComponent(id)}`, { method: 'PATCH', body: JSON.stringify(payload) });
  showToast(`Poll ${status}`);
  loadAllData();
};

window.deletePoll = async function deletePoll(id) {
  await api(`/api/admin/polls/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Poll deleted');
  loadAllData();
};

window.deleteEvent = async function deleteEvent(id) {
  await api(`/api/admin/events/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Event deleted');
  loadAllData();
};

window.updateGatePass = async function updateGatePass(id, status) {
  await api(`/api/admin/gate-passes/${encodeURIComponent(id)}`, { method: 'PATCH', body: JSON.stringify({ status }) });
  showToast(`Gate pass marked ${status}`);
  loadAllData();
};

window.deleteGatePass = async function deleteGatePass(id) {
  await api(`/api/admin/gate-passes/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Gate pass removed');
  loadAllData();
};

window.reviewListing = async function reviewListing(id, status) {
  let adminNote = '';
  if (status === 'Rejected') {
    const reason = window.prompt('Reason for rejecting this listing (shown to owner):', 'Please verify site details and contact phone.');
    if (reason === null) return;
    adminNote = reason.trim();
  } else if (status === 'Approved') {
    adminNote = 'Verified by Association Committee';
  }
  await api(`/api/admin/listings/${encodeURIComponent(id)}`, {
    method: 'PATCH',
    body: JSON.stringify({ status, adminNote }),
  });
  showToast(status === 'Approved' ? 'Listing approved & published to app!' : `Listing marked ${status}`);
  loadAllData();
};

window.deleteListing = async function deleteListing(id) {
  if (!window.confirm('Delete this property listing?')) return;
  await api(`/api/admin/listings/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Listing removed');
  loadAllData();
};

window.toggleCommunityItemStatus = async function toggleCommunityItemStatus(id, status) {
  await api(`/api/admin/items/${encodeURIComponent(id)}`, {
    method: 'PATCH',
    body: JSON.stringify({ status }),
  });
  showToast(`Item marked ${status}`);
  loadAllData();
};

window.deleteCommunityItem = async function deleteCommunityItem(id) {
  if (!window.confirm('Remove this community item from the app?')) return;
  await api(`/api/admin/items/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Item removed from Buy & Sell');
  loadAllData();
};

window.deleteNotice = async function deleteNotice(id) {
  await api(`/api/admin/notices/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Notice deleted');
  loadAllData();
};

window.deleteMember = async function deleteMember(id) {
  await api(`/api/admin/members/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Member removed');
  loadAllData();
};

window.deleteContact = async function deleteContact(id) {
  await api(`/api/admin/contacts/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Number removed');
  loadAllData();
};

window.deleteRule = async function deleteRule(id) {
  await api(`/api/admin/rules/${encodeURIComponent(id)}`, { method: 'DELETE' });
  showToast('Rule removed');
  loadAllData();
};

/* ==================== EVENT LISTENERS ==================== */
document.addEventListener('DOMContentLoaded', () => {
  $('adminLoginForm').addEventListener('submit', handleLogin);
  $('logoutBtn').addEventListener('click', logout);
  $('refreshBtn').addEventListener('click', () => {
    loadAllData();
    showToast('Refreshed from database');
  });
  $('modalCloseBtn').addEventListener('click', closeModal);
  $('modalOverlay').addEventListener('click', (e) => {
    if (e.target === $('modalOverlay')) closeModal();
  });

  document.querySelectorAll('.nav-item').forEach((btn) => {
    btn.addEventListener('click', () => switchSection(btn.dataset.section));
  });

  $('registrationSearch')?.addEventListener('input', renderRegistrations);
  $('registrationStatusFilter')?.addEventListener('change', renderRegistrations);
  $('residentSearch').addEventListener('input', renderResidents);
  $('residentStatusFilter').addEventListener('change', renderResidents);
  $('residentPlotFilter').addEventListener('change', renderResidents);
  $('complaintStatusFilter').addEventListener('change', renderComplaints);
  $('listingStatusFilter').addEventListener('change', renderListings);
  $('listingTypeFilter').addEventListener('change', renderListings);
  $('itemCategoryFilter').addEventListener('change', renderItems);
  $('itemStatusFilter').addEventListener('change', renderItems);
  $('addResidentBtn').addEventListener('click', openAddResidentModal);

  $('downloadExcelBtn').addEventListener('click', async () => {
    const res = await fetch('/api/admin/export-excel', {
      headers: { Authorization: `Bearer ${getToken()}` },
    });
    if (!res.ok) return showToast('Could not download Excel');
    const blob = await res.blob();
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'arkavathi-block7-data.xlsx';
    a.click();
    URL.revokeObjectURL(url);
  });

  let pendingLedgerReceipt = '';
  $('ledgerReceiptInput').addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      pendingLedgerReceipt = await uploadAdminAsset(file, 'ledger-bill');
      showToast('Bill photo uploaded');
    } catch (err) {
      showToast(err.message);
    }
  });

  $('ledgerForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/ledger', {
      method: 'POST',
      body: JSON.stringify({ ...Object.fromEntries(fd.entries()), receiptUrl: pendingLedgerReceipt }),
    });
    e.target.reset();
    pendingLedgerReceipt = '';
    showToast('Ledger entry recorded');
    loadAllData();
  });

  let pendingDocUrl = '';
  $('docFileInput').addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      pendingDocUrl = await uploadAdminAsset(file, 'doc', true);
      showToast('Document uploaded');
    } catch (err) {
      showToast(err.message);
    }
  });

  $('documentForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/documents', {
      method: 'POST',
      body: JSON.stringify({ ...Object.fromEntries(fd.entries()), fileUrl: pendingDocUrl }),
    });
    e.target.reset();
    pendingDocUrl = '';
    showToast('Document saved to vault');
    loadAllData();
  });

  $('pollForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    const body = Object.fromEntries(fd.entries());
    body.hideResultsUntilVoted = e.target.querySelector('input[name="hideResultsUntilVoted"]').checked;
    await api('/api/admin/polls', {
      method: 'POST',
      body: JSON.stringify(body),
    });
    e.target.reset();
    showToast('Community poll launched');
    loadAllData();
  });

  let pendingEventPhoto = '';
  $('eventPhotoInput').addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      pendingEventPhoto = await uploadAdminAsset(file, 'event');
      showToast('Event photo uploaded');
    } catch (err) {
      showToast(err.message);
    }
  });

  $('eventForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/events', {
      method: 'POST',
      body: JSON.stringify({ ...Object.fromEntries(fd.entries()), photoUrl: pendingEventPhoto }),
    });
    e.target.reset();
    pendingEventPhoto = '';
    showToast('Event published');
    loadAllData();
  });

  let pendingAdminListingPhoto = '';
  $('adminListingPhotoInput').addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      pendingAdminListingPhoto = await uploadAdminAsset(file, 'listing');
      showToast('Property photo uploaded');
    } catch (err) {
      showToast(err.message);
    }
  });

  $('adminListingForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/listings', {
      method: 'POST',
      body: JSON.stringify({ ...Object.fromEntries(fd.entries()), photoUrl: pendingAdminListingPhoto }),
    });
    e.target.reset();
    pendingAdminListingPhoto = '';
    showToast('Verified listing published live');
    loadAllData();
  });

  $('noticeForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/notices', {
      method: 'POST',
      body: JSON.stringify(Object.fromEntries(fd.entries())),
    });
    e.target.reset();
    showToast('Notice published');
    loadAllData();
  });

  let pendingNewMemberPhoto = '';
  $('memberPhotoInput').addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      pendingNewMemberPhoto = await uploadAdminAsset(file, 'member');
      $('memberPhotoPreview').innerHTML = `<img src="${escapeHtml(pendingNewMemberPhoto)}" alt="preview" />`;
      showToast('Photo uploaded');
    } catch (err) {
      showToast(err.message);
    }
  });

  $('memberForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/members', {
      method: 'POST',
      body: JSON.stringify({ ...Object.fromEntries(fd.entries()), photoUrl: pendingNewMemberPhoto }),
    });
    e.target.reset();
    pendingNewMemberPhoto = '';
    $('memberPhotoPreview').textContent = '👤';
    showToast('Committee member added');
    loadAllData();
  });

  $('layoutMapInput').addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      const url = await uploadAdminAsset(file, 'layout-map');
      await api('/api/admin/settings', { method: 'PUT', body: JSON.stringify({ settings: { layoutMapUrl: url } }) });
      showToast('Layout map updated');
      loadAllData();
    } catch (err) {
      showToast(err.message);
    }
  });

  $('contactForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/contacts', { method: 'POST', body: JSON.stringify(Object.fromEntries(fd.entries())) });
    e.target.reset();
    showToast('Helpful number added');
    loadAllData();
  });

  $('ruleForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/rules', { method: 'POST', body: JSON.stringify({ text: fd.get('text') }) });
    e.target.reset();
    showToast('Rule added');
    loadAllData();
  });

  $('settingsForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    await api('/api/admin/settings', { method: 'PUT', body: JSON.stringify({ settings: Object.fromEntries(fd.entries()) }) });
    showToast('Settings saved');
    loadAllData();
  });

  const notifAudienceSelect = $('notifAudienceSelect');
  if (notifAudienceSelect) {
    notifAudienceSelect.addEventListener('change', () => {
      const siteField = $('notifSiteField');
      if (siteField) {
        siteField.classList.toggle('hidden', notifAudienceSelect.value !== 'SITE');
      }
    });
  }

  const notificationForm = $('notificationForm');
  if (notificationForm) {
    notificationForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      const fd = new FormData(e.target);
      const audience = fd.get('audience') || 'ALL';
      const siteNo = (fd.get('siteNo') || '').toString().trim();
      if (audience === 'SITE' && !siteNo) {
        showToast('Enter a site number when targeting a specific site');
        return;
      }
      try {
        await api('/api/admin/notifications/send', {
          method: 'POST',
          body: JSON.stringify({
            audience,
            siteNo,
            priority: fd.get('priority') || 'normal',
            title: fd.get('title'),
            body: fd.get('body'),
            category: 'broadcast',
            route: 'notices',
          }),
        });
        e.target.reset();
        const siteField = $('notifSiteField');
        if (siteField) siteField.classList.add('hidden');
        showToast('Notification sent to residents');
        loadAllData();
      } catch (err) {
        showToast(err.message);
      }
    });
  }

  const savedAdmin = localStorage.getItem(ADMIN_KEY);
  if (getToken() && savedAdmin) {
    try {
      enterDashboard(JSON.parse(savedAdmin));
    } catch {
      logout();
    }
  }
});

function renderTenants() {
  const host = $('tenantsTable');
  if (!host) return;
  const rows = state.tenants || [];
  if (!rows.length) {
    host.innerHTML = '<p class="muted">No rental tenants registered yet.</p>';
    return;
  }
  host.innerHTML = `
    <table class="data-table">
      <thead>
        <tr>
          <th>Tenant</th>
          <th>Site &amp; Floor</th>
          <th>Plot Owner</th>
          <th>Mobile</th>
          <th>Status</th>
          <th>Valid Till</th>
          <th>Actions</th>
        </tr>
      </thead>
      <tbody>
        ${rows.map((t) => `
          <tr>
            <td><strong>${escapeHtml(t.name)}</strong><br><small class="muted">${escapeHtml(t.vehicleNo || '—')}</small></td>
            <td><strong>${escapeHtml(t.siteNo)}</strong><br><small class="muted">${escapeHtml(t.floorUnit || '—')}</small></td>
            <td>${escapeHtml(t.ownerName || '—')}</td>
            <td>${escapeHtml(t.phone)}</td>
            <td>${statusPill(t.approvalStatus)}<br><small class="muted">${t.approvedBy ? 'By ' + escapeHtml(t.approvedBy) : ''}</small></td>
            <td>${escapeHtml(t.validUntil || '—')}</td>
            <td style="white-space:nowrap">
              ${t.approvalStatus !== 'Approved' ? `<button class="btn btn-primary btn-sm" onclick="adminTenantAction('${escapeHtml(t.id)}','approve')">Approve</button>` : ''}
              ${t.approvalStatus === 'Approved' ? `<button class="btn btn-outline btn-sm" onclick="adminTenantAction('${escapeHtml(t.id)}','renew')">Renew +11m</button>` : ''}
              ${t.approvalStatus !== 'Vacated' ? `<button class="btn btn-outline btn-sm" onclick="adminTenantAction('${escapeHtml(t.id)}','vacated')">Mark Vacated</button>` : ''}
              <button class="btn btn-danger-ghost btn-sm" onclick="adminDeleteTenant('${escapeHtml(t.id)}')">Delete</button>
            </td>
          </tr>
        `).join('')}
      </tbody>
    </table>
  `;
}

window.adminTenantAction = async function (id, action) {
  try {
    const body = action === 'renew'
      ? { renew: true }
      : action === 'approve'
        ? { approvalStatus: 'Approved' }
        : { approvalStatus: 'Vacated' };
    await api(`/api/admin/tenants/${encodeURIComponent(id)}`, {
      method: 'PATCH',
      body: JSON.stringify(body),
    });
    showToast(action === 'renew' ? 'Tenant lease renewed (+11 months)' : action === 'approve' ? 'Tenant approved' : 'Tenant marked Vacated');
    loadAllData();
  } catch (err) {
    showToast(err.message);
  }
};

window.adminDeleteTenant = async function (id) {
  if (!confirm('Delete this rental tenant record permanently?')) return;
  try {
    await api(`/api/admin/tenants/${encodeURIComponent(id)}`, { method: 'DELETE' });
    showToast('Tenant deleted');
    loadAllData();
  } catch (err) {
    showToast(err.message);
  }
};

function renderLocalHelp() {
  const reqHost = $('helpRequestsTable');
  if (reqHost) {
    const reqs = state.helpRequests || [];
    if (!reqs.length) {
      reqHost.innerHTML = '<p class="muted">No help or hiring requirements posted yet.</p>';
    } else {
      reqHost.innerHTML = `
        <table class="data-table">
          <thead>
            <tr>
              <th>Requirement</th>
              <th>Category &amp; Type</th>
              <th>Posted By</th>
              <th>Age / 15-Day Status</th>
              <th>Status</th>
              <th>Action</th>
            </tr>
          </thead>
          <tbody>
            ${reqs.map((r) => `
              <tr>
                <td><strong>${escapeHtml(r.title)}</strong><br><small class="muted">${escapeHtml(r.budget || r.urgency)} · ${(r.recommendations || []).length} neighbor rec(s)</small></td>
                <td>${escapeHtml(r.category)}<br><small class="muted">${escapeHtml(r.jobType)}</small></td>
                <td>Site ${escapeHtml(r.siteNo)} · ${escapeHtml(r.postedByName)}<br><small class="muted">${escapeHtml(r.contactPhone)}</small></td>
                <td>${r.isExpired15Days ? `<span class="status-badge status-due">Expired (${r.ageDays}d old)</span>` : `<span class="status-badge status-paid">${r.ageDays}d old · ${r.daysRemaining}d left</span>`}</td>
                <td>${statusPill(r.status)}</td>
                <td><button class="btn btn-danger-ghost btn-sm" onclick="adminDeleteHelpRequest('${escapeHtml(r.id)}')">Delete</button></td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      `;
    }
  }

  const helperHost = $('localHelpersTable');
  if (helperHost) {
    const helpers = state.localHelpers || [];
    if (!helpers.length) {
      helperHost.innerHTML = '<p class="muted">No trusted helpers added yet.</p>';
    } else {
      helperHost.innerHTML = `
        <table class="data-table">
          <thead>
            <tr>
              <th>Helper</th>
              <th>Category</th>
              <th>Phone</th>
              <th>Availability</th>
              <th>Vouches</th>
              <th>Action</th>
            </tr>
          </thead>
          <tbody>
            ${helpers.map((h) => `
              <tr>
                <td><strong>${escapeHtml(h.name)}</strong><br><small class="muted">${escapeHtml(h.experience || h.area)}</small></td>
                <td>${escapeHtml(h.category)}</td>
                <td>${escapeHtml(h.phone)}</td>
                <td>${statusPill(h.availability)}</td>
                <td><strong>${h.vouchCount}</strong> neighbor(s)</td>
                <td><button class="btn btn-danger-ghost btn-sm" onclick="adminDeleteLocalHelper('${escapeHtml(h.id)}')">Delete</button></td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      `;
    }
  }
}

window.adminCleanupExpiredHelp = async function () {
  if (!confirm('Delete all Need Help / Hiring requirements that are 15+ days old?')) return;
  try {
    const res = await api('/api/admin/help-requests/cleanup-expired', { method: 'POST' });
    showToast(`Cleaned up ${res.deletedCount || 0} expired post(s)`);
    loadAllData();
  } catch (err) {
    showToast(err.message);
  }
};

window.adminDeleteHelpRequest = async function (id) {
  if (!confirm('Delete this help requirement?')) return;
  try {
    await api(`/api/admin/help-requests/${encodeURIComponent(id)}`, { method: 'DELETE' });
    showToast('Requirement deleted');
    loadAllData();
  } catch (err) {
    showToast(err.message);
  }
};

window.adminDeleteLocalHelper = async function (id) {
  if (!confirm('Remove this helper from the Trusted Helpers directory?')) return;
  try {
    await api(`/api/admin/local-helpers/${encodeURIComponent(id)}`, { method: 'DELETE' });
    showToast('Helper removed');
    loadAllData();
  } catch (err) {
    showToast(err.message);
  }
};

function renderNotifications() {
  const badge = $('fcmStatusBadge');
  const note = $('fcmDevicesNote');
  if (badge) {
    badge.className = `status-badge ${state.pushEnabled ? 'status-paid' : 'status-progress'}`;
    badge.textContent = state.pushEnabled
      ? `FCM Push Active · ${state.registeredDevicesCount || 0} device(s)`
      : `In-App Mode · ${state.registeredDevicesCount || 0} device(s)`;
  }
  if (note) {
    note.textContent = state.pushEnabled
      ? 'Firebase Cloud Messaging is connected. Alerts push to Android lock screens AND appear in the in-app Bell Notification Center.'
      : 'In-app Notification Center is live. Drop firebase-service-account.json into the backend folder to activate Android lock-screen FCM push.';
  }

  const host = $('notificationsTable');
  if (!host) return;
  const rows = state.notifications || [];
  if (!rows.length) {
    host.innerHTML = '<p class="muted">No notifications sent yet.</p>';
    return;
  }
  host.innerHTML = `
    <table class="data-table">
      <thead>
        <tr>
          <th>Alert</th>
          <th>Audience</th>
          <th>Category</th>
          <th>Sent</th>
          <th>Action</th>
        </tr>
      </thead>
      <tbody>
        ${rows.map((n) => `
          <tr>
            <td>
              <strong>${escapeHtml(n.title)}</strong>
              ${n.priority === 'high' ? ' <span class="status-badge status-due">Urgent</span>' : ''}
              <br><small class="muted">${escapeHtml(n.body)}</small>
            </td>
            <td><code>${escapeHtml(n.audience)}</code></td>
            <td>${escapeHtml(n.category)}</td>
            <td><small class="muted">${escapeHtml((n.createdAt || '').slice(0, 16).replace('T', ' '))}</small></td>
            <td><button class="btn btn-danger-ghost btn-sm" onclick="adminDeleteNotification('${escapeHtml(n.id)}')">Delete</button></td>
          </tr>
        `).join('')}
      </tbody>
    </table>
  `;
}

window.adminDeleteNotification = async function (id) {
  if (!confirm('Delete this notification?')) return;
  try {
    await api(`/api/admin/notifications/${encodeURIComponent(id)}`, { method: 'DELETE' });
    showToast('Notification deleted');
    loadAllData();
  } catch (err) {
    showToast(err.message);
  }
};

window.openProtectedFile = async function (url) {
  try {
    if (!url) return;
    if (!url.startsWith('/api/')) {
      window.open(url, '_blank', 'noopener,noreferrer');
      return;
    }
    const res = await fetch(url, {
      headers: { Authorization: `Bearer ${getToken()}` },
    });
    if (!res.ok) {
      let msg = `Failed to open file (${res.status})`;
      try {
        const data = await res.json();
        if (data.error) msg = data.error;
      } catch {}
      showToast(msg);
      return;
    }
    const blob = await res.blob();
    const blobUrl = URL.createObjectURL(blob);
    window.open(blobUrl, '_blank', 'noopener,noreferrer');
    setTimeout(() => URL.revokeObjectURL(blobUrl), 60000);
  } catch (err) {
    showToast(err.message || 'Could not open file');
  }
};
