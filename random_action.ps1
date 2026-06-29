# ============================================
# Random Keep-Online Tool
# Mode: "shift" (press Shift key) or "mouse" (move mouse randomly)
# Interval: 60sec to 180sec
# Stop: Ctrl+C
# ============================================
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class MouseAPI {
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X; public int Y; }

    [StructLayout(LayoutKind.Sequential)]
    public struct MOUSEINPUT {
        public int dx, dy;
        public uint mouseData, dwFlags, time;
        public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct INPUT {
        public uint type;
        public MOUSEINPUT mi;
    }

    [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")] public static extern uint SendInput(uint n, INPUT[] inputs, int size);

    public static void MoveRelative(int dx, int dy) {
        var inp = new INPUT();
        inp.type = 0;
        inp.mi.dx = dx;
        inp.mi.dy = dy;
        inp.mi.dwFlags = 0x0001; // MOUSEEVENTF_MOVE (relative)
        SendInput(1, new INPUT[] { inp }, Marshal.SizeOf(inp));
    }
}
"@

# ============================================
# Settings
# ============================================
$mode            = "mouse"   # "shift" or "mouse"
$mouseDelta      = 200       # max mouse movement pixels (mouse mode only)
$minSeconds      = 60
$maxSeconds      = 180
$taikinHour      = 18
$taikinMinute    = 07
$taikinMaxDelay  = 60
# ============================================

$random = New-Object System.Random
$count = 0

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Random Keep-Online Tool" -ForegroundColor Cyan
Write-Host "  Mode: ${mode}" -ForegroundColor Cyan
Write-Host "  Interval: ${minSeconds}s to ${maxSeconds}s" -ForegroundColor Cyan
Write-Host "  Taikin trigger: ${taikinHour}:$($taikinMinute.ToString('D2')) + random ${taikinMaxDelay}s" -ForegroundColor Cyan
Write-Host "  Stop: Ctrl+C" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$taikinDelaySeconds = $random.Next(0, $taikinMaxDelay + 1)
$taikinTime = (Get-Date -Hour $taikinHour -Minute $taikinMinute -Second 0 -Millisecond 0).AddSeconds($taikinDelaySeconds)
Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Taikin scheduled: $($taikinTime.ToString('HH:mm:ss'))" -ForegroundColor Magenta
Write-Host ""


while ($true) {
    if ((Get-Date) -ge $taikinTime) {
            powershell -ExecutionPolicy Bypass -File "$PSScriptRoot\sendwords.ps1"
            exit
    }

    $interval = $random.Next($minSeconds, $maxSeconds + 1)
    $nextTime = (Get-Date).AddSeconds($interval).ToString("HH:mm:ss")
    Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Next ${mode} in: ${interval}s  (scheduled: $nextTime)" -ForegroundColor Yellow

    $elapsed = 0
    while ($elapsed -lt $interval) {
        Start-Sleep -Seconds 10
        $elapsed += 10

        if ((Get-Date) -ge $taikinTime) {
            powershell -ExecutionPolicy Bypass -File "$PSScriptRoot\sendwords.ps1"
            exit
        }
    }

    if ($mode -eq "mouse") {
        $actualDelta = $random.Next(1, $mouseDelta + 1)
        $dx = $random.Next(-$actualDelta, $actualDelta + 1)
        $dy = $random.Next(-$actualDelta, $actualDelta + 1)
        [MouseAPI]::MoveRelative($dx, $dy) | Out-Null
        Start-Sleep -Milliseconds 200
        [MouseAPI]::MoveRelative(-$dx, -$dy) | Out-Null
        $count++
        Write-Host "[$(Get-Date -Format 'HH:mm:ss')] OK - Mouse moved (range:${actualDelta} dx:${dx} dy:${dy})  (total: ${count})" -ForegroundColor Green
    } else {
        [System.Windows.Forms.SendKeys]::SendWait('+')
        $count++
        Write-Host "[$(Get-Date -Format 'HH:mm:ss')] OK - Shift pressed  (total: ${count})" -ForegroundColor Green
    }
    Write-Host ""
}