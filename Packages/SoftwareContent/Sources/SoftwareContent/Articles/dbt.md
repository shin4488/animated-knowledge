# ELTとdbt

分析用のデータベースに写したデータを、集計しやすいテーブルに変える流れです。先に変換するETLと、入れてから変換するELTの違い、SELECT文からテーブルを作るツールのdbt、テーブルを作る順番、変換を段階に分ける方法、誤った数字を止めるテスト、増えた分だけを足すときの注意、変更の確かめ方までを扱います。

## 画面ごとにSQLを書くと、数字が食い違いやすい

![元のテーブルordersの11月の注文は、1001が3,000円、1002が2,000円、返品された1003が2,000円で、経営者の画面はすべての行を足して7,000円、店長の画面は返品を除いて5,000円になるが、返品を除いた売上を1回だけ計算して共通のテーブルmonthly_salesに入れておくと、どちらの画面も5,000円になり、条件を直すのも1か所で済むことを示した図](scene:dbt-why)

分析用のデータベース（BigQuery、Snowflakeなど）を、注文などの日々の処理に使う本番のデータベースと分ける理由は[OLTPとOLAP](topic:oltp-olap)、変更を写し続ける方法は[CDC](topic:cdc)で扱います。どの条件で計算した値を「売上」と呼ぶかは、[セマンティックレイヤー](topic:semantic-layer)で扱います。

## 先に変換するETLと、入れてから変換するELT

![集計した結果だけを入れるETLの例では、本番のDBから注文と明細を取り出し、変換用のサーバーで返品を除いて月ごとに足し、11月の売上5,000円だけを分析用のDBに入れるため、商品ごとの売上を見たくなると、変換を書き直して本番のDBから取り出し直すことになるが、ELTでは注文と明細をそのまま分析用のDBに入れてから、その中でSQLを使って11月の売上5,000円に変え、元の行が残っているため、取り出し直さなくても、本2,000円、靴2,000円、ペン1,000円という商品ごとの売上を作れることを比べた図](scene:dbt-etl-elt)

ETLでも、元の行を別に残しておけば、後から集計し直せます。

| 比べる点 | ETL | ELT |
| --- | --- | --- |
| 変換の書き方 | ツールごとに違う | SQL |
| 計算の負荷 | 変換用のサーバーにかかる | 分析用のデータベースにかかるため、[集計の少ない夜に動かす](https://docs.cloud.google.com/bigquery/docs/migration/pipelines#elt)ことが多い |
| [向く場面](https://learn.microsoft.com/ja-jp/azure/architecture/data-guide/relational-data/etl#choosing-etl-or-elt) | 入れる前に確認や特別な加工が要る。入れる先の処理能力が足りない | 入れる先の処理能力を増やせる。元の行を、後の分析のために残したい |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 分析用のデータベースで、だれでもメールアドレスを読める | 元のテーブルを、個人情報の列も含めて写した | 分析に使わない列は写さない。写したテーブルは、読める人を限定し、ほかの人には変換したテーブルだけを公開する |

## dbtは、SELECT文からテーブルを作る

![monthly_sales.sqlに、返品を除いて月ごとに足すSELECT文だけを書き、別のファイルで作る注文のテーブルfct_ordersはref()で指すと、ファイルの名前がテーブルの名前になり、dbtがref()を実際の名前dw.fct_ordersに変えて、CREATE TABLEで始まるSQLを組み立てて送り、分析用のDBが中で計算して11月5,000円のテーブルを作るため、注文の行はデータベースの外に出ないことを順に示した図](scene:dbt-model)

このファイルを、dbtでは[モデル](https://docs.getdbt.com/docs/build/models)と呼びます（AIのモデルとは別のものです）。dbtが受け持つのはELTのT（変換）で、データを写すのは別のツールです。dbtを定期的に動かすには、[cronやAirflow](https://docs.getdbt.com/docs/deploy/deployment-tools)など、決めた時刻に処理を始める仕組みを使います。似たツールに、Google Cloudの[Dataform](https://docs.cloud.google.com/dataform/docs/overview)があります。

> ```sql
> -- monthly_sales.sql
> -- 計算した結果を、テーブルに保存する指定
> {{ config(materialized='table') }}
> SELECT order_month,
>   sum(amount) AS sales
> FROM {{ ref('fct_orders') }}
> WHERE NOT is_returned
> GROUP BY order_month
> ```
>
> ```bash
> # すべてのテーブルを順に作り、テストする
> dbt build
> # ref() を置き換えた後のSQLを見る
> dbt compile --select monthly_sales
> ```

`materialized='table'` を書かないと、[初期設定のビュー](https://docs.getdbt.com/docs/build/materializations#configuring-materializations)（SELECT文だけを保存し、読むたびに計算するもの）になります。dbtは、`{{ }}` や `{% %}` で囲んだ部分をテーブルの名前などに置き換えてから、SQLをデータベースに送ります。この記事のSQLは、置き換えた後の形にして、PostgreSQL 16で動かして確かめました。

## ref()のつながりから、テーブルを作る順番が決まる

![ファイルの名前の順にfct_ordersから作ると、使うテーブルのstg_ordersがまだないためエラーになるが、SQLに書いたref()を集めると、stg_ordersとstg_usersをfct_ordersが使い、fct_ordersをmonthly_salesが使うつながりが分かり、使われるテーブルから順に、つながりのない2つのテーブルは同時に作れること、5,000円のはずの11月の売上が8,000円のときは、リネージと呼ぶこのつながりを逆にたどって、注文1001が2行ある最初のテーブルstg_ordersを見つけられることを示した図](scene:dbt-order)

`stg_` で始まるのは、写した注文や利用者のテーブルを使いやすく整えたもので、次の節で扱います。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 朝になっても、前の日の注文が画面に出ない | テーブルごとに開始時刻を決めていて、元になるテーブルができる前に、次を作り始めた | 時刻で分けず、1回の `dbt build` で順に作る |
> | 古いテーブルをもとに、次のテーブルが作られることがある | SQLにテーブルの名前を直接書いていて、dbtがつながりを判断できない | [`ref()` に直す](https://docs.getdbt.com/best-practices/best-practice-workflows#use-the-ref-function) |
>
> ```bash
> # stg_ordersと、その先のテーブルを作る
> dbt build --select stg_orders+
> # monthly_salesと、元になるテーブルを作る
> dbt build --select +monthly_sales
> ```

## 変換を段階に分けて、直す場所を1か所にする

![写したままのテーブルordersの注文1004は、世界共通の時刻のUTCで11月30日15時30分だが、日本では12月1日0時30分なので、stagingの段階で、idをorder_idにするなど、名前や日付を元のテーブルごとに1回だけ整えて12月の注文にし、martsの段階で注文に利用者をつないで、起きたことを1行ずつ持つテーブルfct_ordersにし、1行が1か月のmonthly_salesに足し合わせること、元の列の名前がamountからtotalに変わっても、直すのはstg_ordersだけで済むことを示した図](scene:dbt-layers)

この分け方は、dbtを作る会社が[勧めている方法](https://docs.getdbt.com/best-practices/how-we-structure/2-staging)で、決まりではありません。stagingの段階では、テーブルをつないだり値を足し合わせたりはせず、ふつうはビューにします。[marts](https://docs.getdbt.com/best-practices/how-we-structure/4-marts)の段階では、計算した結果を保存するテーブルにします。

写したままのテーブルは、`ref()` ではなく [`source()`](https://docs.getdbt.com/docs/build/sources#selecting-from-a-source) で指します。下の `shop` は、写したテーブルのまとまりに付ける名前で、設定のファイルに書いて決めます。

> ```sql
> -- models/staging/stg_orders.sql
> -- ordered_atは、タイムゾーンを扱う型
> -- （PostgreSQLのtimestamptz）
> SELECT
>   id AS order_id,
>   user_id,
>   amount,
>   status = 'returned' AS is_returned,
>   ordered_at,
>   to_char(
>     ordered_at
>       AT TIME ZONE 'Asia/Tokyo',
>     'YYYY-MM') AS order_month
> FROM {{ source('shop', 'orders') }}
> ```

## テストで、誤った数字が画面に出るのを防ぐ

![uniqueのテストが、fct_ordersからorder_idが同じ行を探し、0行なら合格として次のmonthly_salesを作り、画面に5,000円を出すが、同じ注文1001が2回入ったとき、テストがないと画面は8,000円になり、テストがあると失敗してその先のmonthly_salesを作らないため、画面は前回の5,000円のままで、重なった行を直してから作り直すことを比べた図](scene:dbt-test)

| テスト | 見つける行 | 例 |
| --- | --- | --- |
| `unique` | 同じ値が2つ以上ある | 同じ注文が2行 |
| `not_null` | 値がない（NULL） | 注文のIDが空 |
| `accepted_values` | 決めた値と違う | 想定していない状態 `refunded` |
| `relationships` | つなぐ相手がない | 注文のない明細 |

`not_null` 以外のテストは、[値がない行を調べません](https://docs.getdbt.com/reference/resource-properties/data-tests#relationships)。主キー（行を1つに決める列）には、[`unique` と `not_null` の両方](https://docs.getdbt.com/faqs/Tests/recommended-tests)を付けます。

[BigQuery](https://docs.cloud.google.com/bigquery/docs/primary-foreign-keys)や[Redshift](https://docs.aws.amazon.com/redshift/latest/dg/t_Defining_constraints.html)は、主キーを宣言しても、同じ値の行を断りません。そのため、作った後のテーブルをテストで確かめます。

表の4つのテストで見つかるのは、決めた条件に合わない行です。注文が届かない、件数が減る、金額の意味が変わるといった異常に気付く方法は、[データ品質](topic:data-quality)で扱います。

> ```yaml
> # models/marts/fct_orders.yml
> models:
>   - name: fct_orders
>     columns:
>       - name: order_id
>         data_tests:
>           - unique
>           - not_null
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | テストに失敗したのに、誤った数字が画面に出た | `dbt run` ですべてのテーブルを作ってから、`dbt test` で確かめている | [`dbt build`](https://docs.getdbt.com/reference/commands/build#details) で、作成とテストをテーブルごとに繰り返す |
> | テストに失敗したテーブルを、画面が読んでいた | テストは、[そのテーブルを作った後に動く](https://docs.getdbt.com/reference/commands/build#tests)。止まるのは、その先のテーブルだけ | 画面が読むテーブルの、1つ手前にもテストを付ける |
> | テストはすべて合格なのに、売上が足りない | `unique` と `not_null` では、行が抜けたことに気付けない | 変換で抜けた場合は、元のテーブルと合計を比べるSELECT文を、[テストとして足す](https://docs.getdbt.com/docs/build/data-tests#singular-data-tests)。写したテーブルの時点で抜けていれば、[データ品質](topic:data-quality)の方法で本番と比べる |

## 増えた分だけを足して、テーブルを作る時間を短くする

![ビューはSELECT文だけを保存して、作るときではなく画面が読むたびに計算し、テーブルは毎回すべての201万行から作り直して約1.8秒かかり、増分は前回のテーブルに新しい1万行だけを足して約0.02秒で終わることを、1台のPCのPostgreSQL 16で測った例で、処理する行の数を帯の長さで表して比べた図](scene:dbt-materialize)

[初めから増分にはせず](https://docs.getdbt.com/docs/build/materializations#incremental)、ビューかテーブルで始めます。増分にするのは、作り直しが遅くなったテーブルだけです。図の約0.02秒は、注文した時刻の列に[インデックス](topic:database-index)（検索用に値を並べたデータ）がある場合です。インデックスがないと、新しい行を探すためにすべての行を読み、約0.2秒かかりました。

### 遅れて届く注文が抜けないよう、さかのぼって足す

![作ったテーブルの最も新しい注文の時刻である12月1日0時30分より後の注文だけを足す条件では、12月2日に届いた11月30日20時の注文1005が対象外になって11月の売上は5,000円のままだが、3日さかのぼって同じorder_idの行を置き換えると正しい6,000円になること、12月4日の注文まで入った後の12月6日に1005が届くと、さかのぼる範囲からも外れて抜けるため、ときどきすべての行から作り直すことを示した図](scene:dbt-late)

写すツールが、行の届いた時刻を記録していれば、[届いた時刻で絞る](https://docs.getdbt.com/best-practices/how-we-handle-cdc/2-choosing-incremental-or-snapshots)と、注文から何日遅れて届いた行でも拾えます。

> ```sql
> -- models/marts/fct_orders.sql
> {{ config(
>   materialized='incremental',
>   unique_key='order_id'
> ) }}
> SELECT o.order_id, o.order_month,
>   o.amount, o.is_returned,
>   o.ordered_at, u.region
> FROM {{ ref('stg_orders') }} o
> LEFT JOIN {{ ref('stg_users') }} u
>   USING (user_id)
> {% if is_incremental() %}
> -- 2回目から使う条件
> -- thisは、前回作ったこのテーブル
> WHERE o.ordered_at >= (
>   SELECT max(ordered_at)
>     - interval '3 days'
>   FROM {{ this }}
> )
> {% endif %}
> ```
>
> 日付の引き算の書き方は、データベースによって違います。
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 何日も後に返品された注文が、売上に残る | 注文した時刻で絞ると、後から変わった行を選べない | 行の更新時刻で絞り、`unique_key` で置き換える |
> | 同じ注文が2行になる | さかのぼって選んだ行を、置き換えずに足した | [`unique_key`](https://docs.getdbt.com/docs/build/incremental-models#defining-a-unique-key) に、主キーの列を書く |
> | 計算を直しても、過去の数字が変わらない。足した列も出てこない | 前に入れた行は、作り直されない。新しい列は、[初期設定では無視される](https://docs.getdbt.com/docs/build/incremental-models#default-behavior) | [`dbt build --full-refresh --select fct_orders+`](https://docs.getdbt.com/docs/build/incremental-models#how-do-i-rebuild-an-incremental-model) で、その先のテーブルまで作り直す |

## SQLの変更は、画面に出す前に確かめる

![monthly_sales.sqlに商品の個数の列を足すため、注文に明細のテーブルをつなぐように変え、dbt buildで確認用の場所pr_12にテーブルを作ると、同じ月の行はないためuniqueのテストには合格するが、11月の売上が8,000円になり、画面が読むテーブルの5,000円と比べて、明細が2つある注文1001が2行に増えて2回足されたと分かるため、明細を注文ごとに1行にまとめてからつなぐように直し、差がなくなったら取り込んで、次のdbt buildで画面が読むテーブルに個数の列を足すことを示した図](scene:dbt-ci)

`pr_12` と `dw` は、データベースの中でテーブルを分けて入れる区切り（スキーマ）の名前の例です。クラウド版のdbtには、プルリクエストのたびに、[確認用の場所にテーブルを自動で作る機能](https://docs.getdbt.com/docs/deploy/continuous-integration#how-ci-works)があります。差がある月とその理由は、プルリクエストに書いておきます。

行が増えるのは足し合わせる前なので、できたテーブルに付けた `unique` のテストでは見つかりません。つなぐと行が増える理由は[セマンティックレイヤー](topic:semantic-layer)、変更を記録して合わせる仕組みは[Git](topic:git)で扱います。

> ```sql
> -- 確認用のテーブルと、
> -- 画面が読むテーブルを比べる
> -- 片方にしかない月も、違いとして返る
> SELECT order_month,
>   p.sales AS pr, d.sales AS dw
> FROM pr_12.monthly_sales p
> FULL JOIN dw.monthly_sales d
>   USING (order_month)
> WHERE p.sales
>   IS DISTINCT FROM d.sales;
> ```

## ビュー・dbt・ストリーム処理の選び方

![数秒のうちに反映したいか、変換が何段も続いて順番の管理が要るかの2つの質問に順に答え、注文のテーブルだけで計算する週ごとの件数は、管理するツールを増やさずに済むビュー、注文・明細・利用者から作る売上のテーブルは、順番・テスト・変更を1か所で管理できるdbtなどのツール、不正な注文が続いたらすぐに知らせる処理は、届くたびに計算するストリーム処理に決める図](scene:dbt-choose)

dbtも、[数分おきに動かせば、遅れを5〜15分ほど](https://docs.getdbt.com/best-practices/how-we-handle-real-time-data/1-intro#where-does-dbt-fit)にできます。間隔を短くするほど、分析用のデータベースでの計算にかかる費用が増えやすくなります。

> | 避ける | すること |
> | --- | --- |
> | アプリの注文の詳細画面に、変換したテーブルを使う | 変換したテーブルは、次に作り直すまで古いままなので、本番のデータベースから読む |
> | すべての画面のSQLを、一度にdbtへ移す | 数字が食い違っているテーブルを1つ選び、今の画面と月ごとに数字を比べてから、画面が読むテーブルを切り替える |
