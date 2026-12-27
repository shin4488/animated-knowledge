# UUID

どこで作っても、ほかと重ならないIDにするための形式です。中身と種類、重なる確率、主キーにしたときの速さ、保存する型、URLに出すときの注意、連番との使い分けまでを扱います。

## 離れた場所で作っても重ならない

![2つの店のデータベースが連番を付けると、本社にまとめるときにid=1とid=2が重なって番号を付け直すことになり、UUIDなら店ごとに作っても重ならず、そのまままとめられることを比べた図](scene:uuid-merge)

## 保存する前にIDが決まる

![連番はデータベースが決めるため、注文のIDを受け取ってから明細を送り、UUIDは送る前にアプリが作れるため1回で両方を保存でき、応答が届かなくても同じIDで送り直せば2件目を追加しないことを、順に示した図](scene:uuid-client)

注文と明細は、1つの[トランザクション](topic:transaction)（更新をまとめて確定する単位）で保存します。同じ依頼を何度送っても、結果が1回と同じになる性質（冪等）は、[HTTP](topic:http)の「メソッドと再送」と、[メッセージキュー](topic:message-queue)の「同じメッセージが2回届く」で扱います。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 送り直しで、注文が2件になる | 送り直すたびに、新しいUUIDを作っている | 最初に作ったIDを残しておき、同じIDで送る |
> | 他人の注文を、書き換えられる | 利用者の端末でIDを作る形にし、届いたIDの行を、そのまま更新した | 端末が送ったIDの行がすでにあれば、更新しない。持ち主が本人なら保存済みと答え、違えばエラーを返す |
>
> ```sql
> -- PostgreSQL
> BEGIN;
> -- 同じIDの注文があれば、追加しない
> INSERT INTO orders (id, user_id)
> VALUES ($1, $2)
> ON CONFLICT (id) DO NOTHING;
> -- 追加が0件なら、同じIDの行がある
> -- 明細は追加せず、ROLLBACKする
> INSERT INTO order_items (order_id, item_id)
> VALUES ($1, $3);
> COMMIT;
> ```

## 128ビットの中身

![UUIDの文字列は16進数32文字で128ビットを表し、3つ目のまとまりの先頭が作り方のバージョン、4つ目の先頭が規格の種類を示し、バージョン4では残りの122ビットがすべて乱数であることを、文字の色で示した図](scene:uuid-structure)

文字列の書き方と128ビットの並べ方は、[RFC 9562](https://www.rfc-editor.org/rfc/rfc9562.html#section-4)で決まっています。図の「規格の種類」は、この文書ではバリアント（variant）と呼びます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 同じUUIDなのに、一致しない | 文字列のまま比べ、片方が大文字だった。[どちらで書いてもよい](https://www.rfc-editor.org/rfc/rfc9562.html#section-4-7)決まりになっている | データベースのuuid型で比べるか、小文字にそろえてから比べる |

## 重なる確率

![どれか1組でも同じ値なら重なり、2つの値の組は4個で6組、1万個で約5千万組と急に増えるが、v4は約270京個作るまで重なる確率が50%にならず、先頭の8文字だけにすると約7万7千個で50%になることを比べた図](scene:uuid-collision)

個数は、値が偏りなく作られるとした計算です。乱数の作り方を誤ると、もっと早く重なります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 短くしたIDが重なる | 先頭の8文字だけを保存している | 全体を保存し、画面に出すときだけ短くする |
> | 作ったIDを、他人に予測される | `Math.random()` は[予測できる乱数](https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Global_Objects/Math/random)で、それを使って自作した | `crypto.randomUUID()`（v4を作る）など、標準の関数で作る |
> | 手元では動くのに、別の端末で `crypto.randomUUID()` が使えない | ブラウザでは、[HTTPSかlocalhostのページだけ](https://developer.mozilla.org/en-US/docs/Web/API/Crypto/randomUUID)で使える | 確認用の環境も、HTTPSで開く |
> | 複数のサーバーが、同じIDを使う | 起動のときに1つ作り、その状態ごと複製した。AWS Lambdaの[SnapStart](https://docs.aws.amazon.com/lambda/latest/dg/snapstart-uniqueness.html)（起動済みの状態を複製する機能）で起きる | IDは、リクエストを受け取るたびに作る |

## 種類の違いと、作った順に並ぶv7

![バージョン7は先頭の48ビットがミリ秒単位の時刻なので、1ミリ秒後に作った値のほうが大きく、値の順に並べると作った順になるが、同じミリ秒に作った値や時計のずれたサーバーの値は、順序が入れ替わることがあることを示した図](scene:uuid-v7)

| 種類 | 作り方 | 使う場面 |
| --- | --- | --- |
| v4 | 乱数 | 作った時刻を知られたくないID |
| v7 | 時刻と乱数 | 主キー（行を1つに決める列）、作った順に並べたいID |
| v5 | 用途ごとに決めたUUID（名前空間）と、文字列から計算 | 外部の商品コードなど、同じ文字列から、いつも同じIDを作りたいとき |
| v1 | 時刻と、MACアドレス（通信機器の番号）か乱数 | 古い仕組みに合わせるとき。[新しく作るならv7](https://www.rfc-editor.org/rfc/rfc9562.html#section-5.7-4)を使う |

v4は、JavaScriptの `crypto.randomUUID()`、PostgreSQLの `gen_random_uuid()`、Pythonの `uuid.uuid4()` で作れます。

v7を標準の機能で作れるのは、次のバージョンからです。それより前や、ブラウザ、MySQLでは、npmの `uuid` などのライブラリを使い、アプリで作ります。

| 環境 | 作り方 |
| --- | --- |
| [PostgreSQL 18](https://www.postgresql.org/docs/18/functions-uuid.html) | `uuidv7()` |
| [Python 3.14](https://docs.python.org/3/library/uuid.html#uuid.uuid7) | `uuid.uuid7()` |
| Node.js [24.16](https://nodejs.org/docs/latest-v24.x/api/crypto.html#cryptorandomuuidv7options)、[26.1](https://nodejs.org/api/crypto.html#cryptorandomuuidv7options) | `crypto.randomUUIDv7()` |
| [Java 26](https://docs.oracle.com/en/java/javase/27/docs/api/java.base/java/util/UUID.html) | `UUID.ofEpochMillis(now)` |
| [Go 1.27](https://go.dev/doc/go1.27) | `uuid.NewV7()` |

Javaの `now` には、今の時刻の `System.currentTimeMillis()` を渡します。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 続けて作ったv7が、作った順に並ばない | 同じミリ秒の中の順序は、作る側で違う。Pythonは1つのプロセスの中なら順に増えるが、[Node.jsは保証しない](https://nodejs.org/api/crypto.html#cryptorandomuuidv7options) | 順序が大事な処理では、データベースで付けた連番の列で並べる |
> | 短く表示したv7が、どれも同じに見える | 先頭の8文字は時刻で、約65秒の間は同じ値になる | 画面で短く表示するときは、末尾の8文字を使う |

## 主キーにしたときの速さ

主キーには、インデックス（検索用に値を並べたデータ）が自動で作られます。仕組みは、[データベースのインデックス](topic:database-index)で扱います。

![主キーのインデックスは値の順に並ぶため、v4の行を4つ足すと4つのリーフ（値を順に入れておくページ）を書き換え、v7の行は4つとも右端のリーフに入り、200万行に10万行を足したときに書き換えたページは、PostgreSQL 16でv4が10,239、v7が388だったことを比べた図](scene:uuid-insert)

PostgreSQL 16で、約200万行のテーブルに、先に作っておいた10万個のIDを1つのSQLで追加したときの、時間の中央値と、障害に備えて書く記録（WAL）の量です。

| 主キー | 時間 | WAL |
| --- | --- | --- |
| v4 | 0.41秒 | 70MB |
| v7 | 0.15秒 | 14MB |
| 連番 | 0.15秒 | 13MB |

WALには、チェックポイント（変更をまとめてディスクに書く、定期的な処理）の後に初めて書き換えたページを、[丸ごと書きます](https://www.postgresql.org/docs/16/runtime-config-wal.html#GUC-FULL-PAGE-WRITES)。測ったのはその直後なので、書き換えるページの多いv4で、量が大きく増えています。続けて次の10万行を足すと、v4が16MB、v7が14MBでした。

> | 避ける | すること |
> | --- | --- |
> | 稼働中のテーブルのv4を、すべて作り直す | まず、本番に近い件数のテーブルを手元に作り、v4とv7で追加の時間を比べる。v4とv7は同じ型に入るので、変えるなら新しい行からv7にする |

## 保存する型

![PostgreSQL 16では36文字の文字列は37バイト、uuid型は16バイトで、210万行の主キーのインデックスは、文字列のv4が153MB、uuid型のv4が80MB、uuid型のv7が63MB、8バイトの整数の連番が45MBになり、v4はいっぱいのリーフを2つに分けて空きが残るためv7より大きいことを、棒の長さで比べた図](scene:uuid-storage)

主キーの値は、ほかのテーブルの `order_id` のような列にも入るため、型による大きさの差は、そこでも出ます。MySQLの標準の保存方式InnoDBでは、[主キー以外のインデックスにも、主キーの値が入ります](https://dev.mysql.com/doc/refman/8.4/en/innodb-index-types.html)。

> ```sql
> -- PostgreSQL
> CREATE TABLE orders (
>   id uuid PRIMARY KEY
> );
>
> -- MySQL：16バイトの列に入れる
> CREATE TABLE orders (
>   id BINARY(16) PRIMARY KEY
> );
> INSERT INTO orders (id)
> VALUES (UUID_TO_BIN(?));
> -- 読むときに、文字列へ戻す
> SELECT BIN_TO_UUID(id) FROM orders;
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | MySQLで、読んだIDが元の値と違う | `UUID_TO_BIN(id, 1)` で入れ、`BIN_TO_UUID(id)` で読んだ。`1` は、[v1の時刻の桁を入れ替える指定](https://dev.mysql.com/doc/refman/8.4/en/miscellaneous-functions.html#function_uuid-to-bin) | v4とv7では、`1` を付けない |
> | MySQLで作ったIDから、作った時刻が分かる | [`UUID()` が作るのはv1](https://dev.mysql.com/doc/refman/8.4/en/miscellaneous-functions.html#function_uuid) | 時刻を知られたくなければ、アプリでv4を作る |

## URLに出すとき

![連番のURLからはほかの番号と件数の目安が分かり、v4からは何も読み取れず、v7からは作った時刻が分かるが、IDはURLの共有やログから知られるため、どれを使っても持ち主の確認が必要であることを示した図](scene:uuid-public)

UUIDを知っていることだけを、許可の条件にするのは、[UUIDの規格でも禁止](https://www.rfc-editor.org/rfc/rfc9562.html#section-8)されています。確認の書き方は、[認証と認可](topic:auth)の「データごとの権限」で扱います。

> | 避ける | すること |
> | --- | --- |
> | パスワードの再設定のURLに、UUIDを使う | [専用の値](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html)を `crypto.randomBytes` などの安全な乱数で作り、期限を付け、1回使ったら無効にする |

## IDの選び方

![複数の場所で作る、保存する前に決める、件数を隠してURLに出すのどれかに当てはまるかと、作った時刻を知られてもよいかの2つの質問に順に答え、1つのデータベースで作って社内だけで使う商品の分類は連番、複数の店で作る注文はv7、人数と登録した時刻を隠したい利用者のIDはv4に決める図](scene:uuid-choose)

UUIDのほかにも、時刻の順に並ぶIDの形式があります。

| 形式 | 特徴 |
| --- | --- |
| [ULID](https://github.com/ulid/spec) | v7と同じ128ビットで、時刻から始まる。文字列は26文字で短いが、UUIDとは書き方が違う |
| [Snowflake](https://github.com/twitter-archive/snowflake/tree/snowflake-2010) | 64ビットの整数。作る機器ごとに、別の番号を割り当てる必要がある |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 画面に渡した64ビットのIDの、下の桁が変わる | JavaScriptの数値が正確に表せる整数は、[約9,007兆まで](https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Global_Objects/Number/MAX_SAFE_INTEGER) | APIでは、IDを文字列で返す |
