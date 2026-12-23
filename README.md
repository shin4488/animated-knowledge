# animated-knowledge

1つのテーマを、短いアニメーションと説明文で上から順に学べる iPhone アプリ。最初のアプリはソフトウェアエンジニア向けで、統計学など別の分野のアプリも同じ仕組みで追加できる構成にしている。

![HTTPの記事のアニメーション。DNSの名前解決、TCP接続、TLSハンドシェイク、HTTPリクエストを順に示す](docs/images/connection.gif)

画面と動きの仕様は [docs/specification.md](docs/specification.md)、記事の書き方は [docs/writing-guide.md](docs/writing-guide.md)、利用状況の計測は [docs/analytics.md](docs/analytics.md) にある。

## 動かし方

| 項目 | 内容 |
| --- | --- |
| 開発環境 | Xcode 26 以降 |
| 対象 | iPhone、iOS 18 以降 |

1. `AnimatedKnowledge.xcodeproj` を Xcode で開く。
2. スキーム `Software` を選び、シミュレータで実行する。

Debug ビルドは、常に Google のテスト用の広告を表示する。起動引数 `-HideAds` を付けると広告を表示しない。`-UMPDebugGeographyEEA` を付けると、欧州向けの同意の画面を確かめられる。`-topicOpenCount 9` を付けると、次に一覧からテーマを開くときに全画面広告が出る。

## 構成

```mermaid
flowchart TD
    Software["Apps/Software<br>アプリ本体"] --> SoftwareContent["Packages/SoftwareContent<br>記事・アニメーション・図の部品"]
    Software --> Shared["Apps/Shared<br>広告・計測・設定画面"]
    Software --> UI
    SoftwareContent --> UI["KnowledgeKit / KnowledgeUI<br>一覧・記事・再生操作の画面"]
    UI --> Core["KnowledgeKit / KnowledgeCore<br>記事の解析・再生位置・読んだ位置"]
```

| 場所 | 内容 |
| --- | --- |
| `Packages/KnowledgeKit/` | どの分野のアプリでも使う仕組み。分野の用語や記事を入れない |
| `Packages/SoftwareContent/` | ソフトウェア分野の記事（`Articles/`）、図の部品（`Diagrams/`）、テーマごとのアニメーション（`HTTP/` など） |
| `Apps/Shared/` | 各アプリで共通して使う、広告・同意の管理・利用状況の計測・設定画面・利用条件とプライバシーの文面 |
| `Apps/Software/` | ソフトウェアエンジニア向けアプリの起動処理とアイコン |
| `Config/` | ビルド設定と Info.plist。git で管理しない値は `Config/Local.xcconfig` に書く |
| `tools/app-icon/` | アプリのアイコンを描くスクリプト |
| `web/` | プライバシーポリシーなどの Web ページを、アプリと同じ文面から作るスクリプト |

### テーマを追加する

1. `Packages/SoftwareContent/Sources/SoftwareContent/Articles/` に、テーマの ID をファイル名にした Markdown を置く。
2. `HTTP/HTTPScenes.swift` のように、記事に差し込むアニメーションを定義する。`Diagrams/` の部品にデータを渡して作り、足りなければ `KnowledgeScene` に SwiftUI の図を直接渡す。
3. `SoftwareCatalog.topics()` に1行足す。ほかの記事に、この ID への用語のリンク（`topic:ID`）があれば、ここで有効になる。

### 別の分野のアプリを追加する

1. `Packages/` に、その分野の記事とアニメーションのパッケージを作る。
2. `Apps/` に起動処理を置き、Xcode のプロジェクトにターゲットを足す。`Apps/Shared` と `KnowledgeKit` を組み込む。
3. 図の部品が両方の分野で必要になったら、その時点で `KnowledgeKit` に移す。

App Store の [審査ガイドライン 4.3(a)](https://developer.apple.com/app-store/review/guidelines/#spam) は、同じアプリを複数の Bundle ID で出すことを禁じている。別のアプリとして出す前に、内容と機能の違いが十分かを確かめる。1つのアプリに複数の分野を入れる場合も、`KnowledgeRootView` に渡すテーマを増やせば対応できる。

## テスト

```bash
swift test --package-path Packages/KnowledgeKit
```

```bash
swift test --package-path Packages/SoftwareContent
```

```bash
xcodebuild build -project AnimatedKnowledge.xcodeproj -scheme Software -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

## 公開

手元に置く値、公開の手順、Web ページの公開は [docs/release-checklist.md](docs/release-checklist.md)、App Store に入れる文面は [docs/app-store-listing.md](docs/app-store-listing.md) にある。
