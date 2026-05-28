# keep-online.ps1
# UTF-8 BOM
[CmdletBinding()]
param()

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$configPath = Join-Path $scriptDir 'keep-online-config.json'

function Load-JsonConfig {
    param([string]$Path)
    if (-not (Test-Path $Path)) {
        Write-Error "配置文件不存在: $Path"
        exit 1
    }
    try {
        $jsonText = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
        return $jsonText | ConvertFrom-Json
    } catch {
        Write-Error "读取配置文件失败: $Path"
        Write-Error $_.Exception.Message
        exit 1
    }
}

function Get-ConfigValue {
    param(
        $Config,
        [string]$Name,
        $Default
    )
    if ($null -ne $Config.$Name) { return $Config.$Name }
    return $Default
}

$Config = Load-JsonConfig -Path $configPath

$KeepAliveIntervalMinSeconds = [int](Get-ConfigValue $Config 'KeepAliveIntervalMinSeconds' 30)
$KeepAliveIntervalMaxSeconds = [int](Get-ConfigValue $Config 'KeepAliveIntervalMaxSeconds' 90)
$KeepAliveMethod = [string](Get-ConfigValue $Config 'KeepAliveMethod' 'Auto')
$FinalSendTime = [string](Get-ConfigValue $Config 'FinalSendTime' '23:30')
$FinalMessageDelayMinSeconds = [int](Get-ConfigValue $Config 'FinalMessageDelayMinSeconds' 10)
$FinalMessageDelayMaxSeconds = [int](Get-ConfigValue $Config 'FinalMessageDelayMaxSeconds' 120)
$TargetWindowName = [string](Get-ConfigValue $Config 'TargetWindowName' '目标窗口标题')
$TargetWindowMatchMode = [string](Get-ConfigValue $Config 'TargetWindowMatchMode' 'Contains')
$FinalMessageTemplates = @()
if ($Config.FinalMessageTemplates) { $FinalMessageTemplates = $Config.FinalMessageTemplates }
$TargetWindowActivateDelayMs = [int](Get-ConfigValue $Config 'TargetWindowActivateDelayMs' 800)
$KeepOnlineDebug = [bool](Get-ConfigValue $Config 'KeepOnlineDebug' $false)

Add-Type -TypeDefinition @"
    using System;
    using System.Runtime.InteropServices;

    public class MouseAPI {
        [StructLayout(LayoutKind.Sequential)]
        public struct INPUT {
            public uint type;
            public InputUnion u;
        }

        [StructLayout(LayoutKind.Explicit)]
        public struct InputUnion {
            [FieldOffset(0)] public MOUSEINPUT mi;
            [FieldOffset(0)] public KEYBDINPUT ki;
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
        public struct KEYBDINPUT {
            public ushort wVk;
            public ushort wScan;
            public uint dwFlags;
            public uint time;
            public IntPtr dwExtraInfo;
        }

        [DllImport("user32.dll", SetLastError = true)]
        public static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

        public const uint INPUT_MOUSE = 0;
        public const uint INPUT_KEYBOARD = 1;
        public const uint MOUSEEVENTF_MOVE = 0x0001;
        public const uint KEYEVENTF_KEYUP = 0x0002;
        public const ushort VK_SPACE = 0x20;

        public static bool MoveRelative(int dx, int dy) {
            var inputs = new INPUT[1];
            inputs[0].type = INPUT_MOUSE;
            inputs[0].u.mi.dx = dx;
            inputs[0].u.mi.dy = dy;
            inputs[0].u.mi.dwFlags = MOUSEEVENTF_MOVE;
            inputs[0].u.mi.mouseData = 0;
            inputs[0].u.mi.time = 0;
            inputs[0].u.mi.dwExtraInfo = IntPtr.Zero;
            return SendInput(1, inputs, Marshal.SizeOf(typeof(INPUT))) == 1;
        }

        public static bool SendSpace() {
            var inputs = new INPUT[2];
            inputs[0].type = INPUT_KEYBOARD;
            inputs[0].u.ki.wVk = VK_SPACE;
            inputs[0].u.ki.wScan = 0;
            inputs[0].u.ki.dwFlags = 0;
            inputs[0].u.ki.time = 0;
            inputs[0].u.ki.dwExtraInfo = IntPtr.Zero;

            inputs[1] = inputs[0];
            inputs[1].type = INPUT_KEYBOARD;
            inputs[1].u.ki.dwFlags = KEYEVENTF_KEYUP;

            return SendInput(2, inputs, Marshal.SizeOf(typeof(INPUT))) == 2;
        }
    }
"@

function Invoke-KeepAlive {
    param(
        [string]$Method = "Auto"
    )
    
    $success = $false
    
    # 方法 1: 鼠标相对移动（首选）
    if ($Method -eq "Auto" -or $Method -eq "Mouse") {
        try {
            if ([MouseAPI]::MoveRelative(1, 0)) {
                Start-Sleep -Milliseconds 50
                [MouseAPI]::MoveRelative(-1, 0) | Out-Null
                Write-Log "保活信号已发送 [方法: 鼠标移动]"
                $success = $true
            } else {
                throw
            }
        } catch {
            Write-Log "鼠标移动失败，尝试备选方案..."
        }
    }
    
    # 方法 2: 键盘空格键输入（备选）
    if (-not $success -and ($Method -eq "Auto" -or $Method -eq "Keyboard")) {
        try {
            if ([MouseAPI]::SendSpace()) {
                Write-Log "保活信号已发送 [方法: 键盘输入]"
                $success = $true
            } else {
                throw
            }
        } catch {
            Write-Log "键盘输入失败"
        }
    }
    
    return $success
}

$random = [System.Random]::new()
function Write-Log {
    param([string]$Message)
    if ($KeepOnlineDebug) {
        Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $Message"
    }
}

function Get-RandomSeconds {
    param(
        [int]$Minimum,
        [int]$Maximum
    )
    return $random.Next($Minimum, $Maximum + 1)
}

function Parse-TimeString {
    param([string]$Text)
    try {
        $parsed = [datetime]::ParseExact($Text, 'HH:mm', $null)
        return $parsed
    } catch {
        Write-Error "无法解析时间: $Text"
        return $null
    }
}

$now = Get-Date
$baseStop = Parse-TimeString $FinalSendTime
$stopTime = Get-Date -Year $now.Year -Month $now.Month -Day $now.Day -Hour $baseStop.Hour -Minute $baseStop.Minute -Second 0
if ($stopTime -lt $now) {
    $stopTime = $stopTime.AddDays(1)
}
$delaySeconds = Get-RandomSeconds -Minimum $FinalMessageDelayMinSeconds -Maximum $FinalMessageDelayMaxSeconds
$finalSendTime = $stopTime.AddSeconds($delaySeconds)

if ($FinalMessageTemplates -and $FinalMessageTemplates.Count -gt 0) {
    $messageTemplate = $FinalMessageTemplates | Get-Random
} else {
    $messageTemplate = '保持在线消息 {0}'
}
$messageToSend = [string]::Format($messageTemplate, (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))

Write-Log "目标基础时间: $stopTime"
Write-Log "实际发送时间: $finalSendTime (随机偏移: $delaySeconds 秒)"
Write-Log "最终发送消息内容: $messageToSend"

while ($true) {
    $now = Get-Date
    if ($now -ge $finalSendTime) {
        Write-Log '已达到指定发送时间，调用 send-message.ps1'
        & "$scriptDir\send-message.ps1" -Message $messageToSend
        break
    }

    $sleepSeconds = Get-RandomSeconds -Minimum $KeepAliveIntervalMinSeconds -Maximum $KeepAliveIntervalMaxSeconds
    Write-Log "发送保活信号，下一次间隔 $sleepSeconds 秒"
    Invoke-KeepAlive -Method $KeepAliveMethod
    Start-Sleep -Seconds $sleepSeconds
}
Write-Log 'keep-online.ps1 执行完毕。'