# 公開の手順

App Store に入れる文面と回答は [App Store に入れる内容](app-store-listing.md) にまとめている。

## 手元に置く値

どれも git で管理しない。空のままか、Google のテスト用の ID のままでは、App Store 向けのアーカイブが失敗する。

| 値 | 置く場所 | 使われる場所 |
| --- | --- | --- |
| Team ID | `Config/Local.xcconfig` の `DEVELOPMENT_TEAM` | 署名 |
| 運営者名、問い合わせ先 | 同じファイルの `OPERATOR_NAME`、`CONTACT_EMAIL` | アプリの設定画面、公開する Web ページ |
| AdMob のアプリ ID、広告ユニット ID（バナー、全画面） | 同じファイルの `SOFTWARE_ADMOB_` で始まる3つ | 広告、`app-ads.txt` |
| Firebase の設定ファイル | `Apps/Software/GoogleService-Info.plist` | 利用状況の計測 |

`Config/Local.xcconfig` は `Config/Local.example.xcconfig` をコピーして作る。AdMob のアプリ ID が空の Release ビルドは、Google Mobile Ads SDK が起動の直後にアプリを止めるため、実機での確認にも ID が要る。Firebase の設定ファイルは、Firebase のコンソールからダウンロードする。ないままビルドすると、利用状況を計測しない。Bundle ID を変えるときは、Firebase にアプリを登録し直し、このファイルも取り直す。

## 最初の版を出す

| 順 | 作業 | 確かめること |
| --- | --- | --- |
| 1 | Apple Developer に Bundle ID を、App Store Connect・AdMob・Firebase にアプリを登録し、上の値を手元に置く | AdMob の広告ユニットは、バナーと全画面の2つ |
| 2 | 下の「Web ページの公開」で、プライバシーポリシーなどのページと `app-ads.txt` を公開する | [プライバシー](https://animated-knowledge.web.app/privacy)、[問い合わせ](https://animated-knowledge.web.app/support)、[app-ads.txt](https://animated-knowledge.web.app/app-ads.txt) が開ける |
| 3 | AdMob の「プライバシーとメッセージ」で、欧州の規制に関するメッセージをこのアプリ用に作って公開する | Debug ビルドに `-UMPDebugGeographyEEA` を付けて起動すると、同意の画面が出る |
| 4 | App Store Connect に、文面・回答・スクリーンショットを入れる | プライバシー、年齢制限、配信する国・地域、価格も入れた |
| 5 | 下の「ビルドのアップロード」を行い、App Store Connect でビルドを選ぶ | バージョンとビルド番号が合っている |
| 6 | TestFlight で実機に入れ、一覧・記事・設定を確かめる | 問い合わせのメールを作れる。公開前は AdMob の審査を受けられず[広告の配信が制限される](https://support.google.com/admob/answer/10564477?hl=ja)ため、広告が出なくてもよい。出たときも自分ではタップしない。AdMob のアカウントは「レシピぽけっと」と共通で、[無効なクリックへの対処はアカウント単位](https://support.google.com/admob/answer/3342054?hl=ja)のため、どちらかのアプリで自分の広告をタップすると、両方の広告が止まるおそれがある |
| 7 | 審査に提出し、承認されたら手動でリリースする | |
| 8 | 公開した後、AdMob の「アプリの設定」で App Store のアプリとつなぐ | 審査が済み、`app-ads.txt` が確認済みになる。その後、App Store から入れたアプリの下に広告が出る |
| 9 | [利用状況の計測](analytics.md) のダッシュボードに数字が出ることを確かめる | |

## 更新版を出す

1. `MARKETING_VERSION`（バージョン）と `CURRENT_PROJECT_VERSION`（ビルド番号）を Debug・Release の両方で上げ、main にマージする。
2. main で「ビルドのアップロード」を行う。
3. App Store Connect で新しいバージョンを作り、更新の内容を入れ、ビルドを選んで審査に提出する。画面が変わったときは、スクリーンショットも入れ替える。
4. プライバシーの文面を変えたときは、Web ページも公開し直す。

## ビルドのアップロード

リポジトリの直下で順に実行する。出力は git で管理しない `build/release` に置く。

```bash
xcodebuild archive -project AnimatedKnowledge.xcodeproj -scheme Software -configuration Release -destination 'generic/platform=iOS' -archivePath build/release/Software.xcarchive -allowProvisioningUpdates
```

アップロードの設定ファイルを作る。Team ID は `Config/Local.xcconfig` から読む。

```bash
rm -f build/release/ExportOptions.plist && /usr/libexec/PlistBuddy -c 'Add :method string app-store-connect' -c 'Add :destination string upload' -c 'Add :signingStyle string automatic' -c "Add :teamID string $(awk -F' *= *' '/^DEVELOPMENT_TEAM/ {print $2}' Config/Local.xcconfig)" -c 'Add :manageAppVersionAndBuildNumber bool false' -c 'Add :uploadSymbols bool true' build/release/ExportOptions.plist
```

```bash
xcodebuild -exportArchive -archivePath build/release/Software.xcarchive -exportOptionsPlist build/release/ExportOptions.plist -exportPath build/release/upload -allowProvisioningUpdates
```

## Web ページの公開

アプリと同じ文面（`Apps/Shared/PolicyText.swift`）からページを作り、Firebase Hosting に公開する。運営者名と問い合わせ先が載る。

```bash
./web/build.sh
```

Firebase CLI は Docker の中で動かす。ログインの情報は Docker のボリューム `animated-knowledge-firebase-config` に残る。初回だけログインし、表示された URL をブラウザで開いて許可し、認証コードを入力する。

```bash
docker run --rm -it -v animated-knowledge-firebase-config:/root/.config -v animated-knowledge-npm-cache:/root/.npm node:24.22.1-slim npx -y firebase-tools@15.34.1 login --no-localhost
```

```bash
docker run --rm -v animated-knowledge-firebase-config:/root/.config -v animated-knowledge-npm-cache:/root/.npm -v "$PWD/web:/work" -w /work node:24.22.1-slim npx -y firebase-tools@15.34.1 deploy --only hosting --project animated-knowledge
```
