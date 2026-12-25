// BlueFisch's fight pipeline for the rod lab: LINE-FOR-LINE copies of the AutoHotkey modules in
//   BlueFisch.Main.ahk, so the lab can run BlueFisch in the page. Never change logic here alone:
//   change the AutoHotkey function, copy the change here, and run tools/sandbox/parity.py, which
//   feeds both the same inputs and fails on any difference.
//
//   BfSteer  <- BfSteer(st, prm)          (STEERING)
//   BfTrk    <- BfTrk / BfTrkStep / BfTrkPct (STATE ESTIMATION)
//
// AutoHotkey details kept on purpose: Round() rounds halves away from zero, and integer keys.
(function (root) {
  'use strict';
  const ahkRound = (x) => (x < 0 ? -Math.round(-x) : Math.round(x));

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

  root.BfCore = { makeSteer, makeTrk, ahkRound };
})(typeof window !== 'undefined' ? window : globalThis);
if (typeof module !== 'undefined') module.exports = globalThis.BfCore;
