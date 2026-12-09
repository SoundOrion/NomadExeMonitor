Nomad Monitor SuiteとTemporal Monitor Suiteの両方について、実際のZIP内のソースコードを確認し、変更箇所をまとめました。

今回は以下の方針とします。

- EXEの配置場所を変更可能にする。
- 設定ファイル・ログ・監視履歴の保存場所を変更する。
- インストール直後はサービスを起動しない。
- Windows起動時のサービス自動起動設定は維持する。

## **1. 変更対象ファイル一覧**

両プロジェクトとも共通です。

| ファイル                    | 変更要否 | 変更内容             |
| ----------------------- | ---- | ---------------- |
| `Install.ps1`           | 必要   | 配置先変更・サービス起動処理削除 |
| `Shared/Shared.cs`      | 必要   | データ保存先変更         |
| `Build.ps1`             | 不要   | —                |
| `Uninstall.ps1`         | 不要   | —                |
| `Service/Program.cs`    | 不要   | —                |
| `Tray/Program.cs`       | 不要   | —                |
| `settings.example.json` | 任意   | 初期監視設定           |

**基本的には2ファイルだけ変更すれば大丈夫です。**

## **2. Nomad Monitor Suite**

### **① Install.ps1（5～6行目）**

変更前：

```
$bin=Join-Path $env:ProgramFiles 'NomadMonitorSuite'
$data=Join-Path $env:ProgramData 'NomadMonitorSuite'
```

変更後：

```
$bin = 'D:\Apps\NomadMonitorSuite'
$data = 'D:\Data\NomadMonitorSuite'
```

### **② Shared/Shared.cs（9行目）**

変更前：

```
public static string Root => Path.Combine(
    Environment.GetFolderPath(
        Environment.SpecialFolder.CommonApplicationData),
    "NomadMonitorSuite");
```

変更後：

```
public static string Root => @"D:\Data\NomadMonitorSuite";
```

## **3. Temporal Monitor Suite**

### **① Install.ps1（5～6行目）**

変更前：

```
$bin=Join-Path $env:ProgramFiles 'TemporalMonitorSuite'
$data=Join-Path $env:ProgramData 'TemporalMonitorSuite'
```

変更後：

```
$bin = 'D:\Apps\TemporalMonitorSuite'
$data = 'D:\Data\TemporalMonitorSuite'
```

### **② Shared/Shared.cs（9行目）**

変更前：

```
public static string Root => Path.Combine(
    Environment.GetFolderPath(
        Environment.SpecialFolder.CommonApplicationData),
    "TemporalMonitorSuite");
```

変更後：

```
public static string Root => @"D:\Data\TemporalMonitorSuite";
```

`Install.ps1` の `$data` と `Shared.cs` の `Root` は必ず同じパスにしてください。

## **4. インストール後にサービスを起動しない**

Nomad・Temporalともに、`Install.ps1` の末尾付近にある以下の1行を削除、またはコメントアウトしてください。

```
Start-Service $name
```

変更後：

```
# Start-Service $name
```

これだけで、インストール直後はサービスが停止した状態になります。

なお、以下の設定は変更不要です。

```
StartMode='Automatic'
```

これを残すことで、次回Windows起動時にはサービスが自動起動します。

| タイミング       | サービスの動作 |
| ----------- | ------- |
| インストール直後    | 停止      |
| 手動起動時       | 起動      |
| Windows再起動時 | 自動起動    |
| サービス異常終了時   | 自動再起動   |
| バージョンアップ直後  | 停止      |

既存サービスを更新するための `Stop-Service` は削除しないでください。

### **修正済みInstall.ps1**

サービスを起動しないように修正したファイルも用意しました。

**Nomad用 Install.ps1**

インストール後の起動処理を削除済み

ダウンロード⁠

**Temporal用 Install.ps1**

インストール後の起動処理を削除済み

ダウンロード⁠

ダウンロード後、各プロジェクトの `Install.ps1` と置き換えてください。配置先はまだ元のProgram Files・ProgramDataの設定を維持していますので、ご希望のパスに変更してください。

## **5. 配置先に合わせた変更コード生成**

以下で配置場所を入力すると、それぞれの修正コードをコピーできます。

NomadTemporal

EXE配置先の親フォルダ

設定・ログ保存先の親フォルダ

**Install.ps1**

&#x20;コピー

$bin = 'D:\Apps\NomadMonitorSuite'\
$data = 'D:\Data\NomadMonitorSuite'

**Shared/Shared.cs**

&#x20;コピー

public static string Root => @"D:\Data\NomadMonitorSuite";

## **6. 最終的なフォルダ構成**

上記のDドライブの設定例の場合です。

&#x20;\**D:\**

&#x20;**Apps**

&#x20;NomadMonitorSuite

&#x20;NomadMonitor.Service.exe

&#x20;NomadMonitor.Tray.exe

&#x20;TemporalMonitorSuite

&#x20;TemporalMonitor.Service.exe

&#x20;TemporalMonitor.Tray.exe

&#x20;**Data**

&#x20;NomadMonitorSuite

&#x20;config

&#x20;settings.json

&#x20;private

&#x20;state.json

&#x20;monitor.log

&#x20;public

&#x20;status.json

&#x20;TemporalMonitorSuite

&#x20;config

&#x20;settings.json

&#x20;private

&#x20;state.json

&#x20;monitor.log

&#x20;public

&#x20;status.json

## **7. ビルドから運用開始までの手順**

**STEP 1：ソース修正**\
`Shared.cs` と `Install.ps1` の配置先を変更。

**STEP 2：ビルド**\
`.\Build.ps1`

**STEP 3：インストール**\
管理者権限で `.\Install.ps1` を実行。サービスは停止状態。

**STEP 4：監視設定**\
Tray.exeを起動し、接続先・監視条件・外部通知先などを設定。

**STEP 5：サービス手動起動**\
設定が完了してから監視を開始。

サービスの手動起動は管理者権限のPowerShellで実行します。

```
Start-Service NomadMonitorSuite
Start-Service TemporalMonitorSuite
```

停止する場合：

```
Stop-Service NomadMonitorSuite
Stop-Service TemporalMonitorSuite
```

状態確認：

```
Get-Service NomadMonitorSuite, TemporalMonitorSuite
```

## **8. 補足・注意事項**

- EXEの配置先だけ変更する場合は、C#の再ビルドは不要です。
- データ保存先も変更する場合は、`Shared.cs` の変更後に再ビルドが必要です。
- 既存のデータ保存先を変更しても、以前の設定や監視履歴は自動移行されません。
- 配置先には管理者が管理する専用フォルダを使用してください。既存のインストールスクリプトにはアクセス権限を設定する処理があります。
- 既存のタスクトレイ自動起動設定がある場合は、配置変更後に登録し直してください。
- 修正済みスクリプトのWindows実機試験は未実施です。

**インストールとサービス起動を分離することで、監視先や通知条件を設定してから監視を開始できるようになります。** 業務環境ではこちらの運用のほうが扱いやすいと思います。