# Zenoh Router Routing情報伝播検証

## プロジェクト概要

本プロジェクトでは、Pub/Subメッセージルーティング機能のテストとデモンストレーションのために、10個のZenohルーターを使用した単一方向チェーントポロジー構造を正常にデプロイしました。

## 1. Router設定ファイル生成

### 設定ファイルリスト

合計10個のルーター設定ファイルを生成し、単一方向チェーン接続を採用しました：

| 設定ファイル | ポート | ルーターID | 接続先 |
|------------|-------|-----------|--------|
| r1.json5 | 7447 | `11111111111111111111111111111111` | なし（開始点） |
| r2.json5 | 7448 | `22222222222222222222222222222222` | r1 (7447) |
| r3.json5 | 7449 | `33333333333333333333333333333333` | r2 (7448) |
| r4.json5 | 7450 | `44444444444444444444444444444444` | r3 (7449) |
| r5.json5 | 7451 | `55555555555555555555555555555555` | r4 (7450) |
| r6.json5 | 7452 | `66666666666666666666666666666666` | r5 (7451) |
| r7.json5 | 7453 | `77777777777777777777777777777777` | r6 (7452) |
| r8.json5 | 7454 | `88888888888888888888888888888888` | r7 (7453) |
| r9.json5 | 7455 | `99999999999999999999999999999999` | r8 (7454) |
| r10.json5 | 7456 | `10101010101010101010101010101010` | r9 (7455) |

## 2. テスト

### ルータークラスタの起動

```bash
./start_routers.sh
./view_logs.sh r1
```

### z_sub が r10 に接続

z_subを起動し、3つのトピックをサブスクライブしました：

```shell
cargo run --example z_sub -- -c ./z_sub_config.json5 --keys "demo/example/t1" --keys "test/t2" --keys "my/topic/t3"
   Compiling zenoh v1.3.3 (/Users/john/Projects/zenoh/zenoh)
   Compiling zenoh-ext v1.3.3 (/Users/john/Projects/zenoh/zenoh-ext)
   Compiling zenoh-examples v1.3.3 (/Users/john/Projects/zenoh/examples)
    Finished `dev` profile [unoptimized + debuginfo] target(s) in 4.01s
     Running `target/debug/examples/z_sub -c ./z_sub_config.json5 --keys demo/example/t1 --keys test/t2 --keys my/topic/t3`
Opening session...
Declaring Subscriber on 'demo/example/t1'...
Declaring Subscriber on 'test/t2'...
Declaring Subscriber on 'my/topic/t3'...
Press CTRL-C to quit...
Subscribed to 3 key expressions: [ke`demo/example/t1`, ke`test/t2`, ke`my/topic/t3`]
```

### z_pub が r1 に接続

起動時にパブリッシャーを宣言し、このトピックにメッセージを送信します：

```shell
Opening session...
Declaring Publisher on 'demo/example/t1'...
Press CTRL-C to quit...
Putting Data ('demo/example/t1': '[   0] Pub from Rust!')...
Putting Data ('demo/example/t1': '[   1] Pub from Rust!')...
Putting Data ('demo/example/t1': '[   2] Pub from Rust!')...
```

### r1のログ出力にすべてのルートテーブルが表示されました

```log
2025-09-11T05:56:10.560481Z  INFO rx-1 ThreadId(07) zenoh::net::routing::hat::router::pubsub: Router subs: demo/example/t1
@/11111111111111111111111111111111/router/config/**
test/t2
@/55555555555555555555555555555555/router/config/**
@/66666666666666666666666666666666/router/config/**
@/77777777777777777777777777777777/router/config/**
@/44444444444444444444444444444444/router/config/**
@/10101010101010101010101010101010/router/config/**
@/99999999999999999999999999999999/router/config/**
my/topic/t3
@/22222222222222222222222222222222/router/config/**
@/33333333333333333333333333333333/router/config/**
@/88888888888888888888888888888888/router/config/**
```

### 結論

z_subが宣言したサブスクライブトピックは、r10を経由してr1に伝播しました。

### PlantUML接続トポロジー図

```plantuml
@startuml
!theme plain
title Zenoh Router 完全システムトポロジー構造（PublisherとSubscriberを含む）

skinparam linetype ortho
skinparam rectangle {
  BorderColor #2266AA
  BackgroundColor #E8F2FF
  Shadowing false
}

skinparam actor {
  BorderColor #AA2222
  BackgroundColor #FFE8E8
  Shadowing false
}

actor z_pub as pub
rectangle r1 as r1
rectangle r2 as r2
rectangle r3 as r3
rectangle r4 as r4
rectangle r5 as r5
rectangle r6 as r6
rectangle r7 as r7
rectangle r8 as r8
rectangle r9 as r9
rectangle r10 as r10
actor z_sub as sub


pub --> r1 : メッセージを公開\nr1に接続\ntopic: demo/example/t1
r1 --> r2 : TCP接続\n単一方向ルーティング
r2 --> r3 : TCP接続\n単一方向ルーティング
r3 --> r4 : TCP接続\n単一方向ルーティング
r4 --> r5 : TCP接続\n単一方向ルーティング
r5 --> r6 : TCP接続\n単一方向ルーティング
r6 --> r7 : TCP接続\n単一方向ルーティング
r7 --> r8 : TCP接続\n単一方向ルーティング
r8 --> r9 : TCP接続\n単一方向ルーティング
r9 --> r10 : TCP接続\n単一方向ルーティング
r10 --> sub : メッセージを伝達\nr10に接続\nサブスクライバーが受信

note top of pub
**z_pub パブリッシャー**
• r1ルーターに接続
• 公開topic: demo/example/t1
• 定期的にメッセージを送信
• サンプルメッセージ: "[N] Pub from Rust!"
end note

note bottom of sub
**z_sub サブスクライバー**
• r10ルーターに接続
• 3つのtopicをサブスクライブ:
  - demo/example/t1
  - test/t2
  - my/topic/t3
• 複数のサブスクリプションを非同期処理
• 複数キー式をサポート
end note

note top of r1
**開始点ルーター**
ID: 11111111111111111111111111111111
リッスン: tcp/0.0.0.0:7447
パブリッシャーメッセージを受信
上流接続なし
end note

note bottom of r10
**終点ルーター**
ID: 10101010101010101010101010101010
リッスン: tcp/0.0.0.0:7456
サブスクライバーに接続
接続先: r9 (127.0.0.1:7455)
end note

note right of r5
**メッセージ伝播経路:**
• Publisher → r1 → r2 → r3 → r4 → r5 → r6 → r7 → r8 → r9 → r10 → Subscriber
• サブスクリプション情報がすべてのルーターに逆伝播
• 単一方向チェーン構造はルーティングプロセスの観察に便利
• 集約戦略によりルーティングテーブルを最適化
end note

note left of r6
**ルーティングテーブル伝播:**
z_subがtopicをサブスクライブすると、サブスクリプション情報はr10からr1に逆伝播し、r1のルーティング
テーブルですべてのサブスクライバー情報が確認できます：
- demo/example/t1
- test/t2
- my/topic/t3
および各ルーターのID
end note

@enduml
```

## 1.1 設定ファイル構造の特徴

各設定ファイルには以下の主要な設定が含まれています：

```json5
{
  mode: "router",                    // ルーターモード
  id: "unique_identifier",          // 一意の識別子
  listen: {
    endpoints: ["tcp/0.0.0.0:port"]  // リスニングポート
  },
  connect: {
    endpoints: ["tcp/127.0.0.1:upstream_port"]  // 上流に接続
  },
  scouting: {
    multicast: { enabled: false }   // マルチキャスト検出を無効化
  },
  queries_default_timeout: 10000    // クエリタイムアウト時間
}
```

## 3. デプロイスクリプト

### 3.1 メイン起動スクリプト: `start_routers.sh`

**機能特性：**
- バックグラウンドで10個のルーターを起動
- 各ルーターのログを独立したファイルに出力
- ログディレクトリを自動作成
- プロセス管理（PIDファイル保存）
- 起動状態のチェックとレポート
- 補助スクリプトの自動生成

**使用方法：**

```bash
# zenohdがコンパイルされていることを確認
cargo build --manifest-path zenohd/Cargo.toml

# すべてのルーターを起動
./start_routers.sh
```

**スクリプトコアロジック：**

```bash
# 設定ファイルと対応関係
CONFIGS=("r1.json5" "r2.json5" "r3.json5" "r4.json5" "r5.json5"
         "r6.json5" "r7.json5" "r8.json5" "r9.json5" "r10.json5")

# 各設定ファイルに独立したログとPIDを作成
for i in {0..9}; do
    CONFIG="${CONFIGS[$i]}"
    LOG_FILE="$LOG_DIR/${CONFIG%.json5}.log"
    PID_FILE="$LOG_DIR/${CONFIG%.json5}.pid"
    
    # バックグラウンドでルーターを起動
    nohup ./target/debug/zenohd -c "$CONFIG" > "$LOG_FILE" 2>&1 &
    echo $! > "$PID_FILE"
done
```

### 3.2 停止スクリプト: `stop_routers.sh`

**機能特性：**
- PIDファイルによるルーターの優雅な停止
- 関連プロセスのクリーンアップ
- PIDファイルの削除

**使用方法：**

```bash
# すべてのルーターを停止
./stop_routers.sh
```

### 3.3 ログ閲覧スクリプト: `view_logs.sh`

**機能特性：**

- すべてのルーターログの閲覧をサポート
- 特定のルーターログの閲覧をサポート
- リアルタイムログ出力の追跡

**使用方法：**

```bash
# すべてのログを閲覧（リアルタイム）
./view_logs.sh

# 特定のルーターログを閲覧
./view_logs.sh r1
./view_logs.sh r10

# 利用可能なログファイルを一覧表示
./view_logs.sh list
```

## 4. ログシステム

### 4.1 ログファイル構造

```log
logs/
├── r1.log      # ルーター1ログ (ポート7447)
├── r1.pid      # ルーター1プロセスID
├── r2.log      # ルーター2ログ (ポート7448)
├── r2.pid      # ルーター2プロセスID
├── r3.log      # ルーター3ログ (ポート7449)
├── r3.pid      # ルーター3プロセスID
├── r4.log      # ルーター4ログ (ポート7450)
├── r4.pid      # ルーター4プロセスID
├── r5.log      # ルーター5ログ (ポート7451)
├── r5.pid      # ルーター5プロセスID
├── r6.log      # ルーター6ログ (ポート7452)
├── r6.pid      # ルーター6プロセスID
├── r7.log      # ルーター7ログ (ポート7453)
├── r7.pid      # ルーター7プロセスID
├── r8.log      # ルーター8ログ (ポート7454)
├── r8.pid      # ルーター8プロセスID
├── r9.log      # ルーター9ログ (ポート7455)
├── r9.pid      # ルーター9プロセスID
├── r10.log     # ルーター10ログ (ポート7456)
└── r10.pid     # ルーター10プロセスID
```

### 4.2 ログ閲覧コマンド

```bash
# すべてのルーターログをリアルタイムで閲覧
tail -f logs/*.log

# 特定のルーターログを閲覧
tail -f logs/r1.log
tail -f logs/r5.log

# ルーターの実行ステータスを確認
ps aux | grep "target/debug/zenohd"

# すべてのPIDファイルが存在するか確認
ls -la logs/*.pid
```

## 5. テストケースの強化

### 5.1 z_sub.rs 複数キー式サポート

**改善内容：**

- 複数のキー式のサブスクライブをサポート
- 複数のサブスクライバーの非同期並列処理
- メッセージソースの識別と追跡

**新機能：**

```rust
// 複数のキー式をサポート
#[arg(short, long, default_values = &["demo/example/**", "test/**"])]
keys: Vec<KeyExpr<'static>>,
```

**使用方法：**

```bash
# デフォルトで2つのキー式をサブスクライブ
cargo run --example z_sub

# 複数のキー式をサブスクライブ
cargo run --example z_sub -- --keys "demo/example/**" --keys "test/**" --keys "my/topic/*"

# 短い形式
cargo run --example z_sub -- -k "demo/**" -k "test/**"
```

## 6. まとめ

### 6.1 プロジェクト成果

1. **10個のルーター設定ファイルの作成成功**、単一方向チェーントポロジーを採用
2. **完全なデプロイスクリプトシステムの実装**、起動、停止、ログ閲覧を含む
3. **テストツールの強化**、複数キー式サブスクライブをサポート
4. **完全なログシステムの構築**、デバッグとモニタリングに便利
5. **詳細なドキュメント説明の提供**、デプロイプロセスとテスト方法を含む
