# Nomad Web UI から Terraform へ
## Windows オンプレミス環境で始める IaC 学習・運用改善ロードマップ

## 1. 背景と目的

現在は Windows のオンプレミス環境で Nomad を運用しており、Web UI 上で HCL のジョブ定義を直接編集・投入している。

この方法でも日常運用は成立する。Terraform は Nomad の利用に必須ではない。しかし、将来の構成拡大や自動化を見据え、既存の Nomad 環境を教材にして IaC（Infrastructure as Code）の知見を獲得しておきたい。

本ロードマップの目的は、現在の環境を作り直すことではなく、次の段階を通じて、必要な範囲からコード管理・デプロイ自動化・構成管理を取り入れることである。

- Web UI での変更をファイルとして残し、再現可能にする。
- Nomad CLI でリモート操作し、手作業の手順を減らす。
- Git で変更履歴とレビューの仕組みを整える。
- Terraform で望ましい構成と State の管理を学ぶ。
- 将来、複数サービスやインフラを横断的に管理できるようにする。

> 方針：技術は小さく先行導入して学び、適用範囲は必要に応じて広げる。すべてを Terraform に移行すること自体をゴールにしない。

## 2. なぜ今 Terraform を学ぶのか

小規模な環境では Web UI や CLI で十分なことも多い。一方、ジョブ数、環境数、運用担当者、変更頻度が増えると、手順の抜け漏れや設定差異が発生しやすくなる。

必要になってから導入する場合、稼働中の環境を移行しながら、新しい技術の学習や変更影響の確認を行う必要がある。余裕のある段階で検証しておけば、この負担を分散できる。

Nomad はすでに HCL による宣言的なジョブ定義を備えている。既存のジョブ仕様やスケジューリングの知識を活かしながら、Terraform 固有の State、Plan、Provider、依存関係、変数、モジュールなどを学べる。追加のクラウド契約を必須としない点もメリットである。

ただし、Terraform の導入には State の保護、バージョン管理、運用ルールの整備などのコストが加わる。学習用の小さな構成から始め、運用上の便益が得られる部分だけ本番へ適用する。

## 3. 役割の違い

| 項目 | Nomad Web UI | Nomad CLI + Git / スクリプト | Terraform |
| --- | --- | --- | --- |
| ジョブ投入・変更 | 手動 | コマンド・自動化 | コードを宣言し適用 |
| ジョブ定義のバージョン管理 | 別途必要 | Git で管理 | Git で管理 |
| 差分の事前確認 | UI の計画機能等 | nomad job plan | terraform plan |
| 運用手順の自動化 | 限定的 | スクリプトで実装 | 宣言的な構成管理 |
| 管理状態の記録 | Nomad 内部の状態 | 必要に応じて自作 | Terraform State |
| 製品をまたぐ構成管理 | 対象外 | API や CLI を個別に連携 | Provider で統合 |
| ログ・稼働状況の確認 | 得意 | 得意 | 通常は UI / CLI を併用 |

スクリプトは「何を実行するか」を記述する。Terraform は「どのリソースがどの設定で存在すべきか」を記述し、State と Provider を通じて差分を評価する。ただし CLI から投入する Nomad の HCL も宣言的であり、Terraform だけが宣言的なわけではない。

## 4. 想定するシステム構成

```mermaid
flowchart TD
    UI["Nomad Web UI"]
    CLI["管理用 Windows PC / Nomad CLI"]
    TF["管理用 Windows PC / Terraform"]
    Git["Git リポジトリ / HCL・Terraform コード"]
    Server["既存 Nomad Server"]
    C1["Windows Client 01"]
    C2["Windows Client 02"]
    C3["Windows Client 03"]
    Git --> CLI
    Git --> TF
    UI --> Server
    CLI -->|HTTP(S) API| Server
    TF -->|HTTP(S) API| Server
    Server --> C1
    Server --> C2
    Server --> C3
```

CLI や Terraform は別の PC から Nomad Server の API に接続できる。ジョブの配置先は Nomad Server のスケジューラーが決め、Nomad Client が実行する。すべての Client に Terraform をインストールする必要はない。

上図の Client 台数は説明用の例。実環境の構成や認証方式に合わせる。

## 5. 全体ロードマップ

| 段階 | やること | 学べること | 次へ進む基準 |
| --- | --- | --- | --- |
| 0. 現状整理 | Web UI のジョブ・環境情報を確認 | 現在の運用と依存関係 | 検証対象と本番を区別できる |
| 1. ファイル化 | HCL をローカル保存し Git 管理 | 再現性・変更履歴 | UI に頼らず定義を確認できる |
| 2. CLI | リモートから plan / run / status | API 経由のデプロイ | 検証ジョブを CLI で管理できる |
| 3. Terraform | 検証ジョブ 1 つを管理 | Provider・State・Plan・Apply | 作成・変更・削除と State の関係を説明できる |
| 4. 既存ジョブ移行 | CLI で投入済みの検証ジョブを import | 管理主体の移行・差分確認 | 意図しない変更なしに取り込みを確認できる |
| 5. 複数ジョブ管理 | 変数・共通設定・環境分離 | for_each・templatefile・module | 複数環境で再現できる |
| 6. チーム・CI/CD | State 保護・レビュー・承認付き Apply | 自動化・排他制御・監査 | 安全に共同運用できる |
| 7. 横断的な IaC | 必要に応じて DNS・VM・Consul 等と連携 | 複数 Provider・依存関係 | 実際の運用課題が解消される |

各段階で止めても構わない。例えば段階 2 で十分に改善した場合、業務のデプロイは CLI のまま、Terraform は検証用途として段階 3 以降を進められる。

## 6. 段階 0〜1：既存 HCL のファイル化と Git 管理

管理用 Windows PC で、以下のようなディレクトリを用意する。

```text
nomad-iac/
├── README.md
├── .gitignore
├── jobs/
│   ├── practice.nomad.hcl
│   └── （既存ジョブのレビュー済み HCL）
└── terraform/
    └── lab/
        └── main.tf
```

1. Web UI の各ジョブから元の HCL を取り出し、個別ファイルへ保存する。
2. ジョブ ID、namespace、region、datacenter、node pool、実行ドライバー、依存サービスを確認する。
3. パスワード・トークン・機密情報が含まれていないか確認する。機密情報は Git に登録しない。
4. Git で差分・履歴を管理する。

```powershell
git init
git status
# 内容と .gitignore をレビューしてから対象ファイルを選択
git add README.md .gitignore jobs/practice.nomad.hcl
git commit -m "Add Nomad practice job definition"
```

CLI の `nomad job inspect -hcl <job-id>` でも原本の HCL を取得できる場合がある。使用中の Nomad バージョン、原本の保存状況、投入方法によって利用できない場合は Web UI の原本を確認し、JSON のジョブ定義も参考にする。取得した内容は機密情報や HCL 変数の有無を確認してから保存する。

## 7. 段階 2：Windows から Nomad CLI を使う

[Nomad の公式ダウンロードページ](https://developer.hashicorp.com/nomad/install)から環境に対応する CLI を入手し、使用中のサーバーバージョンとの互換性を確認して PATH を設定する。管理用 PC で Nomad Agent を起動する必要はない。

PowerShell で接続先を設定する。

```powershell
nomad version
# 以下は例。実際の Nomad API 接続先に置き換える
$env:NOMAD_ADDR = "https://nomad.example.internal:4646"
nomad node status
nomad job status
```

ACL を使用する環境では適切な権限の `NOMAD_TOKEN`、TLS では必要に応じて CA 証明書なども設定する。既存環境が HTTP の場合は実際の接続方式に合わせるが、認証情報の通信保護を含めて TLS を検討する。接続できない場合は DNS、ネットワーク、Firewall、ACL、証明書を確認する。外部公開や TLS 検証の無効化で解決しない。

### 検証ジョブの用意

既存ジョブと重複しない ID（例：`terraform-lab`）を使い、ポート、共有ファイル、永続ストレージ、DB 書き込み等の副作用がない検証用ジョブを作る。可能なら検証用 Client / namespace を利用する。

参考例（Windows の検証 Client で `raw_exec` が既に許可されている場合のみ）：

```hcl
# jobs/practice.nomad.hcl
job "terraform-lab" {
  datacenters = ["dc1"]
  type        = "batch"

  constraint {
    attribute = "${node.unique.name}"
    value     = "windows-lab-01"
  }

  group "practice" {
    task "hello" {
      driver = "raw_exec"

      config {
        command = "powershell.exe"
        args = [
          "-NoProfile", "-NonInteractive", "-Command",
          "Write-Output 'Hello from Nomad'; Start-Sleep -Seconds 30"
        ]
      }

      resources {
        cpu    = 100
        memory = 128
      }
    }
  }
}
```

`dc1` と `windows-lab-01` は仮の値。既存設定に合わせ、指定した Client が稼働可能か確認する。上記は短時間で終了する batch ジョブ。終了後に実行履歴を観察できる。

**raw_exec は隔離なしで Nomad の実行ユーザー権限を使用するため、無効な環境で学習目的だけに有効化しない。** その場合は既に承認されている実行ドライバーを利用した無害な検証ジョブに置き換える。

リポジトリのルートから実行する。

```powershell
nomad job validate ./jobs/practice.nomad.hcl
nomad job plan ./jobs/practice.nomad.hcl

# 変更対象とスケジューリング結果を確認してから実行
nomad job run ./jobs/practice.nomad.hcl

nomad job status terraform-lab
# Web UI でも対応する Job / Allocation / ログを確認
```

CLI での検証が終わったら、Terraform で新規作成を練習するため、検証ジョブだけ停止・登録解除する。

```powershell
nomad job stop -purge terraform-lab
```

**注意：** このコマンドは指定ジョブを停止し登録解除する。対象のジョブ ID、namespace、region、接続先が検証用であることを必ず確認する。運用中の既存ジョブには実行しない。

> CI/CD を作る際は、nomad job plan の終了コード 1 が allocation の生成・削除予定を表す正常な差分の場合があることに注意する。単純な「0 以外はエラー」という判定にしない。

## 8. 段階 3：Terraform で 1 ジョブを管理する

[Terraform 公式ダウンロードページ](https://developer.hashicorp.com/terraform/install)から Windows 版を入手し、PATH を設定する。

```powershell
terraform version
```

`terraform/lab/main.tf` を作成する。

```hcl
terraform {
  required_providers {
    nomad = {
      source  = "hashicorp/nomad"
      version = "~> 2.6.0"
    }
  }
}

# NOMAD_ADDR などの接続情報は環境変数から取得する
provider "nomad" {}

resource "nomad_job" "practice" {
  jobspec = file("${path.module}/../../jobs/practice.nomad.hcl")
}
```

Provider のバージョン指定は例。使用中の Nomad Server と互換性のあるバージョンを公式情報で確認して選択する。初回 `terraform init` には Provider の取得が必要なため、閉域網では社内ミラー等を準備する。生成された `.terraform.lock.hcl` は Git に登録する。

Nomad CLI の場合と同じ `NOMAD_ADDR` を設定し、初回は検証ジョブが未登録であることを確認する。次のコマンドは `terraform/lab` ディレクトリで実行する。

```powershell
Set-Location ./terraform/lab

terraform init
terraform fmt
terraform validate
terraform plan
```

新規ジョブ 1 件の作成だけが意図された Plan であることを確認する。問題なければ Apply する。

```powershell
terraform apply
terraform state list
nomad job status terraform-lab
terraform plan
```

Web UI からジョブと Allocation の状態を確認する。Terraform の Apply 成功はアプリケーションの正常動作を単独で保証しないため、Nomad の状態とログも確認する。

### 最初に試す実験

- [ ] 新規ジョブを作成し、Web UI 上で確認する。
- [ ] HCL の CPU やメモリ等を変更し、Plan の差分を確認して Apply する。
- [ ] 設定変更なしで Plan を再実行し、想定した差分になっているか確認する。
- [ ] 検証ジョブだけを Web UI で変更し、Terraform Plan および Nomad の現状を比較する。差分の検出範囲は Provider の実装に依存する。
- [ ] Git 上の定義を変更前に戻し、Plan を確認してから Apply する。
- [ ] 検証ジョブ以外が State にないことを確認して削除を試す。

```powershell
terraform state list
terraform plan -destroy
# 検証ジョブのみであることを確認してから実行
terraform destroy
```

Terraform State は実環境とコードを対応付ける管理情報であり、Nomad 自体の稼働状態すべてを保存したバックアップではない。State を削除しても、実際のジョブが自動的に消えるわけではない。

## 9. 段階 4：既存ジョブの Terraform 管理への移行

本番ではなく、CLI または Web UI から既に投入した検証ジョブを使って import を練習する。

1. 段階 3 の検証ジョブを削除済みであることを確認し、CLI で同じ HCL を再投入する。
2. Terraform 側に対応する `resource "nomad_job" "practice"` を用意し、保存した HCL の内容、接続先、region、namespace、ジョブ ID を一致させる。
3. 同じジョブが別の Terraform State に存在しないことを確認する。
4. Terraform の State に既存ジョブを取り込む。
5. Plan を確認し、意図しない差分・削除・再作成がある場合は Apply せず、理由を調査する。

```powershell
# terraform/lab で実行（default namespace の例）
nomad job run ../../jobs/practice.nomad.hcl
terraform import nomad_job.practice "terraform-lab@default"
terraform plan
```

Nomad Provider の import ID は通常 `<job-id>@<namespace>` 形式。実際に採用した Provider バージョンの仕様も確認する。

Import は既存リソースと State を関連付ける手順であり、完全な Terraform コードを自動生成する手順ではない。対象ジョブの HCL と State、実環境の内容を照合する。

本番への適用は、検証で手順を確立した後、ジョブ単位で影響確認・バックアップ・変更承認・復旧手順を準備する。同一ジョブを UI、CLI、Terraform から日常的に並行更新しない。

## 10. 段階 5〜7：管理対象と運用を段階的に拡張する

### 複数ジョブを管理する

共通設定が増えたときは、初めて変数、`for_each` や `templatefile()` を導入する。例えば `terraform/lab/main.tf` の単独リソースを次のように拡張できる。

```hcl
locals {
  jobs = {
    practice = "practice.nomad.hcl"
    # app_a = "app-a.nomad.hcl"
  }
}

resource "nomad_job" "apps" {
  for_each = local.jobs
  jobspec  = file("${path.module}/../../jobs/${each.value}")
}

# 既存の practice リソースを移行する場合のみ使用
moved {
  from = nomad_job.practice
  to   = nomad_job.apps["practice"]
}
```

すでに管理中のリソースのアドレスを変更すると、移行を宣言しなければ削除・再作成となる可能性がある。moved ブロックを使い、Plan で確認する。

検証・本番やインフラ・アプリで管理責任やリリース周期が異なる場合は、ディレクトリと State を分ける。単にファイルを分けるだけでは State は分離されない。

### チーム運用・CI/CD

```mermaid
flowchart LR
    A["Git で変更"] --> B["Pull Request"]
    B --> C["fmt / validate / plan"]
    C --> D["レビュー・承認"]
    D --> E["apply"]
    E --> F["Nomad の稼働確認"]
```

- CI から Nomad API と State の保存先に安全に接続できるようにする。
- State の保存先はアクセス制御、バックアップ、暗号化、排他制御を考慮して選定する。
- Apply は承認付きで実行し、同じ State への同時適用を防ぐ。
- プラン結果にも機密情報が含まれ得るため保存・公開範囲を制限する。
- Git にコードを置くだけで自動デプロイにはならない。CI/CD の実行環境を整える。
- 更新頻度の高いアプリは CLI + CI/CD、共通基盤は Terraform といった併用も可。

### 複数製品との統合

必要になった段階で、対応する Provider を確認し、DNS、仮想マシン、Consul、Vault 等と組み合わせる。IaC の依存関係や共通変数を使えることが Terraform の利点である。

既存の物理サーバーや Windows OS の任意の設定、Nomad Agent 自体の設定が Nomad Provider だけで管理できるわけではない。必要に応じて別の Provider、構成管理ツール、PowerShell 等を併用する。

## 11. 運用ルールと安全対策

- [ ] 検証ジョブの ID、namespace、region、接続先を確認する。
- [ ] 本番ジョブの HCL と依存関係を記録し、復旧手順を用意する。
- [ ] Terraform 管理下のジョブの変更元は原則 Git 上の HCL に統一する。
- [ ] Plan で削除・置換・意図しないジョブ変更がないか確認してから Apply する。
- [ ] ACL は必要最小限の権限を付与し、トークンは安全な方法で渡す。
- [ ] State、認証情報、機密変数、保存された Plan を Git に登録しない。
- [ ] Provider を更新する際は互換性を確認し、検証環境で試す。
- [ ] Apply 後に Nomad のジョブ・Allocation・ログを確認する。
- [ ] UI / CLI は監視・調査・緊急対応に活用する。緊急変更後は管理コードとの整合を回復する。

`.gitignore` の例：

```gitignore
.terraform/
*.tfstate
*.tfstate.*
.terraform.tfstate.lock.info
*.tfplan
tfplan
*.tfvars
*.tfvars.json
.env
.env.*
crash.log
crash.*.log

# .terraform.lock.hcl は無視しない
```

秘密値の混入を防ぐ仕組みとして、これとは別にコミット前のレビューやシークレット検出を実施する。上記は例であり、すべての秘密ファイルを自動で除外するものではない。State のローカル実験ではアクセス制限のある場所に保存し、共有運用前に安全なバックエンドを整備する。

## 12. 当面の到達目標

最初の目標は、本番全体を Terraform に移行することではない。

- [ ] Web UI の HCL をファイルとして保存し、Git で管理できる。
- [ ] 管理 PC から CLI で Nomad Server に接続できる。
- [ ] CLI で検証ジョブを plan / run できる。
- [ ] Terraform で同等の検証ジョブを作成・変更・削除できる。
- [ ] Terraform 管理下の設定と実環境の差分を確認できる。
- [ ] 既存ジョブを import する際に安全な手順を説明できる。
- [ ] Terraform が有効な用途と、CLI だけで十分な用途を区別できる。

ここまで到達すれば、今の Nomad 環境で Terraform を試しながら、将来より大きなインフラの構成管理へ応用するための基礎を獲得できる。

## 13. 参考資料（公式）

- [Nomad CLI の概要とリモート操作](https://developer.hashicorp.com/nomad/commands)
- [Nomad CLI: job inspect](https://developer.hashicorp.com/nomad/commands/job/inspect)
- [Nomad CLI: job plan](https://developer.hashicorp.com/nomad/commands/job/plan)
- [Nomad CLI: job run](https://developer.hashicorp.com/nomad/commands/job/run)
- [Nomad raw_exec ドライバーの注意事項](https://developer.hashicorp.com/nomad/docs/deploy/task-driver/raw_exec)
- [Terraform のインストール](https://developer.hashicorp.com/terraform/install)
- [Terraform Nomad Provider](https://registry.terraform.io/providers/hashicorp/nomad/latest/docs)
- [nomad_job リソース](https://registry.terraform.io/providers/hashicorp/nomad/latest/docs/resources/job)
- [Terraform 構成管理のスタイルガイド](https://developer.hashicorp.com/terraform/language/style)

---

本 README のコマンド・構成は学習用の例であり、実際の Nomad サーバーへの接続・実行テストは行っていない。現在の Nomad / Terraform のバージョン、ACL、TLS、ネットワーク、ドライバー、ジョブ構成に合わせて調整すること。
