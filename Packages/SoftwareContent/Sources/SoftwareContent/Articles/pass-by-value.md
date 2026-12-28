# 値渡しと参照渡し

関数に変数を渡すときに、何がコピーされるかを扱います。渡した注文や配列がいつの間にか変わる、Pythonの引数の既定値に前の値が残る、Reactの画面が変わらないといった不具合の原因と、コピーの深さの選び方、オブジェクトの比べ方、元の値を変えない関数の書き方を説明します。

## 渡した注文が、関数の中で変わる

![変数orderには、注文を指す参照という値が入っていて、関数quoteに渡すと参照だけがoにコピーされ、注文は1つのままなので、500円引きの見積もりのためにoの金額を3,000円から2,500円に変えると、呼び出し元のorderの金額も2,500円になることを、順に示した図](scene:pass-share)

図は[JavaScript](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Functions#passing_arguments)の例です。配列や、[Python](https://docs.python.org/ja/3/tutorial/controlflow.html#defining-functions)のlist（並び）とdict（キーと値の組）、[Java](https://docs.oracle.com/javase/tutorial/java/javaOO/arguments.html)のオブジェクトも、同じように参照だけがコピーされます。この渡し方を、共有渡しと呼ぶことがあります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `const` で宣言した注文の、金額が変わる | [`const`](https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Statements/const) が禁じるのは、変数に別の値を入れることだけ | 中身を変えずに、新しい注文を作る（次の節） |

## 呼び出し元に見えるのは、中身の変更だけ

![関数の中の変数oに、金額だけを2,500円に変えた新しい注文を入れると、oの指す先だけが新しい注文に移り、呼び出し元のorderは3,000円の元の注文を指したままであることと、数値の3000を渡すと値がコピーされ、関数の中で500を引いても、3000は書き換えられず、関数の中の変数に2500が入るだけなので、呼び出し元は3,000円のままであることを示した図](scene:pass-reassign)

| JavaScriptの書き方 | していること | 呼び出し元 |
| --- | --- | --- |
| `o.amount = 2500`、`items.push(x)`（配列の末尾に足す） | 中身を変える | 変わる |
| `o = { ...o, amount: 2500 }` | 変数に、新しいオブジェクトを入れる | そのまま |
| `a -= 500`、`name += "様"` | 変数に、新しい数値や文字列を入れる | そのまま |

中身を変えられる性質をミュータブル、変えられない性質をイミュータブルと呼びます。JavaScriptの[数値や文字列](https://developer.mozilla.org/ja/docs/Glossary/Primitive)、Pythonの[数値、文字列、tuple](https://docs.python.org/3/reference/datamodel.html#objects-values-and-types)（要素を入れ替えられない並び）は、イミュータブルです。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | Pythonの関数で `items += ["ペン"]` と書いたら、呼び出し元のlistも増えた | listの `+=` は、[新しいlistを作らず、中身を変える](https://docs.python.org/3/reference/simple_stmts.html#augmented-assignment-statements) | `items = items + ["ペン"]` と書き、新しいlistを作る |

## 本来の参照渡しは、変数そのものを渡す

![C#で変数orderをそのまま渡すと、参照が関数の中の変数oにコピーされ、oに注文1002を入れてもorderは注文1001を指したままだが、refを付けて渡すと、新しい変数は作られずにoがorderの別名になり、oに注文1002を入れるとorderも注文1002を指すように変わることを比べた図](scene:pass-by-ref)

そのまま渡したときに何がコピーされるかは、言語と型によって違います。

| 言語 | コピーされるもの | 参照渡しの書き方 |
| --- | --- | --- |
| JavaScript、Python | オブジェクトは、参照 | ない |
| Java | `int` などは値、オブジェクトは参照 | ない |
| [C#](https://learn.microsoft.com/ja-jp/dotnet/csharp/language-reference/keywords/method-parameters#pass-by-value-and-pass-by-reference) | `class` は参照、`struct`（構造体）は中身 | `ref` |
| PHP | [オブジェクトは参照に当たる番号](https://www.php.net/manual/en/language.oop5.references.php)、[配列は中身](https://www.php.net/manual/en/language.types.array.php) | [`&`](https://www.php.net/manual/en/language.references.pass.php) |
| [Go](https://go.dev/doc/faq#pass_by_value) | 構造体（項目をまとめた型）は中身、`map`（キーと値の組）とスライス（配列の一部を指す型）は、データを指す情報 | ない |

「JavaScriptは参照渡し」という説明は、「中身の変更が呼び出し元に見える」という意味で使われることがあります。JavaScriptでは、関数の中の変数に別の値を入れても、呼び出し元は変わらないので、図の分け方では、参照という値をコピーする[値渡し](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Functions#passing_arguments)です。PythonとJavaも同じです。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | Goの関数で変えた構造体の値が、呼び出し元に反映されない | 中身がコピーされ、コピーのほうだけを変えている | `o *Order` と書き、ポインタ（構造体の場所を表す値）で受け取る |

## Pythonは、引数の既定値を使い回す

![Pythonの引数の既定値に空のlistを書くと、関数を定義したときに1つだけ作られ、注文1001で本を足した後に注文1002でペンを足すと、どちらも既定値の同じlistに追加されて、注文1002に本が混ざるが、既定値をNone（値がないという印）にして関数の中でlistを作ると、呼び出しごとに本だけのlistとペンだけのlistに分かれることを、順に示した図](scene:pass-default)

Pythonの[公式文書](https://docs.python.org/ja/3/tutorial/controlflow.html#default-argument-values)も、この動きに注意を促しています。JavaScriptの既定値は、[呼び出すたびに作られる](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Functions/Default_parameters#evaluated_at_call_time)ので、同じことは起きません。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 前に処理した、別の利用者の値が混ざる | 既定値に `[]` や `{}` を書いた。サーバーでは同じ関数を使い続けるので、前の値が残る | 既定値を `None` にし、関数の中で作る。lint（コードの検査ツール）のRuffなら、[B006](https://docs.astral.sh/ruff/rules/mutable-parameter-default/)という規則で見つけられる |
> | 記録した時刻が、いつも同じになる | 既定値に書いた `datetime.now()` も、関数を定義したときに1回だけ動く | 既定値を `None` にし、関数の中で呼ぶ |

## 浅いコピーは、中の配列を共有する

![注文の浅いコピーを作ると、外側だけが新しくなって明細の配列は元の注文と共有され、コピーの状態をreturnedに変えても元の注文はpaidのままだが、コピーの本を2個にすると元の注文の本も2個に変わり、深いコピーなら明細の配列も新しくなって、元の注文の本は1個のままであることを、順に示した図](scene:pass-copy)

| コピーの書き方 | コピーする範囲 | 注意すること |
| --- | --- | --- |
| JavaScriptの[`{ ...o }`、`[...a]`](https://developer.mozilla.org/ja/docs/Glossary/Shallow_copy) | 外側の1段 | `{ ...o }` では、クラスのメソッドが引き継がれない |
| JavaScriptの[`structuredClone(o)`](https://developer.mozilla.org/ja/docs/Web/API/Window/structuredClone) | 中まで | [クラスのメソッドが引き継がれない](https://developer.mozilla.org/ja/docs/Web/API/Web_Workers_API/Structured_clone_algorithm)。関数が入っていると、エラーになる |
| Pythonの[`copy.copy(o)`](https://docs.python.org/ja/3/library/copy.html)、`a[:]` | 外側の1段 | 中のlistやdictは、共有する |
| Pythonの `copy.deepcopy(o)` | 中まで | 開いたファイルなど、コピーできないものが入っていると、エラーになる |

変える項目が決まっているなら、その項目と、それを含む外側だけを新しくします。深いコピーは、受け取る側がどこを変えるか分からないときに使います。1台のMacのDockerで動かしたNode.js 24では、1万件の注文の配列のコピーにかかった時間は、`[...orders]` が0.01ミリ秒未満、`structuredClone(orders)` が約15〜23ミリ秒でした。

> 1つの明細だけを変えるときは、注文、明細の配列、その明細の3つを新しくします。`map` は、1件ずつ変換した結果を並べた、新しい配列を作ります。
>
> ```js
> const next = {
>   ...order,
>   items: order.items.map(i =>
>     i.item === "本"
>       ? { ...i, quantity: 2 }
>       : i
>   ),
> };
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | コピーした注文の日時が、文字列になっている | `JSON.parse(JSON.stringify(o))`（文字列にしてから戻す書き方）でコピーした。この方法では、値が `undefined` の項目も消える | `structuredClone(o)` を使う |

## 「同じもの」と「同じ中身」は、比べ方が違う

![変数aとbは中身が同じ別の注文を指し、cはaと同じ注文を指すとき、JavaScriptの===は、指す先の違うaとbではfalse、同じaとcではtrueになり、Pythonの==は中身を比べるのでaとbでTrue、isは指す先を比べるのでFalseになることを示した図](scene:pass-equality)

| 言語 | 同じものか | 同じ中身か |
| --- | --- | --- |
| JavaScript | [`===`](https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Operators/Strict_equality) | 演算子はない。`a.id === b.id` のように、必要な項目を比べる |
| Python | [`is`](https://docs.python.org/3/reference/expressions.html#is-not) | `==`。自作のクラスは、`__eq__`（`==` の動きを決めるメソッド）を書くか、`@dataclass`（データを持つクラスを短く書く機能）を付ける |
| Java | [`==`](https://docs.oracle.com/javase/specs/jls/se21/html/jls-15.html#jls-15.21.3) | `equals()`。自作のクラスは、`equals()` を書くか、`record`（値をまとめる型）にする |

表の「同じものか」は、オブジェクトを比べる場合の書き方です。JavaScriptの `===` は、数値や文字列なら値を比べます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 同じIDの注文があるのに、`orders.includes(order)` で見つからない | 中身が同じでも、別のオブジェクトなので、`false` になる | `orders.some(o => o.id === order.id)` と書き、IDで探す |
> | Pythonで、金額が3000なのに、`amount is 3000` が `False` になることがある | `is` は、値を比べない。小さい整数は[使い回される](https://docs.python.org/3/c-api/long.html#c.PyLong_FromLong)ため、小さい値で試すと `True` になり、気付かないこともある | 値は `==` で比べる。`is` は、[`None` かどうか](https://peps.python.org/pep-0008/#programming-recommendations)を確かめるときに使う |
> | Javaで、中身が同じ `String` なのに、`==` が `false` になる | 別の `String` オブジェクトを比べている | `a.equals(b)` と書く |

## Reactは、同じ配列を渡されても描き直さない

![pushで配列Aに注文1002を足してsetOrdersに渡すと、前の値も新しい値も同じ配列Aを指すため、Reactは変更なしと判断して画面は1件のままだが、元の配列の中身と注文1002を入れた新しい配列Bを渡すと、指す先が違うため、描き直して2件になることを比べた図](scene:pass-react)

Reactは、変更の前と後のstate（画面の元になる値）を、[`Object.is` で比べます](https://ja.react.dev/reference/react/useState#ive-updated-the-state-but-the-screen-doesnt-update)。オブジェクトや配列なら、`===` と同じく、指す先が同じかどうかを見ます。stateを変えてから画面が変わるまでの流れは、[Reactの描画](topic:react-rendering)で扱います。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 足した注文が、別のボタンを押したときに急に出る | `push` で変えた中身が、次に描き直したときに表示された | `setOrders([...orders, order])` と書き、新しい配列を渡す |
> | 1件を返品にしたのに、その行だけ表示が変わらない | 配列は新しくしたが、中の注文は直接変えたので、同じオブジェクトのまま。[`memo`](https://ja.react.dev/reference/react/memo#minimizing-props-changes)（渡す値が同じなら、呼び出しを省く関数）で包んだ行は、変わっていないと判断される | 変える注文も、新しくする。次のコードのように書く |
>
> ```js
> setOrders(orders.map(o =>
>   o.id === 1001
>     ? { ...o, status: "returned" }
>     : o
> ));
> ```

## 元の値を変える関数と、新しい値を返す関数を分ける

![JavaScriptのsortは、元の配列を金額の小さい順に並べ替えて同じ配列を返すため、元のordersの並びも変わり、toSortedは並べ替えた新しい配列を返すため、ordersは元のまま残り、Pythonのsortは、元のlistを並べ替えてNone（値がないという印）を返すため、結果を受け取る変数にlistが入らず、間違いに気付けることを比べた図](scene:pass-sort)

自分で書く関数も、渡された値を変えて何も返さない関数と、渡された値を変えずに新しい値を返す関数に分けます。最初の図の `quote` なら、中の処理を `return o.amount - 500;` だけにします。Pythonの `sort()` が何も返さないのも、[元のlistを変えることを思い出させるため](https://docs.python.org/3/builtins/stdtypes.html#list.sort)です。

| 新しい値を作る操作 | JavaScript | Python |
| --- | --- | --- |
| 並べ替える | `a.toSorted(…)` | `sorted(a, …)` |
| 要素を足す | `[...a, x]` | `[*a, x]` |
| 項目を変える | `{ ...o, status: s }` | `{**o, "status": s}` |

`toSorted()` は、[2023年7月以降のブラウザ](https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Global_Objects/Array/toSorted)で使えます。

まず、新しい値を返す形を選びます。大きな配列を何度も変える処理では、コピーにかかる時間と、使うメモリが増えます。その場合は、関数の中で作った配列に限って、直接変えます。

> 関数が渡された値を変えないことは、次の書き方で確かめられます。どれも対象は外側の1段だけで、中の配列や注文の変更は防げません。
>
> | 言語 | 書き方 | 変えようとすると |
> | --- | --- | --- |
> | TypeScript | 引数を [`readonly Order[]`](https://www.typescriptlang.org/docs/handbook/2/objects.html#the-readonlyarray-type) や `Readonly<Order>` にする | 型の検査でエラーになる |
> | Python | [`@dataclass(frozen=True)`](https://docs.python.org/3/library/dataclasses.html#frozen-instances) を付ける | 実行したときにエラーになる |
> | JavaScript | [`Object.freeze(order)`](https://developer.mozilla.org/ja/docs/Web/JavaScript/Reference/Global_Objects/Object/freeze) で変更できなくしてから渡す | 実行したときにエラーになる |
>
> テストで `Object.freeze` した注文を渡すと、その注文を変えている関数を見つけられます。ただし、エラーになるのは、モジュール（`import` を使うファイル）か、`"use strict"` を書いたファイルです。それ以外の古い形式のファイルでは、代入しても何も起きません。
