// BlueFisch's fight pipeline for the rod lab: LINE-FOR-LINE copies of the AutoHotkey modules in
//   BlueFisch.Main.ahk, so the lab can run BlueFisch in the page. Never change logic here alone:
//   change the AutoHotkey function, copy the change here, and run tools/sandbox/parity.py, which
//   feeds both the same inputs and fails on any difference.
//
//   see      <- BfSee / BfSeeRowsHit / BfSeeStepRows / BfSeeMean  (PERCEPTION)
//   makeVel  <- BfVel(barX, fishX, t, vs, zeroFish)  (SPEEDS)
//   BfSteer  <- BfSteer(st, prm)          (STEERING)
//   BfTrk    <- BfTrk / BfTrkStep / BfTrkPct (STATE ESTIMATION)
//
// AutoHotkey details kept on purpose: Round() rounds halves away from zero, and integer keys.
(function (root) {
  'use strict';
  const ahkRound = (x) => (x < 0 ? -Math.round(-x) : Math.round(x));

  // ---- PERCEPTION (base reader) --------------------------------------------------------------
  //   pix: the capture as a Uint32Array (W x H, top-down, 0xAARRGGBB like a Windows DIB)
  const SEE_PRM = { markT: 30, markRows: 4, sideRows: 5, nomT: 0.3, nomE: 0.4, markMaxW: 14, edgeT: 42, edgeRows: 5, blobW: 0.05, endPen: 40, pairBonus: 20, midBonus: 15, wPen: 1.5, inPen: 0.25 };
  const lum = (c) => ((c >>> 16) & 255) + ((c >>> 8) & 255) + (c & 255);
  // AutoHotkey keeps fractional object keys as text ("108.500000") and lists them alphabetically
  const akey = (x) => (Number.isInteger(x) ? x.toFixed(6) : x.toFixed(6));

  function seeRowsHit(pix, rb, W, cs, ce, d, T, pol) {
    let hits = 0;
    for (const base of rb) {
      let x = Math.max(d, cs - 1);
      while (x <= Math.min(W - 1 - d, ce + 1)) {
        const v = lum(pix[base + x]), a = lum(pix[base + x - d]), b = lum(pix[base + x + d]);
        if ((pol < 0 && v < a - T && v < b - T) || (pol > 0 && v > a + T && v > b + T)) { hits++; break; }
        x++;
      }
    }
    return hits;
  }

  function seeStepRows(pix, rb, x, T, sg) {
    let k = 0;
    for (const base of rb) {
      const g = lum(pix[base + x + 2]) - lum(pix[base + x - 2]);
      k += (sg > 0) ? (g >= T ? 1 : 0) : (g <= -T ? 1 : 0);
    }
    return k;
  }

  function seeMean(S, W, n, a, b) {
    a = Math.max(0, ahkRound(a)); b = Math.min(W - 1, ahkRound(b));
    if (b < a) return 0;
    return (S[b + 1] - S[a]) / ((b - a + 1) * n);
  }

  function see(pix, W, H, wPrior, lastFx) {
    const fr = [0.15, 0.3, 0.45, 0.55, 0.7, 0.85], n = 6;
    const out = { barL: -1, barR: -1, fish: -1, score: 0, marks: [], edges: [] };
    if (!pix || W < 60 || W > 8000 || H < 6) return out;
    const prm = SEE_PRM;
    const sc = W / 776, d = Math.max(5, ahkRound(7 * sc)), m = Math.max(3, ahkRound(6 * sc));
    const rb = fr.map((f) => ahkRound((H - 1) * f) * W);
    const r1 = rb[0], r2 = rb[3], r3 = rb[5];
    const P = new Array(W);
    for (let x = 0; x < W; x++) P[x] = (lum(pix[r1 + x]) + lum(pix[r2 + x]) + lum(pix[r3 + x])) * 2;
    const Pc = new Array(W + 1); Pc[0] = 0;
    for (let i = 1; i <= W; i++) Pc[i] = Pc[i - 1] + P[i - 1];
    const T = prm.markT, Tp = T * n * prm.nomT, maxW = prm.markMaxW * sc;
    let marks = [], cs = -1, cpol = 0, ce = 0;
    for (let x = d; x <= W - d; x++) {
      let pol = 0;
      if (x < W - d) {
        const v = P[x], a = P[x - d], b = P[x + d];
        pol = (v < a - Tp && v < b - Tp) ? -1 : (v > a + Tp && v > b + Tp) ? 1 : 0;
      }
      if (pol !== 0 && cs >= 0 && pol === cpol && x - ce <= 2) ce = x;
      else {
        if (cs >= 0 && ce - cs <= maxW) {
          const hits = seeRowsHit(pix, rb, W, cs, ce, d, T, cpol);
          if (hits >= prm.markRows) marks.push({ x: (cs + ce) / 2, pol: cpol, hits });
        }
        cs = (pol !== 0) ? x : -1; ce = x; cpol = pol;
      }
    }
    if (marks.length > 1) {
      const mg = []; let i = 0;
      while (i < marks.length) {
        let j = i;
        while (j < marks.length - 1 && marks[j + 1].x - marks[j].x <= 2 * d + 2 && marks[j + 1].pol !== marks[j].pol) j++;
        if (j === i) mg.push(marks[i]);
        else {
          let hb = 0;
          for (let q = i; q <= j; q++) hb = Math.max(hb, marks[q].hits);
          mg.push({ x: (marks[i].x + marks[j].x) / 2, pol: 0, hits: hb, rim: 1 });
        }
        i = j + 1;
      }
      marks = mg;
    }
    const Te = prm.edgeT, edges = []; let es = -1, ee = 0, esg = 0;
    for (let x = 2; x <= W - 2; x++) {
      let sg = 0;
      if (x < W - 2) {
        const g = P[x + 2] - P[x - 2];
        if (Math.abs(g) >= Te * n * prm.nomE && seeStepRows(pix, rb, x, Te, g > 0 ? 1 : -1) >= prm.edgeRows) sg = (g > 0) ? 1 : -1;
      }
      if (sg !== 0 && es >= 0 && sg === esg && x - ee <= 3) ee = x;
      else {
        if (es >= 0) edges.push({ x: (es + ee) / 2, sg: esg });
        es = (sg !== 0) ? x : -1; ee = x; esg = sg;
      }
    }
    const str = new Map(), kind = new Map(), feats = [], xs = new Map();
    for (const mk of marks) {
      feats.push(mk.x);
      if (!mk.rim && mk.hits >= prm.sideRows) { const k = akey(mk.x); str.set(k, 60 * mk.hits / n); kind.set(k, mk.pol); xs.set(k, mk.x); }
    }
    for (const e of edges) {
      feats.push(e.x); let blob = false;
      for (const f of edges)
        if (f.sg === -e.sg && Math.abs(f.x - e.x) < prm.blobW * W) {
          const lo = Math.min(e.x, f.x), hi = Math.max(e.x, f.x);
          if (Math.abs(P[Math.max(0, ahkRound(lo - m))] - P[Math.min(W - 1, ahkRound(hi + m))]) < 25 * n) blob = true;
        }
      if (!blob) {
        const step = Math.abs(P[Math.min(W - 1, ahkRound(e.x + m))] - P[Math.max(0, ahkRound(e.x - m))]) / n;
        const k = akey(e.x);
        str.set(k, Math.max(str.has(k) ? str.get(k) : 0, Math.min(60, step * 0.6))); xs.set(k, e.x);
      }
    }
    // the candidates in AutoHotkey's order: 0, the stored places alphabetically as text, W-1
    const cand = [{ x: 0, k: null }].concat([...str.keys()].sort().map((k) => ({ x: xs.get(k), k })), [{ x: W - 1, k: null }]);
    let best = null, bA = -1, bB = -1;
    const sOf = (c) => (c.k !== null && str.has(c.k)) ? str.get(c.k) : 0;
    const kOf = (c) => (c.k !== null && kind.has(c.k)) ? kind.get(c.k) : undefined;
    for (const ca of cand) for (const cb of cand) {
      const a = ca.x, b = cb.x, bw = b - a;
      if (bw < 0.05 * W || bw > 0.98 * W) continue;
      if (wPrior > 0 && best !== null && 120 + prm.pairBonus + prm.midBonus - prm.wPen * Math.abs(bw - wPrior) <= best) continue;
      const atL = (a <= 0.01 * W) ? 1 : 0, atR = (b >= 0.99 * W) ? 1 : 0;
      let sco = sOf(ca) + sOf(cb) - (atL + atR) * prm.endPen;
      if (!atL && !atR) sco -= 0.5 * Math.abs(seeMean(Pc, W, n, a - 3 * m, a - m) - seeMean(Pc, W, n, b + m, b + 3 * m));
        sco -= prm.inPen * Math.abs(seeMean(Pc, W, n, a + m, a + 3 * m) - seeMean(Pc, W, n, b - 3 * m, b - m));
      const ka = kOf(ca), kb = kOf(cb);
      if (ka !== undefined && kb !== undefined && ka === kb) sco += prm.pairBonus;
      const cm = (a + b) / 2;
      for (const f of feats) if (f > a + m && f < b - m && Math.abs(f - cm) <= Math.max(4, 0.02 * bw)) { sco += prm.midBonus; break; }
      if (wPrior > 0) sco -= prm.wPen * Math.abs(bw - wPrior);
      if (best === null || sco > best) { best = sco; bA = a; bB = b; }
    }
    if (bA >= 0) { out.barL = bA; out.barR = bB; out.score = best; }
    let fx = -1, fh = 0; const mid = (bA >= 0) ? (bA + bB) / 2 : -1;
    for (let pass = 1; pass <= 2; pass++) {
      for (const mk of marks) {
        if (bA >= 0 && (Math.abs(mk.x - bA) <= d + 3 || Math.abs(mk.x - bB) <= d + 3)) continue;
        if (pass === 1 && mid >= 0 && Math.abs(mk.x - mid) <= 10 * sc) continue;
        if (mk.hits > fh || (mk.hits === fh && lastFx >= 0 && Math.abs(mk.x - lastFx) < Math.abs(fx - lastFx))) { fx = mk.x; fh = mk.hits; }
      }
      if (fx >= 0) break;
    }
    out.fish = fx; out.marks = marks; out.edges = edges;
    return out;
  }

  // ---- SPEEDS (the fight loop's velocity smoothing) -------------------------------------------
  function makeVel() {
    let pb = -1, pf = -1, pt = 0, bv = 0, fv = 0;
    function vel(barX, fishX, t, vs, zeroFish) {
      if (barX === 'reset') { pb = -1; pf = -1; pt = 0; bv = 0; fv = 0; return; }
      let dt = 0;
      if (pt > 0) {
        dt = t - pt;
        if (dt > 0.0005) {
          const rb = (barX - pb) / dt; let rf = (fishX - pf) / dt;
          if (Math.abs(fishX - pf) > 100 || zeroFish) { rf = 0; fv = 0; }
          bv = vs * rb + (1 - vs) * bv; fv = vs * rf + (1 - vs) * fv;
          pb = barX; pf = fishX; pt = t;
        }
      } else { pb = barX; pf = fishX; pt = t; }
      return { barV: bv, fishV: fv, dt };
    }
    return vel;
  }

  // ---- STEERING ------------------------------------------------------------------------------
  function makeSteer() {
    let bias = 0, acc = 0;
    function steer(st, prm) {
      if (st === 'reset') { bias = 0; acc = 0; return 0; }
      const fx = st.fishX + ((prm.look > 0) ? st.fishV * prm.look : 0);
      const pos = st.barX - fx, rel = st.barV - st.fishV;
      const stopD = Math.abs(rel) * prm.stop;
      const halfW = st.runW / 2;
      const rs = (prm.rs > 0) ? prm.rs : 1;
      const zoneE = Math.min(36 / rs, st.runW * 0.35), zoneV = 120 / rs;
      if (fx < st.trackL + halfW) return 0;
      if (fx > st.trackR - halfW) return 1;
      if (Math.abs(pos) <= zoneE && Math.abs(rel) <= zoneV) {
        const ckp = 0.0122 * rs, ckd = 0.00488 * rs;
        if (st.dt > 0 && st.dt < 0.1) bias = Math.max(-0.2, Math.min(0.2, bias - 0.25 * ckp * pos * st.dt));
        const duty = Math.max(0, Math.min(1, 0.463 + bias - ckp * pos - ckd * rel));
        acc += duty;
        if (acc >= 1) { acc -= 1; return 1; }
        return 0;
      }
      if (fx >= st.runL && fx <= st.runL + st.runW) {
        if (pos < -stopD) return 1;
        if (pos > stopD) return 0;
        const lk = Math.max(0.02, Math.min(1.5, (prm.kp > 0) ? prm.kd / prm.kp : 0.12));
        return (pos + rel * lk > 0) ? 0 : 1;
      }
      return (prm.kp * pos + prm.kd * rel > 0) ? 0 : 1;
    }
    return steer;
  }

  // ---- STATE ESTIMATION ----------------------------------------------------------------------
  function trkNew() { return { ok: false, x: 0, v: 0, t: 0, miss: 0, seenT: 0 }; }

  function trkStep(f, z, t, a, b, gate, coast) {
    let dt = f.ok ? t - f.t : 0;
    if (dt < 0 || dt > 1) { f.ok = false; dt = 0; }
    if (z < 0) {
      if (f.ok) {
        f.x += f.v * dt; f.t = t;
        if (t - f.seenT > coast) f.ok = false;
      }
      return;
    }
    if (!f.ok) { f.ok = true; f.x = z; f.v = 0; f.t = t; f.seenT = t; f.miss = 0; return; }
    const xp = f.x + f.v * dt, res = z - xp;
    if (Math.abs(res) > gate) {
      f.miss++;
      if (f.miss >= 3) { f.x = z; f.v = 0; f.miss = 0; f.seenT = t; }
      else f.x = xp;
      f.t = t;
      return;
    }
    f.miss = 0; f.x = xp + a * res; f.t = t; f.seenT = t;
    if (dt > 0.001) f.v += b * res / dt;
  }

  // AutoHotkey sorts the values as text padded to 8 places with 2 decimals; numerically equal here
  function trkPct(a, q) {
    if (!a.length) return 0;
    const s = a.map((v) => Math.round(v * 100) / 100).sort((x, y) => x - y);
    return s[Math.max(1, Math.min(a.length, Math.ceil(a.length * q))) - 1];
  }

  function makeTrk() {
    const prm = { aBar: 0.6, bBar: 0.3, aFish: 0.7, bFish: 0.35, gateBar: 0.12, gateFish: 0.2, coast: 0.4, wN: 15 };
    let st = { bar: trkNew(), fish: trkNew(), ws: [], w: 0 };
    function trk(cmd, obs, t, W) {
      if (cmd === 'reset') { st = { bar: trkNew(), fish: trkNew(), ws: [], w: 0 }; return; }
      if (cmd === 'get') return { ok: st.bar.ok, barMid: st.bar.x, barW: st.w, barV: st.bar.v, fishOk: st.fish.ok, fish: st.fish.x, fishV: st.fish.v, t: st.bar.t };
      if (cmd !== 'update' || !obs || W < 60) return;
      let z = -1; const edge = 0.01 * W;
      if (obs.barL >= 0 && obs.barR > obs.barL) {
        const l = obs.barL, r = obs.barR, inL = (l > edge), inR = (r < W - 1 - edge);
        if (inL && inR) {
          st.ws.push(r - l);
          if (st.ws.length > prm.wN) st.ws.shift();
          st.w = trkPct(st.ws, 0.8);
        }
        const bw = st.w;
        if (bw <= 0) z = (l + r) / 2;
        else if (inL && inR && Math.abs((r - l) - bw) <= 0.08 * bw) z = (l + r) / 2;
        else if (!inL && inR) z = r - bw / 2;
        else if (inL && !inR) z = l + bw / 2;
        else {
          const pz = st.bar.ok ? st.bar.x + st.bar.v * (t - st.bar.t) : (l + r) / 2;
          const z1 = l + bw / 2, z2 = r - bw / 2;
          z = (Math.abs(z1 - pz) <= Math.abs(z2 - pz)) ? z1 : z2;
        }
      }
      trkStep(st.bar, z, t, prm.aBar, prm.bBar, prm.gateBar * W, prm.coast);
      trkStep(st.fish, obs.fish, t, prm.aFish, prm.bFish, prm.gateFish * W, prm.coast);
    }
    return trk;
  }

  root.BfCore = { see, makeVel, makeSteer, makeTrk, ahkRound };
})(typeof window !== 'undefined' ? window : globalThis);
if (typeof module !== 'undefined') module.exports = globalThis.BfCore;
