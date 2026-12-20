const fs = require('node:fs');
const path = require('node:path');
const ExcelJS = require('exceljs');
const { buildSeedData } = require('./seedData');

const DATA_DIR = path.join(__dirname, '..', 'data');
const EXCEL_PATH = path.join(DATA_DIR, 'arkavathi7-data.xlsx');

const SCHEMAS = {
  Admins: ['id', 'username', 'name', 'role', 'passwordHash'],
  Residents: [
    'siteNo',
    'name',
    'phone',
    'passwordHash',
    'isPaid',
    'amount',
    'year',
    'paidOn',
    'photoUrl',
  ],
  Complaints: [
    'id',
    'siteNo',
    'residentName',
    'phone',
    'category',
    'subject',
    'description',
    'status',
    'adminRemark',
    'hasPhoto',
    'photoUrl',
    'createdAt',
    'updatedAt',
  ],
  Notices: ['id', 'title', 'summary', 'body', 'category', 'location', 'date'],
  Members: ['id', 'role', 'name', 'phone', 'description', 'photoUrl'],
  Contacts: ['id', 'group', 'title', 'detail', 'phone', 'note'],
  Rules: ['id', 'text'],
  Settings: ['key', 'value'],
};

let writeQueue = Promise.resolve();

function withWriteLock(task) {
  const next = writeQueue.then(task, task);
  writeQueue = next.catch(() => {});
  return next;
}

function sheetToObjects(worksheet, columns) {
  if (!worksheet) return [];
  const rows = [];
  worksheet.eachRow((row, rowNumber) => {
    if (rowNumber === 1) return; // header row
    const item = {};
    let hasValue = false;
    columns.forEach((col, idx) => {
      const raw = row.getCell(idx + 1).value;
      const val = raw === null || raw === undefined ? '' : String(raw);
      if (val !== '') hasValue = true;
      item[col] = val;
    });
    if (hasValue) rows.push(item);
  });
  return rows;
}

async function writeWorkbook(state) {
  fs.mkdirSync(DATA_DIR, { recursive: true });
  const wb = new ExcelJS.Workbook();
  wb.creator = 'Arkavathi Connect — Residents Association';
  wb.modified = new Date();

  const mapping = {
    Admins: state.admins,
    Residents: state.residents,
    Complaints: state.complaints,
    Notices: state.notices,
    Members: state.members,
    Contacts: state.contacts,
    Rules: state.rules,
    Settings: state.settings,
  };

  for (const [sheetName, cols] of Object.entries(SCHEMAS)) {
    const ws = wb.addWorksheet(sheetName);
    ws.columns = cols.map((key) => ({
      header: key,
      key,
      width: Math.max(key.length + 6, 18),
    }));
    ws.getRow(1).font = { bold: true, color: { argb: 'FFFFFFFF' } };
    ws.getRow(1).fill = {
      type: 'pattern',
      pattern: 'solid',
      fgColor: { argb: 'FF143E26' },
    };

    const records = mapping[sheetName] || [];
    for (const rec of records) {
      const rowData = {};
      for (const col of cols) {
        rowData[col] = rec[col] ?? '';
      }
      ws.addRow(rowData);
    }
  }

  // Write to temp file first, then swap so concurrent readers never see a half-written file.
  const tmpPath = `${EXCEL_PATH}.tmp`;
  await wb.xlsx.writeFile(tmpPath);
  fs.renameSync(tmpPath, EXCEL_PATH);
}

async function ensureExcelExists() {
  if (fs.existsSync(EXCEL_PATH)) return;
  const seed = buildSeedData();
  await writeWorkbook(seed);
  console.log(`Seeded new Excel datastore at ${EXCEL_PATH}`);
}

async function readAll() {
  await ensureExcelExists();
  const wb = new ExcelJS.Workbook();
  await wb.xlsx.readFile(EXCEL_PATH);

  return {
    admins: sheetToObjects(wb.getWorksheet('Admins'), SCHEMAS.Admins),
    residents: sheetToObjects(wb.getWorksheet('Residents'), SCHEMAS.Residents),
    complaints: sheetToObjects(wb.getWorksheet('Complaints'), SCHEMAS.Complaints),
    notices: sheetToObjects(wb.getWorksheet('Notices'), SCHEMAS.Notices),
    members: sheetToObjects(wb.getWorksheet('Members'), SCHEMAS.Members),
    contacts: sheetToObjects(wb.getWorksheet('Contacts'), SCHEMAS.Contacts),
    rules: sheetToObjects(wb.getWorksheet('Rules'), SCHEMAS.Rules),
    settings: sheetToObjects(wb.getWorksheet('Settings'), SCHEMAS.Settings),
  };
}

function mutate(mutatorFn) {
  return withWriteLock(async () => {
    const state = await readAll();
    const result = await mutatorFn(state);
    await writeWorkbook(state);
    return result;
  });
}

function formatResidentPublic(r) {
  return {
    siteNo: r.siteNo,
    name: r.name,
    phone: r.phone,
    isPaid: String(r.isPaid).toUpperCase() === 'TRUE',
    amount: Number(r.amount) || 1000,
    year: Number(r.year) || 2026,
    paidOn: r.paidOn || 'Pending',
    photoUrl: r.photoUrl || '',
  };
}

function settingsListToMap(settingsRows) {
  const map = {};
  for (const row of settingsRows) {
    map[row.key] = row.value;
  }
  return map;
}

module.exports = {
  EXCEL_PATH,
  ensureExcelExists,
  readAll,
  mutate,
  formatResidentPublic,
  settingsListToMap,
};
