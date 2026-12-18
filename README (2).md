# TemporalMonitorSuite

## 背景・開発目的

既存の [NomadExeMonitor](https://github.com/SoundOrion/NomadExeMonitor) は、Nomad の HTTP API を通じて、Windows の `raw_exec` タスクとして動作する EXE の稼働状態や再起動回数などを確認するコンソールアプリケーションです。

現在、Temporal Worker を Nomad Client 上の EXE として常駐稼働させています。しかし、Nomad 上で Worker が `Running` と表示されていても、Temporal Server に接続できていることや、Task Queue からタスクを取得して Workflow を正常に処理できていることまでは確認できません。

そこで、既存の NomadExeMonitor を起点として、監視の範囲と運用方法を次のように拡張します。

- **NomadMonitorSuite**：NomadExeMonitor の監視機能を常駐化し、Nomad Server・Client・Worker の稼働異常を継続的に監視・通知する。
- **TemporalMonitorSuite**：Temporal Server の死活や Task Queue、Worker のポーリング状況などを監視し、EXE の稼働状態だけでは検知できない異常を補完する。

目的は、インフラ・プロセスの稼働状況と、Temporal 側の処理状況を両面から監視し、障害を早期に検知できるようにすることです。

TemporalMonitorSuite は NomadMonitorSuite とは独立した Windows サービスとして動作します。監視処理を Windows サービス、状態表示・設定操作をタスクトレイアプリに分離することで、ユーザーのログオン状態に依存せずに監視と外部通知を継続できる構成としています。

## システム構成

```mermaid
flowchart TD
    T["Temporal Server"] <-->|gRPC / Temporal SDK| S["TemporalMonitor.Service.exe<br/>Windows サービス"]
    S -->|監視結果・通知履歴を書き込み| R["status.json"]
    R -->|読み取り| U["TemporalMonitor.Tray.exe<br/>タスクトレイアプリ"]
    U -->|設定変更・保存| C["settings.json"]
    C -->|監視周期ごとに読み取り| S
    S <-->|監視状態・送信待ちの保存と復元| D["state.json"]
    S -->|異常通知・復旧通知| N["外部通知<br/>メール / Teams / Slack / Webhook"]
    U --> W["Windows 通知"]
```

## Windows サービス

**TemporalMonitor.Service.exe**（サービス名：`TemporalMonitorSuite`）

バックグラウンドで稼働し、監視に関する処理を担当します。

- Temporal Server の死活・gRPC 応答、Namespace、Task Queue、Worker Poller の監視
- 設定に応じた Workflow の失敗件数監視、Canary Workflow による実動作確認
- 異常継続時間の判定、重複通知の抑制、復旧判定
- 監視結果・履歴の保存、外部通知の送信と再送

タスクトレイアプリを終了しても、Windows サービスが稼働していれば監視と外部通知は継続されます。
Prometheus は必須ではなく、Temporal SDK による直接監視が可能です。

## タスクトレイアプリ

**TemporalMonitor.Tray.exe**

ログオン中のユーザー向けの操作画面です。Temporal Server の監視処理そのものは行いません。

- Windows サービスが保存した監視状況・通知履歴の表示
- 監視設定・通知先の変更（管理者権限）
- 新しい異常・復旧イベントの Windows 通知

## サービスとタスクトレイの連携

両者は独立したプロセスとして動作し、共通の JSON ファイルを介して情報を受け渡します。

| ファイル | 役割 |
| --- | --- |
| `settings.json` | 監視条件・接続先・通知先。トレイで編集し、サービスが監視周期ごとに読み込む |
| `status.json` | サービスが出力する監視状況・通知履歴。トレイが定期的に読み込む |
| `state.json` | サービス専用の異常観測時間・通知状態・未送信通知の永続保存 |

設定と状態は既定で `%ProgramData%\TemporalMonitorSuite` 配下に保存します。
サービスとトレイの双方が同じデータ保存先を参照します。

## 稼働時の関係

| 状態 | 監視・外部通知 | 画面表示・Windows 通知 |
| --- | --- | --- |
| サービス・トレイともに起動 | 動作する | 動作する |
| サービスのみ起動（ログオフ時など） | 動作する | 動作しない |
| トレイのみ起動 | 停止 | 最終保存状態を表示（新しい監視結果は取得されない） |

NomadMonitorSuite とは別の Windows サービス・タスクトレイアプリとして動作します。
Nomad 側では Worker のプロセス稼働、Temporal 側では Server やタスク処理の状況を監視する構成です。
