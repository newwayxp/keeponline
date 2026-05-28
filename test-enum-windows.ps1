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

$count = 0
$callback = [EnumWindowsProc]{
    param($hWnd, $lParam)
    if ([NativeMethods]::IsWindowVisible($hWnd)) {
        $len = [NativeMethods]::GetWindowTextLength($hWnd)
        if ($len -gt 0) {
            $sb = New-Object System.Text.StringBuilder ($len + 1)
            [NativeMethods]::GetWindowText($hWnd, $sb, $sb.Capacity) | Out-Null
            Write-Host "[$hWnd] $($sb.ToString())"
        }
    }
    $global:count++
    return $true
}

[NativeMethods]::EnumWindows($callback, [IntPtr]::Zero) | Out-Null
Write-Host "COUNT=$count"
