# KeepOnline ツール 説明書

PCのオンライン状態を維持し、指定時刻に退勤メッセージを自動送信するツールです。

---

## ファイル構成

| ファイル | 役割 |
|---|---|
| `start_keep_online.bat` | 起動用バッチファイル |
| `random_action.ps1` | メインスクリプト（キープオンライン＋退勤トリガー） |
| `sendwords.ps1` | 退勤メッセージ送信スクリプト |

---

## 起動方法

`start_keep_online.bat` をダブルクリックして実行します。

```
start_keep_online.bat
  └─ powershell -ExecutionPolicy Bypass -File random_action.ps1
```

---

## 設定項目（random_action.ps1）

スクリプト上部の `Settings` セクションで変更します。

```powershell
$mode            = "mouse"   # 動作モード（後述）
$mouseDelta      = 200       # マウス移動の最大距離（ピクセル）
$minSeconds      = 60        # アクション間隔の最小秒数
$maxSeconds      = 180       # アクション間隔の最大秒数
$taikinHour      = 18        # 退勤トリガーの時（24時間）
$taikinMinute    = 02        # 退勤トリガーの分
$taikinMaxDelay  = 300       # 退勤トリガーのランダム遅延上限（秒）
```

### 動作モード（$mode）

| 値 | 動作 |
|---|---|
| `"shift"` | Shift キーをランダム間隔で送信する |
| `"mouse"` | マウスをランダムに移動し、200ms 後に元の位置に戻す（スクリーンロック防止対応） |

---

## 実行ロジック

```
起動
  │
  ├─ 退勤時刻を決定
  │    taikinHour:taikinMinute に 0〜taikinMaxDelay 秒のランダム遅延を加算
  │    例）18:02 + 0〜300秒 → 18:02〜18:07 のいずれか
  │
  └─ メインループ（Ctrl+C で停止）
       │
       ├─ 現在時刻 >= 退勤時刻？
       │    YES → sendwords.ps1 を実行して終了
       │    NO  → 続行
       │
       ├─ 次回アクションまでの待機時間を決定
       │    minSeconds〜maxSeconds 秒のランダム値
       │
       ├─ 10秒ごとに退勤時刻をチェックしながら待機
       │
       └─ アクション実行
            mode = "shift" → Shift キー送信
            mode = "mouse" → マウスを最大 mouseDelta ピクセル相対移動 → 200ms 後に逆方向へ復元
```

### マウスモードの実装について

`mouse` モードは Windows の `SendInput` API（`MOUSEEVENTF_MOVE` フラグ）を使って相対移動イベントを送信します。

| 方式 | アイドルタイマーリセット |
|---|---|
| `SetCursorPos`（座標直接書き換え） | されない場合がある |
| `SendInput` + `MOUSEEVENTF_MOVE` | される（ハードウェア入力として認識） |

Windows のスクリーンロック判定は `GetLastInputInfo` によるアイドル時間を参照しており、`SendInput` 経由のイベントのみが確実にこのタイマーをリセットします。そのため `SetCursorPos` ではスクリーンロックを防げませんでした。

---

## 退勤メッセージ送信ロジック（sendwords.ps1）

退勤時刻になると自動で実行されます。

1. 送信テキスト（`$sendwords`）をクリップボードにコピー
2. Teams のプロセスを検索してウィンドウをアクティブ化
3. `Ctrl+V` で貼り付け → `Enter` で送信

### 送信テキストの変更

```powershell
$sendwords = "下班"   # ← ここを書き換える
```

---

## 注意事項

- `mouse` モードはマウスを一時的に移動させるため、操作中に実行されると意図しない動作になる場合があります。
- 退勤トリガーはスクリプト起動時に一度だけ計算されます。起動後に設定を変更しても反映されません。送信先のアプリを起動してフォーカスを設定することが必要となりあす。
- Shift キーモードは、テキスト入力フィールドにフォーカスがある場合、入力に影響しない Shift 単押しのため文字は入力されません。
