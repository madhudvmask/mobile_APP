const jwt = require('jsonwebtoken');

const DEV_FALLBACK_SECRET = 'arkavathi-block7-bda-local-dev-secret-2026';

function resolveJwtSecret() {
  const configured = String(process.env.JWT_SECRET || '').trim();
  if (process.env.NODE_ENV === 'production') {
    if (!configured || configured.length < 32 || configured === DEV_FALLBACK_SECRET) {
      throw new Error(
        'FATAL: JWT_SECRET environment variable must be set to a strong random secret (32+ chars) in production.',
      );
    }
    return configured;
  }
  return configured || DEV_FALLBACK_SECRET;
}

const JWT_SECRET = resolveJwtSecret();

function signToken(payload) {
  return jwt.sign(payload, JWT_SECRET, { algorithm: 'HS256', expiresIn: '7d' });
}

function verifyToken(token) {
  return jwt.verify(token, JWT_SECRET, { algorithms: ['HS256'] });
}

function extractBearer(req) {
  const header = req.headers.authorization || '';
  if (!header.startsWith('Bearer ')) return null;
  return header.slice(7).trim();
}

function requireAdmin(req, res, next) {
  const token = extractBearer(req);
  if (!token) {
    return res.status(401).json({ error: 'Admin login required' });
  }
  try {
    const decoded = verifyToken(token);
    if (decoded.type !== 'admin') {
      return res.status(403).json({ error: 'Admin access only' });
    }
    req.admin = decoded;
    return next();
  } catch {
    return res.status(401).json({ error: 'Session expired. Please sign in again.' });
  }
}

function requireResident(req, res, next) {
  const token = extractBearer(req);
  if (!token) {
    return res.status(401).json({ error: 'Resident login required' });
  }
  try {
    const decoded = verifyToken(token);
    if (decoded.type !== 'resident') {
      return res.status(403).json({ error: 'Resident token required' });
    }
    req.resident = decoded;
    return next();
  } catch {
    return res.status(401).json({ error: 'Session expired. Please sign in again.' });
  }
}

function requireResidentOrAdmin(req, res, next) {
  const token = extractBearer(req);
  if (!token) {
    return res.status(401).json({ error: 'Authentication required' });
  }
  try {
    const decoded = verifyToken(token);
    if (decoded.type === 'admin') {
      req.admin = decoded;
      return next();
    }
    if (decoded.type === 'resident') {
      req.resident = decoded;
      return next();
    }
    return res.status(403).json({ error: 'Invalid session token' });
  } catch {
    return res.status(401).json({ error: 'Session expired. Please sign in again.' });
  }
}

module.exports = {
  JWT_SECRET,
  signToken,
  verifyToken,
  requireAdmin,
  requireResident,
  requireResidentOrAdmin,
};
