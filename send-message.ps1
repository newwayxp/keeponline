# send-message.ps1
# UTF-8 BOM
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Add-Type -AssemblyName System.Windows.Forms


$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$configPath = Join-Path $scriptDir 'keep-online-config.json'

function Load-JsonConfig {

    param([string]$Path)

    if (-not (Test-Path $Path)) {

        Write-Host "配置文件不存在: $Path" -ForegroundColor Red
        exit 1
    }

    try {

        $jsonText = Get-Content `
            -LiteralPath $Path `
            -Raw `
            -Encoding UTF8

        return $jsonText | ConvertFrom-Json
    }
    catch {

        Write-Host "读取配置失败" -ForegroundColor Red
        Write-Host $_.Exception.Message

        exit 1
    }
}

function Get-ConfigValue {

    param(
        $Config,
        [string]$Name,
        $Default
    )

    if ($null -ne $Config.$Name) {
        return $Config.$Name
    }

    return $Default
}

# WinAPI

if (-not ([System.Management.Automation.PSTypeName]'WinAPI2').Type) {

Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;

public class WinAPI2 {

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct MOUSEINPUT {
        public int dx;
        public int dy;
        public uint mouseData;
        public uint dwFlags;
        public uint time;
        public IntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct INPUT {
        public uint type;
        public MOUSEINPUT mi;
    }

    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(
        IntPtr hWnd
    );

    [DllImport("user32.dll")]
    public static extern bool ShowWindowAsync(
        IntPtr hWnd,
        int nCmdShow
    );

    [DllImport("user32.dll")]
    public static extern bool GetWindowRect(
        IntPtr hWnd,
        out RECT rect
    );

    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(
        int x,
        int y
    );

    [DllImport("user32.dll")]
    public static extern uint SendInput(
        uint n,
        INPUT[] inputs,
        int size
    );

    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(
        IntPtr hWnd
    );

    [DllImport("user32.dll")]
    public static extern int GetWindowText(
        IntPtr hWnd,
        StringBuilder lpString,
        int nMaxCount
    );

    delegate bool EnumWindowsProc(
        IntPtr hWnd,
        IntPtr lParam
    );

    [DllImport("user32.dll")]
    static extern bool EnumWindows(
        EnumWindowsProc lpEnumFunc,
        IntPtr lParam
    );

    public static IntPtr FindWindowByTitle(
        string keyword
    ) {

        IntPtr found = IntPtr.Zero;

        EnumWindows((hWnd, lp) => {

            if (!IsWindowVisible(hWnd))
                return true;

            var sb = new StringBuilder(512);

            GetWindowText(
                hWnd,
                sb,
                512
            );

            string title = sb.ToString();

            if (
                !string.IsNullOrWhiteSpace(title)
                &&
                title.IndexOf(
                    keyword,
                    StringComparison.OrdinalIgnoreCase
                ) >= 0
            ) {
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

        SendInput(
            2,
            inputs,
            Marshal.SizeOf(inputs[0])
        );
    }
}
"@
}

# 配置

$config = Load-JsonConfig $configPath

$TargetWindowName = [string](Get-ConfigValue `
    $config `
    'TargetWindowName' `
    'Teams'
)

$ClickOffsetY = [int](Get-ConfigValue `
    $config `
    'ClickOffsetY' `
    50
)

$ActivateDelayMs = [int](Get-ConfigValue `
    $config `
    'TargetWindowActivateDelayMs' `
    500
)

# FinalMessageTemplates

$FinalMessageTemplates = @()

if ($config.FinalMessageTemplates) {

    $FinalMessageTemplates =
        $config.FinalMessageTemplates
}


if ($FinalMessageTemplates -and $FinalMessageTemplates.Count -gt 0) {

    $template = $FinalMessageTemplates | Get-Random
}
else {

    $template = 'KeepAlive {0}'
}

$Message = $template

Write-Host ""
Write-Host "========== SEND MESSAGE ==========" -ForegroundColor Cyan
Write-Host "Target : $TargetWindowName"
Write-Host "Message: $Message"
Write-Host ""

# Clipboard

[System.Windows.Forms.Clipboard]::SetText($Message)

# Find Window

$hWnd = [WinAPI2]::FindWindowByTitle(
    $TargetWindowName
)

if ($hWnd -eq [IntPtr]::Zero) {

    Write-Host "窗口未找到" -ForegroundColor Yellow

    exit 1
}

Write-Host "窗口已找到" -ForegroundColor Green

# 激活窗口

[WinAPI2]::ShowWindowAsync(
    $hWnd,
    9
) | Out-Null

Start-Sleep -Milliseconds 300

[WinAPI2]::SetForegroundWindow(
    $hWnd
) | Out-Null

Start-Sleep -Milliseconds $ActivateDelayMs

# 获取窗口坐标

$rect = New-Object WinAPI2+RECT

[WinAPI2]::GetWindowRect(
    $hWnd,
    [ref]$rect
) | Out-Null

# 点击输入框区域

$clickX = [int](
    ($rect.Left + $rect.Right) / 2
)

$clickY = $rect.Bottom - $ClickOffsetY

Write-Host "点击位置: $clickX , $clickY"

[WinAPI2]::SetCursorPos(
    $clickX,
    $clickY
) | Out-Null

Start-Sleep -Milliseconds 200

[WinAPI2]::LeftClick()

Start-Sleep -Milliseconds 300

# 发送

Write-Host "发送消息中..." -ForegroundColor Red

[System.Windows.Forms.SendKeys]::SendWait("^v")

Start-Sleep -Milliseconds 150

[System.Windows.Forms.SendKeys]::SendWait("{ENTER}")

Write-Host "发送完成" -ForegroundColor Green
Write-Host ""
