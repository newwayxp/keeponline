[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
if (-not ([System.Management.Automation.PSTypeName]'WinAPI2').Type) {
Add-Type @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public class WinAPI2 {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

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

    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern uint SendInput(uint n, INPUT[] inputs, int size);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);
    delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    public static IntPtr FindWindowByTitle(string keyword) {
        IntPtr found = IntPtr.Zero;
        EnumWindows((hWnd, lp) => {
            if (!IsWindowVisible(hWnd)) return true;
            var sb = new StringBuilder(512);
            GetWindowText(hWnd, sb, 512);
            if (sb.ToString().Contains(keyword)) {
                found = hWnd;
                return false;
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static void LeftClick() {
        var inputs = new INPUT[2];
        inputs[0].type = 0;
        inputs[0].mi.dwFlags = 0x0002;
        inputs[1].type = 0;
        inputs[1].mi.dwFlags = 0x0004;
        SendInput(2, inputs, Marshal.SizeOf(inputs[0]));
    }
}
"@
}

$targetWindow = "【阪急】勤怠連絡"
$sendwords = "下班"
Start-Sleep -Milliseconds 1000
[System.Windows.Forms.Clipboard]::SetText($sendwords)

$hWnd = [WinAPI2]::FindWindowByTitle($targetWindow)

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Window not found." -ForegroundColor Yellow
    exit
}

[WinAPI2]::SetForegroundWindow($hWnd)
Start-Sleep -Milliseconds 500

$rect = New-Object WinAPI2+RECT
[WinAPI2]::GetWindowRect($hWnd, [ref]$rect) | Out-Null
$clickX = [int](($rect.Left + $rect.Right) / 2)
$clickY = $rect.Bottom - 50
[WinAPI2]::SetCursorPos($clickX, $clickY) | Out-Null
Start-Sleep -Milliseconds 200
[WinAPI2]::LeftClick()
Start-Sleep -Milliseconds 300

Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Sending words..." -ForegroundColor Red
Start-Sleep -Seconds 1
[System.Windows.Forms.SendKeys]::SendWait("^v")
[System.Windows.Forms.SendKeys]::SendWait("{ENTER}")
Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Done. Exiting." -ForegroundColor Green


