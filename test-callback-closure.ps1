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

$found = $false
$matchTitle = { param($title); return $title.IndexOf('output.txt', [StringComparison]::OrdinalIgnoreCase) -ge 0 }
$callback = [EnumWindowsProc]{
    param($hWnd, $lParam)
    if (-not [NativeMethods]::IsWindowVisible($hWnd)) { return $true }
    $length = [NativeMethods]::GetWindowTextLength($hWnd)
    if ($length -le 0) { return $true }
    $sb = New-Object System.Text.StringBuilder ($length + 1)
    [NativeMethods]::GetWindowText($hWnd, $sb, $sb.Capacity) | Out-Null
    $text = $sb.ToString()
    if (& $matchTitle $text) {
        $found = $true
        return $false
    }
    return $true
}

[NativeMethods]::EnumWindows($callback, [IntPtr]::Zero) | Out-Null
Write-Host "FOUND=$found"
