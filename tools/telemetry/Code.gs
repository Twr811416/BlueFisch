/**
 * BlueFisch community stats - receiver and dashboard.
 *
 * Lives in a Google Sheet you own (Extensions > Apps Script). BlueFisch posts one small JSON
 * report per player every 30 minutes of fishing and when they stop, only if the player said yes.
 * The script checks each report, keeps it to known fields and short values, rate-limits each
 * install ID, and adds rows to four sheets. The Dashboard sheet sums them up with formulas.
 * Apps Script never sees the sender's IP address, and nothing is stored that the report
 * did not contain.
 *
 * Setup: see README.md next to this file.
 */

const MAX_BYTES = 20000;          // a normal report is 1-3 KB
const MAX_PER_10_MIN = 6;         // per install ID

const HEAD = {
  Sessions: ['Received', 'Install ID', 'Nickname', 'Version', 'Kind', 'Session', 'Minutes', 'Method',
    'Minigames', 'Rod', 'Spear', 'Harpoon', 'Pop-ups read', 'Rod fights', 'Avg time on fish %',
    'Problems', 'Fish not in list', 'Mutated', 'Windows', 'Screen', 'DPI', 'Roblox window',
    'Control mode', 'Special rod', 'Cast mode', 'Read pop-ups', 'Self-tune', 'Theme'],
  Rods: ['Received', 'Install ID', 'Nickname', 'Version', 'Rod', 'Enchantments', 'Mode', 'Fights',
    'Pop-ups read', 'Avg time on fish %', 'Ended: bar gone', 'Ended: bar lost', 'Ended: no fish line',
    'Ended: no fish 60 s', 'Ended: other'],
  Issues: ['Received', 'Install ID', 'Version', 'Problem', 'Count'],
  'Fish not in list': ['Received', 'Install ID', 'Version', 'Read as', 'Rarity'],
  Rarities: ['Received', 'Install ID', 'Version', 'Rarity', 'Count']
};

function doPost(e) {
  try {
    const raw = (e && e.postData && e.postData.contents) || '';
    if (!raw || raw.length > MAX_BYTES) return reply('rejected');
    const d = JSON.parse(raw);
    if (!d || !/^[0-9a-f]{16}$/.test(d.id || '')) return reply('rejected');
    const cache = CacheService.getScriptCache();
    const key = 'n' + d.id;
    const n = Number(cache.get(key) || 0);
    if (n >= MAX_PER_10_MIN) return reply('slow down');
    cache.put(key, String(n + 1), 600);
    const lock = LockService.getScriptLock();
    lock.waitLock(15000);
    try { store(d); } finally { lock.releaseLock(); }
    return reply('ok');
  } catch (err) {
    return reply('error');
  }
}

function doGet() {
  return reply('BlueFisch community stats receiver is running.');
}

function reply(t) { return ContentService.createTextOutput(t); }
function str(v, n) {
  let s = String(v == null ? '' : v).replace(/[\u0000-\u001f]/g, ' ').trim().slice(0, n || 40);
  return /^[=+\-@]/.test(s) ? "'" + s : s;   // never let a value turn into a formula
}
function num(v) { const x = Number(v); return isFinite(x) && v !== '' && v !== null ? x : ''; }
function n0(v) { const x = Number(v); return isFinite(x) ? Math.max(0, Math.min(x, 1e6)) : 0; }
function list(v) { return Array.isArray(v) ? v : (v && typeof v === 'object' ? Object.values(v) : []); }
function map(v) { return v && typeof v === 'object' && !Array.isArray(v) ? v : {}; }

function sheet(name) {
  const ss = SpreadsheetApp.getActive();
  let sh = ss.getSheetByName(name);
  if (!sh) {
    sh = ss.insertSheet(name);
    sh.getRange(1, 1, 1, HEAD[name].length).setValues([HEAD[name]]).setFontWeight('bold');
    sh.setFrozenRows(1);
  }
  return sh;
}

function add(name, rows) {
  if (!rows.length) return;
  const sh = sheet(name);
  sh.getRange(sh.getLastRow() + 1, 1, rows.length, rows[0].length).setValues(rows);
}

function store(d) {
  const now = new Date();
  const id = d.id, nick = str(d.nick, 24), v = str(d.v, 16);
  const c = map(d.catches), env = map(d.env), cfg = map(d.cfg), issues = map(d.issues);
  const rods = list(d.rods).slice(0, 20), unknown = list(d.unknown).slice(0, 15), rar = map(d.rarities);
  let fights = 0, onSum = 0, onN = 0, problems = 0;
  rods.forEach(r => {
    fights += n0(r.fights);
    if (num(r.onfish) !== '') { onSum += Number(r.onfish) * n0(r.fights); onN += n0(r.fights); }
  });
  Object.keys(issues).slice(0, 30).forEach(k => problems += n0(issues[k]));
  add('Sessions', [[now, id, nick, v, str(d.kind, 8), str(d.sess, 8), n0(d.mins), str(d.method, 10),
    n0(c.Rod) + n0(c.Spear) + n0(c.Harpoon), n0(c.Rod), n0(c.Spear), n0(c.Harpoon), n0(d.popups), fights,
    onN ? Math.round(onSum / onN * 10) / 10 : '', problems, unknown.length, n0(d.mutated),
    str(env.os, 16), str(env.screen, 12), num(env.dpi), str(env.roblox, 12),
    str(cfg.control, 12), str(cfg.special, 24), str(cfg.cast, 10), num(cfg.ocr), num(cfg.tune), str(cfg.theme, 12)]]);
  add('Rods', rods.map(r => {
    const e = map(r.ends);
    const known = n0(e.bargone) + n0(e.uigone) + n0(e.barlost) + n0(e.nofishline) + n0(e.nofish60);
    let all = 0;
    Object.keys(e).slice(0, 20).forEach(k => all += n0(e[k]));
    return [now, id, nick, v, str(r.name, 40), str(r.ench, 40), str(r.mode, 24), n0(r.fights), n0(r.popups),
      num(r.onfish), n0(e.bargone) + n0(e.uigone), n0(e.barlost), n0(e.nofishline), n0(e.nofish60), Math.max(0, all - known)];
  }));
  add('Issues', Object.keys(issues).slice(0, 30).map(k => [now, id, v, str(k, 32), n0(issues[k])]));
  add('Fish not in list', unknown.map(u => [now, id, v, str(map(u).t, 40), str(map(u).r, 20)]));
  add('Rarities', Object.keys(rar).slice(0, 30).map(k => [now, id, v, str(k, 20), n0(rar[k])]));
}

/** Run once from the editor: makes the sheets and the Dashboard. Safe to run again. */
function setup() {
  Object.keys(HEAD).forEach(sheet);
  const ss = SpreadsheetApp.getActive();
  let db = ss.getSheetByName('Dashboard');
  if (!db) db = ss.insertSheet('Dashboard', 0);
  db.clear();
  const cells = [
    ['A1', 'BlueFisch community stats'],
    ['A3', 'Players active, last 24 h'], ['B3', '=IFERROR(COUNTUNIQUE(FILTER(Sessions!B2:B, Sessions!A2:A > NOW()-1)), 0)'],
    ['A4', 'Players active, last 7 days'], ['B4', '=IFERROR(COUNTUNIQUE(FILTER(Sessions!B2:B, Sessions!A2:A > NOW()-7)), 0)'],
    ['A5', 'Players ever'], ['B5', '=IFERROR(COUNTUNIQUE(Sessions!B2:B), 0)'],
    ['A6', 'Hours fished, last 7 days'], ['B6', '=IFERROR(SUM(FILTER(Sessions!G2:G, Sessions!A2:A > NOW()-7)) / 60, 0)'],
    ['A7', 'Minigames, last 7 days'], ['B7', '=IFERROR(SUM(FILTER(Sessions!I2:I, Sessions!A2:A > NOW()-7)), 0)'],
    ['A8', 'Per hour, last 7 days'], ['B8', '=IFERROR(B7 / B6, 0)'],
    ['A9', 'Avg time on fish %, last 7 days'], ['B9', '=IFERROR(AVERAGE(FILTER(Sessions!O2:O, Sessions!A2:A > NOW()-7, Sessions!O2:O <> "")), "")'],

    ['A12', 'MOST USED RODS'],
    ['A13', '=IFERROR(QUERY(Rods!E2:O, "select E, sum(H), avg(J), sum(L), sum(M), sum(N) where E is not null group by E order by sum(H) desc limit 25 label sum(H) \'Fights\', avg(J) \'Avg time on fish %\', sum(L) \'Bar lost\', sum(M) \'No fish line\', sum(N) \'No fish 60 s\'", 0), "No data yet")'],

    ['H12', 'PROBLEMS BY VERSION'],
    ['H13', '=IFERROR(QUERY(Issues!C2:E, "select C, D, sum(E) where D is not null group by C, D order by C desc, sum(E) desc label C \'Version\', D \'Problem\', sum(E) \'Count\'", 0), "No data yet")'],

    ['L12', 'FISH NAMES NOT IN fish.txt'],
    ['L13', '=IFERROR(QUERY(\'Fish not in list\'!D2:E, "select D, E, count(D) where D is not null group by D, E order by count(D) desc limit 50 label D \'Read as\', E \'Rarity\', count(D) \'Times\'", 0), "No data yet")'],

    ['P12', 'PLAYERS'],
    ['P13', '=IFERROR(QUERY(Sessions!B2:O, "select B, C, max(D), sum(G), sum(I), avg(O) where B is not null group by B, C order by sum(I) desc limit 100 label B \'Install ID\', C \'Nickname\', max(D) \'Version\', sum(G) \'Minutes\', sum(I) \'Minigames\', avg(O) \'Avg time on fish %\'", 0), "No data yet")'],

    ['W12', 'VERSIONS IN USE (7 days)'],
    ['W13', '=IFERROR(QUERY(FILTER(Sessions!B2:D, Sessions!A2:A > NOW()-7), "select Col3, count(Col1) group by Col3 order by Col3 desc label Col3 \'Version\', count(Col1) \'Reports\'", 0), "No data yet")'],

    ['Z12', 'RARITIES'],
    ['Z13', '=IFERROR(QUERY(Rarities!D2:E, "select D, sum(E) where D is not null group by D order by sum(E) desc label D \'Rarity\', sum(E) \'Catches\'", 0), "No data yet")']
  ];
  cells.forEach(([a, val]) => {
    const r = db.getRange(a);
    if (String(val).charAt(0) === '=') r.setFormula(val); else r.setValue(val);
  });
  db.getRange('A1').setFontSize(16).setFontWeight('bold');
  ['A12', 'H12', 'L12', 'P12', 'W12', 'Z12'].forEach(a => db.getRange(a).setFontWeight('bold').setFontColor('#3b82f6'));
  db.getRange('B6:B9').setNumberFormat('0.0');
  db.setFrozenRows(1);
  SpreadsheetApp.flush();
}
