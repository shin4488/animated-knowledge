# データベースのインデックス

検索に使う列の値を並べ、行の場所をすぐに見つけるためのデータ。全件を読む検索との違い、B-tree、複合インデックス、使われない条件、更新の負担、実行計画の読み方までを扱う。

## 全件を読む検索

インデックスがない列で検索すると、データベースはテーブルのすべての行を読む。これをフルスキャンと呼ぶ。

![user_idが42の行を探すために、8行すべてを先頭から順に読む図](scene:index-full-scan)

次は、100万行の `orders` テーブルを、PostgreSQL 16で検索した結果である。どちらも、データがメモリに載っている状態で計測した。

| `WHERE user_id = 42` | 読んだページ | 時間 |
| --- | --- | --- |
| インデックスなし | 10,308 | 28ミリ秒 |
| インデックスあり | 11 | 0.05ミリ秒 |

> - 開発環境では行が少なく、フルスキャンでも速い。本番環境に近い件数のデータで確かめないと、遅さに気付けない。
> - 1回が28ミリ秒でも、同時に多く実行されると、データベースのCPUを使い切る。「昼の時間帯だけ全体が遅い」という障害の原因になる。
> - 遅いSQLは、推測せずに記録から探す。PostgreSQLでは [`pg_stat_statements`](https://www.postgresql.org/docs/16/pgstatstatements.html)、MySQLではスロークエリログを使う。1回の時間だけでなく、回数を掛けた合計の時間で並べる。

## B-treeの探索

インデックスにはいくつかの種類があり、PostgreSQLもMySQLも、標準ではB-treeを使う。値を小さい順に並べ、上の段に境界の値を持つ木の形をしている。

![ルートの境界の値で42が入るリーフを選び、リーフに書かれた場所から該当する2行を取り出す。範囲の検索では隣のリーフへ進む図](scene:index-btree)

段の数は、行が増えてもゆっくりとしか増えない。先ほどの100万行のインデックスは3段で、どの値でも、3ページを読めば行の場所が分かる。

B-treeは値の順に並んでいるため、`=` だけでなく、`<`、`BETWEEN`、`ORDER BY` にも使える。

> - 主キーと一意制約の列には、インデックスが自動で作られる。
> - PostgreSQLは、[外部キーの列にインデックスを自動で作らない](https://www.postgresql.org/docs/16/ddl-constraints.html#DDL-CONSTRAINTS-FK)。`orders.user_id` のように、親から子を探す列には自分で作る。ないと、一覧の表示だけでなく、親の行の削除も遅くなる。

## 複合インデックス

複数の列を組み合わせたインデックスを、複合インデックスと呼ぶ。列の順序で、使える検索が決まる。

![user_id、created_atの順に並ぶインデックスで、利用者42の新しい2件は範囲の末尾から読め、created_atだけの条件では該当する行が散らばることを示した図](scene:index-composite)

列の順序は、次の手順で決める。

1. `=` で絞り込む列を先に置く。
2. 範囲の条件や、並べ替えに使う列を後に置く。

```sql
-- 利用者の最近の注文を表示する
SELECT * FROM orders
WHERE user_id = 42
ORDER BY created_at DESC
LIMIT 3;

CREATE INDEX ON orders (user_id, created_at);
```

> - `(user_id, created_at)` があれば、`user_id` だけの検索にも使える。`user_id` だけのインデックスは、重複していて不要なことが多い。
> - 列ごとに1つずつ作っても、複合インデックスの代わりにはならない。実際に使うSQLの `WHERE` と `ORDER BY` を並べ、それに合わせて作る。
> - 先頭の列の条件がないときに、値の種類を順にたどって使う方法もある。[PostgreSQL 18から対応した](https://www.postgresql.org/docs/18/indexes-multicolumn.html)が、先頭の列の値の種類が少ない場合に限って効果がある。

## インデックスが使われない条件

インデックスに並んでいるのは、列の値そのものである。列を計算や関数で変えた値で検索すると、その並びを使えない。

| 使われない書き方 | 直し方 |
| --- | --- |
| `created_at::date = '2026-10-01'` | `created_at >= '2026-10-01' AND created_at < '2026-10-02'` |
| `lower(email) = 'a@example.com'` | `lower(email)` のインデックスを作る |
| `email LIKE '%@example.com'` | 前方一致に変える、全文検索を使う |

100万行の `lower(email)` の検索は、`email` のインデックスがあっても191ミリ秒かかった。`lower(email)` のインデックスを作ると、0.06ミリ秒になった。

条件に合う行が多いときも、インデックスは使われない。

![pendingの行は少ないためインデックスで取り出し、大半を占めるdoneの行はテーブルを順に読むほうが早いことを示した図](scene:index-selectivity)

> - 98%の行が `done` のテーブルで、`pending` だけを頻繁に探すなら、[条件を付けたインデックス](https://www.postgresql.org/docs/16/indexes-partial.html)を作る。対象の行だけを含むため、小さく、更新の負担も少ない。
>
> ```sql
> CREATE INDEX ON orders (created_at)
> WHERE status = 'pending';
> ```
>
> - 前方一致の `LIKE 'abc%'` でも、PostgreSQLでは文字の並び順（ロケール）の設定によってはインデックスが使われない。その場合は、[`text_pattern_ops`](https://www.postgresql.org/docs/16/indexes-opclass.html) を付けたインデックスを作る。

## 更新の負担

インデックスは、検索を速くする代わりに、書き込みを遅くする。

![1行のINSERTで、テーブルと4つのインデックスの合計5か所に書き込み、使わない2つを消すと3か所に減ることを示した図](scene:index-write)

同じ30万行を追加する時間は、インデックスがないテーブルで0.17秒、4つあるテーブルで1.37秒だった。

> 使われていないインデックスは、次のSQLで探せる。`idx_scan` は、統計を取り始めてから使われた回数である。
>
> ```sql
> SELECT relname, indexrelname, idx_scan
> FROM pg_stat_user_indexes
> ORDER BY idx_scan;
> ```
>
> 0でも、すぐには消さない。月に1回の集計で使うものや、一意制約のためのもの、読み取り用の複製だけで使うものがある。
>
> 本番のテーブルに追加するときは、作成中のロックに注意する。PostgreSQLの `CREATE INDEX` は、終わるまで[そのテーブルへの書き込みを止める](https://www.postgresql.org/docs/16/sql-createindex.html#SQL-CREATEINDEX-CONCURRENTLY)。
>
> ```sql
> CREATE INDEX CONCURRENTLY orders_user_created
> ON orders (user_id, created_at);
> ```
>
> `CONCURRENTLY` を付けると、書き込みを止めずに作れる。[トランザクション](topic:transaction)の中では実行できないため、マイグレーションツールでは、トランザクションを使わない設定にする。途中で失敗すると、使えない状態のインデックスが残るので、消してから作り直す。

## 実行計画を読む

データベースがどの方法で検索するかを、実行計画と呼ぶ。SQLの前に `EXPLAIN (ANALYZE, BUFFERS)` を付けると、計画と、実際にかかった時間が表示される。

![インデックスの有無で実行計画を比べ、読み方、見積もり、実際の行数、捨てた行、読んだページの位置を順に示した図](scene:index-plan)

図は、読みやすいように一部の項目を省いている。

| 表示 | 意味 | 次にすること |
| --- | --- | --- |
| `Seq Scan` と大きな `Rows Removed by Filter` | 多く読み、ほとんどを捨てた | 条件の列にインデックスを作る |
| 見積もりと実際の `rows` が10倍以上違う | 統計が古い、または条件が偏っている | `ANALYZE` を実行して統計を更新する |
| `Sort` に時間がかかる | 並べ替えている | 並べ替えの列を複合インデックスに含める |
| `loops` が大きい | 同じ処理を繰り返している | 結合する列のインデックスを確かめる |

> - `EXPLAIN ANALYZE` は、SQLを実際に実行する。更新のSQLを調べるときは、`BEGIN` と `ROLLBACK` で挟む。
> - 1本のSQLが速くても、画面が遅いことがある。注文を100件取得した後、1件ごとに利用者を取得すると、SQLは101回になる。これをN+1問題と呼ぶ。インデックスでは直らないため、ログでSQLの回数を数え、まとめて取得する。
