# オブジェクト指向

データと、それを変える操作を1つにまとめたもの（オブジェクト）を組み合わせて、プログラムを作る考え方です。変更の依頼が来たときに直す場所を少なくする書き方、クラスを使わなくてよい場合、言語による違いまでを扱います。

## データと操作を1か所にまとめる

![Web・電話・CSVの3つの処理がそれぞれ傘の在庫を減らしていると、在庫を超える注文を断る確認を1か所で足し忘れただけで12個売れ、在庫がマイナス2個になるが、在庫の数と減らす操作sellをStockクラスにまとめると、sellの1か所を直すだけで、どの処理から呼んでも在庫より多い注文を断り、在庫が10個のまま残ることを、順に示した図](scene:oop-encapsulation)

データと操作をまとめ、外からは決めた操作だけを使わせることを、[カプセル化](https://developer.mozilla.org/en-US/docs/Learn_web_development/Extensions/Advanced_JavaScript_objects/Object-oriented_programming#encapsulation)と呼びます。

> ```python
> class Stock:
>     def __init__(self, count):
>         self._count = count
>
>     def sell(self, n):
>         if n < 1 or n > self._count:
>             raise ValueError(n)
>         self._count -= n
>
> umbrella = Stock(10)
> umbrella.sell(1)   # 残り9個
> umbrella.sell(12)  # エラーで断る
> ```
>
> `self` は操作の対象になるオブジェクト、`__init__` はオブジェクトを作るときに動く処理、`_count` の `_` は「外から触らない」という印です。
>
> クラスに書いた確認で防げるのは、クラスの操作を通した変更だけです。
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 在庫が、確認を通らずにマイナスになる | Djangoの `save()`（1件を保存する操作）に確認を書いたが、まとめて更新する処理は[`save()` を呼ばない](https://docs.djangoproject.com/en/stable/topics/db/models/#overriding-predefined-model-methods) | データベースにも、`CHECK (stock >= 0)`（PostgreSQLの書き方）の[制約](https://www.postgresql.org/docs/16/ddl-constraints.html#DDL-CONSTRAINTS-CHECK-CONSTRAINTS)（値の条件）を付ける |
> | 残り1個の在庫が、2人に売れる | 2つの処理が、どちらも「残り1個」と読み、別々のオブジェクトで確かめた | [トランザクション](topic:transaction)の「競合を防ぐ方法」を使う。在庫なら、条件を付けた1つの `UPDATE` で減らす |

## 1つのクラスから、データをいくつも作る

![Stockクラスに在庫の数という値と操作sellを書き、Stock(10)で傘10個、Stock(3)で本3個の在庫を表すインスタンスを作り、傘だけをsell(1)で減らすと、傘は9個になり、本は3個のまま変わらないことを、順に示した図](scene:oop-instance)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 注文に、ほかの注文の商品が混ざる | Pythonで、クラスの直下に `items = []` と書いた。[すべてのインスタンスが、1つのリストを共有する](https://docs.python.org/ja/3/tutorial/classes.html#class-and-instance-variables) | `__init__` の中で `self.items = []` と書き、インスタンスごとに別のリストを作る。共有すると、片方の変更がもう片方にも現れる理由は、[値渡しと参照渡し](topic:pass-by-value)で扱う |

## 種類が増えても、使う側を直さない

![注文画面と確認メールがそれぞれifで支払い方法を分けていると、後払いを足すときに両方を直すことになり、片方を書き忘れると期限を誤るかエラーになることと、支払い方法ごとに、手数料と支払いの期限を持つクラスを作ると、後払いのクラス1つとそれを選ぶ1行を足すだけで、注文画面と確認メールを直さずに済むことを比べた図](scene:oop-polymorphism)

操作を同じ名前で呼べて、中身がクラスごとに違うことを、ポリモーフィズムと呼びます。

> ```python
> class Card:
>     def fee(self):  # 手数料
>         return 0
>
> class Deferred:  # 後払いを足す
>     def fee(self):
>         return 300
>
> METHODS = {
>     "card": Card(),
>     "deferred": Deferred(),  # 選ぶ1行
> }
>
> def total(amount, name):  # 直さない
>     method = METHODS[name]
>     return amount + method.fee()
>
> print(total(3000, "deferred"))  # 3300
> ```
>
> 種類ごとに違うのが、この例の手数料のような値だけなら、クラスは要りません。`{"card": 0, "convenience": 200}` のような対応表で足ります。クラスにするのは、次の図の返金のように、処理も種類ごとに違うときです。
>
> 種類ごとの計算を関数で渡す形は、[デザインパターン](topic:design-patterns)のStrategyで扱います。
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 後払いの手数料が、コンビニ払いと同じになる | `if` の最後が `else: return 200` で、知らない種類もそこに入った | `else` では計算せず、エラーにする |

### 操作が増えるなら、操作ごとに関数を分ける

![返金の操作を足すとき、支払い方法ごとにクラスを分けていると、カードは決済の取消、コンビニは振り込み、後払いは請求の取消を、3つのクラスにそれぞれ書き足すことと、手数料や期限などの操作ごとに関数を分けていると、返金の関数を1つ足すだけで済むことを比べた図](scene:oop-operation)

種類も操作も、元のコードを直さずに足せるようにする課題は、[Expression Problem](https://homepages.inf.ed.ac.uk/wadler/papers/expression/expression.txt)と呼ばれます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 後払いの返金だけが、本番でエラーになる | 新しい操作を、1つのクラスに書き忘れた | Pythonなら、標準の `ABC` を継承した親のクラス（継承は次の節）を作り、操作に [`@abstractmethod`](https://docs.python.org/ja/3/library/abc.html#abc.abstractmethod)（子に必ず書かせる印）を付ける。書き忘れた子は、インスタンスを作るときにエラーになる |
> | 関数で分けたとき、新しい種類の処理を書き忘れる | 知らない種類のときの動きを決めていない | 分岐の最後に、Python 3.11以降は [`assert_never`](https://docs.python.org/ja/3/library/typing.html#typing.assert_never) を、TypeScriptは [`never` 型](https://www.typescriptlang.org/docs/handbook/2/narrowing.html#exhaustiveness-checking)への代入を書く。種類を型で決めてあれば、書き忘れが、実行する前の型の検査で見つかる |

## 継承すると、親の直し方で子の結果が変わる

![注文のクラスOrderを継承した子のPointOrderが、add_allで30ポイントを付け、商品を足す処理は親に任せているとき、在庫の確認を足す依頼で親のadd_allを、addを繰り返す形に直すと、親の中から子が書き換えたaddが呼ばれてポイントが2回付き、子を直していないのに、同じ3,000円の注文のポイントが60になることを、順に示した図](scene:oop-inheritance)

子の `add` も、商品は親の `add` で足すため、合計の金額は正しいままです。金額だけを確かめるテストでは気付けません。

親の中で呼んだメソッド（クラスに書いた操作）の代わりに、子が書き換えたメソッドが動くことは、Pythonの[公式チュートリアル](https://docs.python.org/ja/3/tutorial/classes.html#inheritance)にも書かれています。

### 部品として持つと、変更の影響を受けにくい

![PointOrderがOrderを継承せずに部品として持つと、Orderのadd_allを、addを繰り返す形に直しても、呼ばれるのはOrderの中のaddで、ポイントを付けるPointOrderのaddは呼ばれないので、ポイントは30のまま変わらないことを、順に示した図](scene:oop-composition)

| 比べる点 | 継承 | 部品として持つ |
| --- | --- | --- |
| 直したときの影響 | 親の中の呼び方が変わるだけで、子の結果が変わることがある | 使っている操作の結果が同じなら、変わらない |
| 外から使える操作 | 親が公開している操作も使える | 自分で書いた操作だけ |
| 向く場面 | 子を、親の代わりにどこでも使える。フレームワークが継承を求めている | 機能を使いたいだけ |

迷ったら、[部品として持つ形](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Classes/extends#avoiding_inheritance)から始めます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | Pythonの `dict` を継承して値の確認を書いたのに、`update()` で確認されない | 標準のPythonの `update()` は、子が書き換えた `__setitem__`（`d[key] = 値` で動く処理）を[呼ばない](https://doc.pypy.org/en/latest/cpython_differences.html#subclasses-of-built-in-types) | `dict` を部品として持ち、必要な操作だけを書く |
> | まとめて返金する処理が、途中で止まる | 返金できないギフト注文を、注文のクラスを継承した子にし、返金の操作でエラーを出すようにした | [親と同じように使えるもの](https://www.cs.cmu.edu/~wing/publications/LiskovWing94.pdf)だけを、子にする |

## 外部サービスは、引数で受け取る

![注文を確定する処理checkoutが決済サービスを直接使うと、テストでも3,000円の請求が送られるが、chargeという操作を持つものを引数paymentで受け取る形にすると、本番ではA社の決済、テストでは記録するだけの偽物、変更の依頼が来たらB社の決済を渡せて、checkoutは直さなくてよいことを、順に示した図](scene:oop-injection)

使うものを外から渡すことを、[依存性の注入](https://martinfowler.com/articles/injection.html)（DI）と呼びます。専用のライブラリもありますが、引数で渡すだけでもDIになります。

`checkout` を直さずに済むのは、B社の決済も同じ `charge` の形で呼べるときです。呼び方が違うときは、それを変換するクラスを間に置きます（[デザインパターン](topic:design-patterns)のAdapter）。

> ```python
> def checkout(id, amount, payment):
>     payment.charge(id, amount)
>
> class FakePayment:  # 記録する偽物
>     def __init__(self):
>         self.charged = []
>
>     def charge(self, id, amount):
>         record = (id, amount)
>         self.charged.append(record)
>
> def test_checkout():
>     fake = FakePayment()
>     checkout(1001, 3000, fake)
>     expected = [(1001, 3000)]
>     assert fake.charged == expected
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `patch`（テストの間だけ中身を入れ替えるPythonの機能）を使ったのに、本物が呼ばれる | 定義した側の名前を入れ替えた。`from gateway import PaymentAPI` と書いた側には、元のクラスが残る | [使う側の名前](https://docs.python.org/ja/3/library/unittest.mock.html#where-to-patch)を入れ替えるか、引数で渡す |
> | テストは通るのに、本番で引数のエラーになる | 偽物の引数が、本物と違っていた。`Mock()`（偽物を作る機能）は、どんな引数でも受け取る | [`create_autospec`](https://docs.python.org/ja/3/library/unittest.mock.html#unittest.mock.create_autospec) で、本物と同じ引数だけを受け取る偽物を作る |
> | 返品の期限のテストが、日がたつと失敗する | 処理の中で、`date.today()`（今日の日付）を読んでいる | 今日の日付も、引数で渡す |

## クラスにするか、関数とデータで足りるか

![「操作で変わる値に守りたい決まりがあるか」「種類ごとに処理が違い、その種類が増えるか」の2つの質問に順に答え、マイナスにしたくない傘の在庫は値と操作をまとめたクラスに、支払い方法は種類ごとのクラスに、税込みの計算は関数とデータにすると決める図](scene:oop-choose)

1つ目の質問は、C++の指針にある、classとstruct（データだけの型）の[使い分け](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines#rc-struct)と同じ考え方です。

> | 避ける | すること |
> | --- | --- |
> | `TaxCalculator(3000).calculate()` のように、1回の計算のためにクラスを作る | `with_tax(3000)` のような関数にする |
> | 値ごとに、`get_count` や `set_count` のようなメソッドを付ける（`set_count(-2)` もできるので、値を公開するのと変わらない） | `sell` のように、業務の操作を1つのメソッドにする |
> | 共通の処理を使うためだけに、継承を重ねる | 関数にするか、部品として持つ |

## 言語による書き方の違い

| 言語 | 外から触れなくする | 呼び方をそろえる |
| --- | --- | --- |
| JavaScript | [`#count`](https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Classes/Private_elements)。クラスの外で書くと構文エラー | 専用の構文はない。同じ名前のメソッドを書く。TypeScriptなら `interface` に書ける |
| Python | [`_count`](https://docs.python.org/ja/3/tutorial/classes.html#private-variables)。印だけで、外からも使える | 同じ名前のメソッドを書く。[`Protocol`](https://docs.python.org/ja/3/library/typing.html#typing.Protocol)（そろえるメソッドを書く型）を使うと、型の検査で確かめられる |
| Java | [`private`](https://docs.oracle.com/javase/specs/jls/se21/html/jls-6.html#jls-6.6.1)。クラスの外で使うとコンパイルエラー | `interface` に書き、クラスに `implements` を付ける |
| Go | [小文字で始める](https://go.dev/ref/spec#Exported_identifiers)。別のパッケージからは使えない | `interface` に書く。[メソッドがそろっていれば](https://go.dev/doc/faq#implements_interface)、宣言は要らない |

Goには[継承がなく](https://go.dev/doc/faq#inheritance)、部品として持つ形を短く書ける[埋め込み](https://go.dev/doc/effective_go#embedding)があります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | TypeScriptで `private` にした値が、外から読める | `private` を調べるのは、[型の検査のときだけ](https://www.typescriptlang.org/docs/handbook/2/classes.html#caveats)。実行中は効かない | 実行中も外から読めないようにしたい値は、名前を `#` で始める |
