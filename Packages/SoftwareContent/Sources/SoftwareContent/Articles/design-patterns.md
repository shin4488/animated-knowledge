# デザインパターン

設計でよく起きる問題と、その解き方に、名前を付けたものです。店の注文の処理を例に、変更のときに直す場所を減らす5つの形、1つだけ作って共有するときの注意、使わないほうがよい場合までを扱います。

## 変わる部分の分け方に、名前が付いている

![注文の処理のうち、送料は種類が増え、支払いは会社が替わり、メールを送る部分は後の処理が増えるため、どの変更でも同じファイルを直し、関係のない処理までテストし直すことになるが、種類ごとの計算をStrategy、会社ごとの変換をAdapter、注文の後の処理をObserverとして外に出すと、直すのは外に出した側だけになり、レビューでも「Strategyにしませんか」と短く伝えられることを、順に示した図](scene:dp-overview)

1994年の本[『Design Patterns』](https://www.informit.com/store/design-patterns-elements-of-reusable-object-oriented-9780201633610)に、23種類がまとめられています。この記事では、次の6つを、Pythonの例で扱います。

| パターン | 依頼の例 | 分けるもの |
| --- | --- | --- |
| Strategy | 送料に「店で受け取り」を足す | 種類ごとに違う計算 |
| Adapter | 決済会社を替える | 外部サービスの呼び方 |
| Observer | 注文の後に、ポイントを付ける | 後に続く処理 |
| Decorator | 価格の取得に、失敗したときの再試行を足す | 前後に足す処理 |
| Factory | 検証環境（公開前に試す場所）を足す | どれを作るかの条件 |
| Singleton | データベースへの接続を使い回す | 分けずに、1つを共有する |

クラスの基本や、使うものを引数で渡す書き方は、[オブジェクト指向](topic:object-oriented)で扱います。

## 計算の種類を足す（Strategy）

![送料の分岐が3つのファイルにあり、「店で受け取り」を足すときに確認メールだけ直し忘れると、3,000円の注文がメールでは3,500円になるが、通常500円と速達800円を別々の関数に分け、選んだ関数を、合計を計算するtotalに渡す形なら、受け取り0円の関数1つと表の1行を足すだけで、どのファイルも3,000円になることを、順に示した図](scene:dp-strategy)

`standard` は通常の配送の送料で、商品の合計が5,000円以上なら無料にする例です。種類ごとに違うのが金額だけなら、関数に分けず、金額を表に書きます。

```python
def standard(order):
    if order["amount"] >= 5000:
        return 0
    return 500

def express(order):
    return 800

def pickup(order):  # 足す
    return 0

FEES = {
    "standard": standard,
    "express": express,
    "pickup": pickup,  # 足す
}

def total(order, fee):  # 変えない
    return order["amount"] + fee(order)

order = {"amount": 3000}
total(order, FEES["pickup"])  # 3000
```

[`sorted(orders, key=...)`](https://docs.python.org/3/library/functions.html#sorted)に、並べる基準の関数を渡すのも、同じ形です。関数を値として渡せる言語では、クラスを作らなくても、Strategyは[「関数を入れた変数」](https://www.norvig.com/design-patterns/design-patterns.pdf)で足ります。

> 同じ分岐がほかのファイルにもないか、種類の名前で検索します。
>
> ```bash
> git grep -n '"express"'
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 画面で選べる種類なのに、`KeyError`（キーがないエラー）になる | 関数は作ったが、`FEES` に足し忘れた | 画面の選択肢も、`FEES` から作る |
> | 送料を値上げすると、前の注文の金額まで変わる | 表示するたびに、今の計算で出し直している | 確定したときの送料を、注文と一緒に保存する |

## 外部サービスを替える（Adapter）

![3つのファイルがA社の関数payを直接呼んでいると、関数の名前も引数も失敗の伝え方も違うB社に替えるときに3つとも直すことになるが、自分たちで決めた関数chargeを呼び、間に置いたA社用のAdapterがpayの形に変換するようにすれば、金額を文字列に変えて通貨を付けるB社用のAdapterを足すだけで、3つのファイルは変えずに済むことを、順に示した図](scene:dp-adapter)

B社用のAdapterの例です。A社とB社は架空で、B社のライブラリは、支払いが断られると `Declined` という例外（失敗の知らせ）を出すものとします。

```python
class BPayment:
    def __init__(self, api):
        self.api = api

    def charge(self, order_id, amount):
        try:
            r = self.api.create_payment(
                order=order_id,
                value=str(amount),
                currency="JPY",
            )
        except Declined as e:
            raise PaymentFailed from e
        return r["payment"]
```

`PaymentFailed` は、自分たちで決めた例外です。どの会社でも同じ例外にすると、呼ぶ側で失敗を受け止める `except` も、変えずに済みます。`from e` を付けると、元の例外もログに残ります。

どの会社のAdapterを使うかは、起動のときに1か所（後で扱うFactory）で決め、呼ぶ側に引数で渡します。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | B社に替えた後、前の注文を返金できない | 返金は、元の支払いを受けた会社に頼む必要がある。[Stripe](https://docs.stripe.com/api/refunds/create)でも、元の支払いを指定する | 注文に、決済会社の名前と支払いのIDを保存する。返金を受け付ける間は、A社用のAdapterも残す |
> | 請求額が、100倍や100分の1になる | 金額の単位が、通貨によって違う。Stripeの `1000` は、[ドルなら10ドル、円なら1,000円](https://docs.stripe.com/currencies#minor-units) | 単位の換算はAdapterの中だけで行い、通貨ごとにテストする |

## 後に続く処理を足す（Observer）

![注文の確定に呼び出しを直接書くと、ポイントのような処理を足すたびに注文の確定を直すことになるため、メール、在庫の表示、ポイントを一覧に登録し、注文の確定は順に知らせるだけにするが、メールが失敗すると後ろの2つの処理は呼ばれず、例外も注文の確定まで戻るので、1件ずつ失敗を受け止めることを、順に示した図](scene:dp-observer)

1件ずつ失敗を受け止めて、`log.exception` でログに残す例です。

```python
on_placed = [
    send_mail,
    update_stock_view,
    add_points,
]

def place(order):
    save(order)
    for notify in on_placed:
        try:
            notify(order)
        except Exception:
            log.exception("通知に失敗しました")
```

Node.jsの[`EventEmitter`](https://nodejs.org/api/events.html#asynchronous-vs-synchronous)や、Django（Python用のフレームワーク）の[シグナル](https://docs.djangoproject.com/en/stable/topics/signals/#sending-signals)も、登録した関数を順に呼びます。どちらも、1つが失敗すると、残りが呼ばれないことがあります。

[メッセージキュー](topic:message-queue)も、後の処理を分ける仕組みですが、その処理の動く場所が違います。

| 比べる点 | 上のコード | メッセージキュー |
| --- | --- | --- |
| 後の処理が動く場所 | 同じプロセス（実行中のプログラム） | 別のプロセス |
| 応答までの時間 | 後の処理の分だけ延びる | 依頼を入れる分だけ延びる |
| アプリのサーバーが途中で止まると | 残りの処理は行われない | 入れた依頼は、キューに残る |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 注文が取り消されたのに、メールが届く | [トランザクション](topic:transaction)（更新をまとめて確定する単位）が確定する前に知らせた | 確定した後に知らせる。Djangoなら[`transaction.on_commit()`](https://docs.djangoproject.com/en/stable/topics/db/transactions/#performing-actions-after-commit) |
> | 在庫がないのに、注文が成立する | 在庫の確保まで、後の処理にした | 注文の成立に欠かせない処理は、登録せずに直接呼ぶ |
> | 注文の後に何が動くのか、分からない | 登録が、あちこちのファイルに分かれている | 登録を1つのファイルに集める。処理が増えないなら、[直接呼ぶ](https://docs.djangoproject.com/en/stable/topics/signals/) |

## 前後の処理を重ねる（Decorator）

![画面が呼ぶget_priceの中身がfetch_priceだけだと、通信が1回失敗しただけで価格を表示できないが、fetch_priceを再試行の層で包むと2回目の通信で2,000円を受け取り、さらにキャッシュの層で包むと、もう一度呼んだときに通信せずに前の結果の2,000円を受け取れて、画面もfetch_priceも変えずに済むことを、順に示した図](scene:dp-decorator)

包む関数は、受け取った関数と同じ引数で呼べる関数を返します。中身を省いた `with_cache` も同じ形で、[キャッシュ](topic:cache)（前の結果を残しておく仕組み）を足す関数です。

```python
def with_retry(call, times=3):
    def wrapped(item):
        for i in range(times):
            try:
                return call(item)
            except ConnectionError:
                if i == times - 1:
                    raise
    return wrapped

get_price = with_cache(
    with_retry(fetch_price)
)
```

この例は、失敗するとすぐに呼び直します。実際には、待つ時間を延ばしながら呼び直します（[HTTP](topic:http)の「メソッドと再送」）。

Pythonの `@` もデコレーターと呼びますが、こちらは、[関数を定義するときの書き方](https://docs.python.org/3/glossary.html#term-decorator)の名前です。`@with_retry` と書けば同じように包めますが、包まずに、[関数を一覧に登録するだけ](https://github.com/pallets/flask/blob/main/src/flask/sansio/scaffold.py)の `@` もあります。

### ミドルウェアも、同じ考え方

![GET /ordersがログ、認証、注文の一覧の順に進み、200が逆の順に戻ってログに残り、ログインしていないと、認証が断って一覧の処理は呼ばれず、401がログに残るが、認証をログの外側に置くと、断った記録がログに残らないことを、順に示した図](scene:dp-middleware)

図の200は成功、401はログインが必要なことを表す、[HTTP](topic:http)のステータスコード（応答の番号）です。Djangoの公式文書も、ミドルウェアは応答を作る関数を[包む層](https://docs.djangoproject.com/en/stable/topics/http/middleware/#middleware-order-and-layering)だと説明しています。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 再試行を足すと、支払いが2回になる | 相手は処理を終えたが、応答だけが届かなかった | 支払いには、再試行を足すだけでなく、同じ依頼と分かるキーも付けて送る（[HTTP](topic:http)の「メソッドと再送」） |
> | 通信に失敗しているのに、ログには成功しか出ない | ログを、再試行の外側に置いた | 通信1回ごとの結果を知りたいなら、ログを再試行の内側に置く |

## 作り方の条件をまとめる（Factory）

![どの決済を作るかを環境の名前で決める条件が3か所にあると、検証環境を足すときに夜間の返金処理だけ直し忘れて本番の決済につながるが、条件をcreate_paymentにまとめると直すのは1か所になり、prodのような知らない名前ではエラーになって起動が止まり、注文を受ける前に間違いに気付けることを、順に示した図](scene:dp-factory)

```python
def create_payment(env):
    if env == "production":
        return RealPayment()
    if env == "staging":
        return SandboxPayment()
    if env == "development":
        return FakePayment()
    raise ValueError(env)
```

どれも同じ `charge` で呼べるようにすると、使う側は、どれを受け取ったかを区別せずに済みます。違うのが接続先のURLだけなら、この関数は要りません。[環境変数](https://12factor.net/ja/config)（起動するときに外から渡す設定）に、URLそのものを入れます。

この記事のFactoryは、23種類のうちのFactory MethodやAbstract Factoryより広い意味で、作り方をまとめた関数やクラスを指します。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | テストのたびに、環境変数の書き換えが要る | 決済を使う関数が、中で `create_payment` を呼んでいる | 起動のときに作って、引数で渡す。テストでは、偽物を渡す |

## 1つだけ作って共有する（Singleton）

![データベースへの接続を5本ためたコネクションプールは、注文と返金の処理で1つを共有する一方、同じように送料無料かどうかの設定まで共有すると、テスト1の書き換えが残り、3,500円になるはずのテスト2が3,000円になって失敗するが、テストごとに設定を作って渡せば、どちらも成功することを、順に示した図](scene:dp-singleton-test)

Pythonでは、[関数の外に書いた変数](https://docs.python.org/3/faq/programming.html#how-do-i-share-global-variables-across-modules)が、Singletonと同じ働きをします。『Design Patterns』の著者の1人は、後に、Singletonを[23種類から外したい](https://www.informit.com/articles/article.aspx?p=1404056)と話しています。Singletonを使うのは、ほとんどの場合、設計に問題がある兆しだから、という理由です。

### 起動のときに1つ作って渡す

1つを共有するだけなら、どこからでも使える形にする必要はありません。起動の処理で1つ作り、使う側に渡します。

```python
def main():
    pool = Pool(size=5)  # 1つだけ
    orders = Orders(pool)
    refunds = Refunds(pool)
```

この渡し方を、[依存性の注入](https://martinfowler.com/articles/injection.html)（DI）と呼びます。

### プロセスが増えると、1つではなくなる

![1台で4つのプロセスが動くとコネクションプールも4つでき、接続は5本ずつで20本、10台では200本になってPostgreSQLの上限の初期値（100）を超えること、また設定を管理画面で送料無料に変えても1つのプロセスにしか届かず、同じ注文が3,000円と3,500円に分かれることを、順に示した図](scene:dp-singleton-process)

上限は、PostgreSQLの[`max_connections`](https://www.postgresql.org/docs/16/runtime-config-connection.html#GUC-MAX-CONNECTIONS)（同時に開ける接続の数）で決まります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 単独では成功するテストが、まとめて動かすと失敗する | 前のテストが変えた値が、残っている | テストごとに作って渡す。すぐに直せなければ、[`patch.object`](https://docs.python.org/3/library/unittest.mock.html#patch-object)（テストの間だけ値を替え、終わると元に戻す機能）を使う |

## 使わないほうがよい場合

![3つの質問に順に答えると、送料が一律500円ならそのまま書き、通常と速達で金額だけが違うなら値を表に書き、通常の送料だけ5,000円以上で無料になるなら関数を渡し、決済会社ごとに支払いと返金が違うならクラスに分けると決まることを示した図](scene:dp-choose)

『Design Patterns』の著者の1人も、最初からパターンを当てはめず、[問題が分かってから使う](https://www.artima.com/articles/how-to-use-design-patterns)ことを勧めています。

> 変更の依頼が来たら、次の順に進めます。
>
> 1. 直す場所を、`git grep` で書き出します。1か所だけで、似た依頼が続いていなければ、そのまま直します。
> 2. 書き出した場所に共通する、変わる部分を見つけます。
> 3. 今の結果を確かめるテストを書きます。
> 4. 動きを変えずに、変わる部分だけを分け、ここでコミットします。
> 5. 依頼された種類や処理を足し、別のコミットにします。
>
> レビューでは、パターンの名前だけでなく、何を分けたいのかも書きます。
