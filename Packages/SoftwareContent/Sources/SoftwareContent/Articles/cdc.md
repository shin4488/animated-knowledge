# CDC（変更データの取り込み）

本番のデータベースに書かれた変更の記録を読み、分析用のデータベースや検索エンジン、キャッシュへ順に反映する仕組みです。変更の見落とし、最初の全件の写しから続きの変更へのつなぎ方、同じ変更が2回届く場合の扱い、処理が止まったときのディスクの空き不足、列の変更、写し方の選び方までを扱います。

## 何を解決するのか

![1日1回2:00に全部の行を写すと、10:00に返品した注文が翌日の2:00まで支払い済みのまま売上に入り、1時間ごとに写すと、変わったのが1,000行だけでも100万行の81MBを毎回送り、CDCなら、変わった1,000行の0.25MBを送るだけで済むことを比べた図](scene:cdc-benefit)

CDCは、Change Data Captureの略です。本番のデータベースと分析用のデータベースを分ける理由は、[OLTPとOLAP](topic:oltp-olap)（日々の処理と、集計の処理）で扱います。

図の量は、PostgreSQL 16で、100万行の注文と、そのうち1,000行の更新を、文字列として読み出したときの大きさです。反映の遅れは構成によって違い、AWS DMS（データベースの移行と複製のサービス）の公式文書には、[数分以上になることもある](https://docs.aws.amazon.com/dms/latest/userguide/CHAP_Task.CDC.html)と書かれています。

## 変更の記録を読む

![アプリによる追加・変更・削除が、本番のデータベースのテーブルのファイルより先にWAL（変更の記録）へ書かれ、消した行はテーブルには残らないが、削除したことはWALに残り、CDCの処理がWALを上から順に読んで、分析用のデータベースにも同じ変更を行うと、2つのデータベースが同じ内容になり、どこまで読んだかは本番のデータベースがレプリケーションスロットで覚えることを示した図](scene:cdc-log)

WALに実際に書かれるのは、ディスク上のページ（読み書きの単位）の変更です。PostgreSQLは、それを図のような行の変更に直して渡します（[ロジカルデコーディング](https://www.postgresql.org/docs/16/logicaldecoding-explanation.html#LOGICALDECODING-EXPLANATION-LOG-DEC)）。取り消した変更は届かず、確定した変更が、[確定した順](https://www.postgresql.org/docs/16/logicaldecoding-output-plugin.html)に、[トランザクション](topic:transaction)（更新をまとめて確定する単位）ごとに届きます。

| | PostgreSQL | MySQL |
| --- | --- | --- |
| 読む記録 | WAL | binlog（バイナリログ） |
| 必要な設定 | [`wal_level = logical`](https://www.postgresql.org/docs/16/runtime-config-wal.html#GUC-WAL-LEVEL)。初期値ではなく、変えるには再起動が要る | 行の値を記録する形式の [`ROW`](https://dev.mysql.com/doc/refman/8.4/en/replication-options-binary-log.html#sysvar_binlog_format)。8.4では初期値 |
| 読まれないとき | 初期設定では、読まれるまで残る | [30日（初期値）](https://dev.mysql.com/doc/refman/8.4/en/replication-options-binary-log.html#sysvar_binlog_expire_logs_seconds)を過ぎると、読まれていなくても消える |

記録を読んで反映する製品には、[Debezium](https://debezium.io/documentation/reference/stable/features.html)、AWS DMS、Google Cloudの[Datastream](https://docs.cloud.google.com/datastream/docs/overview)などがあります。PostgreSQLどうしなら、標準の[論理レプリケーション](https://www.postgresql.org/docs/16/logical-replication.html)で写せます。

> 手元のPostgreSQLで、届く変更を確かめられます。`test_decoding` は、変更を文字で出す付属の機能です。名前に `peek` が付く関数を使うと、読んだ位置を進めずに、変更を見られます。
>
> ```sql
> -- スロットを作る
> -- （wal_level = logical が必要）
> SELECT pg_create_logical_replication_slot(
>   'cdc_test', 'test_decoding');
>
> UPDATE orders SET status = 'returned'
> WHERE id = 1001;
> DELETE FROM orders WHERE id = 1001;
>
> SELECT data
> FROM pg_logical_slot_peek_changes(
>   'cdc_test', NULL, NULL);
> -- … UPDATE: id[bigint]:1001 …
> -- … DELETE: id[bigint]:1001
> -- 初期設定では、削除で届くのは
> -- 主キー（行を1つに決める列）だけ
>
> -- 残すとWALがたまるので、消す
> SELECT pg_drop_replication_slot(
>   'cdc_test');
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | CDCの対象にすると、アプリの `UPDATE` や `DELETE` がエラーになる | 主キーのないテーブルを、PostgreSQLの[パブリケーション](https://www.postgresql.org/docs/16/logical-replication-publication.html)（写すテーブルの指定）に入れた | 先に主キーを付ける |
> | 分析に要らない個人情報まで写る | テーブルの全部の列を対象にした | PostgreSQL 15以降では、[写す列を選べる](https://www.postgresql.org/docs/16/logical-replication-col-lists.html) |

## 更新日時で写すと、削除などの変更を見落とす

![前回の写しで最も新しかった更新日時（10:00）より後の行だけを、11:00に写すと、10:20に返品した注文は写るが、10:30に消した注文は見つからずに分析用のデータベースに残り、10:40に発送して10:50に返品した注文は、発送の記録が残らないことを示した図](scene:cdc-poll-delete)

![処理Aが更新日時10:59:50で注文1001を変更し、それが確定する前の11:00に、写す処理が更新日時10:59:55の注文1002だけを写すと、12:00には10:59:55より後の行を探すため、後から確定した1001が見つからないことを順に示した図](scene:cdc-poll-late)

PostgreSQLの `now()` は、確定した時刻ではなく、[トランザクションを始めた時刻](https://www.postgresql.org/docs/16/functions-datetime.html#FUNCTIONS-DATETIME-CURRENT)を返します。WALを読むCDCでは、削除も、途中の状態も、遅れて確定した変更も届きます。

> 更新日時で写すときは、次のように補います。
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 消した行が、分析用のデータベースに残る | 消した行は、検索に出ない | 行を消さず、`deleted_at` に時刻を入れる。または、定期的に全件を写し直す |
> | 一部の変更だけが、写らない | 写す処理が読んだ後に、変更が確定した | 前回の範囲と重ねて読む。重ねる時間は、最も長いトランザクションより長くする |
> | SQLで直接直した行が、写らない | `updated_at` を変えていない | データベースのトリガー（変更のたびに動く処理）で変える |
>
> ```sql
> -- PostgreSQL
> -- $1：前回の最も新しい更新日時
> SELECT * FROM orders
> WHERE updated_at > $1::timestamptz
>   - interval '10 minutes';
> -- 主キーが同じ行は、上書きする
> ```

## 最初の全件の写しから、続きの変更へつなぐ

![先に全件を写してから読み始める位置を決めると、間に追加した注文1003が写しにも続きにも入らず、先に位置を決めてその時点の全件を写すと1003も入り、写している間に返品になった注文1001も、WALに残した続きから反映され、本番と同じ内容になることを比べた図](scene:cdc-snapshot)

PostgreSQLでは、レプリケーション（変更をほかのデータベースへ写すこと）用の接続でスロットを作ると、[その時点のデータだけが見える状態](https://www.postgresql.org/docs/16/logicaldecoding-explanation.html#LOGICALDECODING-EXPLANATION-EXPORTED-SNAPSHOTS)（スナップショット）を、全件の写しに使えます。Debeziumも、初期設定では、[位置を読んでから全件を写し、その位置から続けます](https://debezium.io/documentation/reference/stable/connectors/postgresql.html#postgresql-snapshots)。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 後から対象に足したテーブルに、それまでの行がない | 足した後の変更だけが届いている | そのテーブルの全件も写す |

## 同じ変更が2回届く

![CDCの処理が、位置1と位置2の変更を反映した後、読み終えた位置を保存する前に止まると、位置1の変更がもう一度届き、金額を足す方法では売上が2件分になるが、主キーが同じ行を新しい変更で上書きする方法では、保存してある位置2より前の変更を無視できることを示した図](scene:cdc-duplicate)

本番のデータベースが異常終了したときも、同じ変更がもう一度届くことがあります。PostgreSQLがスロットの位置をディスクに保存するのは、チェックポイント（変更をまとめてディスクに書く、定期的な処理）のときだけで、再起動すると[前の位置に戻ることがある](https://www.postgresql.org/docs/16/logicaldecoding-explanation.html#LOGICALDECODING-REPLICATION-SLOTS)ためです。何度行っても結果が同じになる性質（冪等）は、[メッセージキュー](topic:message-queue)の「同じメッセージが2回届く」でも扱います。

図の「位置1」は、実際には `0/2254680` のような値で、LSNと呼びます。

> ```sql
> -- 写す先（PostgreSQLの例）
> -- $4は、削除ならtrue。$5は、LSN
> -- 削除では、$2と$3は空（NULL）
> INSERT INTO orders_copy AS t
>   (id, amount, status,
>    is_deleted, lsn)
> VALUES ($1, $2, $3, $4, $5)
> -- 同じ番号の行があれば、上書き
> ON CONFLICT (id) DO UPDATE
> -- excluded：届いた変更の値
> SET amount = excluded.amount,
>     status = excluded.status,
>     is_deleted = excluded.is_deleted,
>     lsn = excluded.lsn
> -- 新しい変更のときだけ上書き
> WHERE t.lsn < excluded.lsn;
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 消した注文が、復活する | 写す先の行を消した後に、古い変更が届いた。行がないので、位置を比べられない | 行を消さずに `is_deleted` を付け、集計では除く |
> | 本番のサーバーを作り直した後、変更が反映されない | 新しいサーバーのLSNが、保存してある値より小さい | 全件を写し直す |

## CDCの処理が止まると、WALがたまる

![CDCの処理が読んでいる間は、スロットが残すWALは0MBだが、処理が止まると、読まれていないWALをスロットが残し続けるため、300万行の追加で465MBまで増え、ディスクの空きがなくなると本番のデータベースも止まり、上限を1GBに決めると、超えたときにWALが消えて本番は動き続け、CDCは全件の写しからやり直すことを示した図](scene:cdc-slot)

図の量は、下のSQLの `behind` を、PostgreSQL 16で測った値です。「＋」の付いた行数は、処理を止めてから追加した分です。初期設定では、[スロットが残す量に上限がありません](https://www.postgresql.org/docs/16/runtime-config-replication.html#GUC-MAX-SLOT-WAL-KEEP-SIZE)。WALを置くディスクがいっぱいになると、[データベースが停止することがあります](https://www.postgresql.org/docs/16/disk-full.html#DISK-FULL)。

> ```sql
> -- スロットが残しているWALの量
> -- restart_lsn：必要な最も古い位置
> SELECT slot_name, wal_status,
>   pg_size_pretty(pg_wal_lsn_diff(
>     pg_current_wal_lsn(),
>     restart_lsn)) AS behind
> FROM pg_replication_slots;
>
> -- 上限。空き容量に余裕を残す
> ALTER SYSTEM SET
>   max_slot_wal_keep_size = '50GB';
> -- 設定を読み直す。再起動は不要
> SELECT pg_reload_conf();
> ```
>
> `behind` が増え続けるなら、処理が止まっているか、書き込みに追い付いていません。[`wal_status`](https://www.postgresql.org/docs/16/view-pg-replication-slots.html) が `lost` なら、上限を超えています。このとき、`behind` は空になります。
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | CDCをやめたのに、ディスクの空きが減り続ける | スロットは、読む処理がなくなっても残る | `pg_drop_replication_slot` で、スロットも消す |
> | 対象のテーブルに変更がないのに、WALがたまる | WALは、同じサーバーのすべてのデータベースで共通。対象に変更がないと、読んだ位置が進まないことがある | 定期的に小さな変更を書く、[ハートビート](https://debezium.io/documentation/reference/stable/connectors/postgresql.html#postgresql-wal-disk-space)の設定を使う |

## 写す先に列がないと、反映が止まる

![本番だけに列couponを足すと、写す先に列がないため注文1002の追加がエラーになって後の変更も待たされ、写す先にも足すと続きから進み、写す先、本番の順に足せば初めから止まらず、消すときは逆の順にすることを示した図](scene:cdc-schema)

図は、PostgreSQLの論理レプリケーションの動作です。列の定義の変更は[届かない](https://www.postgresql.org/docs/16/logical-replication-restrictions.html)ため、両方のデータベースで行います。AWS DMSのように、[列の変更を写す先へ反映する設定](https://docs.aws.amazon.com/dms/latest/userguide/CHAP_Tasks.CustomizingTasks.TaskSettings.DDLHandling.html)を持つ製品もあります。列の名前は同じで値の意味だけが変わったときは、反映が止まらないまま、集計の数字が変わります。気付く方法は、[データ品質](topic:data-quality)で扱います。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 本番のデプロイの後に、分析用のデータベースの更新が止まる | マイグレーション（テーブルの定義の変更）で、列を足したか、列名を変えた | マイグレーションの確認項目に、CDCの対象かどうかを入れる |
> | 写す先へ先に列を足すと、行の追加が失敗する | 足した列が、空の値（NULL）を許していない。本番からは、まだその列の値が届かない | NULLを許すか、初期値を付ける |

## 写し方を選ぶ

![「1日前の値でよく、全部の行を写しきれる量か」と「行を消さず、途中の状態も要らないか」という質問に順に答え、500行の商品の分類は全件の写し、追加だけで毎日100万行増える閲覧の記録は更新日時、返品を数分で知りたくて削除もある注文はCDCを選ぶことを示した図](scene:cdc-choose)

| | 全件の写し | 更新日時で写す | CDC |
| --- | --- | --- | --- |
| 削除 | 反映される | 見落とす | 反映される |
| 途中の状態 | 残らない | 残らない | 届く |
| 本番に要るもの | なし | 更新日時の列と[インデックス](topic:database-index)（検索用に値を並べたデータ） | 変更を記録する設定と、たまる量の監視 |
| 止まったとき | もう一度写す | 前回の続きから写す | 続きから写す。読む前に記録が消えると、全件を写し直す |

別のチームのサービスに「返品を受け付けた」のような出来事を伝えるときは、[メッセージキュー](topic:message-queue)の「データベースと食い違わせない」と同じく、伝える内容を専用の行に書き、CDCでその行を読みます。注文のテーブルの変更をそのまま送ると、列名を変えたときに、相手の処理も直すことになります。Debeziumには、[専用の行を送る機能](https://debezium.io/documentation/reference/stable/transformations/outbox-event-router.html)があります。

> CDCを始めるときは、次の順に決めます。
>
> 1. 何分前の値までなら困らないかを、使う人に確かめます。1日前の値でよく、全部の行を写しきれるなら、全件の写しから始めます。
> 2. 写すテーブルと列を選び、主キーがあることを確かめます。
> 3. 写す先では、主キーが同じ行の位置を比べて新しい変更だけを反映し、消した行には削除の印を付けて残します。
> 4. スロットが残すWALの量に、通知と上限を付けます。
> 5. 使い始める前に処理を一度止め、通知が届くことと、再開すれば追い付くことを確かめます。
> 6. 本番と写す先で、件数と合計を定期的に比べます。ずれたら、そのテーブルを写し直します。比べる値と範囲の決め方は、[データ品質](topic:data-quality)で扱います。
