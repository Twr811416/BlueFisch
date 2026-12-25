/**
 * BlueFisch community stats - receiver and dashboard.
 *
 * Lives in a Google Sheet you own (Extensions > Apps Script). BlueFisch posts one small JSON
 * report per player twice in the first few minutes, then every 10 minutes and when they stop,
 * only if the player said yes. Each report also carries a short line per fight (rod, bar width,
 * steering values, time on the fish); every 30 minutes aggregate() turns those into the community
 * tuning that BlueFisch downloads (doGet ?q=tune). Crashes arrive as their own kind.
 * The script checks each report, keeps it to known fields and short values, rate-limits each
 * install ID, and adds rows to four sheets. The Dashboard sheet sums them up with formulas.
 * Apps Script never sees the sender's IP address, and nothing is stored that the report
 * did not contain.
 *
 * Setup: see README.md next to this file.
 */

const MAX_BYTES = 40000;          // a normal report is 1-3 KB, with 120 fight lines about 25 KB
const MAX_REQUESTS_PER_HOUR = 60; // rod fix requests from everyone together
const MAX_PER_10_MIN = 30;        // per install ID (a busy run sends a slip recording most fights)
const TUNE_MIN_PLAYERS = 3;       // community tuning only from this many different players
const TUNE_MIN_FIGHTS = 30;       //   and this many fights
const TUNE_DAYS = 30;             // fights older than this no longer count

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
  Rarities: ['Received', 'Install ID', 'Version', 'Rarity', 'Count'],
  'Lost fights': ['Received', 'Install ID', 'Nickname', 'Version', 'Rod', 'Enchantments', 'Mode', 'Control', 'Ended', 'Rows', 'Recording'],
  Fights: ['Received', 'Install ID', 'Version', 'Rod', 'Enchantments', 'Mode', 'Control', 'Bar width %', 'Kp', 'Kd',
    'Stopping', 'On fish %', 'Caught', 'Ended', 'Seconds', 'Notes landed', 'Notes caught',
    'Bar rise', 'Bar fall', 'Bar top speed'],
  'App runs': ['Received', 'Install ID', 'Nickname', 'Version', 'Last run ended', 'Last run minutes', 'Windows'],
  Crashes: ['Received', 'Install ID', 'Nickname', 'Version', 'Type', 'Message', 'Where', 'Line', 'Method', 'Rod',
    'Special rod', 'Control', 'Windows', 'AHK', 'End of log'],
  Shots: ['Received', 'Install ID', 'Nickname', 'Version', 'Why', 'Rod', 'Enchantments', 'Special rod', 'Picture',
    'Vision answer', 'File ID'],
  'Rod colours': ['Updated', 'Rod', 'Bar colours', 'Bar tolerance', 'Fish colours', 'Fish tolerance', 'Track colour', 'From'],
  Lessons: ['Received', 'Install ID', 'Nickname', 'Version', 'Rod', 'Enchantments', 'Mode', 'Control', 'On fish %',
    'Notes landed', 'Notes caught', 'Recording'],
  Reports: ['Received', 'Install ID', 'Nickname', 'Version', 'Why', 'Method', 'Rod', 'Special rod', 'Log'],
  Requests: ['Received', 'Install ID', 'Nickname', 'Version', 'Rod', 'Problem', 'Note', 'Rod in hand', 'Recording'],
  'Community tuning': ['Type', 'Rod', 'Enchantments', 'Control', 'Bar width %', 'Kp', 'Kd', 'Stopping', 'Fights',
    'Players', 'Best fights: on fish %', 'All fights: on fish %', 'Updated']
};
const MAX_FIGHT_BYTES = 150000;   // a lost fight's recording, sent as text
const MAX_SHOT_BYTES = 2000000;   // a picture of the minigame strip (PNG, base64)

function doPost(e) {
  try {
    const raw = (e && e.postData && e.postData.contents) || '';
    if (!raw || raw.length > MAX_SHOT_BYTES) return reply('rejected');
    const d = JSON.parse(raw);
    const big = d && (d.kind === 'fight' || d.kind === 'log' || d.kind === 'lesson' || d.kind === 'request');
    if (d && d.kind !== 'shot' && raw.length > (big ? MAX_FIGHT_BYTES : MAX_BYTES)) return reply('rejected');
    if (!d || !/^[0-9a-f]{16}$/.test(d.id || '')) return reply('rejected');
    const cache = CacheService.getScriptCache();
    const key = 'n' + d.id;
    const n = Number(cache.get(key) || 0);
    if (n >= MAX_PER_10_MIN) return reply('slow down');
    cache.put(key, String(n + 1), 600);
    if (d.kind === 'shot') return reply(handleShot(d));
    const lock = LockService.getScriptLock();
    lock.waitLock(15000);
    try {
      if (d.kind === 'fight') storeFight(d);
      else if (d.kind === 'crash') storeCrash(d);
      else if (d.kind === 'app') storeApp(d);
      else if (d.kind === 'log') storeLog(d);
      else if (d.kind === 'lesson') storeLesson(d);
      else if (d.kind === 'request') storeRequest(d);
      else store(d);
    } finally { lock.releaseLock(); }
    return reply('ok');
  } catch (err) {
    return reply('error');
  }
}

function doGet(e) {
  const q = (e && e.parameter) || {};
  if (q.q === 'tune') return reply(tuneText());
  if (q.q === 'dump') return reply(dump(q));
  if (q.q === 'shot') {
    const key = PropertiesService.getScriptProperties().getProperty('readKey');
    if (!key || String(q.key || '') !== key || !/^[\w-]{10,}$/.test(String(q.id || ''))) return reply('no');
    try { return reply(Utilities.base64Encode(DriveApp.getFileById(q.id).getBlob().getBytes())); } catch (e) { return reply('none'); }
  }
  return reply('BlueFisch community stats receiver is running.');
}

// the community tuning as plain lines for BlueFisch (cached 10 minutes)
function tuneText() {
  const cache = CacheService.getScriptCache();
  const hit = cache.get('tuneText');
  if (hit) return hit;
  const sh = SpreadsheetApp.getActive().getSheetByName('Community tuning');
  let out = '#bluefisch tune 1\n';
  if (sh && sh.getLastRow() > 1) {
    sh.getRange(2, 1, sh.getLastRow() - 1, 10).getValues().forEach(r => {
      out += r.map(v => String(v).replace(/[|\r\n]/g, ' ')).join('|') + '\n';
    });
  }
  const rc = SpreadsheetApp.getActive().getSheetByName('Rod colours');
  if (rc && rc.getLastRow() > 1) {
    const seen = {};
    rc.getRange(2, 1, rc.getLastRow() - 1, 6).getValues().reverse().forEach(r => {
      const rod = String(r[1]); if (!rod || seen[rod]) return; seen[rod] = 1;
      const b = String(r[2]).split(',')[0], f = String(r[4]).split(',')[0];
      if (/^0x[0-9A-F]{6}$/i.test(b) && /^0x[0-9A-F]{6}$/i.test(f))
        out += ['C', rod.replace(/[|\r\n]/g, ' '), b, Number(r[3]) || 14, f, Number(r[5]) || 14].join('|') + '\n';
    });
  }
  if (out.length < 90000) cache.put('tuneText', out, 600);
  return out;
}

function reply(t) { return ContentService.createTextOutput(t); }
function str(v, n) {
  let s = String(v == null ? '' : v).replace(/[\u0000-\u001f]/g, ' ').trim().slice(0, n || 40);
  return /^[=+\-@]/.test(s) ? "'" + s : s;   // never let a value turn into a formula
}
function num(v) { const x = Number(v); return isFinite(x) && v !== '' && v !== null ? x : ''; }
// a number only if it lies in lo..hi (anything else from a client is dropped)
function rng(v, lo, hi) { const x = num(v); return x !== '' && x >= lo && x <= hi ? x : ''; }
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
  } else {
    // a tab made before new columns were added: give them their headings
    const c0 = headerCol(sh), want = HEAD[name] || [];
    const have = sh.getRange(1, c0, 1, want.length).getValues()[0];
    want.forEach((h, k) => { if (have[k] === '' || have[k] === null) sh.getRange(1, c0 + k).setValue(h).setFontWeight('bold'); });
  }
  return sh;
}

// New rows start in the column the tab's header row starts in: if a column is ever inserted in
//   front (it happened on Fights), new rows still line up under their headers.
function headerCol(sh) {
  const first = sh.getRange(1, 1, 1, Math.min(sh.getLastColumn() || 1, 30)).getValues()[0];
  const i = first.findIndex(v => v !== '' && v !== null);
  return i < 0 ? 1 : i + 1;
}

function add(name, rows) {
  if (!rows.length) return;
  const sh = sheet(name);
  sh.getRange(sh.getLastRow() + 1, headerCol(sh), rows.length, rows[0].length).setValues(rows);
}

/**
 * Run this once from the editor (select repairShiftedRows, press Run) to line every tab up again
 *   after a column was inserted in front of the data: on each tab whose header row no longer starts
 *   in column A, the header and every row move back so they all start in column A. Rows that already
 *   start in column A are left as they are. Nothing is deleted except empty cells. It says what it
 *   changed when it finishes.
 */
function repairShiftedRows() {
  const ss = SpreadsheetApp.getActive(), done = [];
  Object.keys(HEAD).forEach(name => {
    const sh = ss.getSheetByName(name);
    if (!sh || sh.getLastRow() < 1) return;
    const vals = sh.getDataRange().getValues(), width = vals[0].length;
    let moved = 0;
    const out = vals.map(r => {
      const i = r.findIndex(v => v !== '' && v !== null);
      if (i <= 0) return r;
      moved++;
      const row = r.slice(i);
      while (row.length < width) row.push('');
      return row;
    });
    if (!moved) return;
    sh.getRange(1, 1, out.length, width).setValues(out);
    done.push(name + ': ' + moved + ' rows');
  });
  msg(done.length ? 'Lined up again - ' + done.join(', ') : 'Every tab was already lined up.');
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
  // one line per fight, for community tuning (values outside the self-tune's range are dropped)
  add('Fights', list(d.fl).slice(0, 150).map(map).filter(f =>
    num(f.kp) !== '' && f.kp >= 0.05 && f.kp <= 2 && num(f.kd) !== '' && f.kd >= 0 && f.kd <= 2
    && num(f.sd) !== '' && f.sd >= 0.2 && f.sd <= 10 && num(f.on) !== '' && f.on >= 0 && f.on <= 100)
    .map(f => [now, id, v, str(f.r, 40), str(f.e, 40), str(f.m, 24), str(f.c, 12), num(f.w), Number(f.kp), Number(f.kd),
      Number(f.sd), Number(f.on), f.ok == 0 ? 0 : 1, str(f.why, 16), num(f.s), num(f.nl), num(f.nc),
      // how the rod's bar moves, as BlueFisch measured it (track widths per second / per second^2)
      rng(f.au, 0.05, 50), rng(f.ad, 0.05, 50), rng(f.vm, 0.05, 20)]));
}

// a player's log, sent with a problem (only with diagnostic data set to Full)
function storeLog(d) {
  add('Reports', [[new Date(), d.id, str(d.nick, 24), str(d.v, 16), str(d.why, 24), str(d.method, 10), str(d.rod, 40),
    str(d.special, 24), logText(d.log)]]);
}

/**
 * Read access for whoever holds the key (setup() makes it and writes it on the Access tab):
 *   ?q=dump&key=KEY                 -> each tab with its row count
 *   ?q=dump&key=KEY&tab=Reports&n=5 -> the newest n rows of that tab (at most 500), tab separated
 * Anyone without the key gets nothing. Delete the 'readKey' script property and run setup()
 * again to change the key.
 */
function dump(q) {
  const key = PropertiesService.getScriptProperties().getProperty('readKey');
  if (!key || String(q.key || '') !== key) return 'no';
  const ss = SpreadsheetApp.getActive();
  if (!q.tab) return Object.keys(HEAD).map(n => { const sh = ss.getSheetByName(n); return n + '\t' + (sh ? Math.max(0, sh.getLastRow() - 1) : 0); }).join('\n');
  if (!HEAD[q.tab]) return 'unknown tab';
  const sh = ss.getSheetByName(q.tab);
  if (!sh || sh.getLastRow() < 2) return HEAD[q.tab].join('\t');
  const n = Math.max(1, Math.min(500, Number(q.n) || 20));
  const first = Math.max(2, sh.getLastRow() - n + 1);
  const rows = sh.getRange(first, 1, sh.getLastRow() - first + 1, HEAD[q.tab].length).getValues();
  const cell = v => (v instanceof Date ? Utilities.formatDate(v, 'UTC', "yyyy-MM-dd'T'HH:mm:ss'Z'") : String(v))
    .replace(/\t/g, ' ').replace(/\n/g, '\\n');
  return [HEAD[q.tab].join('\t')].concat(rows.map(r => r.map(cell).join('\t'))).join('\n');
}

// a fight the player played with Watch and learn on (its recording kept in the cell, 45 KB at most)
function storeLesson(d) {
  const csv = String(d.csv || '').replace(/^\uFEFF/, '').slice(0, 45000);
  if (!/^ms,/.test(csv)) return;
  add('Lessons', [[new Date(), d.id, str(d.nick, 24), str(d.v, 16), str(d.rod, 40), str(d.ench, 40), str(d.mode, 24),
    str(d.control, 12), num(d.on), num(d.nl), num(d.nc), csv]]);
}

/**
 * A picture of a minigame BlueFisch could not play: saved in a 'BlueFisch shots' Drive folder with a
 * row on the Shots tab; then, when a Gemini API key is set (script property 'geminiKey', free from
 * aistudio.google.com), the picture is described by the newest Flash model the key can use (picked
 * by geminiRankModels; 'geminiModel' set by hand is tried first), and
 * the colours go back to BlueFisch, which checks them against the picture before using
 * them, and onto the Rod colours tab, which the community file shares.
 */
function handleShot(d) {
  const png = String(d.png || '');
  if (!/^[A-Za-z0-9+\/=]+$/.test(png) || png.length < 200) return 'bad picture';
  const blob = Utilities.newBlob(Utilities.base64Decode(png), 'image/png',
    Utilities.formatDate(new Date(), Session.getScriptTimeZone(), 'yyyy-MM-dd_HH-mm-ss') + '_'
    + String(d.rod || 'rod').replace(/[^A-Za-z0-9' -]/g, '').slice(0, 30) + '_' + d.id.slice(0, 6) + '.png');
  const file = shotFolder().createFile(blob);
  let answer = '', colors = null;
  try { colors = askVision(png, d); answer = colors ? JSON.stringify(colors).slice(0, 400) : 'no key / no answer'; }
  catch (e) { answer = 'error: ' + String(e).slice(0, 200); }
  const lock = LockService.getScriptLock();
  lock.waitLock(15000);
  try {
    add('Shots', [[new Date(), d.id, str(d.nick, 24), str(d.v, 16), str(d.why, 24), str(d.rod, 40), str(d.ench, 40),
      str(d.special, 24), file.getUrl(), str(answer, 400), file.getId()]]);
    if (colors && d.rod)
      add('Rod colours', [[new Date(), str(d.rod, 40), colors.bar.join(','), 14, colors.fish.join(','), 14, colors.track || '', 'vision']]);
  } finally { lock.releaseLock(); }
  if (!colors) return 'stored';
  CacheService.getScriptCache().remove('tuneText');
  return 'colors\tbar=' + colors.bar.join(',') + '\tfish=' + colors.fish.join(',') + '\ttrack=' + (colors.track || '');
}

function shotFolder() {
  const props = PropertiesService.getScriptProperties();
  const id = props.getProperty('shotFolder');
  if (id) { try { return DriveApp.getFolderById(id); } catch (e) {} }
  const f = DriveApp.createFolder('BlueFisch shots');
  props.setProperty('shotFolder', f.getId());
  return f;
}

function hex(c) {
  if (!Array.isArray(c) || c.length < 3) return '';
  return '0x' + c.slice(0, 3).map(v => ('0' + Math.max(0, Math.min(255, Math.round(Number(v) || 0))).toString(16)).slice(-2)).join('').toUpperCase();
}

function askVision(png, d) {
  const props = PropertiesService.getScriptProperties();
  const keyV = props.getProperty('geminiKey');
  if (!keyV) return null;
  const fixed = props.getProperty('geminiModel');
  const prompt = 'This is a crop of the fishing minigame of the Roblox game Fisch. The horizontal track runs across the '
    + 'image between pixel rows ' + d.trackTop + ' and ' + d.trackBottom + ' (from the top). On the track is the player\'s BAR '
    + '(a wider block, often with arrows on it) and the FISH marker (a thin vertical line across the track, sometimes with a '
    + 'small fish icon above it, or a fish icon on the track). Give the exact colours of the bar\'s fill, of the fish marker '
    + 'where it crosses the track, and of the empty track. Answer only with JSON: {"found": true|false, "track_rgb": [r,g,b], '
    + '"bar_rgb": [[r,g,b], ... up to 3 shades], "fish_rgb": [[r,g,b], ... up to 3 shades]}. found is false if there is no minigame.';
  const ask = m => UrlFetchApp.fetch('https://generativelanguage.googleapis.com/v1beta/models/' + encodeURIComponent(m)
    + ':generateContent?key=' + encodeURIComponent(keyV), {
    method: 'post', contentType: 'application/json', muteHttpExceptions: true,
    payload: JSON.stringify({ contents: [{ parts: [{ text: prompt }, { inline_data: { mime_type: 'image/png', data: png } }] }],
      generationConfig: { response_mime_type: 'application/json', temperature: 0 } })
  });
  // Google retires models, and a retired one can stay on the key's model list ("no longer
  //   available to new users" - a 404): the one set by hand or used last first, then down the
  //   ranked list, skipping each that answers 404. The one that works is remembered.
  let order = [fixed, props.getProperty('geminiAuto')].filter(Boolean), ranked = null, tried = {}, res = null, model = '';
  for (let n = 0; n < 8; n++) {
    if (!order.length && !ranked) { ranked = geminiRankModels(keyV); order = ranked.slice(); }
    while (order.length && tried[order[0]]) order.shift();
    if (!order.length) break;
    model = order.shift();
    tried[model] = true;
    res = ask(model);
    if (res.getResponseCode() !== 404) break;
  }
  if (!res) throw new Error('no Gemini Flash model is available to this key');
  if (res.getResponseCode() === 200 && model !== fixed) props.setProperty('geminiAuto', model);
  if (res.getResponseCode() !== 200) throw new Error('vision ' + res.getResponseCode() + ' ' + res.getContentText().slice(0, 150));
  const body = JSON.parse(res.getContentText());
  const txt = (((body.candidates || [])[0] || {}).content || {}).parts;
  const j = JSON.parse(((txt || [])[0] || {}).text || '{}');
  if (!j.found) return null;
  const bar = (j.bar_rgb || []).map(hex).filter(Boolean).slice(0, 3);
  const fish = (j.fish_rgb || []).map(hex).filter(Boolean).slice(0, 3);
  if (!bar.length || !fish.length) return null;
  return { bar: bar, fish: fish, track: hex(j.track_rgb), model: model };
}

// the Flash models this key lists for pictures, best first (Google keeps a 'gemini-flash-latest'
//   name pointing at the newest; then the highest-numbered stable Flash)
function geminiRankModels(keyV) {
  const res = UrlFetchApp.fetch('https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000&key='
    + encodeURIComponent(keyV), { muteHttpExceptions: true });
  if (res.getResponseCode() !== 200) throw new Error('model list ' + res.getResponseCode() + ' ' + res.getContentText().slice(0, 150));
  const names = (JSON.parse(res.getContentText()).models || [])
    .filter(m => (m.supportedGenerationMethods || []).indexOf('generateContent') >= 0)
    .map(m => String(m.name || '').replace(/^models\//, ''))
    .filter(n => /^gemini-/.test(n) && /flash/.test(n) && !/(image|tts|audio|live|embed|thinking|8b)/.test(n));
  const ver = n => Number((n.match(/^gemini-(\d+(?:\.\d+)?)/) || [])[1] || 0);
  const rank = n => [n === 'gemini-flash-latest' ? 1 : 0, /(preview|exp)/.test(n) ? 0 : 1, /lite/.test(n) ? 0 : 1, ver(n), /\d{3}$/.test(n) ? 0 : 1];
  names.sort((a, b) => { const x = rank(a), y = rank(b); for (let i = 0; i < x.length; i++) if (x[i] !== y[i]) return y[i] - x[i]; return 0; });
  if (!names.length) throw new Error('no Gemini Flash model is available to this key');
  return names;
}

/**
 * Run this from the editor (select testVision, press Run) to check the Gemini key: it draws a
 * made-up minigame strip (grey track, red bar, yellow fish line), asks Gemini about it the same
 * way a real picture is asked, and shows what came back. Nothing is written to the sheet.
 */
function testVision() {
  const W = 400, H = 60, top = 20, bot = 40;
  const px = (x, y) => {
    if (y < top || y >= bot) return [30, 30, 30];        // background above / below the track
    if (x >= 237 && x < 243) return [254, 223, 65];      // fish line
    if (x >= 180 && x < 280) return [176, 39, 40];       // bar
    return [70, 70, 70];                                   // empty track
  };
  const png = Utilities.base64Encode(makePng(W, H, px));
  const keyV = PropertiesService.getScriptProperties().getProperty('geminiKey');
  if (!keyV) { msg('No Gemini key yet: Project Settings > Script properties > add geminiKey.'); return; }
  let out;
  try {
    const c = askVision(png, { trackTop: top, trackBottom: bot });
    out = c ? 'Gemini works (model ' + c.model + ').\n\nIt read: bar ' + c.bar.join(', ') + '   fish ' + c.fish.join(', ') + '   track ' + c.track
      + '\n(the test picture is bar 0xB02728, fish 0xFEDF41, track 0x464646)'
      : 'Gemini answered but found no minigame in the test picture - run it again.';
  } catch (e) { out = 'Gemini did not work: ' + String(e).slice(0, 300); }
  msg(out);
}

function msg(t) {
  Logger.log(t);
  try { SpreadsheetApp.getUi().alert(t); } catch (e) {}
}

// a small PNG (RGB, no compression) from a pixel function, for testVision
function makePng(w, h, px) {
  const raw = [];
  for (let y = 0; y < h; y++) { raw.push(0); for (let x = 0; x < w; x++) raw.push.apply(raw, px(x, y)); }
  const z = [0x78, 0x01];
  for (let i = 0; i < raw.length; i += 65535) {
    const n = Math.min(65535, raw.length - i);
    z.push(i + n >= raw.length ? 1 : 0, n & 255, n >> 8, ~n & 255, (~n >> 8) & 255);
    for (let j = 0; j < n; j++) z.push(raw[i + j]);
  }
  let a = 1, b = 0;
  for (let i = 0; i < raw.length; i++) { a = (a + raw[i]) % 65521; b = (b + a) % 65521; }
  z.push(b >> 8, b & 255, a >> 8, a & 255);
  const crcT = [];
  for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; crcT[n] = c >>> 0; }
  const u32 = v => [(v >>> 24) & 255, (v >>> 16) & 255, (v >>> 8) & 255, v & 255];
  const chunk = (type, data) => {
    const td = type.split('').map(ch => ch.charCodeAt(0)).concat(data);
    let c = 0xFFFFFFFF;
    for (let i = 0; i < td.length; i++) c = crcT[(c ^ td[i]) & 255] ^ (c >>> 8);
    return u32(data.length).concat(td, u32((c ^ 0xFFFFFFFF) >>> 0));
  };
  const bytes = [137, 80, 78, 71, 13, 10, 26, 10]
    .concat(chunk('IHDR', u32(w).concat(u32(h), [8, 2, 0, 0, 0])), chunk('IDAT', z), chunk('IEND', []));
  return bytes.map(v => (v > 127 ? v - 256 : v));
}

// how a player's previous BlueFisch run ended (sent when it starts again); only known wordings
const APP_ENDS = ['closed', 'crashed or killed', 'Windows shut down', 'Windows log off', 'script error', 'not recorded', 'other'];
function storeApp(d) {
  const how = APP_ENDS.indexOf(String(d.how)) >= 0 ? String(d.how) : 'other';
  add('App runs', [[new Date(), d.id, str(d.nick, 24), str(d.v, 16), how, rng(d.mins, 0, 100000), str(d.os, 16)]]);
}

function storeCrash(d) {
  add('Crashes', [[new Date(), d.id, str(d.nick, 24), str(d.v, 16), str(d.type, 20), str(d.msg, 300), str(d.what, 60),
    num(d.line), str(d.method, 10), str(d.rod, 40), str(d.special, 24), str(d.control, 12), str(d.os, 16), str(d.ahk, 12),
    logText(d.log)]]);
}

// the log keeps its line breaks; like str(), it can never start a formula
function logText(v) {
  const s = String(v == null ? '' : v).replace(/\r/g, '').replace(/[\u0000-\u0009\u000b-\u001f]/g, ' ').slice(-30000);
  return /^[=+\-@]/.test(s) ? "'" + s : s;
}

/**
 * Every 30 minutes (setup() adds the trigger): the community tuning from the last TUNE_DAYS days of fights.
 * Groups: each rod with its enchantments, each rod with any enchantments ('*'), and normal rods by
 * bar width in 5% steps - each per control mode. A group counts once TUNE_MIN_PLAYERS players and
 * TUNE_MIN_FIGHTS fights are in it; its values are the medians of its best quarter of fights
 * (by time on the fish, caught fights first), so one lucky or broken setup cannot decide it.
 */
function aggregate() {
  const ss = SpreadsheetApp.getActive();
  const src = ss.getSheetByName('Fights');
  if (!src || src.getLastRow() < 2) return;
  // keep the sheet well under Google's size limit: the oldest rows go past 200,000
  if (src.getLastRow() > 200001) src.deleteRows(2, src.getLastRow() - 150001);
  const n = Math.min(src.getLastRow() - 1, 60000);
  const rows = src.getRange(src.getLastRow() - n + 1, 1, n, 15).getValues();
  const since = Date.now() - TUNE_DAYS * 86400000;
  const groups = {};
  const put = (key, meta, f) => { (groups[key] = groups[key] || { meta: meta, f: [] }).f.push(f); };
  rows.forEach(r => {
    const t = r[0] instanceof Date ? r[0].getTime() : 0;
    if (t < since) return;
    const f = { id: r[1], kp: Number(r[8]), kd: Number(r[9]), sd: Number(r[10]), on: Number(r[11]), ok: Number(r[12]) };
    if (!isFinite(f.kp) || !isFinite(f.kd) || !isFinite(f.sd) || !isFinite(f.on)) return;
    const rod = String(r[3]), ench = String(r[4]), mode = String(r[5]), ctl = String(r[6]), bar = Number(r[7]);
    if (rod && rod !== '(not read)') {
      put('R|' + rod + '|' + ench + '|' + ctl, ['R', rod, ench, ctl, ''], f);
      put('R|' + rod + '|*|' + ctl, ['R', rod, '*', ctl, ''], f);
    }
    if (mode === 'None' && isFinite(bar) && bar > 0) {
      const b = Math.round(bar / 5) * 5;
      put('W|' + b + '|' + ctl, ['W', '', '', ctl, b], f);
    }
  });
  const med = a => { const s = a.slice().sort((x, y) => x - y), m = s.length >> 1; return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2; };
  const avg = a => a.reduce((x, y) => x + y, 0) / a.length;
  const r3 = x => Math.round(x * 1000) / 1000;
  const out = [];
  const now = new Date();
  Object.keys(groups).sort().forEach(k => {
    const g = groups[k], fs = g.f;
    const players = new Set(fs.map(f => f.id)).size;
    if (players < TUNE_MIN_PLAYERS || fs.length < TUNE_MIN_FIGHTS) return;
    const best = fs.slice().sort((a, b) => (b.ok - a.ok) || (b.on - a.on)).slice(0, Math.max(5, Math.ceil(fs.length / 4)));
    out.push(g.meta.concat([r3(med(best.map(f => f.kp))), r3(med(best.map(f => f.kd))), r3(med(best.map(f => f.sd))),
      fs.length, players, Math.round(avg(best.map(f => f.on)) * 10) / 10, Math.round(avg(fs.map(f => f.on)) * 10) / 10, now]));
  });
  const sh = sheet('Community tuning');
  if (sh.getLastRow() > 1) sh.getRange(2, 1, sh.getLastRow() - 1, HEAD['Community tuning'].length).clearContent();
  if (out.length) sh.getRange(2, 1, out.length, out[0].length).setValues(out);
  CacheService.getScriptCache().remove('tuneText');
}

// A lost fight: the recording goes to a 'BlueFisch fights' folder in your Drive, a row links to it
function storeFight(d) {
  const csv = String(d.csv || '').replace(/^\uFEFF/, '').slice(0, 120000);
  if (!/^ms,/.test(csv)) return;
  const name = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), 'yyyy-MM-dd_HH-mm-ss') + '_'
    + String(d.rod || 'rod').replace(/[^A-Za-z0-9' -]/g, '').slice(0, 30) + '_' + d.id.slice(0, 6) + '.csv';
  const file = fightFolder().createFile(name, csv, MimeType.CSV);
  add('Lost fights', [[new Date(), d.id, str(d.nick, 24), str(d.v, 16), str(d.rod, 40), str(d.ench, 40), str(d.mode, 24),
    str(d.control, 12), str(d.why, 16), Math.max(0, csv.split('\n').length - 2), file.getUrl()]]);
}

// a player asking for a rod to be fixed or supported (About > Request a rod fix in the app), with
//   their last fight's recording when they ticked the box for it
function storeRequest(d) {
  // anyone can send these, so: a cap on all requests together (a made-up install ID gets past the
  //   per-install one), and only a well-formed recording is kept
  const cache = CacheService.getScriptCache();
  const all = Number(cache.get('requestsHour') || 0);
  if (all >= MAX_REQUESTS_PER_HOUR) return;
  cache.put('requestsHour', String(all + 1), 3600);
  const csv = cleanRecording(d.csv);
  let link = '';
  if (csv) {
    const name = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), 'yyyy-MM-dd_HH-mm-ss') + '_request_'
      + String(d.rod || 'rod').replace(/[^A-Za-z0-9' -]/g, '').slice(0, 30) + '_' + d.id.slice(0, 6) + '.csv';
    link = fightFolder().createFile(name, csv, MimeType.CSV).getUrl();
  }
  add('Requests', [[new Date(), d.id, str(d.nick, 24), str(d.v, 16), str(d.rod, 60), str(d.problem, 40),
    str(noLinks(d.note), 400), str(d.inhand, 60), link]]);
}

// a fight recording as BlueFisch writes it - a header, then rows of numbers (a few cells are a
//   plain word, and the last line can be a note like "report taken here") - or nothing. Every cell
//   is a number or letters/digits/spaces only, so it can't hold a formula or a script when the file
//   is opened (in Sheets a cell starting with = + - or @ would be one).
function cleanRecording(raw) {
  const lines = String(raw || '').replace(/^\uFEFF/, '').replace(/\r/g, '').split('\n');
  if (!/^ms,[A-Za-z,]+$/.test(lines[0] || '')) return '';
  const out = [lines[0]];
  for (let i = 1; i < lines.length && out.length <= 2000; i++) {
    const ln = lines[i].trim();
    if (ln === '') continue;
    const ok = ln.split(',').every(c => c === '' || /^-?\d+(\.\d+)?$/.test(c) || /^[A-Za-z][A-Za-z0-9 %().]{0,40}$/.test(c));
    if (!ok) return '';
    out.push(ln);
  }
  return out.length > 1 ? out.join('\n') : '';
}

// links and invites out of free text (a request note is only ever read by you)
function noLinks(t) {
  return String(t || '').replace(/(https?:\/\/|www\.)\S+/gi, '[link removed]')
    .replace(/\b(discord\.gg|discord(app)?\.com\/invite|bit\.ly|t\.me)\/\S+/gi, '[link removed]');
}

function fightFolder() {
  const props = PropertiesService.getScriptProperties();
  const id = props.getProperty('fightFolder');
  if (id) { try { return DriveApp.getFolderById(id); } catch (e) {} }
  const f = DriveApp.createFolder('BlueFisch fights');
  props.setProperty('fightFolder', f.getId());
  return f;
}

/** Run once from the editor: makes the sheets and builds the Dashboard. Safe to run again. */
function setup() {
  const ss = SpreadsheetApp.getActive();
  Object.keys(HEAD).forEach(n => {
    const sh = sheet(n);
    sh.getRange(1, 1, 1, HEAD[n].length).setValues([HEAD[n]])   // new columns get their names too
      .setFontWeight('bold').setBackground('#1d3152').setFontColor('#ffffff');
    sh.setTabColor('#475569');
  });
  fightFolder();   // makes the Drive folder now (and asks for Drive access once)
  shotFolder();
  // the key for read access (?q=dump), shown on the Access tab - only you can open this sheet
  const props = PropertiesService.getScriptProperties();
  if (!props.getProperty('readKey')) props.setProperty('readKey', Utilities.getUuid().replace(/-/g, ''));
  let acc = ss.getSheetByName('Access');
  if (!acc) acc = ss.insertSheet('Access');
  acc.clear();
  acc.getRange(1, 1, 3, 2).setValues([['Read key', props.getProperty('readKey')],
    ['Read link', ScriptApp.getService().getUrl() + '?q=dump&key=' + props.getProperty('readKey')],
    ['Note', 'Anyone with this key can read the tabs. To change it: Project Settings > Script properties > delete readKey, then run setup again.']]);
  // community tuning: aggregate() every 30 minutes (any older timer for it is replaced)
  ScriptApp.getProjectTriggers().filter(t => t.getHandlerFunction() === 'aggregate').forEach(t => ScriptApp.deleteTrigger(t));
  ScriptApp.newTrigger('aggregate').timeBased().everyMinutes(30).create();
  aggregate();
  const old = ss.getSheetByName('Sheet1');
  if (old && old.getLastRow() === 0 && ss.getSheets().length > 1) ss.deleteSheet(old);

  // per-day totals for the chart, out of sight
  let calc = ss.getSheetByName('Calc');
  if (!calc) calc = ss.insertSheet('Calc');
  calc.clear();
  calc.getRange('A1').setFormula('=IFERROR(QUERY(Sessions!A2:I, "select toDate(A), sum(I) where A is not null group by toDate(A) order by toDate(A) label toDate(A) \'Day\', sum(I) \'Minigames\'", 0), {"Day", "Minigames"})');
  calc.hideSheet();

  let db = ss.getSheetByName('Dashboard');
  if (!db) db = ss.insertSheet('Dashboard', 0);
  buildDashboard(db, calc);
  ss.setActiveSheet(db);
  ss.moveActiveSheet(1);
  db.setTabColor('#3ba8ff');
  SpreadsheetApp.flush();
}

function buildDashboard(db, calc) {
  const BG = '#0a1222', CARD = '#112039', CARD2 = '#0e1a2f', HEADC = '#1a2d52', LINE = '#1d3152';
  const TEXT = '#d3e4ff', MUTED = '#7e9ac4', ACCENT = '#3ba8ff';
  const all = db.getRange(1, 1, db.getMaxRows(), db.getMaxColumns());
  db.getCharts().forEach(c => db.removeChart(c));
  db.getBandings().forEach(b => b.remove());
  db.setConditionalFormatRules([]);
  all.breakApart();
  db.clear();
  all.setBackground(BG).setFontColor(TEXT).setFontFamily('Roboto').setFontSize(10).setVerticalAlignment('middle');
  db.setHiddenGridlines(true);

  // columns: gutter, six card / table columns, gutter, six chart / side columns
  db.setColumnWidth(1, 20);
  for (let c = 2; c <= 7; c++) db.setColumnWidth(c, 168);
  db.setColumnWidth(8, 24);
  for (let c = 9; c <= 14; c++) db.setColumnWidth(c, 118);
  db.setColumnWidth(15, 20);

  // title
  db.setRowHeight(1, 14);
  db.getRange('B2:N2').merge().setValue('BlueFisch  ·  Community stats').setFontSize(20).setFontWeight('bold').setFontColor('#ffffff');
  db.setRowHeight(2, 46);
  db.getRange('B3:N3').merge().setValue('Live totals from players who set "Send diagnostic data" to Basic or Full. Raw rows are in the tabs at the bottom.').setFontColor(MUTED);
  db.setRowHeight(4, 18);

  // stat cards
  const since = (d) => '">"&(NOW()-' + d + ')';
  const cards = [
    ['ACTIVE TODAY', '=COUNTUNIQUEIFS(Sessions!B2:B, Sessions!A2:A, ' + since(1) + ')', 'players, last 24 hours', '0'],
    ['ACTIVE THIS WEEK', '=COUNTUNIQUEIFS(Sessions!B2:B, Sessions!A2:A, ' + since(7) + ')', 'players, last 7 days', '0'],
    ['PLAYERS EVER', '=COUNTUNIQUEIFS(Sessions!B2:B, Sessions!B2:B, "<>")', 'since stats began', '0'],
    ['HOURS FISHED', '=SUMIFS(Sessions!G2:G, Sessions!A2:A, ' + since(7) + ') / 60', 'all players, last 7 days', '0.0'],
    ['CATCHES PER HOUR', '=IFERROR(SUMIFS(Sessions!I2:I, Sessions!A2:A, ' + since(7) + ') / (SUMIFS(Sessions!G2:G, Sessions!A2:A, ' + since(7) + ') / 60), 0)', 'minigames, last 7 days', '0'],
    ['TIME ON FISH', '=IFERROR(AVERAGEIFS(Sessions!O2:O, Sessions!A2:A, ' + since(7) + ', Sessions!O2:O, "<>") / 100, "–")', 'average rod fight, 7 days', '0.0%']
  ];
  cards.forEach(([label, f, note, fmt], i) => {
    const col = 2 + i;
    db.getRange(5, col).setValue(label).setFontSize(9).setFontWeight('bold').setFontColor(MUTED).setVerticalAlignment('bottom');
    db.getRange(6, col).setFormula(f).setFontSize(24).setFontWeight('bold').setFontColor('#ffffff').setNumberFormat(fmt).setHorizontalAlignment('left');
    db.getRange(7, col).setValue(note).setFontSize(9).setFontColor(MUTED).setVerticalAlignment('top');
  });
  db.getRange('B5:G7').setBackground(CARD).setBorder(true, true, true, true, true, false, BG, SpreadsheetApp.BorderStyle.SOLID_THICK);
  db.getRange('B5:G5').setBorder(true, null, null, null, null, null, ACCENT, SpreadsheetApp.BorderStyle.SOLID_MEDIUM);
  db.setRowHeight(5, 30); db.setRowHeight(6, 46); db.setRowHeight(7, 26); db.setRowHeight(8, 22);

  // a table: title, a QUERY that spills from its header row, banding over its rows
  const table = (row, col, title, formula, headers, rows, fmts) => {
    db.getRange(row, col).setValue(title).setFontSize(11).setFontWeight('bold').setFontColor(ACCENT);
    db.getRange(row + 1, col).setFormula('=IFERROR(' + formula + ', {"' + headers.join('", "') + '"})');
    const r = db.getRange(row + 1, col, rows + 1, headers.length);
    // alternate the row colours by hand: Sheets' own banding refuses tables placed side by side
    const colours = [];
    for (let i = 0; i <= rows; i++) colours.push(new Array(headers.length).fill(i === 0 ? HEADC : (i % 2 ? CARD2 : CARD)));
    r.setBackgrounds(colours);
    db.getRange(row + 1, col, 1, headers.length).setFontWeight('bold').setFontColor('#ffffff').setFontSize(9);
    r.setBorder(null, null, true, null, null, null, LINE, SpreadsheetApp.BorderStyle.SOLID);
    (fmts || []).forEach(([c, f]) => db.getRange(row + 2, col + c, rows, 1).setNumberFormat(f).setHorizontalAlignment('right'));
    return db.getRange(row + 2, col, rows, headers.length);
  };
  const q = (src, sql) => 'QUERY(' + src + ', "' + sql.replace(/"/g, '""') + '", 0)';

  const rods = table(9, 2, 'MOST USED RODS',
    q('Rods!E2:O', "select E, sum(H), avg(J), sum(L), sum(M), sum(N) where E is not null group by E order by sum(H) desc limit 25 label E 'Rod', sum(H) 'Fights', avg(J) 'Time on fish %', sum(L) 'Bar lost', sum(M) 'No fish line', sum(N) 'No fish 60 s'"),
    ['Rod', 'Fights', 'Time on fish %', 'Bar lost', 'No fish line', 'No fish 60 s'], 25, [[1, '0'], [2, '0.0'], [3, '0'], [4, '0'], [5, '0']]);

  table(38, 2, 'PROBLEMS BY VERSION',
    q('Issues!C2:E', "select C, D, sum(E) where D is not null group by C, D order by C desc, sum(E) desc limit 25 label C 'Version', D 'Problem', sum(E) 'Count'"),
    ['Version', 'Problem', 'Count'], 25, [[2, '0']]);
  table(38, 5, 'FISH NAMES NOT IN fish.txt',
    q("'Fish not in list'!D2:E", "select D, E, count(D) where D is not null group by D, E order by count(D) desc limit 25 label D 'Read as', E 'Rarity', count(D) 'Times'"),
    ['Read as', 'Rarity', 'Times'], 25, [[2, '0']]);
  table(38, 9, 'VERSIONS IN USE  ·  7 DAYS',
    q('FILTER(Sessions!B2:D, Sessions!A2:A > NOW()-7)', "select Col3, count(Col1) group by Col3 order by Col3 desc label Col3 'Version', count(Col1) 'Reports'"),
    ['Version', 'Reports'], 25, [[1, '0']]);
  table(38, 12, 'RARITIES CAUGHT',
    q('Rarities!D2:E', "select D, sum(E) where D is not null group by D order by sum(E) desc label D 'Rarity', sum(E) 'Catches'"),
    ['Rarity', 'Catches'], 25, [[1, '0']]);

  table(67, 2, 'PLAYERS',
    q('Sessions!B2:O', "select B, C, max(D), sum(G), sum(I), avg(O) where B is not null group by B, C order by sum(I) desc limit 50 label B 'Install ID', C 'Nickname', max(D) 'Version', sum(G) 'Minutes', sum(I) 'Minigames', avg(O) 'Time on fish %'"),
    ['Install ID', 'Nickname', 'Version', 'Minutes', 'Minigames', 'Time on fish %'], 50, [[3, '0'], [4, '0'], [5, '0.0']]);

  // time on the fish: red below 70 %, amber around 82 %, green from 95 %
  const heat = (rng) => SpreadsheetApp.newConditionalFormatRule()
    .setGradientMinpointWithValue('#7f1d1d', SpreadsheetApp.InterpolationType.NUMBER, '70')
    .setGradientMidpointWithValue('#78350f', SpreadsheetApp.InterpolationType.NUMBER, '82')
    .setGradientMaxpointWithValue('#14532d', SpreadsheetApp.InterpolationType.NUMBER, '95')
    .setRanges([rng]).build();
  db.setConditionalFormatRules([heat(db.getRange('D11:D35')), heat(db.getRange('G69:G118'))]);

  // charts in the same colours
  const style = (b, title) => b
    .setOption('title', title)
    .setOption('titleTextStyle', { color: TEXT, fontSize: 13, bold: true })
    .setOption('backgroundColor', BG)
    .setOption('chartArea', { backgroundColor: CARD2, left: 60, top: 40, width: '82%', height: '72%' })
    .setOption('legend', { position: 'none' })
    .setOption('colors', [ACCENT])
    .setOption('hAxis', { textStyle: { color: MUTED }, gridlines: { color: LINE }, baselineColor: LINE })
    .setOption('vAxis', { textStyle: { color: MUTED }, gridlines: { color: LINE }, baselineColor: LINE, minValue: 0 })
    .setOption('width', 700).setOption('height', 560);
  db.insertChart(style(db.newChart().asColumnChart().addRange(calc.getRange('A1:B400')).setPosition(9, 9, 0, 0), 'Minigames per day').build());
  db.insertChart(style(db.newChart().asBarChart().addRange(db.getRange('B10:C35')).setPosition(67, 9, 0, 0), 'Fights per rod').build());
}
