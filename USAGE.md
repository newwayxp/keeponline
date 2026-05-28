# Keep Online Program Usage

## 中文说明

### 1. 程序目的
该程序用于在 Windows 上保持在线状态，并在指定时间后向某个窗口发送一条消息。它包括两部分：
- `keep-online.ps1`：定时发送保活信号；
- `send-message.ps1`：激活目标窗口并发送最终消息。

### 2. 工作思路
1. `keep-online.ps1` 读取 `keep-online-config.json` 配置。 
2. 根据 `KeepAliveMethod` 以随机间隔发送保活信号：
   - `Auto`：优先使用鼠标移动，失败时回退到键盘空格；
   - `Mouse`：仅鼠标移动；
   - `Keyboard`：仅空格键。
3. 当达到 `FinalSendTime` 后，`keep-online.ps1` 调用 `send-message.ps1` 执行消息发送。
4. `send-message.ps1` 从配置读取目标窗口名称、点击偏移、激活延迟和消息模板，
   通过枚举可见窗口标题查找目标窗口，然后激活窗口、点击输入框、粘贴消息并按回车发送。

### 3. 运行方式
- 直接运行 PowerShell：
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\keep-online.ps1`
- 或使用脚本：
  `run-keep-online.bat`

### 4. 主要配置项
- `KeepAliveIntervalMinSeconds`：保活间隔最小秒数。
- `KeepAliveIntervalMaxSeconds`：保活间隔最大秒数。
- `KeepAliveMethod`：保活方法，`Auto` / `Mouse` / `Keyboard`。
- `FinalSendTime`：目标发送时间（24 小时制），程序在此时间后加上随机偏移后发送最终消息。
- `FinalMessageDelayMinSeconds`：最终消息随机延迟最小秒数。
- `FinalMessageDelayMaxSeconds`：最终消息随机延迟最大秒数。
- `TargetWindowName`：目标窗口标题关键词。
- `ClickOffsetY`：点击目标窗口内部坐标的垂直偏移量。
- `TargetWindowActivateDelayMs`：激活窗口后等待时间，单位毫秒。
- `FinalMessageTemplates`：最终发送消息模板；若内容包含占位符 `{0}`，会替换为当前时间。
- `KeepOnlineDebug`：开启调试输出。

### 5. 实现细节
- `keep-online.ps1` 的保活信号由 Win32 `SendInput` 发出，避免直接调用鼠标/键盘事件。
- `send-message.ps1` 使用 `EnumWindows` 和 `GetWindowText` 枚举可见窗口标题，匹配模式是“包含匹配”。
- 该方式比精确窗口名更稳妥，尤其当目标窗口处于非活动或子窗口状态时。

### 6. 备注
- 当前 `send-message.ps1` 的匹配逻辑是“标题包含 `TargetWindowName`”，不是严格的完全匹配。
- `TargetWindowMatchMode` 在配置文件中存在，但 `send-message.ps1` 当前版本并未显式读取该值。

---

## English Instructions

### 1. Purpose
This program keeps a Windows session active and sends a final message to a target window at a scheduled time. It consists of two parts:
- `keep-online.ps1`: sends keep-alive signals at random intervals;
- `send-message.ps1`: activates the target window and sends the final message.

### 2. Workflow
1. `keep-online.ps1` loads `keep-online-config.json`.
2. It sends keep-alive signals using configured method:
   - `Auto`: try mouse movement first, fallback to keyboard space;
   - `Mouse`: only mouse movement;
   - `Keyboard`: only keyboard space.
3. When the target `FinalSendTime` is reached, `keep-online.ps1` calls `send-message.ps1`.
4. `send-message.ps1` reads window target, offset, delay and message templates, finds the window by title substring, activates it, clicks into the input area, pastes the message, and presses Enter.

### 3. How to Run
- In PowerShell:
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\keep-online.ps1`
- Or run the helper batch:
  `run-keep-online.bat`

### 4. Key Configuration
- `KeepAliveIntervalMinSeconds`: minimum keep-alive interval in seconds.
- `KeepAliveIntervalMaxSeconds`: maximum keep-alive interval in seconds.
- `KeepAliveMethod`: keep-alive method, `Auto` / `Mouse` / `Keyboard`.
- `FinalSendTime`: target send time in 24-hour format; the final message is sent after this time plus a random offset.
- `FinalMessageDelayMinSeconds`: minimum random delay for final message.
- `FinalMessageDelayMaxSeconds`: maximum random delay for final message.
- `TargetWindowName`: target window title keyword.
- `ClickOffsetY`: vertical offset inside the target window click area.
- `TargetWindowActivateDelayMs`: delay after activating the target window, in milliseconds.
- `FinalMessageTemplates`: final message templates; `{0}` is replaced with current timestamp.
- `KeepOnlineDebug`: enable debug log output.

### 5. Implementation Notes
- `keep-online.ps1` sends keep-alive signals through Win32 `SendInput`.
- `send-message.ps1` enumerates visible windows with `EnumWindows` and `GetWindowText`, and matches titles using a substring search.
- This method is more robust than exact window titles, especially for inactive windows or child window titles.

### 6. Notes
- Current `send-message.ps1` matches when the window title contains `TargetWindowName`, not with exact equality.
- `TargetWindowMatchMode` exists in the config file, but the current `send-message.ps1` version does not explicitly use it.

---

## 日本語説明

### 1. 目的
このプログラムは Windows 上でオンライン状態を維持し、指定した時間にターゲットウィンドウへメッセージを送信します。以下の 2 つの部分で構成されています。
- `keep-online.ps1`: ランダムな間隔で保活信号を送信します。
- `send-message.ps1`: ターゲットウィンドウをアクティブにして最終メッセージを送信します。

### 2. 動作の流れ
1. `keep-online.ps1` が `keep-online-config.json` を読み込みます。
2. 設定された方法で保活信号を送信します。
   - `Auto`: まずマウス移動を試し、失敗したらスペースキーを送信します。
   - `Mouse`: マウス移動のみ。
   - `Keyboard`: スペースキーのみ。
3. 指定した `FinalSendTime` に到達すると、`keep-online.ps1` が `send-message.ps1` を呼び出します。
4. `send-message.ps1` は対象ウィンドウ名、オフセット、遅延、メッセージテンプレートを読み込み、タイトルの部分一致でウィンドウを探してアクティブ化し、入力欄をクリックしてメッセージを貼り付け、Enter キーで送信します。

### 3. 実行方法
- PowerShell から実行:
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\keep-online.ps1`
- またはバッチファイルを実行:
  `run-keep-online.bat`

### 4. 主な設定項目
- `KeepAliveIntervalMinSeconds`: 保活信号の最小間隔（秒）。
- `KeepAliveIntervalMaxSeconds`: 保活信号の最大間隔（秒）。
- `KeepAliveMethod`: 保活方法。`Auto` / `Mouse` / `Keyboard`。
- `FinalSendTime`: 24 時間形式の送信目標時刻。この時刻以降にランダム遅延を加えて最終メッセージを送信します。
- `FinalMessageDelayMinSeconds`: 最終メッセージの最小ランダム遅延（秒）。
- `FinalMessageDelayMaxSeconds`: 最終メッセージの最大ランダム遅延（秒）。
- `TargetWindowName`: 対象ウィンドウタイトルのキーワード。
- `ClickOffsetY`: 対象ウィンドウ内部のクリック位置の垂直オフセット。
- `TargetWindowActivateDelayMs`: ウィンドウアクティブ化後の待機時間（ミリ秒）。
- `FinalMessageTemplates`: 最終メッセージテンプレート。`{0}` は現在時刻に置換されます。
- `KeepOnlineDebug`: デバッグ出力を有効にします。

### 5. 実装のポイント
- `keep-online.ps1` は Win32 の `SendInput` を使って保活信号を送信します。
- `send-message.ps1` は `EnumWindows` と `GetWindowText` で可視ウィンドウを列挙し、タイトルの部分一致で検索します。
- この方法は、非アクティブなウィンドウやサブウィンドウのタイトルにも対応しやすいです。

### 6. 付記
- 現在の `send-message.ps1` の一致方法は、ウィンドウタイトルに `TargetWindowName` を含むかどうかです。完全一致ではありません。
- `TargetWindowMatchMode` は設定ファイルにあるものの、現時点の `send-message.ps1` はその値を明示的には使用していません。
