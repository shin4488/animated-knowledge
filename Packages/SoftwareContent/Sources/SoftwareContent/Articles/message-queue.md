# メッセージキュー

処理の依頼をためておき、別のプログラムが順に実行する仕組みです。何を解決するのか、完了の伝え方、二重の処理、順序、失敗し続けるメッセージ、処理の遅れ、データベースとの食い違いを防ぐ方法までを扱います。

## 何を解決するのか

![注文の後にメールと請求書を作ると応答まで1.2秒かかり、依頼をキューに入れてワーカーが後で実行すると0.12秒で応答できることを、時間の長さで比べた図](scene:mq-benefit)

キューは、急に増えた依頼も受け止めます。

![1分に100件を処理できるところへ10分間だけ300件が届くと、2,000件までたまり、その後40分かけて減ることを示した図](scene:mq-burst)

| 向く処理 | 向かない処理 |
| --- | --- |
| メール、画像の変換、外部への通知 | ログイン、在庫の確保など、結果をその場で返すもの |

同じプログラムの中で、すぐに終わる処理を足すだけなら、[デザインパターン](topic:design-patterns)のObserver（知らせる先を登録しておく形）で足ります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 処理が終わったかどうか、利用者に分からない | 応答した時点では、処理が終わっていない | 「処理中・完了・失敗」を保存し、画面に表示する |

## 受け取りから完了まで

![アプリ（プロデューサー）は依頼（メッセージ）を入れると先に応答し、キューは渡した依頼を残したままほかのワーカー（コンシューマー）には渡さず、完了が届いて初めて消すことを示した図](scene:mq-flow)

### 完了を伝える時点

![処理の前に完了を伝えるとメッセージが失われ、処理の後に伝えると別のワーカーに渡るが、2回処理されることがあり、この動作を「少なくとも1回」と呼ぶことを示した図](scene:mq-ack)

「少なくとも1回」は、[SQSの標準キュー](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/standard-queues-at-least-once-delivery.html)と[Kafka](https://kafka.apache.org/44/design/design/#message-delivery-semantics)の、基本の動作です。

| 製品 | 完了の伝え方 | 完了を伝えないと |
| --- | --- | --- |
| Amazon SQS | メッセージを削除する | [30秒（初期値）](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-visibility-timeout.html)で、また受け取れる |
| RabbitMQ | ack（完了の通知）を返す | [接続が切れる](https://www.rabbitmq.com/docs/confirms#automatic-requeueing)と、キューに戻る |
| Apache Kafka | [どこまで読んだか](https://kafka.apache.org/44/design/design/#consumer-position)を保存する | 次のワーカーが、保存した位置から読み直す |

Kafkaのメッセージは、読んでも消えず、決めた期間は残ります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 処理されないまま、メッセージが消える | RabbitMQの[自動ack](https://www.rabbitmq.com/docs/confirms#acknowledgement-modes)のように、渡した時点で完了にしている | 処理が終わった後に、コードで完了を伝える |
> | 古い内容で、処理してしまう | メッセージに入れた内容が、待つ間に変わった | IDだけを入れ、処理するときにデータベースから読み直す |
> | デプロイの後に、失敗が増える | 古い形のメッセージが、キューに残っている | 新しいコードでも、古い形を読めるようにしておく |

## 同じメッセージが2回届く

![隠す時間（可視性タイムアウト）の30秒より処理が長いと別のワーカーにも渡って2回実行され、処理しながら延長するとふつうは1回で済み、途中で止まったときは別のワーカーが代わることを比べた図](scene:mq-visibility)

延長しても、完了を伝える直前に止まったときなどは、2回届きます。

![2回届くたびにポイントを足すと200になり、依頼のIDを同じトランザクションで記録すると2回目を飛ばして100のままになり、この性質を冪等と呼ぶことを示した図](scene:mq-idempotent)

`ON CONFLICT DO NOTHING` は重複したら追加しない指定、`COMMIT` は確定、`ROLLBACK` は取り消しです。

```sql
BEGIN;
INSERT INTO processed_messages (message_id)
VALUES ('order-1001-points')
ON CONFLICT DO NOTHING;
-- 追加が0件なら処理済み。ROLLBACKして、完了だけを伝える
UPDATE points SET balance = balance + 100
WHERE user_id = 8;
COMMIT;
```

Kafkaには、結果を1回分にする機能もありますが、[Kafkaから読んでKafkaに書く処理](https://kafka.apache.org/44/design/design/#message-delivery-semantics)が対象です。データベースの更新は対象外なので、IDを記録します。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 処理済みと記録されたのに、実行されていない | IDの記録だけを、先に確定した | 記録と更新を、同じ[トランザクション](topic:transaction)で確定する |
> | IDを記録しても、二重になる | 送り直すたびに、新しいIDを付けている | 「注文1001のポイント」のように、内容から決まるIDを使う |
> | 外部の決済が、二重になる | 相手の処理は、こちらのトランザクションでは取り消せない | 同じキー（`Idempotency-Key`）を付けて呼ぶ。[HTTP](topic:http)の記事で扱う |

## 順序が変わる

![2つのワーカーが注文1の依頼を同時に処理すると古い状態で上書きされ、注文ごとに列を分けると順序が保たれることを比べた図](scene:mq-order)

| 製品 | 順序が保たれる範囲 |
| --- | --- |
| SQS（標準） | [保証されない](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/standard-queues.html) |
| SQS（FIFO：順序を保つ種類） | 同じ[メッセージグループID](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/FIFO-queues-understanding-logic.html)（送る側が付ける名前）の中 |
| RabbitMQ | キューの中。ただし、[複数で受け取るときの再配信](https://www.rabbitmq.com/docs/queues)で変わる |
| Kafka | [同じパーティション](https://kafka.apache.org/44/getting-started/introduction/#main-concepts-and-terminology)（メッセージを分けて保存する列）の中。同じキーを付けたものは、同じパーティションに入る |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 発送済みの注文が、支払い済みに戻る | 古い依頼が、後から終わった | 注文IDをグループやキーにする。または、番号が新しいときだけ更新する（`WHERE version < 2`） |
> | パーティションを増やすと、順序が変わる | [キーの入る先が変わる](https://kafka.apache.org/44/operations/basic-kafka-operations/#modifying-topics)（Kafka） | 順序が要るなら、最初に余裕のある数を決める |
> | 並行して処理できず、遅い | すべてのメッセージを、同じグループに入れた | 順序が要る単位（注文、利用者）で分ける |

## 失敗し続けるメッセージ

![形式の誤ったメッセージをすぐに戻すと後ろが待ち続け、間隔を延ばして再試行し、決めた回数を超えたら別のキュー（デッドレターキュー、DLQ）に移すと後ろが進むことを示した図](scene:mq-poison)

| 製品 | 決めた回数を超えたとき |
| --- | --- |
| SQS | 受け取る回数の上限 [`maxReceiveCount`](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-dead-letter-queues.html) を超えると、設定したDLQへ移る |
| RabbitMQ | クォーラムキュー（複数台に複製するキュー）では[20回（初期値）](https://www.rabbitmq.com/docs/quorum-queues#poison-message-handling)を超えると、移す先がなければ消える |
| Kafka | 読む位置を進めるまで、同じパーティションの後ろは進まない。アプリが別のトピック（メッセージの入れ先）に書いてから、位置を進める |

この記事のKafkaの動作は、コンシューマーグループ（分担して読むワーカーの集まり）のものです。1件ずつ完了を伝える[シェアグループ](https://kafka.apache.org/44/design/design/#the-share-consumer)もあります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 接続先の復旧が、さらに遅れる | 失敗した依頼を、すぐに何度も送っている | 間隔を延ばし、ランダムな時間を足す |
> | DLQにたまっても、だれも気付かない | 監視していない | 1件でも入ったら通知する。直した後に元のキューへ戻す手順も用意する |
> | DLQのメッセージが、調べる前に消える | SQSの標準キューは、最初に入れた時刻から保存期間を数える | DLQの保存期間を、[元のキューより長くする](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-dead-letter-queues.html#understanding-message-retention-periods) |

## 処理の遅れに気付く

![1分に100件届いて80件しか処理できないと1時間で1,200件たまり、処理できる量を2倍にすると20分で追い付くことを示した図](scene:mq-backlog)

| 見る値 | 分かること |
| --- | --- |
| 最も古いメッセージの待ち時間 | 利用者が、どれだけ待たされているか。SQSは [`ApproximateAgeOfOldestMessage`](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-available-cloudwatch-metrics.html) |
| 待っている件数の変化 | 追い付いているか。Kafkaは [`LAG`](https://kafka.apache.org/44/operations/basic-kafka-operations/#checking-consumer-position)（未読の件数） |
| DLQの件数 | 直らない失敗が起きているか |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ワーカーを増やしても、速くならない | Kafkaでは、[1つのパーティションを読むのは、コンシューマーグループの中でワーカー1つだけ](https://kafka.apache.org/44/design/design/#consumer-position) | 必要な並行数を見積もり、パーティションの数を決める |
> | ワーカーを増やすと、データベースが遅くなる | 同時に実行するSQLと、接続の数が増えた | データベースや外部のAPIが耐えられる数を、上限にする |
> | 処理される前に、メッセージが消える | 保存期間を過ぎた。SQSの初期値は[4日](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/APIReference/API_SetQueueAttributes.html) | 待ち時間が長くなったら、早めに通知する |

## データベースと食い違わせない

![注文を確定した直後に止まるとメールの依頼が入らず、先に依頼を入れてから確定に失敗すると存在しない注文のメールが送られることを示した図](scene:mq-dual-write)

そこで、依頼も注文と一緒にデータベースへ保存します（[トランザクショナルアウトボックス](https://docs.aws.amazon.com/prescriptive-guidance/latest/cloud-design-patterns/transactional-outbox.html)）。

![注文と送信予定の行を一緒に確定し、送信処理が読んでキューに入れ、記録の前に止まると同じ依頼が2件になるため、受け取る側を冪等にすることを示した図](scene:mq-outbox)

この送信処理の代わりに、データベースの変更の記録を読んで送る方法は、[CDC](topic:cdc)で扱います。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ワーカーが、注文を見つけられない | トランザクションの途中で依頼を入れ、確定より先にワーカーが読んだ | 確定した後に入れるか、「送信予定」の行を使う |
> | 「送信予定」の行が、たまり続ける | 送信処理が止まっている、送信済みの行を消していない | 最も古い未送信の行を監視し、送信済みの行は定期的に消す |

### データベースだけで始める

件数が少ないうちは、データベースのテーブルをキューにすれば、注文と依頼を一緒に確定できます。

![FOR UPDATEだけでは、2つのワーカーが同じ行を取ろうとすると片方が待ち、SKIP LOCKEDを付けると別々の行を取り、止まったワーカーの行は5分後に取り直せることを示した図](scene:mq-skip-locked)

PostgreSQLの [`FOR UPDATE SKIP LOCKED`](https://www.postgresql.org/docs/16/sql-select.html#SQL-FOR-UPDATE-SHARE) で、依頼を1件取るSQLです。処理が終わったら、`status` を `done` に変えます。

```sql
UPDATE jobs
SET attempts = attempts + 1,
    run_at = now() + interval '5 minutes'
WHERE id = (
  SELECT id FROM jobs
  WHERE status = 'waiting' AND run_at <= now()
  ORDER BY run_at, id
  LIMIT 1
  FOR UPDATE SKIP LOCKED
)
RETURNING id, type, attempts;
```

> キューを使う処理を足すときは、次の順に決めます。
>
> 1. 後回しにしてよい処理かを確かめ、処理の状態を利用者に見せる方法を決めます。
> 2. 内容から決まるIDを付け、2回届いても結果が変わらないようにします。
> 3. 順序が要る単位を決めます。要らなければ、並行して処理します。
> 4. 再試行の回数と間隔、DLQへ移した後に調べる人を決めます。
> 5. 最も古いメッセージの待ち時間と、DLQの件数を監視します。
> 6. 処理の途中でワーカーを止め、失われず、二重にもならないことを確かめます。
