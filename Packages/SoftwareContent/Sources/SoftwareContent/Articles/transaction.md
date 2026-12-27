# トランザクション

データベースへの複数の操作を、1つのまとまりとして確定・取り消しする仕組みです。同時に更新したときに起きる問題と防ぎ方、処理が互いに待って止まる状態、長いトランザクションの影響までを扱います。

## まとめて確定する

![送金の途中でアプリが止まると、トランザクションがなければ300円が消え、あれば最初の更新も取り消されて、全部行われるか、1つも行われないかのどちらかになることを示した図](scene:tx-atomicity)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 取り消したのに、メールや決済が残る | 取り消せるのは、そのデータベースへの操作だけ | メールは、確定した後に送る |
> | 確定したのに、メールが送られない | 確定の直後に、アプリが止まった | 「送信予定」の行を同じトランザクションで保存し、別の処理か[CDC](topic:cdc)（変更の記録を読む仕組み）が読んで送る |
> | `current transaction is aborted` が続く | その前のSQLが1つ失敗している（PostgreSQL） | ログを遡って、最初のエラーを直す |

## 分離レベル

![READ COMMITTEDでは読み直すとほかの処理が確定した3が見え、REPEATABLE READでは最初の10が見え続けることを比べた図](scene:tx-isolation)

| 分離レベル | 見えるデータ |
| --- | --- |
| READ COMMITTED | それぞれのSQLを始めた時点で、確定しているもの |
| REPEATABLE READ | トランザクションで最初に読んだ時点で、確定しているもの |
| SERIALIZABLE | 上と同じ。1つずつ順に実行した結果と食い違うおそれがあれば、失敗させる |

表は[PostgreSQLの動作](https://www.postgresql.org/docs/16/transaction-iso.html)で、細かい動作はデータベースによって違います。初期設定は、PostgreSQLがREAD COMMITTED、MySQL（標準の保存方式InnoDB）が[REPEATABLE READ](https://dev.mysql.com/doc/refman/8.4/en/innodb-transaction-isolation-levels.html)です。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 帳票の合計と明細が合わない | 集計の途中で、ほかの処理がデータを変えた | REPEATABLE READにして、同じ時点のデータで計算する |
> | `could not serialize access` が出る | REPEATABLE READやSERIALIZABLEで、ほかの処理と競合した（PostgreSQL） | トランザクション全体を、最初からやり直す |

## 更新の消失

![トランザクションを使っても、2つの処理が在庫10を読み、それぞれ9を書き込むため、2個売れたのに在庫が9になる、更新の消失を示した図](scene:tx-lost-update)

次のように、読んだ値をアプリで計算して書き戻すコードで起きます。

```python
item = Item.objects.get(id=1)
item.stock = item.stock - 1
item.save()
```

在庫を減らすコードを[オブジェクト指向](topic:object-oriented)のクラスにまとめても、2つの処理が同時に在庫を読めば、同じことが起きます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 開発環境では正しいのに、本番で在庫や残高が合わない | 同時に2回実行されたときだけ起きる。ボタンの連打でも起きる | 「読んで、判断して、書く」処理を探し、次の節の方法で直す |

## 競合を防ぐ方法

最も簡単なのは、計算をデータベースに任せ、1つの `UPDATE` にする方法です。

```sql
UPDATE items
SET stock = stock - 1
WHERE id = 1 AND stock > 0;
```

![1つのUPDATEで在庫を減らすと、処理Bは処理Aの確定を待ち、更新後の9から計算して8にすること、在庫が0なら更新した件数が0になることを示した図](scene:tx-single-update)

アプリで複雑な判断をするときは、悲観的ロックを使います。

![悲観的ロックで、処理AがFOR UPDATEで行をロックし、処理Bは待った後に更新後の9を受け取って8に更新する図](scene:tx-row-lock)

編集画面のように、間に人の操作が入るときは、楽観的ロックを使います。

![楽観的ロックで、2人が同じバージョンを開き、先に保存したAは成功し、後のBはバージョンが変わったため更新が0件になることを示した図](scene:tx-optimistic)

重複してはいけない値は、データベースの設定で断ります。

![存在の確認と追加を2つの処理が同時に行うと、まだない行はロックできないためクーポンが2枚になり、一意制約があると2件目が拒否されることを示した図](scene:tx-uniqueness)

| 方法 | 向く場面 | 注意すること |
| --- | --- | --- |
| 1つの `UPDATE` | 増減、状態の変更 | 更新した件数を確認する |
| 悲観的ロック | 読んだ値で複雑な判断をする | ロックする時間を短くする |
| 楽観的ロック | 編集画面 | 競合したときの表示を用意する |
| 一意制約 | 重複の防止 | 重複のエラーを、正常な結果として扱う |

> | 避ける | すること |
> | --- | --- |
> | 状態を読んで確かめてから、更新する | 条件を付けた1つの `UPDATE` にする。`SET status = 'shipped' WHERE id = 1 AND status = 'paid'` なら、出荷に進むのは1回だけ |
> | 重複を、アプリのコードだけで確かめる（フレームワークの一意性の検証も、検索してから追加する） | データベースに、一意制約を付ける |

## デッドロック

![処理Aと処理Bが口座を逆の順にロックして互いに待ち、データベースが片方を失敗させる図](scene:tx-deadlock)

PostgreSQLは、ロックを1秒待つとデッドロックかどうかを調べ、[片方を失敗させます](https://www.postgresql.org/docs/16/explicit-locking.html#LOCKING-DEADLOCKS)。

### デッドロックを防ぐ

![どちらの処理も口座1から順にロックすると、処理Bは最初の行で待つだけで、処理Aの確定後に進めることを示した図](scene:tx-deadlock-prevention)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 互いに相手のロックを待つ | 行をロックする順序が、処理ごとに違う | すべての処理で、IDの小さい順にロックする |
> | ロックがぶつかりやすい | 1つのトランザクションが長く、多くの行を持ち続ける | 関係する更新だけにまとめ、すぐに確定する |
> | 関係のない行まで待たされる | MySQLの初期設定では、使えるインデックス（検索用に値を並べたデータ）がないと[読んだ行をすべてロックする](https://dev.mysql.com/doc/refman/8.4/en/innodb-locks-set.html) | `WHERE` の列に、[インデックス](topic:database-index)を作る |
> | それでも、まれに `deadlock detected` が出る | 順序を、[前もってそろえられない処理もある](https://www.postgresql.org/docs/16/explicit-locking.html#LOCKING-DEADLOCKS) | 回数の上限を決めて、トランザクション全体をやり直す |
>
> 複数の行は、更新の前に、番号の順でまとめてロックします。
>
> ```sql
> BEGIN;
> SELECT id FROM accounts
> WHERE id IN (1, 2)
> ORDER BY id
> FOR UPDATE;
> -- ここで、口座1と口座2を更新する
> COMMIT;
> ```

## トランザクションを短く保つ

![トランザクションの中で決済APIを呼ぶと処理Bが応答まで待ち、先に確定してから呼ぶとすぐに更新できることを比べた図](scene:tx-long)

PostgreSQLの `ALTER TABLE`（テーブルの定義の変更）の多くも、そのテーブルの[読み書きをすべて止めるロック](https://www.postgresql.org/docs/16/sql-altertable.html)を取ります。

読むだけの長い集計も、更新で不要になった古い行の片付けを止めます。影響と対策は、[OLTPとOLAP](topic:oltp-olap)で扱います。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ほかの処理が、ロックを待ち続ける | トランザクションの中で、外部のAPIを呼んでいる | 「受付済み」で先に確定し、APIは外で呼ぶ |
> | 「受付済み」のまま残る | APIの結果を保存する前に、アプリが止まった | 残った行を定期的に調べ、決済サービスに結果を問い合わせる |
> | `ALTER TABLE` で、サービス全体が止まる | 長いトランザクションの終了を待つ間、後から来た `SELECT` も待たされる | `SET lock_timeout = '3s'` のように、待つ時間の上限を決める |
> | `idle in transaction` の接続が残る | `BEGIN` の後、確定も取り消しもしていない | 例外が起きても、必ず `ROLLBACK` する |
>
> 待たせている処理は、PostgreSQLの接続の一覧 `pg_stat_activity` から、次のSQLで探します。`blocked_by` が、待たせている側の `pid`（接続ごとの番号）です。
>
> ```sql
> SELECT pid, state, now() - xact_start AS age,
>        pg_blocking_pids(pid) AS blocked_by,
>        left(query, 60) AS query
> FROM pg_stat_activity
> WHERE xact_start IS NOT NULL
> ORDER BY xact_start;
> ```
