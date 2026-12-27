# App Store に入れる内容

App Store Connect に入力する文面と質問への回答。運営者名や連絡先などの個人情報はここに書かず、App Store Connect 上で直接入力する。

## アプリの情報

| 項目 | 内容 |
| --- | --- |
| 名前（30文字まで） | 動くソフトウェア図解。ホーム画面では長い名前が省略されるため、「ソフトウェア図解」と表示する |
| サブタイトル（30文字まで） | アニメーションで学ぶ、Webとデータベースのしくみ |
| カテゴリ | 教育。サブは開発ツール |
| 価格 | 無料 |
| 配信する国・地域 | 日本。文章が日本語だけのため |
| Apple シリコン搭載の Mac・Apple Vision Pro での配信 | しない。動作を確かめていないため |
| プライバシーポリシーの URL | `https://animated-knowledge.web.app/privacy` |
| サポート URL | `https://animated-knowledge.web.app/support` |
| マーケティング URL | `https://animated-knowledge.web.app`。AdMob は、このサイトの直下の `app-ads.txt` でアプリの販売者を確かめる（[Google の説明](https://developers.google.com/admob/ios/app-ads?hl=ja)） |
| 著作権 | 入力するときに、年と運営者名を入れる |
| App Review のサインイン | 不要（「サインインが必要です」のチェックを外す） |
| App Review の連絡先 | 入力するときに、氏名・電話番号・メールアドレスを入れる。公開されない |
| リリースの方法 | 承認された後に手動でリリースする |

## 説明文

プロモーション用テキスト（170文字まで）:

```text
HTTP、DNS、TLS、データベースなどの仕組みを、アニメーションで順に見ながら学べます。調査に使うコマンドや、障害時に確認する箇所も載せています。会員登録は不要です。
```

概要（4,000文字まで）:

```text
ソフトウェアの仕組みを、短いアニメーションと文章で学ぶアプリです。用語は聞いたことがあるけれど、中で何が起きているかは説明できない。そんなエンジニアに向けて作りました。

1つのテーマを1ページにまとめています。リクエストがどこを通り、どこで待ち、どこで失敗するのかを、図の動きで順に確かめられます。

【テーマ】
・ネットワーク：HTTP、DNS、TCP、TLS、プロキシとロードバランサー、CDN、VPCの経路と通信の許可
・Webとログイン：Cookie、CORS、認証と認可、OAuthとOpenID Connect、JWT、パスキー
・攻撃と対策：SQLインジェクション、XSS、CSRF、SSRF、DNSキャッシュポイズニング
・暗号：共通鍵暗号（AES）、公開鍵暗号と電子署名
・フロントエンド：JavaScriptの非同期処理、Reactの描画
・データ：データベースのインデックス、トランザクション、UUID、キャッシュ、メッセージキュー
・データ基盤：OLTPとOLAP、CDC、ELTとdbt、セマンティックレイヤー
・プログラミングと設計：値渡しと参照渡し、オブジェクト指向、デザインパターン
・開発ツールと手法：Git、コンテナ（Docker）、形式手法
・AI：AIエージェントの仕組み、MCP、RAG（検索拡張生成）

【特徴】
・アニメーションは段階ごとに止めたり、戻したりできます
・仕組みに加えて、実務で使うコマンド、設定例、障害の調べ方を載せています
・説明の根拠になる公式の仕様や文書へのリンクがあります
・前回読んだところから再開できます
・「ネットワーク」「セキュリティ」などのタグで、テーマを絞り込めます
・テーマは好きな順番に並び替えられます
・記事とアニメーションは、通信環境がなくても閲覧できます
・ダークモード、文字サイズの変更、VoiceOver に対応しています

【広告とデータについて】
会員登録やログインは不要です。無料で利用でき、広告が表示されます。
解説の改善のため、開いたテーマや読んだ節などの利用状況を送信しています。送信は、設定からいつでも止められます。
```

キーワード（100文字まで、カンマ区切り）:

```text
プログラミング,エンジニア,ネットワーク,インフラ,Web,HTTP,DNS,TLS,SQL,ロードバランサー,トランザクション,形式手法,IT,学習,勉強,入門
```

## App のプライバシー

広告の SDK（Google Mobile Ads・User Messaging Platform）と Google Analytics for Firebase が集める情報を申告する。根拠は、各 SDK のプライバシーマニフェストと、[AdMob](https://developers.google.com/admob/ios/privacy/data-disclosure?hl=ja)・[Firebase](https://firebase.google.com/docs/ios/app-store-data-collection) の説明。

| データの種類 | 集めるもの | 利用目的 | 利用者に関連付けるか |
| --- | --- | --- | --- |
| 製品の操作 | 開いたテーマ、読んだ節、再生したアニメーションとその速さ（Google Analytics）。アプリの起動やタップ（広告の SDK） | アナリティクス、サードパーティ広告、デベロッパの広告やマーケティング、アプリの機能 | はい |
| 広告データ | 表示した広告の情報 | サードパーティ広告、デベロッパの広告やマーケティング、アナリティクス | はい |
| デバイス ID | アプリや開発者ごとの識別子（広告の SDK）、アプリインスタンス ID（Google Analytics） | アナリティクス、サードパーティ広告、デベロッパの広告やマーケティング | はい |
| おおよその位置情報 | IP アドレスから推定する地域 | アナリティクス、サードパーティ広告、デベロッパの広告やマーケティング、アプリの機能 | はい |
| クラッシュデータ | 広告の SDK が集めるクラッシュの記録 | アナリティクス | いいえ |
| パフォーマンスデータ | 広告の SDK が集める起動時間など | サードパーティ広告、デベロッパの広告やマーケティング、アナリティクス、アプリの機能 | いいえ |
| その他の診断データ | 端末・OS・アプリの種類など、SDK の診断情報 | アナリティクス、サードパーティ広告、デベロッパの広告やマーケティング | いいえ |

- Google Analytics の分だけなら関連付けないが、広告の SDK が最初の4種類を「関連付ける」と申告しているため「はい」と答える。
- パフォーマンスデータは、AdMob の説明では「利用者に関連付けられた性能の情報」となっているが、組み込んでいる SDK のプライバシーマニフェストの申告（関連付けない）に合わせて「いいえ」と答える。
- トラッキングには、どれも「いいえ」と答える。広告識別子（IDFA）へのアクセスを要求せず、非パーソナライズ広告だけをリクエストするため。
- 問い合わせのメールは申告しない。アプリは `mailto:` でメールアプリを開くだけで、何も送らない。

## 年齢制限の質問

| 質問 | 回答 |
| --- | --- |
| 広告 | はい。広告の対象年齢は一般向け（G）に制限する |
| 暴力、性的な表現、ギャンブル、薬物、医療の情報など | なし |
| アプリの中で自由に Web を見る機能、利用者どうしのやりとり、利用者が作った内容の公開 | なし。本文のリンクは Safari で開く |

## コンテンツ配信権

「サードパーティ製のコンテンツを含む、表示する、またはそれにアクセスしますか？」には「いいえ」と答える。記事と図は自作で、他社の文書はリンクだけを載せる。

## App Review へのメモ

```text
ログインは不要です。すべてのテーマを、最初から読めます。
アニメーションは画面に入ると自動で再生します。iPhoneの設定の「アニメーション画像自動再生」がオフのときは、自動では再生しません。
利用状況の送信は、同意が必要な地域を除いて、初めからオンです。一覧の右上の歯車から開く設定の「利用状況を送る」で、いつでもオフにできます。
広告は、画面の下のバナーと、一覧からテーマを開くときの全画面広告（10回に1回）です。公開前は配信が制限されるため、審査中は表示されないことがあります。不適切な広告は、設定の「不適切な広告を報告」から知らせられます。

No login is required. All topics are available from the start.
Animations play automatically when they scroll into view, unless Auto-Play Animated Images is off in the iOS Accessibility settings.
Usage analytics is on by default, except in regions where consent is required. It can be turned off at any time in Settings (the gear icon at the top right of the topic list) with the "利用状況を送る" switch.
Ads: a banner at the bottom of the screen, and a full-screen ad once every 10 times a topic is opened from the list. Ad serving is limited until the app is published, so ads may not appear during review. Inappropriate ads can be reported from "不適切な広告を報告" in Settings.
```

## スクリーンショット

iPhone 17 のシミュレータで撮った 1206 × 2622 の画像（[スクリーンショットの仕様](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)）。Debug ビルドに `-HideAds` を付けると、テスト用の広告が写らない。

| ファイル | 画面 |
| --- | --- |
| [1-list.png](app-store/1-list.png) | テーマの一覧 |
| [2-http.png](app-store/2-http.png) | HTTP のアニメーション |
| [3-index.png](app-store/3-index.png) | データベースのインデックスのアニメーション |
| [4-practice.png](app-store/4-practice.png) | デッドロックを防ぐアニメーションと、実務で使う対策 |
| [5-react.png](app-store/5-react.png) | Reactの `key` のアニメーション |
| [6-passkey.png](app-store/6-passkey.png) | パスキーのアニメーション |
| [7-dark.png](app-store/7-dark.png) | ダーク表示 |
