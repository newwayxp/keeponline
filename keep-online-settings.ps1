# keep-online-settings.ps1
# UTF-8 BOM
# 这个配置文件包含保持在线和发送消息的参数
# この設定ファイルは、オンラインを維持し、メッセージを送信するためのパラメータを定義します。

# 保持在线的随机间隔（秒）
$KeepAliveIntervalMinSeconds = 30
$KeepAliveIntervalMaxSeconds = 90

# 最终发送消息的目标时间（24小时制），将在此时间之后加上随机偏移
$FinalSendTime = '23:30'
$FinalMessageDelayMinSeconds = 10
$FinalMessageDelayMaxSeconds = 120

# 要发送到的目标窗口标题
$TargetWindowName = '目标窗口标题'
$TargetWindowMatchMode = 'Contains' # 可选值：Exact 或 Contains

# 发送消息的文本模板，{0} 会替换为当前时间
$FinalMessageTemplates = @(
    '保持在线测试 {0}'
    'オンライン状態を維持しています {0}'
    '系统保持活动中 {0}'
    'テストメッセージです {0}'
)

# 目标窗口激活后等待时间，单位毫秒
$TargetWindowActivateDelayMs = 800

# 出于测试或日志需要，可开启调试输出
$KeepOnlineDebug = $true
