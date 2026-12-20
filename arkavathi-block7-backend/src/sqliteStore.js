const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');
const { buildSeedData } = require('./seedData');
const { buildXlsxBuffer } = require('./xlsxWriter');

const DATA_DIR = path.join(__dirname, '..', 'data');
const DB_PATH = path.join(DATA_DIR, 'arkavathi7.db');

let db = null;

function getDb() {
  if (!db) {
    fs.mkdirSync(DATA_DIR, { recursive: true });
    db = new DatabaseSync(DB_PATH);
    db.exec('PRAGMA journal_mode = WAL;');
    db.exec('PRAGMA foreign_keys = ON;');
    createSchema(db);
    migrateResidentsColumns(db);
    migrateMediaColumns(db);
    migratePollsColumns(db);
  }
  return db;
}

function migratePollsColumns(conn) {
  const pollCols = new Set(conn.prepare('PRAGMA table_info(polls)').all().map((c) => c.name));
  const pollAdditions = [
    ['category', "TEXT DEFAULT 'Community'"],
    ['quorumTarget', 'INTEGER DEFAULT 10'],
    ['hideResultsUntilVoted', 'INTEGER DEFAULT 1'],
    ['outcomeSummary', "TEXT DEFAULT ''"],
  ];
  for (const [colName, colDef] of pollAdditions) {
    if (!pollCols.has(colName)) {
      conn.exec(`ALTER TABLE polls ADD COLUMN ${colName} ${colDef};`);
    }
  }

  const voteCols = new Set(conn.prepare('PRAGMA table_info(poll_votes)').all().map((c) => c.name));
  const voteAdditions = [
    ['comment', "TEXT DEFAULT ''"],
    ['upvotesJson', "TEXT DEFAULT '[]'"],
  ];
  for (const [colName, colDef] of voteAdditions) {
    if (!voteCols.has(colName)) {
      conn.exec(`ALTER TABLE poll_votes ADD COLUMN ${colName} ${colDef};`);
    }
  }

  // Backfill interactive metadata & demo neighbor comments on existing seeded polls if untouched
  const seed = buildSeedData();
  for (const p of seed.polls) {
    const existing = conn.prepare('SELECT id, category, outcomeSummary FROM polls WHERE id = ?').get(p.id);
    if (!existing) {
      conn
        .prepare(
          `INSERT OR IGNORE INTO polls
            (id, question, description, category, quorumTarget, hideResultsUntilVoted, outcomeSummary, optionsJson, status, closesOn, createdAt)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        )
        .run(
          p.id, p.question, p.description, p.category || 'Community', p.quorumTarget || 10,
          p.hideResultsUntilVoted ?? 1, p.outcomeSummary || '', JSON.stringify(p.options),
          p.status, p.closesOn, p.createdAt,
        );
    } else if (!existing.category || existing.category === 'Community') {
      conn
        .prepare(
          `UPDATE polls
             SET category = ?, quorumTarget = ?, hideResultsUntilVoted = ?,
                 outcomeSummary = CASE WHEN outcomeSummary = '' THEN ? ELSE outcomeSummary END
           WHERE id = ?`,
        )
        .run(p.category || 'Community', p.quorumTarget || 10, p.hideResultsUntilVoted ?? 1, p.outcomeSummary || '', p.id);
    }
  }
  for (const v of seed.pollVotes) {
    const existingVote = conn
      .prepare('SELECT comment, upvotesJson FROM poll_votes WHERE pollId = ? AND UPPER(siteNo) = ?')
      .get(v.pollId, v.siteNo.toUpperCase());
    if (!existingVote) {
      conn
        .prepare(
          'INSERT OR IGNORE INTO poll_votes (pollId, siteNo, optionIndex, comment, upvotesJson, votedAt) VALUES (?, ?, ?, ?, ?, ?)',
        )
        .run(v.pollId, v.siteNo, v.optionIndex, v.comment || '', v.upvotesJson || '[]', v.votedAt);
    } else if (!existingVote.comment && v.comment) {
      conn
        .prepare('UPDATE poll_votes SET comment = ?, upvotesJson = ? WHERE pollId = ? AND UPPER(siteNo) = ?')
        .run(v.comment, v.upvotesJson || '[]', v.pollId, v.siteNo.toUpperCase());
    }
  }
}

function migrateMediaColumns(conn) {
  for (const table of ['property_listings', 'community_items']) {
    const cols = new Set(conn.prepare(`PRAGMA table_info(${table})`).all().map((c) => c.name));
    if (!cols.has('photosJson')) {
      conn.exec(`ALTER TABLE ${table} ADD COLUMN photosJson TEXT DEFAULT '[]';`);
    }
  }
}

function migrateResidentsColumns(conn) {
  const cols = new Set(conn.prepare('PRAGMA table_info(residents)').all().map((c) => c.name));
  const additions = [
    ['approvalStatus', "TEXT DEFAULT 'Approved'"],
    ['email', "TEXT DEFAULT ''"],
    ['alternatePhone', "TEXT DEFAULT ''"],
    ['plotDimension', "TEXT DEFAULT ''"],
    ['currentAddress', "TEXT DEFAULT ''"],
    ['vehicleNo', "TEXT DEFAULT ''"],
    ['familyMembers', "TEXT DEFAULT ''"],
    ['ownershipProofUrl', "TEXT DEFAULT ''"],
    ['registeredAt', "TEXT DEFAULT ''"],
    ['reviewedAt', "TEXT DEFAULT ''"],
    ['rejectionReason', "TEXT DEFAULT ''"],
  ];
  for (const [colName, colDef] of additions) {
    if (!cols.has(colName)) {
      conn.exec(`ALTER TABLE residents ADD COLUMN ${colName} ${colDef};`);
    }
  }
  conn.exec("UPDATE residents SET approvalStatus = 'Approved' WHERE approvalStatus IS NULL OR approvalStatus = '';");
}

function createSchema(conn) {
  conn.exec(`
    CREATE TABLE IF NOT EXISTS admins (
      id TEXT PRIMARY KEY,
      username TEXT UNIQUE NOT NULL,
      name TEXT NOT NULL,
      role TEXT NOT NULL,
      passwordHash TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS residents (
      siteNo TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      phone TEXT DEFAULT '',
      passwordHash TEXT NOT NULL,
      isPaid INTEGER DEFAULT 0,
      amount REAL DEFAULT 1000,
      year INTEGER DEFAULT 2026,
      paidOn TEXT DEFAULT 'Pending',
      photoUrl TEXT DEFAULT '',
      plotStatus TEXT DEFAULT 'Owner Occupied',
      approvalStatus TEXT DEFAULT 'Approved',
      email TEXT DEFAULT '',
      alternatePhone TEXT DEFAULT '',
      plotDimension TEXT DEFAULT '',
      currentAddress TEXT DEFAULT '',
      vehicleNo TEXT DEFAULT '',
      familyMembers TEXT DEFAULT '',
      ownershipProofUrl TEXT DEFAULT '',
      registeredAt TEXT DEFAULT '',
      reviewedAt TEXT DEFAULT '',
      rejectionReason TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS tenants (
      id TEXT PRIMARY KEY,
      siteNo TEXT NOT NULL,
      ownerName TEXT DEFAULT '',
      floorUnit TEXT DEFAULT '',
      name TEXT NOT NULL,
      phone TEXT UNIQUE NOT NULL,
      email TEXT DEFAULT '',
      vehicleNo TEXT DEFAULT '',
      familyMembers TEXT DEFAULT '',
      passwordHash TEXT NOT NULL,
      approvalStatus TEXT DEFAULT 'Pending',
      approvedBy TEXT DEFAULT '',
      validUntil TEXT DEFAULT '',
      rentalProofUrl TEXT DEFAULT '',
      photoUrl TEXT DEFAULT '',
      registeredAt TEXT DEFAULT '',
      reviewedAt TEXT DEFAULT '',
      rejectionReason TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS complaints (
      id TEXT PRIMARY KEY,
      siteNo TEXT NOT NULL,
      residentName TEXT DEFAULT '',
      phone TEXT DEFAULT '',
      category TEXT DEFAULT 'Other',
      subject TEXT NOT NULL,
      description TEXT NOT NULL,
      status TEXT DEFAULT 'Submitted',
      adminRemark TEXT DEFAULT '',
      hasPhoto INTEGER DEFAULT 0,
      photoUrl TEXT DEFAULT '',
      createdAt TEXT NOT NULL,
      updatedAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS notices (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      summary TEXT DEFAULT '',
      body TEXT NOT NULL,
      category TEXT DEFAULT 'general',
      location TEXT DEFAULT '',
      date TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS bda_updates (
      id TEXT PRIMARY KEY,
      circularNo TEXT DEFAULT '',
      title TEXT NOT NULL,
      category TEXT DEFAULT 'BDA Circular',
      summary TEXT DEFAULT '',
      body TEXT NOT NULL,
      issuedDate TEXT DEFAULT '',
      sourceUrl TEXT DEFAULT '',
      priority TEXT DEFAULT 'Normal',
      status TEXT DEFAULT 'Active',
      createdAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS members (
      id TEXT PRIMARY KEY,
      role TEXT NOT NULL,
      name TEXT NOT NULL,
      phone TEXT DEFAULT '',
      description TEXT DEFAULT '',
      photoUrl TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS contacts (
      id TEXT PRIMARY KEY,
      grp TEXT NOT NULL,
      title TEXT NOT NULL,
      detail TEXT DEFAULT '',
      phone TEXT DEFAULT '',
      note TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS rules (
      id TEXT PRIMARY KEY,
      text TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS settings (
      key TEXT PRIMARY KEY,
      value TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS payments (
      id TEXT PRIMARY KEY,
      receiptNo TEXT DEFAULT '',
      siteNo TEXT NOT NULL,
      residentName TEXT DEFAULT '',
      year INTEGER DEFAULT 2026,
      amount REAL DEFAULT 1000,
      paymentMode TEXT DEFAULT 'UPI',
      utr TEXT DEFAULT '',
      proofUrl TEXT DEFAULT '',
      status TEXT DEFAULT 'Pending',
      adminNote TEXT DEFAULT '',
      createdAt TEXT NOT NULL,
      reviewedAt TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS ledger (
      id TEXT PRIMARY KEY,
      type TEXT NOT NULL,
      category TEXT DEFAULT 'General',
      title TEXT NOT NULL,
      amount REAL NOT NULL,
      month TEXT DEFAULT '',
      date TEXT DEFAULT '',
      notes TEXT DEFAULT '',
      receiptUrl TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS documents (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      category TEXT DEFAULT 'General',
      description TEXT DEFAULT '',
      fileUrl TEXT DEFAULT '',
      uploadedAt TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS polls (
      id TEXT PRIMARY KEY,
      question TEXT NOT NULL,
      description TEXT DEFAULT '',
      category TEXT DEFAULT 'Community',
      quorumTarget INTEGER DEFAULT 10,
      hideResultsUntilVoted INTEGER DEFAULT 1,
      outcomeSummary TEXT DEFAULT '',
      optionsJson TEXT NOT NULL,
      status TEXT DEFAULT 'Open',
      closesOn TEXT DEFAULT '',
      createdAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS poll_votes (
      pollId TEXT NOT NULL,
      siteNo TEXT NOT NULL,
      optionIndex INTEGER NOT NULL,
      comment TEXT DEFAULT '',
      upvotesJson TEXT DEFAULT '[]',
      votedAt TEXT NOT NULL,
      PRIMARY KEY (pollId, siteNo)
    );

    CREATE TABLE IF NOT EXISTS events (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      eventDate TEXT DEFAULT '',
      location TEXT DEFAULT '',
      category TEXT DEFAULT 'Upcoming',
      description TEXT DEFAULT '',
      photoUrl TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS help_requests (
      id TEXT PRIMARY KEY,
      siteNo TEXT NOT NULL,
      postedByName TEXT DEFAULT '',
      postedByRole TEXT DEFAULT 'owner',
      contactPhone TEXT DEFAULT '',
      category TEXT DEFAULT 'Other',
      jobType TEXT DEFAULT 'One-time',
      urgency TEXT DEFAULT 'This Week',
      title TEXT NOT NULL,
      budget TEXT DEFAULT '',
      description TEXT DEFAULT '',
      status TEXT DEFAULT 'Open',
      recommendationsJson TEXT DEFAULT '[]',
      createdAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS local_helpers (
      id TEXT PRIMARY KEY,
      category TEXT DEFAULT 'Other',
      name TEXT NOT NULL,
      phone TEXT NOT NULL,
      availability TEXT DEFAULT 'On-Call',
      experience TEXT DEFAULT '',
      area TEXT DEFAULT '',
      notes TEXT DEFAULT '',
      addedBySiteNo TEXT DEFAULT '',
      addedByName TEXT DEFAULT '',
      vouchedByJson TEXT DEFAULT '[]',
      createdAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS gate_passes (
      id TEXT PRIMARY KEY,
      passCode TEXT UNIQUE NOT NULL,
      siteNo TEXT NOT NULL,
      residentName TEXT DEFAULT '',
      passType TEXT DEFAULT 'Visitor',
      visitorName TEXT NOT NULL,
      visitorPhone TEXT DEFAULT '',
      vehicleNo TEXT DEFAULT '',
      validDate TEXT DEFAULT '',
      notes TEXT DEFAULT '',
      status TEXT DEFAULT 'Active',
      createdAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS property_listings (
      id TEXT PRIMARY KEY,
      siteNo TEXT NOT NULL,
      ownerName TEXT DEFAULT '',
      contactPhone TEXT DEFAULT '',
      listingType TEXT NOT NULL,
      propertyType TEXT DEFAULT 'House / Floor',
      title TEXT NOT NULL,
      price TEXT DEFAULT '',
      dimensions TEXT DEFAULT '',
      description TEXT DEFAULT '',
      photoUrl TEXT DEFAULT '',
      photosJson TEXT DEFAULT '[]',
      status TEXT DEFAULT 'Pending',
      adminNote TEXT DEFAULT '',
      createdAt TEXT NOT NULL,
      reviewedAt TEXT DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS community_items (
      id TEXT PRIMARY KEY,
      siteNo TEXT NOT NULL,
      ownerName TEXT DEFAULT '',
      contactPhone TEXT DEFAULT '',
      category TEXT DEFAULT 'Other',
      condition TEXT DEFAULT 'Gently Used',
      title TEXT NOT NULL,
      price TEXT DEFAULT '',
      description TEXT DEFAULT '',
      photoUrl TEXT DEFAULT '',
      photosJson TEXT DEFAULT '[]',
      status TEXT DEFAULT 'Available',
      createdAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS notifications (
      id TEXT PRIMARY KEY,
      audience TEXT NOT NULL,
      category TEXT NOT NULL,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      route TEXT DEFAULT '',
      refId TEXT DEFAULT '',
      priority TEXT DEFAULT 'normal',
      createdAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS notification_reads (
      notificationId TEXT NOT NULL,
      recipientKey TEXT NOT NULL,
      readAt TEXT NOT NULL,
      PRIMARY KEY (notificationId, recipientKey)
    );

    CREATE TABLE IF NOT EXISTS device_tokens (
      token TEXT PRIMARY KEY,
      recipientKey TEXT NOT NULL,
      role TEXT NOT NULL,
      siteNo TEXT NOT NULL,
      platform TEXT DEFAULT 'android',
      updatedAt TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS content_reports (
      id TEXT PRIMARY KEY,
      contentType TEXT NOT NULL,
      contentId TEXT NOT NULL,
      contentTitle TEXT DEFAULT '',
      reportedBySiteNo TEXT NOT NULL,
      reportedByName TEXT DEFAULT '',
      reason TEXT NOT NULL,
      details TEXT DEFAULT '',
      status TEXT DEFAULT 'Open',
      createdAt TEXT NOT NULL
    );
  `);
}

function countTable(conn, table) {
  return Number(conn.prepare(`SELECT COUNT(*) AS c FROM ${table}`).get().c || 0);
}

async function initDatabase() {
  const conn = getDb();
  const seed = buildSeedData();
  const legacy = null;

  if (countTable(conn, 'admins') === 0) {
    const list = legacy?.admins?.length ? legacy.admins : seed.admins;
    const stmt = conn.prepare(
      'INSERT OR IGNORE INTO admins (id, username, name, role, passwordHash) VALUES (?, ?, ?, ?, ?)',
    );
    for (const a of list) stmt.run(a.id, a.username, a.name, a.role, a.passwordHash);
  }

  if (countTable(conn, 'residents') === 0) {
    const list = legacy?.residents?.length ? legacy.residents : seed.residents;
    const plotStatuses = ['Owner Occupied', 'Owner Occupied', 'Vacant Plot', 'Under Construction', 'Rented'];
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO residents
        (siteNo, name, phone, passwordHash, isPaid, amount, year, paidOn, photoUrl, plotStatus)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    list.forEach((r, idx) => {
      const isPaid = String(r.isPaid).toUpperCase() === 'TRUE' || r.isPaid === true ? 1 : 0;
      const plotStatus = r.plotStatus || (r.siteNo === 'A-42' ? 'Owner Occupied' : plotStatuses[idx % plotStatuses.length]);
      stmt.run(
        r.siteNo, r.name, r.phone || '', r.passwordHash, isPaid,
        Number(r.amount) || 1000, Number(r.year) || 2026,
        r.paidOn || (isPaid ? '01 Nov 2026' : 'Pending'),
        r.photoUrl || '', plotStatus,
      );
    });
  }

  if (countTable(conn, 'tenants') === 0 && Array.isArray(seed.tenants)) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO tenants
        (id, siteNo, ownerName, floorUnit, name, phone, email, vehicleNo, familyMembers,
         passwordHash, approvalStatus, approvedBy, validUntil, rentalProofUrl, photoUrl,
         registeredAt, reviewedAt, rejectionReason)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const t of seed.tenants) {
      stmt.run(
        t.id, t.siteNo, t.ownerName || '', t.floorUnit || '', t.name, t.phone,
        t.email || '', t.vehicleNo || '', t.familyMembers || '', t.passwordHash,
        t.approvalStatus || 'Pending', t.approvedBy || '', t.validUntil || '',
        t.rentalProofUrl || '', t.photoUrl || '', t.registeredAt || new Date().toISOString(),
        t.reviewedAt || '', t.rejectionReason || '',
      );
    }
  }

  if (countTable(conn, 'complaints') === 0) {
    const list = legacy?.complaints?.length ? legacy.complaints : seed.complaints;
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO complaints
        (id, siteNo, residentName, phone, category, subject, description, status, adminRemark, hasPhoto, photoUrl, createdAt, updatedAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const c of list) {
      stmt.run(
        c.id, c.siteNo, c.residentName || '', c.phone || '', c.category || 'Other',
        c.subject, c.description, c.status || 'Submitted', c.adminRemark || '',
        String(c.hasPhoto).toUpperCase() === 'TRUE' ? 1 : 0, c.photoUrl || '',
        c.createdAt || new Date().toISOString(), c.updatedAt || new Date().toISOString(),
      );
    }
  }

  if (countTable(conn, 'notices') === 0) {
    const list = legacy?.notices?.length ? legacy.notices : seed.notices;
    const stmt = conn.prepare(
      'INSERT OR IGNORE INTO notices (id, title, summary, body, category, location, date) VALUES (?, ?, ?, ?, ?, ?, ?)',
    );
    for (const n of list) stmt.run(n.id, n.title, n.summary || '', n.body, n.category || 'general', n.location || '', n.date || '');
  }

  if (countTable(conn, 'bda_updates') === 0 && Array.isArray(seed.bdaUpdates)) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO bda_updates
        (id, circularNo, title, category, summary, body, issuedDate, sourceUrl, priority, status, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const b of seed.bdaUpdates) {
      stmt.run(
        b.id, b.circularNo || '', b.title, b.category || 'BDA Circular', b.summary || '',
        b.body, b.issuedDate || '', b.sourceUrl || '', b.priority || 'Normal',
        b.status || 'Active', b.createdAt || new Date().toISOString(),
      );
    }
  }

  if (countTable(conn, 'help_requests') === 0 && Array.isArray(seed.helpRequests)) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO help_requests
        (id, siteNo, postedByName, postedByRole, contactPhone, category, jobType, urgency,
         title, budget, description, status, recommendationsJson, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const h of seed.helpRequests) {
      stmt.run(
        h.id, h.siteNo, h.postedByName || '', h.postedByRole || 'owner', h.contactPhone || '',
        h.category || 'Other', h.jobType || 'One-time', h.urgency || 'This Week',
        h.title, h.budget || '', h.description || '', h.status || 'Open',
        JSON.stringify(h.recommendations || []), h.createdAt || new Date().toISOString(),
      );
    }
  }

  if (countTable(conn, 'local_helpers') === 0 && Array.isArray(seed.localHelpers)) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO local_helpers
        (id, category, name, phone, availability, experience, area, notes,
         addedBySiteNo, addedByName, vouchedByJson, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const l of seed.localHelpers) {
      stmt.run(
        l.id, l.category || 'Other', l.name, l.phone, l.availability || 'On-Call',
        l.experience || '', l.area || '', l.notes || '', l.addedBySiteNo || '',
        l.addedByName || '', JSON.stringify(l.vouchedBy || []), l.createdAt || new Date().toISOString(),
      );
    }
  }

  if (countTable(conn, 'members') === 0) {
    const list = legacy?.members?.length ? legacy.members : seed.members;
    const stmt = conn.prepare(
      'INSERT OR IGNORE INTO members (id, role, name, phone, description, photoUrl) VALUES (?, ?, ?, ?, ?, ?)',
    );
    for (const m of list) stmt.run(m.id, m.role, m.name, m.phone || '', m.description || '', m.photoUrl || '');
  }

  if (countTable(conn, 'contacts') === 0) {
    const list = legacy?.contacts?.length ? legacy.contacts : seed.contacts;
    const stmt = conn.prepare(
      'INSERT OR IGNORE INTO contacts (id, grp, title, detail, phone, note) VALUES (?, ?, ?, ?, ?, ?)',
    );
    for (const c of list) stmt.run(c.id, c.group || c.grp || 'quick', c.title, c.detail || '', c.phone || '', c.note || '');
  }

  if (countTable(conn, 'rules') === 0) {
    const list = legacy?.rules?.length ? legacy.rules : seed.rules;
    const stmt = conn.prepare('INSERT OR IGNORE INTO rules (id, text) VALUES (?, ?)');
    for (const r of list) stmt.run(r.id, r.text);
  }

  if (countTable(conn, 'settings') === 0) {
    const list = legacy?.settings?.length ? legacy.settings : seed.settings;
    const stmt = conn.prepare('INSERT OR IGNORE INTO settings (key, value) VALUES (?, ?)');
    for (const s of list) stmt.run(s.key, s.value ?? '');
    // Ensure any newly introduced default keys exist
    for (const s of seed.settings) stmt.run(s.key, s.value ?? '');
  }

  if (countTable(conn, 'payments') === 0) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO payments
        (id, receiptNo, siteNo, residentName, year, amount, paymentMode, utr, proofUrl, status, adminNote, createdAt, reviewedAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const p of seed.payments) {
      stmt.run(
        p.id, p.receiptNo, p.siteNo, p.residentName, p.year, p.amount,
        p.paymentMode, p.utr, p.proofUrl, p.status, p.adminNote, p.createdAt, p.reviewedAt,
      );
    }
  }

  if (countTable(conn, 'ledger') === 0) {
    const stmt = conn.prepare(
      'INSERT OR IGNORE INTO ledger (id, type, category, title, amount, month, date, notes, receiptUrl) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
    );
    for (const l of seed.ledger) {
      stmt.run(l.id, l.type, l.category, l.title, l.amount, l.month, l.date, l.notes, l.receiptUrl);
    }
  }

  if (countTable(conn, 'documents') === 0) {
    const stmt = conn.prepare(
      'INSERT OR IGNORE INTO documents (id, title, category, description, fileUrl, uploadedAt) VALUES (?, ?, ?, ?, ?, ?)',
    );
    for (const d of seed.documents) {
      stmt.run(d.id, d.title, d.category, d.description, d.fileUrl, d.uploadedAt);
    }
  }

  if (countTable(conn, 'polls') === 0) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO polls
        (id, question, description, category, quorumTarget, hideResultsUntilVoted, outcomeSummary, optionsJson, status, closesOn, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const p of seed.polls) {
      stmt.run(
        p.id, p.question, p.description, p.category || 'Community', p.quorumTarget || 10,
        p.hideResultsUntilVoted ?? 1, p.outcomeSummary || '', JSON.stringify(p.options),
        p.status, p.closesOn, p.createdAt,
      );
    }
    const vStmt = conn.prepare(
      'INSERT OR IGNORE INTO poll_votes (pollId, siteNo, optionIndex, comment, upvotesJson, votedAt) VALUES (?, ?, ?, ?, ?, ?)',
    );
    for (const v of seed.pollVotes) {
      vStmt.run(v.pollId, v.siteNo, v.optionIndex, v.comment || '', v.upvotesJson || '[]', v.votedAt);
    }
  }

  if (countTable(conn, 'events') === 0) {
    const stmt = conn.prepare(
      'INSERT OR IGNORE INTO events (id, title, eventDate, location, category, description, photoUrl) VALUES (?, ?, ?, ?, ?, ?, ?)',
    );
    for (const e of seed.events) {
      stmt.run(e.id, e.title, e.eventDate, e.location, e.category, e.description, e.photoUrl);
    }
  }

  if (countTable(conn, 'gate_passes') === 0) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO gate_passes
        (id, passCode, siteNo, residentName, passType, visitorName, visitorPhone, vehicleNo, validDate, notes, status, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const g of seed.gatePasses) {
      stmt.run(
        g.id, g.passCode, g.siteNo, g.residentName, g.passType, g.visitorName,
        g.visitorPhone, g.vehicleNo, g.validDate, g.notes, g.status, g.createdAt,
      );
    }
  }

  if (countTable(conn, 'property_listings') === 0 && seed.propertyListings) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO property_listings
        (id, siteNo, ownerName, contactPhone, listingType, propertyType, title, price, dimensions, description, photoUrl, photosJson, status, adminNote, createdAt, reviewedAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const l of seed.propertyListings) {
      const photos = Array.isArray(l.photos) ? l.photos : l.photoUrl ? [l.photoUrl] : [];
      stmt.run(
        l.id, l.siteNo, l.ownerName, l.contactPhone, l.listingType, l.propertyType,
        l.title, l.price, l.dimensions, l.description, photos[0] || l.photoUrl || '',
        JSON.stringify(photos), l.status,
        l.adminNote, l.createdAt, l.reviewedAt,
      );
    }
  }

  if (countTable(conn, 'community_items') === 0 && seed.communityItems) {
    const stmt = conn.prepare(
      `INSERT OR IGNORE INTO community_items
        (id, siteNo, ownerName, contactPhone, category, condition, title, price, description, photoUrl, photosJson, status, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    );
    for (const it of seed.communityItems) {
      const photos = Array.isArray(it.photos) ? it.photos : it.photoUrl ? [it.photoUrl] : [];
      stmt.run(
        it.id, it.siteNo, it.ownerName, it.contactPhone, it.category, it.condition,
        it.title, it.price, it.description, photos[0] || it.photoUrl || '',
        JSON.stringify(photos), it.status, it.createdAt,
      );
    }
  }
}

function toPlain(row) {
  return row ? { ...row } : null;
}

function formatMediaRow(row) {
  if (!row) return null;
  let photos = [];
  if (row.photosJson) {
    try {
      const parsed = JSON.parse(row.photosJson);
      if (Array.isArray(parsed)) {
        photos = parsed.map((u) => String(u || '').trim()).filter(Boolean);
      }
    } catch {
      photos = [];
    }
  }
  const primary = String(row.photoUrl || '').trim();
  if (primary && !photos.includes(primary)) {
    photos = [primary, ...photos];
  }
  return {
    ...row,
    photoUrl: photos[0] || primary || '',
    photos,
  };
}

function formatResidentDirectory(r) {
  return {
    siteNo: r.siteNo,
    name: r.name,
    isPaid: Boolean(r.isPaid === 1 || r.isPaid === true || String(r.isPaid).toUpperCase() === 'TRUE'),
    amount: Number(r.amount) || 0,
    year: Number(r.year) || 2026,
    paidOn: r.paidOn || 'Pending',
    photoUrl: r.photoUrl || '',
    plotStatus: r.plotStatus || 'House Built · Owner',
  };
}

function formatResidentPublic(r) {
  return {
    role: 'owner',
    tenantId: '',
    floorUnit: '',
    validUntil: '',
    ownerName: r.name,
    siteNo: r.siteNo,
    name: r.name,
    phone: r.phone || '',
    isPaid: Boolean(r.isPaid === 1 || r.isPaid === true || String(r.isPaid).toUpperCase() === 'TRUE'),
    amount: Number(r.amount) || 0,
    year: Number(r.year) || 2026,
    paidOn: r.paidOn || 'Pending',
    photoUrl: r.photoUrl || '',
    plotStatus: r.plotStatus || 'House Built · Owner',
    approvalStatus: r.approvalStatus || 'Approved',
    email: r.email || '',
    alternatePhone: r.alternatePhone || '',
    plotDimension: r.plotDimension || '',
    currentAddress: r.currentAddress || '',
    vehicleNo: r.vehicleNo || '',
    familyMembers: r.familyMembers || '',
    ownershipProofUrl: r.ownershipProofUrl || '',
    registeredAt: r.registeredAt || '',
    reviewedAt: r.reviewedAt || '',
    rejectionReason: r.rejectionReason || '',
  };
}

function formatTenantPublic(t) {
  return {
    id: t.id,
    tenantId: t.id,
    role: 'tenant',
    siteNo: t.siteNo,
    ownerName: t.ownerName || '',
    floorUnit: t.floorUnit || '',
    name: t.name,
    phone: t.phone || '',
    isPaid: false,
    amount: 0,
    year: 2026,
    paidOn: 'Tenant',
    photoUrl: t.photoUrl || '',
    plotStatus: t.floorUnit ? `Tenant · ${t.floorUnit}` : 'Rental Tenant',
    approvalStatus: t.approvalStatus || 'Pending',
    approvedBy: t.approvedBy || '',
    validUntil: t.validUntil || '',
    email: t.email || '',
    alternatePhone: '',
    plotDimension: '',
    currentAddress: t.floorUnit
      ? `${t.floorUnit}, Site ${t.siteNo}, Arkavathi Layout, Bengaluru`
      : `Site ${t.siteNo}, Arkavathi Layout, Bengaluru`,
    vehicleNo: t.vehicleNo || '',
    familyMembers: t.familyMembers || '',
    ownershipProofUrl: t.rentalProofUrl || '',
    rentalProofUrl: t.rentalProofUrl || '',
    registeredAt: t.registeredAt || '',
    reviewedAt: t.reviewedAt || '',
    rejectionReason: t.rejectionReason || '',
  };
}

function getSettingsMap() {
  const rows = getDb().prepare('SELECT key, value FROM settings').all();
  const map = {};
  for (const r of rows) map[r.key] = r.value;
  return map;
}

function getPollsWithTallies(forSiteNo = '') {
  const conn = getDb();
  const polls = conn.prepare('SELECT * FROM polls ORDER BY createdAt DESC').all();
  const votes = conn.prepare('SELECT * FROM poll_votes').all();
  const residents = conn.prepare('SELECT siteNo, name FROM residents').all();
  const nameBySite = new Map(residents.map((r) => [String(r.siteNo).toUpperCase(), r.name || '']));
  const normSite = String(forSiteNo || '').trim().toUpperCase();

  return polls.map((p) => {
    let options = [];
    try {
      options = JSON.parse(p.optionsJson || '[]');
    } catch {
      options = [];
    }
    const pVotes = votes.filter((v) => v.pollId === p.id);
    const counts = options.map((_, i) => pVotes.filter((v) => Number(v.optionIndex) === i).length);
    const myVote = normSite
      ? pVotes.find((v) => String(v.siteNo).toUpperCase() === normSite)
      : null;

    const comments = pVotes
      .filter((v) => String(v.comment || '').trim().length > 0)
      .map((v) => {
        let upvotes = [];
        try {
          const parsed = JSON.parse(v.upvotesJson || '[]');
          if (Array.isArray(parsed)) upvotes = parsed.map((s) => String(s).toUpperCase());
        } catch {
          upvotes = [];
        }
        const siteKey = String(v.siteNo).toUpperCase();
        const optIdx = Number(v.optionIndex);
        return {
          siteNo: siteKey,
          residentName: nameBySite.get(siteKey) || `Site ${siteKey}`,
          optionIndex: optIdx,
          optionLabel: optIdx >= 0 && optIdx < options.length ? options[optIdx] : '',
          comment: String(v.comment || '').trim(),
          votedAt: v.votedAt || '',
          upvotesCount: upvotes.length,
          iUpvoted: normSite ? upvotes.includes(normSite) : false,
        };
      })
      .sort((a, b) => b.upvotesCount - a.upvotesCount || String(b.votedAt).localeCompare(String(a.votedAt)));

    return {
      id: p.id,
      question: p.question,
      description: p.description || '',
      category: p.category || 'Community',
      quorumTarget: Number(p.quorumTarget || 10),
      hideResultsUntilVoted: p.hideResultsUntilVoted !== 0,
      outcomeSummary: p.outcomeSummary || '',
      options,
      counts,
      totalVotes: pVotes.length,
      status: p.status || 'Open',
      closesOn: p.closesOn || '',
      createdAt: p.createdAt,
      myVoteIndex: myVote ? Number(myVote.optionIndex) : null,
      myComment: myVote ? String(myVote.comment || '') : '',
      comments,
    };
  });
}

async function exportWorkbookBuffer() {
  const conn = getDb();
  const tables = [
    [
      'Residents',
      conn
        .prepare(
          `SELECT siteNo, name, phone, alternatePhone, email, plotStatus, plotDimension,
                  currentAddress, vehicleNo, familyMembers, approvalStatus,
                  isPaid, amount, year, paidOn, registeredAt, photoUrl, ownershipProofUrl
           FROM residents`,
        )
        .all()
        .map((r) => ({ ...r, isPaid: r.isPaid ? 'TRUE' : 'FALSE' })),
    ],
    ['Payments', conn.prepare('SELECT id, receiptNo, siteNo, residentName, year, amount, paymentMode, utr, status, adminNote, createdAt, reviewedAt FROM payments ORDER BY createdAt DESC').all()],
    ['AccountsLedger', conn.prepare('SELECT id, type, category, title, amount, month, date, notes FROM ledger').all()],
    ['Complaints', conn.prepare('SELECT id, siteNo, residentName, phone, category, subject, description, status, adminRemark, createdAt FROM complaints ORDER BY createdAt DESC').all()],
    ['Notices', conn.prepare('SELECT id, title, summary, body, category, location, date FROM notices').all()],
    ['Committee', conn.prepare('SELECT id, role, name, phone, description, photoUrl FROM members').all()],
    ['Contacts', conn.prepare('SELECT id, grp AS "group", title, detail, phone, note FROM contacts').all()],
    ['Rules', conn.prepare('SELECT id, text FROM rules').all()],
    ['Documents', conn.prepare('SELECT id, title, category, description, fileUrl, uploadedAt FROM documents').all()],
    ['Polls', conn.prepare('SELECT id, question, status, closesOn, createdAt FROM polls').all()],
    ['Events', conn.prepare('SELECT id, title, eventDate, location, category, description FROM events').all()],
    ['GatePasses', conn.prepare('SELECT passCode, siteNo, residentName, passType, visitorName, visitorPhone, vehicleNo, validDate, status FROM gate_passes ORDER BY createdAt DESC').all()],
    ['PropertyListings', conn.prepare('SELECT id, siteNo, ownerName, contactPhone, listingType, propertyType, title, price, dimensions, status, adminNote, createdAt FROM property_listings ORDER BY createdAt DESC').all()],
    ['CommunityItems', conn.prepare('SELECT id, siteNo, ownerName, contactPhone, category, condition, title, price, status, createdAt FROM community_items ORDER BY createdAt DESC').all()],
    ['Settings', conn.prepare('SELECT key, value FROM settings').all()],
  ];

  return buildXlsxBuffer(tables);
}

function formatHelpRequestRow(row) {
  const createdMs = Date.parse(row.createdAt || '') || Date.now();
  const ageDays = Math.max(0, Math.floor((Date.now() - createdMs) / 86400000));
  const daysRemaining = Math.max(0, 15 - ageDays);
  const isExpired15Days = ageDays >= 15;
  let recommendations = [];
  try {
    const parsed = JSON.parse(row.recommendationsJson || '[]');
    if (Array.isArray(parsed)) recommendations = parsed;
  } catch {
    recommendations = [];
  }
  return {
    id: row.id,
    siteNo: row.siteNo,
    postedByName: row.postedByName || '',
    postedByRole: row.postedByRole || 'owner',
    contactPhone: row.contactPhone || '',
    category: row.category || 'Other',
    jobType: row.jobType || 'One-time',
    urgency: row.urgency || 'This Week',
    title: row.title,
    budget: row.budget || '',
    description: row.description || '',
    status: row.status || 'Open',
    recommendations,
    createdAt: row.createdAt,
    ageDays,
    daysRemaining,
    isExpired15Days,
  };
}

function formatLocalHelperRow(row, callerKey = '') {
  let vouchedBy = [];
  try {
    const parsed = JSON.parse(row.vouchedByJson || '[]');
    if (Array.isArray(parsed)) vouchedBy = parsed;
  } catch {
    vouchedBy = [];
  }
  const normalizedCaller = String(callerKey || '').toUpperCase();
  return {
    id: row.id,
    category: row.category || 'Other',
    name: row.name,
    phone: row.phone,
    availability: row.availability || 'On-Call',
    experience: row.experience || '',
    area: row.area || '',
    notes: row.notes || '',
    addedBySiteNo: row.addedBySiteNo || '',
    addedByName: row.addedByName || '',
    vouchedBy,
    vouchCount: vouchedBy.length,
    iVouched: normalizedCaller ? vouchedBy.map((s) => String(s).toUpperCase()).includes(normalizedCaller) : false,
    createdAt: row.createdAt,
  };
}

module.exports = {
  DB_PATH,
  getDb,
  initDatabase,
  toPlain,
  formatMediaRow,
  formatResidentDirectory,
  formatResidentPublic,
  formatTenantPublic,
  formatHelpRequestRow,
  formatLocalHelperRow,
  getSettingsMap,
  getPollsWithTallies,
  exportWorkbookBuffer,
};
