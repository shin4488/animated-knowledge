# 利用状況の計測

Google Analytics for Firebase で、どのテーマが読まれ、どこで読むのをやめたかを調べる。計測の処理は `Apps/Shared/AppAnalytics.swift`、画面からの通知は `KnowledgeUI` の `KnowledgeEvent` にある。

## 調べることと、使う値

| 調べること | 判断に使う場面 | ダッシュボードの表・グラフ | 使うイベント |
| --- | --- | --- | --- |
| どのテーマが、どれだけの時間読まれるか | 次に書くテーマ、一覧の標準の順番 | スクリーン名別の利用者数と平均エンゲージメント時間 | `screen_view` |
| どの節で読むのをやめるか | 節の分割、順番、説明の見直し | テーマ・節別の利用者数 | `section_read` |
| 最後まで読まれるか | 1ページの長さの見直し | 「テーマを開いた → 節を読んだ → 最後まで読んだ」のファネル | `topic_open`、`section_read`、`topic_finish` |
| アニメーションが最後まで見られるか | 1本の長さと段階の数の見直し | アニメーション・イベント名別の回数。`scene_finish` ÷ `scene_start` が完了の割合になる | `scene_start`、`scene_finish` |
| 標準の速さが合っているか | 標準の速さ、選べる速さの見直し | イベント名・再生の速さ別の利用者数と回数 | `scene_start`、`scene_finish`、`speed_change` の `playback_speed` |
| 用語のリンクが使われるか | リンクを置く場所 | テーマ・開いた経路別の回数 | `topic_open` |
| コードのコピーや並び替えが使われるか | 機能を残すか、直すか | イベント名別の利用者数と回数 | `code_copy`、`topics_reorder`、`topics_order_reset` |
| 使い続けられているか | テーマを追加する間隔 | 新規・リピーター別の利用者数の推移 | 自動で記録される値 |

ファネルは、同じテーマの中での進み方ではなく、利用者がそれぞれの段階に1度でも進んだかを数える。テーマごとの進み方は「テーマ・節別の利用者数」で見る。

ダッシュボードは、Google Analytics のプロパティ `animated-knowledge` の「レポート」→「カスタム ダッシュボード」→「解説アプリの読まれ方」にある。

## 送る値

| イベント | 送るとき | パラメータの例 |
| --- | --- | --- |
| `screen_view` | 一覧かテーマのページを表示した | `screen_name=topic/http`、`screen_class=topic`、`topic_id=http` |
| `topic_open` | テーマを開いた | `topic_id=http`、`open_source=list`（用語のリンクからなら `link`） |
| `section_read` | 同じ節に3秒とどまった。1回の表示で、節ごとに1度 | `topic_id=formal-methods`、`section=04 反例を読む` |
| `topic_finish` | ページの終わりが画面に入った。目次で最後の節へ移ったときも数える。1回の表示で1度 | `topic_id=http` |
| `scene_start` | アニメーションを合計2秒以上再生したか、最後まで再生した。1回の表示で、1本ごとに1度 | `topic_id=formal-methods`、`scene_id=fm-exploration`、`playback_speed=1` |
| `scene_finish` | アニメーションを最後まで再生した（一時停止して、段階を1つずつ最後まで送ったときも含む）。1回の表示で、1本ごとに1度 | `scene_start` と同じ。`playback_speed` は最後まで再生した時点の速さで、途中で変えると `scene_start` の値と異なる |
| `speed_change` | 図の下のメニューで、再生の速さを変えた。変えるたびに送る | `scene_start` と同じ。`playback_speed` は変えた後の速さ |
| `code_copy` | コードをコピーした。コードの内容は送らない | `topic_id=http` |
| `topics_reorder`、`topics_order_reset` | 一覧を並び替えた、標準の順番に戻した | なし |

`topic_id`（テーマ）、`section`（節）、`scene_id`（アニメーション）、`playback_speed`（標準を1とした再生の速さ）、`open_source`（開いた経路）は、Google Analytics のカスタム ディメンションに登録している。パラメータを増やしたら、登録も増やさないとレポートに出ない。節の見出しやアニメーションの ID を変えると、変える前と後は別の値として数えられる。

## 送る条件

```mermaid
flowchart TD
    Choice{"設定の「利用状況を送る」を<br>利用者が選んだか"} -->|オン| Send[送る]
    Choice -->|オフ| Stop[送らない]
    Choice -->|選んでいない| Region{"同意が要らない地域だと<br>UMP が確かめたか"}
    Region -->|はい| Send
    Region -->|"いいえ・未確認"| Stop
```

- 送ってよいと決まるまで、Firebase を開始しない。Firebase は、計測を止めていても、開始すると端末ごとの番号（インストール ID）を Google に送るため。初めて起動したときは UMP の確認が終わるまで待つので、最初の画面の表示は記録されないことがある。
- 設定でオフにすると、送るのをやめ、端末ごとの番号（アプリインスタンス ID とインストール ID）も消す。
- 広告識別子（IDFA）やベンダー識別子（IDFV）は収集せず、計測データを広告の配信やパーソナライズにも使わない。設定は `Config/Software-Info.plist` にある。

## 送る値を確かめる

Debug ビルドは、起動引数 `-FIRDebugEnabled` を付けたときだけ送る。送った値は、Google Analytics の「管理」→「DebugView」に数秒で表示される。[デバッグモードのイベントは、ふだんの集計から除かれる](https://firebase.google.com/docs/analytics/debugview?hl=ja)ため、ダッシュボードには出ない。

`-FIRDebugEnabled` の指定は端末に残る。やめるときは `-FIRDebugDisabled` を付けて1度起動する。
