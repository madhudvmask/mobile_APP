const fs = require('node:fs');
const path = require('node:path');
const { getDb } = require('./sqliteStore');

let adminSdk = null;
let pushEnabled = false;
let initAttempted = false;

function initFirebase() {
  if (initAttempted) return pushEnabled;
  initAttempted = true;

  let serviceAccount = null;
  try {
    if (process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
      serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);
    } else {
      const candidatePath =
        process.env.FIREBASE_SERVICE_ACCOUNT_PATH ||
        path.join(__dirname, '..', 'firebase-service-account.json');
      if (fs.existsSync(candidatePath)) {
        serviceAccount = JSON.parse(fs.readFileSync(candidatePath, 'utf8'));
      }
    }
  } catch (err) {
    console.warn('[FCM] Failed to parse Firebase service account JSON:', err.message);
    return false;
  }

  if (!serviceAccount) {
    console.log(
      '[FCM] firebase-service-account.json not found — in-app notifications active; add key file or FIREBASE_SERVICE_ACCOUNT_JSON env var to enable push.',
    );
    return false;
  }

  try {
    const firebaseAdmin = require('firebase-admin');
    if (!firebaseAdmin.apps.length) {
      firebaseAdmin.initializeApp({
        credential: firebaseAdmin.credential.cert(serviceAccount),
      });
    }
    adminSdk = firebaseAdmin;
    pushEnabled = true;
    console.log(`[FCM] Firebase Cloud Messaging enabled for project: ${serviceAccount.project_id}`);
  } catch (err) {
    console.warn('[FCM] Could not initialize firebase-admin:', err.message);
    pushEnabled = false;
  }
  return pushEnabled;
}

function isPushEnabled() {
  return pushEnabled;
}

function getRecipientKey(resident) {
  if (!resident) return '';
  if (resident.role === 'tenant' && resident.tenantId) {
    return `TENANT:${resident.tenantId}`;
  }
  return `OWNER:${String(resident.siteNo || '').trim().toUpperCase()}`;
}

function getAllowedAudiences(resident) {
  const audiences = ['ALL'];
  if (!resident) return audiences;
  if (resident.role === 'tenant') {
    audiences.push('TENANTS');
    if (resident.tenantId) audiences.push(`TENANT:${resident.tenantId}`);
    if (resident.siteNo) {
      audiences.push(`SITE_ALL:${String(resident.siteNo).trim().toUpperCase()}`);
    }
  } else {
    audiences.push('OWNERS');
    if (resident.siteNo) {
      const site = String(resident.siteNo).trim().toUpperCase();
      audiences.push(`SITE:${site}`);
      audiences.push(`SITE_ALL:${site}`);
    }
  }
  return audiences;
}

function seedDefaultNotificationsIfEmpty() {
  const conn = getDb();
  const count = Number(conn.prepare('SELECT COUNT(*) AS c FROM notifications').get()?.c || 0);
  if (count > 0) return;

  const now = Date.now();
  const defaults = [
    {
      id: 'ntf-welcome-1',
      audience: 'ALL',
      category: 'bda',
      title: 'BBMP e-Khata Help Camp & BDA Circular',
      body: 'Check the latest BDA & BBMP e-Khata document checklist and schedule under BDA Updates.',
      route: 'bda',
      refId: '',
      priority: 'high',
      createdAt: new Date(now - 1000 * 60 * 60 * 3).toISOString(),
    },
    {
      id: 'ntf-welcome-2',
      audience: 'OWNERS',
      category: 'poll',
      title: 'Community Voting Open for Plot Owners',
      body: 'Cast your site vote (1 vote per BDA site) on active civic proposals in Polls & Events.',
      route: 'polls',
      refId: '',
      priority: 'normal',
      createdAt: new Date(now - 1000 * 60 * 60 * 12).toISOString(),
    },
    {
      id: 'ntf-welcome-3',
      audience: 'ALL',
      category: 'notice',
      title: 'Welcome to Arkavathi Connect Alerts',
      body: 'You will receive real-time updates for association notices, BDA circulars, civic issues, and community events here.',
      route: 'notices',
      refId: '',
      priority: 'normal',
      createdAt: new Date(now - 1000 * 60 * 60 * 24).toISOString(),
    },
  ];

  const stmt = conn.prepare(
    `INSERT OR IGNORE INTO notifications
      (id, audience, category, title, body, route, refId, priority, createdAt)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
  );
  for (const n of defaults) {
    stmt.run(n.id, n.audience, n.category, n.title, n.body, n.route, n.refId, n.priority, n.createdAt);
  }
}

async function registerDeviceToken({ token, resident, platform = 'android' }) {
  const cleanToken = String(token || '').trim();
  if (!cleanToken) return { registered: false };

  const recipientKey = getRecipientKey(resident);
  const role = resident.role === 'tenant' ? 'tenant' : 'owner';
  const siteNo = String(resident.siteNo || '').trim().toUpperCase();
  const now = new Date().toISOString();

  getDb()
    .prepare(
      `INSERT INTO device_tokens (token, recipientKey, role, siteNo, platform, updatedAt)
       VALUES (?, ?, ?, ?, ?, ?)
       ON CONFLICT(token) DO UPDATE SET
         recipientKey = excluded.recipientKey,
         role = excluded.role,
         siteNo = excluded.siteNo,
         platform = excluded.platform,
         updatedAt = excluded.updatedAt`,
    )
    .run(cleanToken, recipientKey, role, siteNo, String(platform || 'android'), now);

  if (pushEnabled && adminSdk) {
    try {
      const messaging = adminSdk.messaging();
      await messaging.subscribeToTopic([cleanToken], 'all_residents');
      if (role === 'tenant') {
        await messaging.subscribeToTopic([cleanToken], 'tenants');
        await messaging.unsubscribeFromTopic([cleanToken], 'owners').catch(() => {});
      } else {
        await messaging.subscribeToTopic([cleanToken], 'owners');
        await messaging.unsubscribeFromTopic([cleanToken], 'tenants').catch(() => {});
      }
    } catch (err) {
      console.warn('[FCM] Topic subscribe error:', err.message);
    }
  }

  return { registered: true, pushEnabled };
}

async function unregisterDeviceToken(token) {
  const cleanToken = String(token || '').trim();
  if (!cleanToken) return;
  getDb().prepare('DELETE FROM device_tokens WHERE token = ?').run(cleanToken);
  if (pushEnabled && adminSdk) {
    const messaging = adminSdk.messaging();
    await Promise.allSettled([
      messaging.unsubscribeFromTopic([cleanToken], 'all_residents'),
      messaging.unsubscribeFromTopic([cleanToken], 'owners'),
      messaging.unsubscribeFromTopic([cleanToken], 'tenants'),
    ]);
  }
}

async function dispatchFcmPush(notification) {
  if (!pushEnabled || !adminSdk) return { sent: 0, mode: 'in-app-only' };

  const messaging = adminSdk.messaging();
  const dataPayload = {
    notificationId: String(notification.id),
    category: String(notification.category || 'notice'),
    route: String(notification.route || 'home'),
    refId: String(notification.refId || ''),
    priority: String(notification.priority || 'normal'),
  };
  const androidConfig = {
    priority: notification.priority === 'high' ? 'high' : 'normal',
    notification: {
      channelId: 'arkavathi_alerts',
      sound: 'default',
    },
  };

  try {
    const aud = String(notification.audience || 'ALL');
    if (aud === 'ALL' || aud === 'OWNERS' || aud === 'TENANTS') {
      const topic = aud === 'ALL' ? 'all_residents' : aud === 'OWNERS' ? 'owners' : 'tenants';
      await messaging.send({
        topic,
        notification: {
          title: notification.title,
          body: notification.body,
        },
        data: dataPayload,
        android: androidConfig,
      });
      return { sent: 1, mode: `topic:${topic}` };
    }

    const conn = getDb();
    let rows = [];
    if (aud.startsWith('SITE:')) {
      const site = aud.slice(5).trim().toUpperCase();
      rows = conn
        .prepare("SELECT token FROM device_tokens WHERE role = 'owner' AND UPPER(siteNo) = ?")
        .all(site);
    } else if (aud.startsWith('SITE_ALL:')) {
      const site = aud.slice(9).trim().toUpperCase();
      rows = conn
        .prepare('SELECT token FROM device_tokens WHERE UPPER(siteNo) = ?')
        .all(site);
    } else if (aud.startsWith('TENANT:')) {
      rows = conn
        .prepare('SELECT token FROM device_tokens WHERE recipientKey = ?')
        .all(aud);
    }

    const tokens = [...new Set(rows.map((r) => r.token).filter(Boolean))];
    if (!tokens.length) return { sent: 0, mode: 'no-device-tokens' };

    const resp = await messaging.sendEachForMulticast({
      tokens,
      notification: {
        title: notification.title,
        body: notification.body,
      },
      data: dataPayload,
      android: androidConfig,
    });

    // Prune invalid / expired device tokens automatically
    const delStmt = conn.prepare('DELETE FROM device_tokens WHERE token = ?');
    resp.responses.forEach((r, idx) => {
      if (!r.success && r.error) {
        const code = r.error.code || '';
        if (
          code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token'
        ) {
          delStmt.run(tokens[idx]);
        }
      }
    });

    return { sent: resp.successCount, mode: 'multicast' };
  } catch (err) {
    console.warn('[FCM] Push dispatch error:', err.message);
    return { sent: 0, error: err.message };
  }
}

function createAndSendNotification({
  audience = 'ALL',
  category = 'notice',
  title,
  body,
  route = '',
  refId = '',
  priority = 'normal',
}) {
  const cleanTitle = String(title || '').trim();
  const cleanBody = String(body || '').trim();
  if (!cleanTitle || !cleanBody) return null;

  const notification = {
    id: `ntf-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`,
    audience: String(audience || 'ALL').trim(),
    category: String(category || 'notice').trim(),
    title: cleanTitle,
    body: cleanBody,
    route: String(route || '').trim(),
    refId: String(refId || '').trim(),
    priority: priority === 'high' ? 'high' : 'normal',
    createdAt: new Date().toISOString(),
  };

  getDb()
    .prepare(
      `INSERT INTO notifications
        (id, audience, category, title, body, route, refId, priority, createdAt)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    )
    .run(
      notification.id,
      notification.audience,
      notification.category,
      notification.title,
      notification.body,
      notification.route,
      notification.refId,
      notification.priority,
      notification.createdAt,
    );

  // Fire push asynchronously so API responses stay fast
  dispatchFcmPush(notification).catch((err) => {
    console.warn('[FCM] Async dispatch failed:', err.message);
  });

  return notification;
}

function getResidentNotifications(resident, limit = 60) {
  const conn = getDb();
  const recipientKey = getRecipientKey(resident);
  const audiences = getAllowedAudiences(resident);
  const placeholders = audiences.map(() => '?').join(', ');

  const rows = conn
    .prepare(
      `SELECT n.*,
              CASE WHEN r.notificationId IS NOT NULL THEN 1 ELSE 0 END AS isRead
       FROM notifications n
       LEFT JOIN notification_reads r
         ON r.notificationId = n.id AND r.recipientKey = ?
       WHERE n.audience IN (${placeholders})
       ORDER BY n.createdAt DESC
       LIMIT ?`,
    )
    .all(recipientKey, ...audiences, Math.min(Math.max(Number(limit) || 60, 1), 150));

  const notifications = rows.map((row) => ({
    id: row.id,
    audience: row.audience,
    category: row.category,
    title: row.title,
    body: row.body,
    route: row.route || '',
    refId: row.refId || '',
    priority: row.priority || 'normal',
    isRead: Boolean(row.isRead),
    createdAt: row.createdAt,
  }));

  const unreadCount = notifications.filter((n) => !n.isRead).length;
  return { notifications, unreadCount, pushEnabled };
}

function markNotificationRead(notificationId, resident) {
  const recipientKey = getRecipientKey(resident);
  if (!notificationId || !recipientKey) return;
  getDb()
    .prepare(
      'INSERT OR IGNORE INTO notification_reads (notificationId, recipientKey, readAt) VALUES (?, ?, ?)',
    )
    .run(String(notificationId), recipientKey, new Date().toISOString());
}

function markAllNotificationsRead(resident) {
  const conn = getDb();
  const recipientKey = getRecipientKey(resident);
  const audiences = getAllowedAudiences(resident);
  const placeholders = audiences.map(() => '?').join(', ');
  const now = new Date().toISOString();

  const ids = conn
    .prepare(`SELECT id FROM notifications WHERE audience IN (${placeholders})`)
    .all(...audiences)
    .map((r) => r.id);

  const stmt = conn.prepare(
    'INSERT OR IGNORE INTO notification_reads (notificationId, recipientKey, readAt) VALUES (?, ?, ?)',
  );
  for (const id of ids) {
    stmt.run(id, recipientKey, now);
  }
  return ids.length;
}

function getAdminNotificationsSummary(limit = 80) {
  const conn = getDb();
  const notifications = conn
    .prepare('SELECT * FROM notifications ORDER BY createdAt DESC LIMIT ?')
    .all(Math.min(Math.max(Number(limit) || 80, 1), 200));
  const registeredDevicesCount = Number(
    conn.prepare('SELECT COUNT(*) AS c FROM device_tokens').get()?.c || 0,
  );
  return { notifications, pushEnabled, registeredDevicesCount };
}

module.exports = {
  initFirebase,
  isPushEnabled,
  seedDefaultNotificationsIfEmpty,
  registerDeviceToken,
  unregisterDeviceToken,
  createAndSendNotification,
  getResidentNotifications,
  markNotificationRead,
  markAllNotificationsRead,
  getAdminNotificationsSummary,
};
