# OLTPとOLAP

注文の登録のような日々の処理（OLTP）と、売上の集計のような分析（OLAP）の違いです。本番で重い集計をするとほかの処理も遅くなる理由、データベースを分ける前にできること、列ごとの保存、分析用に写したときの数字の遅れ、方法の選び方までを扱います。

## 日々の処理と、集計の違い

![200万件の注文が入った1つのデータベースで、店のアプリが注文1001を表示するときは、場所を調べる3ページと行の1ページの合計4ページ（ページは、データを読み書きする単位で、8KB）を読めば終わり、売上の画面が12月の売上を合計するときは、注文のテーブルの16,667ページをすべて読み、1件の表示の約4,000倍になること、少ない行をすぐに扱う日々の処理をOLTP、多くの行をまとめて扱う集計や分析をOLAPと呼ぶことを、順に示した図](scene:olap-workload)

OLTPはOnline Transaction Processing、OLAPはOnline Analytical Processingの略です。図のページ数は、PostgreSQL 16で測った例です。注文の番号の列にはインデックス（検索用に値を並べたデータ）があり、日時の列にはありません。

| | 日々の処理（OLTP） | 集計・分析（OLAP） |
| --- | --- | --- |
| 例 | 注文の登録、1件の表示 | 月の売上、商品ごとの返品の割合 |
| 読む範囲 | 少ない行の、多くの列 | 多くの行の、少しの列 |
| 書き込み | 1件ずつ、すぐに確定 | まとめて追加 |
| 向く製品の例 | PostgreSQL、MySQL | BigQuery、Amazon Redshift、Snowflake |

表の内容は、[Microsoft](https://learn.microsoft.com/en-us/azure/architecture/data-guide/relational-data/online-analytical-processing)と[AWS](https://docs.aws.amazon.com/redshift/latest/dg/c_columnar_storage_disk_mem_mgmnt.html)の資料をもとにまとめた傾向です。PostgreSQLやMySQLでも、集計はできます。

> 集計が読むページの数は、SQLの前に `EXPLAIN (ANALYZE, BUFFERS)`（SQLを実行し、検索の方法と読んだ量を表示する命令）を付けて調べます。読み方は、[データベースのインデックス](topic:database-index)の「実行計画を読む」で扱います。
>
> ```sql
> -- PostgreSQL
> -- Buffersが、読んだページの数
> EXPLAIN (ANALYZE, BUFFERS)
> SELECT sum(amount) FROM orders
> WHERE ordered_at >= '2026-12-01'
>   AND ordered_at < '2027-01-01'
>   AND status <> 'returned';
> ```

## 本番で集計すると、ほかの処理も遅くなる

![1件の検索は0.01ミリ秒で終わってCPUをすぐに空けるが、月ごとの売上の合計はCPUを約900ミリ秒使い続け、2人が同時に合計すると2つのCPUが埋まり、1件の検索もCPUを取り合って遅くなること、5人が同時に合計すると、上限が5つの接続（SQLを送るための通信路）をすべて使い、集計が終わるまで、新しい検索の接続はエラーで断られることを示した図](scene:olap-contention)

図の時間は、メモリに載っている200万件の注文を、並列処理を使わずに読んで測った例です。並べ替えに使えるメモリ（[初期値は4MB](https://www.postgresql.org/docs/16/runtime-config-resource.html#GUC-WORK-MEM)）が足りないと、ディスクの読み書きも増えます。

### 長い集計は、古い行の片付けも止める

![PostgreSQLの更新は新しい行を書き足し、更新の前から読んでいる処理が使うかもしれない古い行は、すぐには消さないこと、どの処理も使わなくなった古い行は、ふだんは自動で動くVACUUMが片付け、空いた場所を次の更新で使うこと、始めた時点の値を読む売上の集計が続く間は、片付けられずに古い行がたまり、同じ商品を10万回更新した後に1件の検索で読むページが、集計がないときの6から547に増えることを示した図](scene:olap-old-rows)

片付けられるのは、実行中のどの処理からも[見えない行だけ](https://www.postgresql.org/docs/16/routine-vacuuming.html#VACUUM-FOR-SPACE-RECOVERY)です。注文のテーブルだけを読む集計でも、同じデータベースにある在庫のテーブルの片付けを止めます。図のページ数は、商品1万件のテーブルを更新した後に、片付けを1回動かして測りました。集計が終わってからもう1回動かすと、6ページに戻りました。MySQLの標準の保存方式InnoDBでも、長い読み取りの間は、[古い値の記録がたまります](https://dev.mysql.com/doc/refman/8.4/en/innodb-multi-versioning.html)。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 月初めの朝だけ、注文の画面が遅い | 複数の担当者が、同時に月の集計を開いた | 次の節の方法で、集計が読む量を減らすか、集計を複製に移す |
> | 集計の画面を開くと、アプリに接続のエラーが出る | 集計が接続を使い切った。PostgreSQLの上限の初期値は、[ふつう100](https://www.postgresql.org/docs/16/runtime-config-connection.html#GUC-MAX-CONNECTIONS) | 集計用のユーザーを分け、接続の数を制限する |
> | 更新の多いテーブルで、1件の検索がだんだん遅くなる | 長い集計か、開いたままの[トランザクション](topic:transaction)（更新をまとめて確定する単位）が、古い行の片付けを止めている | 実行時間の上限を決める |
>
> ```sql
> -- PostgreSQL
> -- 集計用のユーザーに、上限を付ける
> ALTER ROLE report CONNECTION LIMIT 5;
> -- 60秒を超えたSQLを、取り消す
> ALTER ROLE report
>   SET statement_timeout = '60s';
> -- BEGINの後、何もしない接続を切る
> ALTER ROLE report
>   SET idle_in_transaction_session_timeout
>     = '60s';
> ```
>
> 数は例です。時間の上限は、次に接続したときから効きます。長く続いている処理は、[トランザクション](topic:transaction)の「トランザクションを短く保つ」のSQLで探せます。

## データベースを分ける前に、できること

![12月の売上を出すために読むページは、そのままだと16,667、日時・金額・状態だけを日時の順に入れたインデックスを使うと412、日ごとの売上を計算して保存したマテリアライズドビューを使うと31日分を足すだけで済み、6に減ること、注文1003が返品になっても保存した結果は7,000円のままで、REFRESHで作り直して初めて5,000円になるため、どのくらい古くてもよいかで、作り直す間隔を決めることを示した図](scene:olap-summary)

[インデックスを読むだけで済む](https://www.postgresql.org/docs/16/indexes-index-only-scans.html)のは、使う列がすべてインデックスに入っていて、最近の更新が少ないときです。インデックスを足すと、注文の追加と更新の負担も増えます。

> ```sql
> -- PostgreSQL
> -- 使う列だけのインデックスを作る
> -- CONCURRENTLY＝更新を止めない
> -- INCLUDE＝値だけを入れておく列
> CREATE INDEX CONCURRENTLY
>   ON orders (ordered_at)
>   INCLUDE (amount, status);
>
> -- 日ごとの売上を計算し、保存する
> CREATE MATERIALIZED VIEW
>   daily_sales AS
> SELECT (ordered_at AT TIME ZONE
>         'Asia/Tokyo')::date AS day,
>        sum(amount) AS amount
> FROM orders
> WHERE status <> 'returned'
> GROUP BY 1;
> CREATE UNIQUE INDEX
>   ON daily_sales (day);
>
> -- 定期的に実行し、作り直す
> REFRESH MATERIALIZED VIEW
>   CONCURRENTLY daily_sales;
> ```
>
> `REFRESH` に [`CONCURRENTLY`](https://www.postgresql.org/docs/16/sql-refreshmaterializedview.html) を付けないと、作り直す間、`daily_sales` を読む処理が待たされます。付けるには、`UNIQUE INDEX`（値の重複を断るインデックス）が要ります。

### 集計を、読み取り用の複製（リードレプリカ）に移す

![本番に追加した注文1004が、ふつうは1秒かからずに読み取り用の複製へ届き、複製にはアプリから書き込めないこと、売上の合計は、別のサーバーである複製のCPUとディスクを使うので本番の検索とCPUを取り合わないが、読む量は本番と同じ16,667ページであること、変更が届く前に複製から一覧を読むと、登録したばかりの注文1005がないため、登録の直後に見せる画面は本番から読むことを示した図](scene:olap-replica)

図は、PostgreSQLの[標準の設定](https://www.postgresql.org/docs/16/warm-standby.html#STREAMING-REPLICATION)の場合です。本番は、複製に届くのを待たずに、更新を確定します。複製の処理が追い付かないと、反映されるまでの時間は延びます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 複製で動かした長い集計が、`conflict with recovery` というエラーで止まる | 本番で片付けた古い行を、集計がまだ使っていた。複製は[30秒（初期値）](https://www.postgresql.org/docs/16/runtime-config-replication.html#GUC-MAX-STANDBY-STREAMING-DELAY)まで待ち、終わらなければ集計を取り消す | 集計だけに使う複製を作り、待つ時間 `max_standby_streaming_delay` を延ばす。待つ間は、複製の数字が古くなる |

## 行ごとの保存と、列ごとの保存

複製を使っても、集計が読む量は減りません。分析用のデータベース（データウェアハウスとも呼びます）は、列ごとに保存して、読む量を減らします。

![横に並んだ値を続けて保存してまとめて読む前提で、3件の注文の金額を合計するときは、行ごとの保存では使わないid、利用者、状態も含めて12個の値を読み、列ごとの保存では金額の3個だけを読んで7,000円と計算でき、反対に注文1001を表示するときは、行ごとなら続いた1か所を読めば済み、列ごとなら4か所に分かれた値を集めて1件に戻すことを比べた図](scene:olap-layout)

行ごとの保存は行指向、列ごとの保存は列指向とも呼びます。PostgreSQLとMySQLの標準のテーブルは行指向、[BigQuery](https://docs.cloud.google.com/bigquery/docs/storage_overview#storage_layout)や[Snowflake](https://docs.snowflake.com/en/user-guide/tables-clustering-micropartitions)は列指向です。

### 読む量と、圧縮した後の大きさ

![200万件の金額を合計するために読む量は、1件36バイトをすべて読む行ごとの保存では72MB、金額の4バイトだけを読む列ごとの保存では8MBになること、状態の列で続く同じ値はshipped×3のように短く書けるため、16MBが0.2MBに縮むこと、どちらも圧縮すると行ごとが26MB、列ごとが2.6MBになり、使わない列を読まずに済むため約10分の1になることを、棒の長さで比べた図](scene:olap-size)

図の量は、5列の注文200万件を、Pythonで2つの形のファイルに書いて測った例です。製品に保存したときの大きさではありません。圧縮で縮む割合は、値の種類と並び順で変わります。状態の列は73分の1、金額の列は3分の1になりました。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | BigQueryで `LIMIT 10` を付けたのに、料金が減らない | 読む量で料金が決まる契約では、[選んだ列をすべて読んだ量](https://docs.cloud.google.com/bigquery/docs/best-practices-costs#avoid-limit-non-clustered-table)で計算される（値の近い行をまとめるクラスタ化をしていないテーブルの場合） | `SELECT *` をやめ、使う列だけを書く。中身を見るだけなら、[無料のプレビュー](https://docs.cloud.google.com/bigquery/docs/best-practices-costs#preview-data)を使う |
>
> 読む量は、実行する前に調べられます。BigQueryの画面では、SQLを書くと表示されます。`bq`（BigQueryを操作するコマンド）では、`bq query` に [`--dry_run`](https://docs.cloud.google.com/bigquery/docs/best-practices-costs#perform-dry-run) を付けます。

## 列ごとの保存は、まとめて書くのに向く

![注文1003を返品に変えるとき、行ごとの保存では1件の分だけを書き、状態の列を10万件ずつ圧縮した列ごとの保存では、11KBを800KBに戻し、1件だけを変え、圧縮し直して11KBを書くため、変更はためて、まとめて書くほうがよいこと、圧縮したまとまりをすぐには作り直さず、元の値に消した印を付け、新しい値を別の場所に行ごとに書いておき、読むときに両方を合わせる製品もあることを示した図](scene:olap-update)

10万件という区切りと大きさは、前の図と同じ実験の値です。実際の動きは、製品によって違います。

| 製品 | 1行を更新したとき |
| --- | --- |
| [SQL Serverの列ごとの保存](https://learn.microsoft.com/en-us/sql/relational-databases/indexes/columnstore-indexes-overview#related-tasks) | 元の行に消した印を付け、新しい行を、行ごとに保存する場所へ入れる |
| [ClickHouseの `ALTER TABLE … UPDATE`](https://clickhouse.com/docs/reference/statements/alter#mutations) | その行を含むまとまりを、丸ごと書き直す |

> | 避ける | すること |
> | --- | --- |
> | 注文が入るたびに、分析用のデータベースで1件ずつ `INSERT` や `UPDATE` をする | ためてから、まとめて書く。[BigQueryの文書](https://docs.cloud.google.com/bigquery/docs/best-practices-performance-compute#avoid-dml-update-single-rows)も、同じ方法を勧めている |
> | 在庫の確認のような1件ずつの処理を、分析用のデータベースで行う | 本番のデータベースで行う |

## 分析用のデータベースへ写すと、数字は遅れる

![12月1日の1:00に3件の注文を分析用へ写すと11月の売上はどちらも7,000円でそろい、10:00に注文1003が返品されると本番だけが5,000円になり、12月2日の1:00に、変わった行を選んで写すと分析用も5,000円になるが、写すのが1日に1回なら最長で約1日遅れること、写す行を注文日で選ぶと11月30日の注文である1003が選ばれず、分析用は何日たっても7,000円のままになるため、更新日時の列で選び、同じIDは上書きすることを示した図](scene:olap-copy)

売上は、返品を除いた金額の合計とします。

| 写し方 | 数字の遅れ | 向く場面 |
| --- | --- | --- |
| 決まった時刻に、まとめて写す | 最長で、写す間隔の分 | 前日までの売上を見る |
| 変更を続けて送る（[CDC](topic:cdc)） | 短い。送る処理が止まると延びる | 今日の動きを見る、消した行も反映する |

写した後に、集計しやすいテーブルへ変える作業は[ELTとdbt](topic:dbt)、「売上」の計算の決まりを1か所に置く方法は[セマンティックレイヤー](topic:semantic-layer)で扱います。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 日ごとの売上が、本番の画面と合わない | 日付の区切りが違う。BigQueryの [`DATE()`](https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/date_functions#date)（日付を取り出す関数）は、タイムゾーンを指定しないと、初期設定では世界共通の時刻（UTC）で区切り、日本の0時から9時までの注文が前の日に入る | `DATE(ordered_at, 'Asia/Tokyo')` のように、タイムゾーンを指定する |
> | 「数字が古い」と問い合わせが来る | いつの時点の数字か、画面から分からない | 「12月2日 1:00時点」のように、写した時刻を出す |
>
> 写し漏れは、日ごとの件数と金額を本番と分析用の両方で出し、比べて見つけます。本番側では、「データベースを分ける前に、できること」の `daily_sales` を作る `SELECT` に、`count(*)` を足したSQLを使います。比べる値の選び方は、[データ品質](topic:data-quality)で扱います。

## データベースを、いつ分けるか

![集計やほかの処理が遅いか、いつも同じ集計か、数年分やほかのデータも合わせるかの3つの質問に順に答え、1日に数件の注文を月に1回合計するなら、仕組みを増やすと運用の手間も増えるのでそのまま、毎日見る日ごとの売上なら、今のデータベースの中だけで済むインデックスか保存した結果、担当者が条件を変えて注文を調べるなら、本番の負担が減り、読む量は変わらない読み取り用の複製、3年分の注文と広告の費用を比べるなら、使う列だけを読めて、写す仕組みが要る分析用のデータベースに決める図](scene:olap-choose)

何行を超えたら分ける、という決まった数はありません。同じ行数でも、かかる負担は、集計の回数、列の数、サーバーの性能で変わるためです。条件を毎回変える集計そのものが遅いときは、複製では読む量が減らないので、分析用のデータベースを検討します。

> 1. 実行時間の合計が長いSQLを調べ、集計が負担になっているかを確かめます。調べ方は、[データベースのインデックス](topic:database-index)の「全件を読む検索」で扱います。
> 2. 集計を使う人に、数字がどのくらい遅れてもよいかを聞きます。
> 3. 変更の小さい順に、インデックス、保存した結果、複製を試し、集計とほかの処理の時間を、試す前と比べます。効果が足りなければ、分析用のデータベースへ写します。
