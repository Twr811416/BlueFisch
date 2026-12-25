#!/usr/bin/env python3
"""What does BlueFisch really send at each diagnostics level? Runs the real BlueFisch.Main.ahk under
Wine against a receiver on this PC (nothing leaves it) and reads every report that arrives.

  python3 tools/wine-test/consent.py        exit 1 if anything is sent that the level doesn't allow

The test copy gets three changes: the address may be http (this receiver), Wine's way of waiting for
an answer is evened out, and a script of steps
(STEPS below) is run from inside, calling the real reporting functions. Two Wine folders are used at
once (BF_PREFIXES="a b", copies of a working ~/.bluefisch-wine). About 45 seconds."""
import http.server, json, os, re, shutil, subprocess, sys, tempfile, threading, time, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.join(HERE, '..', '..')
WINE = '/usr/lib/wine/wine64' if os.path.exists('/usr/lib/wine/wine64') else 'wine64'
got = []

class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get('Content-Length', 0))).decode('utf-8', 'replace')
        got.append(body)
        if 'SLOW' in body: time.sleep(3)            # still being answered while the level changes
        try: self.send_response(200); self.send_header('Content-Length', '2'); self.end_headers(); self.wfile.write(b'ok')
        except OSError: pass
    def do_GET(self): self.send_response(200); self.end_headers()
    def log_message(self, *a): pass

FIRST = r'''
CtSteps:
Loop, 60
	{
	Sleep, 500
	if (hDiagGui and WinExist("ahk_id " . hDiagGui))
		break
	}
if (!hDiagGui)
	ExitApp
IniRead, ctV, %SettingsFile%, GUI, Diagnostics, none
FileAppend, open %ctV%`n, %DataDir%\ct.txt
WinGetText, ctT, ahk_id %hDiagGui%
if (InStr(ctT, "Closing this keeps Full"))
	FileAppend, told yes`n, %DataDir%\ct.txt
WinClose, ahk_id %hDiagGui%
Sleep, 1000
IniRead, ctV, %SettingsFile%, GUI, Diagnostics, none
FileAppend, closed %ctV%`n, %DataDir%\ct.txt
ExitApp
'''
ALREADY = r'''
CtSteps:
Sleep, 8000
FileAppend, % (hDiagGui ? "asked yes" : "asked no") . "`n", %DataDir%\ct.txt
ExitApp
'''
LEVELS = r'''
CtSteps:
BfDiagApply(1, true)
BfTelCrash("error", "T1", "f", 1, "SECRETLOG")
Sleep, 3500
BfDiagApply(2, true)
BfTelPost(BfJson({kind: "log", m: "T2a SLOW"}), 2)
BfTelQueue(BfJson({kind: "log", m: "T2b"}), 2)
BfTelQueue(BfJson({kind: "app", m: "T2c"}), 1)
; as versions before 2.9.11 left them
FileAppend, % BfJson({kind: "log", m: "T2d"}) . "`n" . BfJson({kind: "request", m: "T2e"}) . "`n", %DataDir%\Logs\telemetry-queue.txt, UTF-8
Sleep, 500
BfDiagApply(0, true)
Sleep, 9000
FileDelete, %DataDir%\Logs\telemetry-queue.txt
BfDiagApply(2, true)
FileAppend, not really a picture, %DataDir%\ct.png
ctE := {f: DataDir . "\ct.png", w: 2, h: 2, top: 0, bot: 1, rod: "T3", why: "T3"}
ctE.SetCapacity("b", 16)
BfSnapQ := [ctE]
BfTelQueue(BfJson({kind: "log", m: "T3b"}), 2)
BfTelQueue(BfJson({kind: "app", m: "T3c"}), 1)
BfDiag := 1   ; turned down without the clearing that goes with it: the check at sending must hold alone
BfSnapSendNext()
gosub, BfTelFlush
Sleep, 3000
BfDiagApply(0, true)
BfTelPost(BfJson({kind: "request", m: "T4"}), 0)
Sleep, 3500
BfDiagApply(2, true)
BfTelCrash("error", "T5", "f", 1, "FULLLOG")
Sleep, 3500
FileAppend, done`n, %DataDir%\ct.txt
ExitApp
'''

def run(name, steps, settings, prefix, display, port, out):
    w = tempfile.mkdtemp(prefix='bf-consent-')
    try:
        for f in os.listdir(REPO):
            if re.match(r'BlueFisch.*\.ahk$', f) or f.endswith('.txt'): shutil.copy(os.path.join(REPO, f), w)
        open(w + '/BlueFisch.exe', 'wb').write(zipfile.ZipFile(os.path.join(REPO, 'BlueFisch.zip')).read('BlueFisch/BlueFisch.exe'))
        open(w + '/telemetry.txt', 'w').write(f'; test\nhttp://127.0.0.1:{port}/x\n')
        def change(f, old, new):
            b = open(f'{w}/{f}', encoding='utf-8-sig', newline='').read()
            if b.count(old) != 1: raise SystemExit(f'the test no longer fits {f}: {old[:40]!r} found {b.count(old)} times')
            open(f'{w}/{f}', 'w', encoding='utf-8-sig', newline='').write(b.replace(old, new))
        change('BlueFisch.Telemetry.ahk', '"^https://[\\w.-]+/', '"^https?://[\\w.:-]+/')
        # Wine never says a background request is finished: send in the foreground. The next report
        #   is still picked a second later by the real code (BfTelCheck), which is what is tested
        change('BlueFisch.Telemetry.ahk', 'r.Open("POST", BfTelUrl, true)', 'r.Open("POST", BfTelUrl, false)')
        change('BlueFisch.Main.ahk', 'if (BfTelReq.WaitForResponse(0))', 'if (true)')
        change('BlueFisch.Main.ahk', '\r\nBfTelInit()\r\n', '\r\nBfTelInit()\r\nSetTimer, CtSteps, -3000\r\n')
        open(w + '/BlueFisch.Main.ahk', 'a', encoding='utf-8', newline='').write(steps.replace('\n', '\r\n'))
        for f in os.listdir(w):
            if re.match(r'BlueFisch\..*\.ahk$', f):
                subprocess.run([sys.executable, HERE + '/winecompat.py', f'{w}/{f}', f'{w}/{f}'], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        docs = f'{prefix}/drive_c/users/{os.environ.get("USER") or "root"}/Documents/BlueFisch'
        shutil.rmtree(docs, ignore_errors=True); os.makedirs(docs + '/Logs')
        open(docs + '/Settings.ini', 'w').write('[GUI]\nReadThisAccepted=1\nReadCatchText=0\nSelfTune=0\n' + settings + '[Meta]\nWizardDone=1\n')
        env = {k: v for k, v in os.environ.items() if k != 'TMPDIR'}
        env.update(WINEPREFIX=prefix, WINEDEBUG='-all', DISPLAY=display)
        x = subprocess.Popen(['Xvfb', display, '-screen', '0', '1920x1080x24'], stderr=subprocess.DEVNULL)
        time.sleep(1.5)
        p = subprocess.Popen([WINE, 'BlueFisch.exe', 'BlueFisch.Main.ahk'], cwd=w, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try: p.wait(70)
        except subprocess.TimeoutExpired: p.kill()
        subprocess.run(['wineserver', '-k'], env=env, stderr=subprocess.DEVNULL); x.terminate()
        out[name] = open(docs + '/ct.txt', errors='replace').read() if os.path.exists(docs + '/ct.txt') else ''
    finally: shutil.rmtree(w, ignore_errors=True)

srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H); port = srv.server_address[1]
threading.Thread(target=srv.serve_forever, daemon=True).start()
pre = (os.environ.get('BF_PREFIXES') or '').split()
if len(pre) != 2: sys.exit('set BF_PREFIXES to two Wine folders (copies of ~/.bluefisch-wine)')
out = {}
def left():
    run('first', FIRST, '', pre[0], ':91', port, out)
    run('already', ALREADY, 'Diagnostics=2\n', pre[0], ':91', port, out)
ts = [threading.Thread(target=left), threading.Thread(target=run, args=('levels', LEVELS, 'Diagnostics=1\n', pre[1], ':92', port, out))]
[t.start() for t in ts]; [t.join() for t in ts]
bad = 0
def need(ok, what):
    global bad
    print(('ok    ' if ok else 'FAIL  ') + what); bad |= not ok
has = lambda s: any(s in b for b in got)
first = dict(l.split() for l in out.get('first', '').splitlines() if len(l.split()) == 2)
need('open' in first, 'the first-run question came up')
need(first.get('open') in ('none', '-1'), f'nothing is saved while the question is open (saved: {first.get("open")})')
need(first.get('told') == 'yes', 'the window says that closing it keeps Full')
need(first.get('closed') == '2', f'closing it means Full (816\'s choice since 2.7.5; saved: {first.get("closed")})')
need('asked no' in out.get('already', ''), 'a player already on Full is not asked again')
need('done' in out.get('levels', ''), 'the level steps ran to the end')
need(has('"T1"'), 'Basic: a crash report is sent')
need(not has('SECRETLOG'), 'Basic: the crash report has no log in it')
need(has('T2a'), 'Full: a log report is sent')
need(not has('T2b') and not has('T2c') and not has('T2d'), 'Off: reports already waiting are not sent, nor those an older version left')
need(has('T2e'), 'Off: a waiting rod request still goes')
need(not has('"T3"'), 'Full -> Basic: a picture already waiting is not sent')
need(not has('T3b') and has('T3c'), 'Full -> Basic: only what Basic allows is sent from the queue')
need(has('"T4"'), 'Off: a rod request the player sends still goes')
need(has('FULLLOG'), 'Full: the crash report has its log')
if bad or '-v' in sys.argv:
    print('--- what arrived'); [print('  ' + b[:150]) for b in got]
sys.exit(1 if bad else 0)
