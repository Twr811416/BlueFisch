<# :
@echo off
rem ==================================================================================
rem  MultiRoblox - double-click to allow more than one Roblox window.
rem
rem  Roblox lets only one copy run by holding a named "singleton" object
rem  (ROBLOX_singletonEvent / ROBLOX_singletonMutex). This finds every running
rem  RobloxPlayerBeta.exe and closes that one handle in each - the same thing you
rem  would do by hand in Process Explorer / System Informer. Roblox keeps running.
rem
rem  Leave the window open: it keeps watching and unlocks every new Roblox you
rem  start, so you can open as many as you like. Close the window to stop.
rem
rem  This file is a batch + PowerShell hybrid. Nothing is installed or downloaded.
rem ==================================================================================
set "MR_SELF=%~f0"
net session >nul 2>&1
if errorlevel 1 (
    echo Asking for administrator rights...
    powershell -NoProfile -Command "Start-Process -FilePath $env:MR_SELF -Verb RunAs"
    exit /b
)
title MultiRoblox
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ([IO.File]::ReadAllText($env:MR_SELF))"
echo.
pause
exit /b
#>

$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class RobloxUnlock
{
    [DllImport("ntdll.dll")]
    static extern uint NtQuerySystemInformation(int cls, IntPtr buf, int len, out int retLen);
    [DllImport("ntdll.dll")]
    static extern uint NtQueryObject(IntPtr h, int cls, IntPtr buf, int len, out int retLen);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll")]
    static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool DuplicateHandle(IntPtr srcProc, IntPtr src, IntPtr dstProc,
        out IntPtr dst, uint access, bool inherit, uint options);

    const int  SystemExtendedHandleInformation = 0x40;
    const int  ObjectNameInformation = 1;
    const int  ObjectTypeInformation = 2;
    const uint STATUS_INFO_LENGTH_MISMATCH = 0xC0000004;
    const uint PROCESS_DUP_HANDLE = 0x0040;
    const uint DUPLICATE_CLOSE_SOURCE = 0x1;
    const uint DUPLICATE_SAME_ACCESS = 0x2;

    // Reads a UNICODE_STRING at the start of buf.
    static string ReadUnicodeString(IntPtr buf)
    {
        int len = Marshal.ReadInt16(buf) & 0xFFFF;
        IntPtr p = Marshal.ReadIntPtr(buf, IntPtr.Size);   // Length, MaxLength, padding, Buffer
        if (len == 0 || p == IntPtr.Zero) return "";
        return Marshal.PtrToStringUni(p, len / 2);
    }

    static string QueryObject(IntPtr h, int cls)
    {
        int size = 0x1000;
        for (int tries = 0; tries < 4; tries++)
        {
            IntPtr buf = Marshal.AllocHGlobal(size);
            try
            {
                int ret;
                uint st = NtQueryObject(h, cls, buf, size, out ret);
                if (st == 0) return ReadUnicodeString(buf);
                if (ret <= size) return null;
                size = ret + 0x100;
            }
            finally { Marshal.FreeHGlobal(buf); }
        }
        return null;
    }

    // Returns one line per closed handle: "pid|object name". Errors as "!message".
    public static string[] Run(int[] pids)
    {
        var results = new List<string>();
        var wanted = new HashSet<long>();
        foreach (int p in pids) wanted.Add(p);
        if (wanted.Count == 0) return results.ToArray();

        // Snapshot of every handle on the system.
        int size = 0x100000;
        IntPtr info = IntPtr.Zero;
        while (true)
        {
            info = Marshal.AllocHGlobal(size);
            int ret;
            uint st = NtQuerySystemInformation(SystemExtendedHandleInformation, info, size, out ret);
            if (st == 0) break;
            Marshal.FreeHGlobal(info);
            info = IntPtr.Zero;
            if (st != STATUS_INFO_LENGTH_MISMATCH)
            {
                results.Add("!NtQuerySystemInformation failed: 0x" + st.ToString("X8"));
                return results.ToArray();
            }
            size = Math.Max(size * 2, ret + 0x10000);
            if (size > 0x40000000) { results.Add("!Handle list too large"); return results.ToArray(); }
        }

        var procs = new Dictionary<long, IntPtr>();
        var typeNames = new Dictionary<int, string>();   // ObjectTypeIndex -> type name
        IntPtr self = GetCurrentProcess();
        try
        {
            int ps = IntPtr.Size;
            long count = Marshal.ReadIntPtr(info).ToInt64();
            int entrySize = ps * 3 + 16;   // Object, PID, Handle, Access, BackTrace, TypeIndex, Attributes, Reserved
            IntPtr first = IntPtr.Add(info, ps * 2);

            for (long i = 0; i < count; i++)
            {
                IntPtr e = new IntPtr(first.ToInt64() + i * entrySize);
                long pid = Marshal.ReadIntPtr(e, ps).ToInt64();
                if (!wanted.Contains(pid)) continue;
                IntPtr handle = Marshal.ReadIntPtr(e, ps * 2);
                int typeIndex = Marshal.ReadInt16(e, ps * 3 + 6) & 0xFFFF;

                // Only Mutant / Event objects can be the singleton; skip the rest
                // (querying names of other types, e.g. pipes, can hang).
                string tn;
                if (typeNames.TryGetValue(typeIndex, out tn) && tn != "Mutant" && tn != "Event") continue;

                IntPtr proc;
                if (!procs.TryGetValue(pid, out proc))
                {
                    proc = OpenProcess(PROCESS_DUP_HANDLE, false, (int)pid);
                    procs[pid] = proc;
                    if (proc == IntPtr.Zero)
                        results.Add("!Cannot open Roblox process " + pid + " (error " + Marshal.GetLastWin32Error() + ")");
                }
                if (proc == IntPtr.Zero) continue;

                IntPtr dup;
                if (!DuplicateHandle(proc, handle, self, out dup, 0, false, DUPLICATE_SAME_ACCESS)) continue;
                string name = null;
                try
                {
                    if (tn == null)
                    {
                        tn = QueryObject(dup, ObjectTypeInformation) ?? "";
                        typeNames[typeIndex] = tn;
                    }
                    if (tn == "Mutant" || tn == "Event")
                        name = QueryObject(dup, ObjectNameInformation);
                }
                finally { CloseHandle(dup); }

                if (name == null || name.IndexOf("ROBLOX_singleton", StringComparison.OrdinalIgnoreCase) < 0) continue;

                // Close the handle inside Roblox itself.
                IntPtr dummy;
                if (DuplicateHandle(proc, handle, IntPtr.Zero, out dummy, 0, false, DUPLICATE_CLOSE_SOURCE))
                    results.Add(pid + "|" + name);
                else
                    results.Add("!Could not close " + name + " in process " + pid + " (error " + Marshal.GetLastWin32Error() + ")");
            }
        }
        finally
        {
            foreach (IntPtr p in procs.Values) if (p != IntPtr.Zero) CloseHandle(p);
            Marshal.FreeHGlobal(info);
        }
        return results.ToArray();
    }
}
'@

function Write-Line($text, $color = 'Gray') {
    Write-Host ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $text) -ForegroundColor $color
}

Write-Host ''
Write-Host '  MultiRoblox - open as many Roblox windows as you like' -ForegroundColor Cyan
Write-Host '  Leave this window open while you start more. Close it to stop.' -ForegroundColor DarkGray
Write-Host ''

$done = @{}          # pid -> $true once that Roblox has been unlocked
$announcedNone = $false
$shownErrors = @{}  # print each error once, not every pass
while ($true) {
    $roblox = @(Get-Process -Name 'RobloxPlayerBeta' -ErrorAction SilentlyContinue)
    $alive = @{}
    foreach ($p in $roblox) { $alive[$p.Id] = $true }
    foreach ($k in @($done.Keys)) { if (-not $alive.ContainsKey($k)) { $done.Remove($k) } }

    if ($roblox.Count -eq 0) {
        if (-not $announcedNone) { Write-Line 'No Roblox running yet - start one, it will be unlocked automatically.' 'Yellow'; $announcedNone = $true }
    } else {
        $announcedNone = $false
        $todo = @($roblox | Where-Object { -not $done.ContainsKey($_.Id) } | ForEach-Object { $_.Id })
        if ($todo.Count -gt 0) {
            foreach ($line in [RobloxUnlock]::Run([int[]]$todo)) {
                if ($line.StartsWith('!')) {
                    if (-not $shownErrors.ContainsKey($line)) { $shownErrors[$line] = $true; Write-Line $line.Substring(1) 'Red' }
                    continue
                }
                $parts = $line -split '\|', 2
                $done[[int]$parts[0]] = $true
                Write-Line ("Unlocked Roblox (PID {0}): closed {1}" -f $parts[0], ($parts[1] -replace '^.*\\', '')) 'Green'
            }
            if ($done.Count -eq $roblox.Count) {
                Write-Line ("{0} Roblox window(s) open - you can start another one now." -f $roblox.Count) 'Cyan'
            }
        }
    }
    Start-Sleep -Milliseconds 1500
}
