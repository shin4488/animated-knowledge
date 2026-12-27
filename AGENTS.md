# 開発ガイド

アニメーション付きの解説アプリ。構成と動かし方は [README](README.md)、仕様は [docs/specification.md](docs/specification.md) を読む。

## 守ること

- 記事を書く・直すときは [docs/writing-guide.md](docs/writing-guide.md) に従う。
- `Packages/KnowledgeKit` に、特定の分野の用語・記事・図を入れない。依存の向きは、アプリ → 分野のパッケージ → KnowledgeKit の一方向にする。
- アニメーションの図は、渡された `SceneMoment` だけから決める。図の中に状態やタイマーを持たせない。再生位置の移動と段階送りが、この前提で動いている。
- 広告は、画面の下のバナーと、一覧からテーマを開くときの全画面広告だけにする。出す条件は仕様の「広告」に従い、本文の途中には置かない。読んでいるテーマや節を、広告のリクエストに渡さない。
- 計測のイベントを増やす・変えるときは [docs/analytics.md](docs/analytics.md) も直す。何を判断するために使うかを書けない値は送らない。
- `Config/Local.xcconfig`、`GoogleService-Info.plist` と、Xcode が `project.pbxproj` に書き込む `DEVELOPMENT_TEAM` の値をコミットしない。
- Google Mobile Ads・User Messaging Platform・Firebase のバージョンは、Xcode プロジェクトで固定している。上げるときは公開から7日以上たったバージョンを選び、`Apps/Shared/ThirdPartyLicenses.txt` と、`Config/Software-Info.plist` の `SKAdNetworkItems` も確かめる。

## 検証

- パッケージを変えたら、README のテストのうち、変えたパッケージとそれを使うパッケージのテストを実行する。
- 画面やアニメーションを変えたら、シミュレータで iPhone SE（第3世代）の幅と、明るい表示・ダーク表示の両方を確かめる。
- CodeQL（`.github/workflows/codeql.yml`）は1日に1回だけ動き、push や PR では動かない。指摘を直してマージしたら `gh workflow run codeql.yml` で動かし、解消を確かめる。
