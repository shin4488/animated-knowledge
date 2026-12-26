# データベースのインデックス

検索に使う列の値を並べ、行の場所をすぐに見つけるためのデータです。全件を読む検索との違い、内部の構造、列の組み合わせ方、使われない条件、更新の負担、検索方法の調べ方、SQLの回数を減らす方法までを扱います。

## 全件を読む検索

インデックスがない列で検索すると、データベースはテーブルのすべての行を読みます。これをフルスキャンと呼びます。

![user_idが42の行を探すために先頭から順に読み、途中で見つかっても最後まで8行すべてを読む図](scene:index-full-scan)

次は、100万行の `orders` テーブルを、PostgreSQL 16で検索した結果です。どちらも、テーブルのデータがメモリに載っている状態で計測しました。ページは、データを読み書きする単位です。

| `WHERE user_id = 42` | 読んだページ | 時間 |
| --- | --- | --- |
| インデックスなし | 10,308 | 28ミリ秒 |
| インデックスあり | 11 | 0.04ミリ秒 |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 開発環境では速いのに、本番環境で遅い | 開発環境は行が少なく、フルスキャンでも速い | 本番環境に近い件数のデータで確かめる |
> | 昼の時間帯だけ、全体が遅い | 1回28ミリ秒でも、同時に多く実行され、CPUを使い切る | 回数を掛けた合計の時間が長いSQLから直す。PostgreSQLは [`pg_stat_statements`](https://www.postgresql.org/docs/16/pgstatstatements.html)（SQLごとの時間の集計）、MySQLはスロークエリログ（遅いSQLの記録）で探す |

## B-treeの探索

インデックスにはいくつかの種類があり、PostgreSQLもMySQLも、標準ではB-treeを使います。値を小さい順に並べ、上の段に境界の値を持つ木の形をしています。いちばん上をルート、いちばん下をリーフと呼びます。

![ルートの境界の値で42が入るリーフを選び、リーフに書かれた場所からテーブルの2行だけを読み、30以上の検索では隣のリーフへ右に読み進むことを示した図](scene:index-btree)

段の数は、行が増えてもゆっくりとしか増えません。先ほどの100万行のインデックスは3段で、どの値でも、3ページを読めば行の場所が分かります。

B-treeは、`=` だけでなく、`<`、`BETWEEN`、`ORDER BY` にも使えます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 利用者ごとの一覧も、利用者の削除も遅い | PostgreSQLは、[外部キー（別のテーブルの行を指す列）にインデックスを自動で作らない](https://www.postgresql.org/docs/16/ddl-constraints.html#DDL-CONSTRAINTS-FK) | `orders.user_id` のように、親から子を探す列には自分で作る |
>
> 主キーと、一意制約（重複を断る設定）の列には、自動で作られます。

## 複合インデックス

複数の列を組み合わせたインデックスを、複合インデックスと呼びます。列の順序で、使える検索が決まります。

![user_id、created_atの順に並ぶインデックスで、利用者42の新しい2件は42の末尾から2つ読むだけで決まり、created_atが3月という条件だけでは該当する行が散らばることを示した図](scene:index-composite)

列の順序は、次の手順で決めます。

1. `=` で絞り込む列を先に置きます。
2. 範囲の条件や、並べ替えに使う列を後に置きます。

```sql
-- 利用者の最近の注文を表示する
SELECT * FROM orders
WHERE user_id = 42
ORDER BY created_at DESC
LIMIT 2;

CREATE INDEX ON orders (user_id, created_at);
```

先頭の列の条件がないときに、値の種類を順にたどって使う方法もあります。[PostgreSQL 18から対応しました](https://www.postgresql.org/docs/18/indexes-multicolumn.html)が、先頭の列の値の種類が少ない場合に限って効果があります。

> | 避ける | すること |
> | --- | --- |
> | 列ごとに、1つずつインデックスを作る | 実際のSQLの `WHERE` と `ORDER BY` を並べ、それに合わせた複合インデックスを作る |
> | `(user_id, created_at)` があるのに、`user_id` だけのものも作る | 先頭の列だけの検索にも、複合インデックスを使う |

## インデックスが使われない条件

インデックスに並んでいるのは、列の値そのものです。列を計算や関数で変えた値で検索すると、その並びを使えません。

| 使われない書き方 | 直し方 |
| --- | --- |
| `created_at::date = '2026-10-01'` | `created_at >= '2026-10-01' AND created_at < '2026-10-02'` |
| `lower(email) = 'a@example.com'` | `lower(email)` のインデックスを作る |
| `email LIKE '%@example.com'` | 前方一致に変える、全文検索（単語で探す機能）を使う |

100万行の `lower(email)` の検索は、`email` のインデックスがあっても191ミリ秒かかりました。`lower(email)` のインデックスを作ると、0.06ミリ秒になりました。

条件に合う行が多いときも、インデックスは使われません。

![pendingの行は少ないためインデックスで取り出し、大半を占めるdoneの行はインデックスを使うと何度も行き来するため、テーブルを先頭から順に読むほうが速いことを示した図](scene:index-selectivity)

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | `pending` を探すだけなのに、インデックスが大きい | 98%を占める `done` の行も含んでいる | [条件を付けたインデックス](https://www.postgresql.org/docs/16/indexes-partial.html)を作る。小さく、更新の負担も少ない |
> | 前方一致の `LIKE 'abc%'` でも使われない | PostgreSQLの、文字の並び順（ロケール）の設定 | [`text_pattern_ops`](https://www.postgresql.org/docs/16/indexes-opclass.html)（1文字ずつ比べる指定）を付けて作る |
>
> ```sql
> CREATE INDEX ON orders (created_at)
> WHERE status = 'pending';
> ```

## 更新の負担

インデックスは、検索を速くする代わりに、書き込みを遅くします。

![1行のINSERTで、テーブルと4つのインデックスの合計5か所に書き込み、検索に使っていない2つを消すと3か所に減ることを示した図](scene:index-write)

同じ30万行を追加する時間は、インデックスがないテーブルで0.17秒、4つあるテーブルで1.37秒でした。

> | 避ける | すること |
> | --- | --- |
> | 本番のテーブルに、そのまま `CREATE INDEX` を実行する（終わるまで[書き込みが止まる](https://www.postgresql.org/docs/16/sql-createindex.html#SQL-CREATEINDEX-CONCURRENTLY)） | `CONCURRENTLY` を付ける。[トランザクション](topic:transaction)（更新をまとめて確定する単位）の中では使えない。失敗したら、残ったインデックスを消して作り直す |
> | 使われた回数が0のインデックスを、すぐに消す | 月に1回の集計、一意制約、読み取り用の複製で使っていないかを確かめる |
>
> ```sql
> -- 書き込みを止めずに作る
> CREATE INDEX CONCURRENTLY orders_user_created
> ON orders (user_id, created_at);
>
> -- 使われた回数が少ない順に並べる
> SELECT relname, indexrelname, idx_scan
> FROM pg_stat_user_indexes
> ORDER BY idx_scan;
> ```

## 実行計画を読む

データベースがどの方法で検索するかを、実行計画と呼びます。SQLの前に `EXPLAIN (ANALYZE, BUFFERS)` を付けると、計画と、実際にかかった時間が表示されます。

![インデックスの有無で実行計画を比べ、読み方、見積もり、実際の行数と時間、捨てた行、読んだページを、1行ずつ意味を付けて示した図](scene:index-plan)

図は、並列の処理を使わない設定で実行し、一部の項目を省いています。並列で動くと `Parallel Seq Scan` と出て、`rows` と捨てた行数は、1つの処理あたりの平均になります。

| 表示 | 意味 | 次にすること |
| --- | --- | --- |
| `Seq Scan` と大きな `Rows Removed by Filter` | 多く読み、ほとんどを捨てた | 条件の列にインデックスを作る |
| 見積もりと実際の `rows` が10倍以上違う | 統計（値の分布の記録）が古い、または条件が偏っている | `ANALYZE` を実行して統計を更新する |
| `Sort` に時間がかかる | 並べ替えている | 並べ替えの列を複合インデックスに含める |
| `loops` が大きい | 同じ処理を繰り返している | 結合する列のインデックスを確かめる |

> | 避ける | すること |
> | --- | --- |
> | 更新のSQLに、そのまま `EXPLAIN ANALYZE` を付ける（実際に更新される） | `BEGIN` と `ROLLBACK`（取り消し）で挟む |
> | 予想だけで、インデックスを足す | 足す前と後の計画を比べ、使われたかを確かめる |

## N+1問題

1本のSQLが速くても、回数が多いと画面は遅くなります。一覧を取得した後、1件ごとに関連するデータを取得することを、N+1問題と呼びます。インデックスでは直りません。

![注文100件の利用者の名前を1件ずつ取得するとSQLが101回になり、IDを集めて1つのSQLで取得すると、注文が増えても2回で済むことを比べた図](scene:index-n-plus-one)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 件数が増えるほど、一覧の画面が遅くなる | 1件ごとに、関連するデータを取得している | ORM（行をオブジェクトとして扱うライブラリ）の、まとめて取得する機能を使う。PythonのDjangoなら [`select_related`](https://docs.djangoproject.com/en/stable/ref/models/querysets/#select-related) か [`prefetch_related`](https://docs.djangoproject.com/en/stable/ref/models/querysets/#prefetch-related) |
> | 開発環境では、気付かない | 件数が少なく、SQLの回数も少ない | 1画面で実行したSQLの回数を、ログかテストで数える |
>
> ```sql
> -- 1件ずつ取得する（100回）
> SELECT * FROM users WHERE id = 8;
> SELECT * FROM users WHERE id = 15;
>
> -- まとめて取得する（1回）
> SELECT * FROM users WHERE id IN (8, 15, 22);
> ```
