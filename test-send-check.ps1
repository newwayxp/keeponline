Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;

public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

public static class NativeMethods {
    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll", CharSet = CharSet.Auto, SetLastError = true)]
    public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);

    [DllImport("user32.dll", SetLastError = true)]
    public static extern int GetWindowTextLength(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr hWnd);
}
'@

function Get-WindowText {
    param([IntPtr]$hWnd)
    $length = [NativeMethods]::GetWindowTextLength($hWnd)
    if ($length -le 0) { return '' }
    $sb = New-Object System.Text.StringBuilder ($length + 1)
    [NativeMethods]::GetWindowText($hWnd, $sb, $sb.Capacity) | Out-Null
    return $sb.ToString()
}

function Write-WindowDiagnostics {
    Write-Host '开始诊断'
    $windows = @()
    $callback = [EnumWindowsProc]{
        param($hWnd, $lParam)
        $text = Get-WindowText $hWnd
        if ([string]::IsNullOrWhiteSpace($text)) { return $true }
        $windows += [PSCustomObject]@{
            Handle = $hWnd
            Title = $text
        }
        return $true
    }
    [NativeMethods]::EnumWindows($callback, [IntPtr]::Zero) | Out-Null
    Write-Host "COUNT=$($windows.Count)"
    $windows | Select-Object -First 20 | ForEach-Object { Write-Host "[$($_.Handle)] $($_.Title)" }
}

Write-WindowDiagnostics
