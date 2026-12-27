# SQLインジェクション

入力した文字が、SQLの一部として実行されてしまう問題です。起きる理由と被害、SQLと値を分けて防ぐ仕組み、値として渡せない列名や並び順の扱い、自分のコードで見つけて直す方法までを扱います。

## 入力がSQLの一部になる

![商品名の検索に入力を連結したとき、「本」は値のままで、入力の引用符はSQLの引用符と区別できず、構文エラーになるか、条件に加わって他人の注文も返ることを順に示した図](scene:sqli-concat)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 引用符を含む名前だけ、検索でエラーになる | 入力を連結している。攻撃も成立する | 引用符を取り除くのではなく、プレースホルダー（値の場所に置く記号。後の節で説明）に直す |
> | 数値の項目からも攻撃される | 引用符で囲まない場所では、`1001 OR 1=1` のように、引用符なしで条件を足せる | 数値も、プレースホルダーで渡す |
> | 画面で検査しているのに、攻撃される | リクエストは、画面を通さずに送れる | 画面の検査とは別に、サーバーのコードを直す |

## どのような被害が出るか

| 加えられるもの | 被害 |
| --- | --- |
| いつも成り立つ条件 | 他人の行が返る。`UPDATE` なら全員の行が変わる |
| コメントの記号 | 後ろの条件が消える |
| 別の `SELECT` | 関係のないテーブルを読まれる |
| 2つ目の文（受け付ける場合） | 行の書き換えや、テーブルの削除 |

![パスワードが違えばログインできないが、名前にコメントの記号を加えると、パスワードの条件がコメントになって消え、管理者としてログインできることと、名前だけを値として渡して行を取り出し、パスワードはアプリの中でハッシュと照合する形を示した図](scene:sqli-login)

パスワードの保存と照合は、[認証と認可](topic:auth)で扱います。

![注文の一覧に、UNIONで利用者のテーブルの行がつながり、メールアドレスが注文として並ぶことを示した図](scene:sqli-union)

### 値が画面に出ない場合

![登録済みかどうかだけを答える画面に条件を加え、答えの変化や、応答にかかった時間から、パスワードのハッシュを1文字ずつ当てることを順に示した図](scene:sqli-blind)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `SELECT` しか使わない画面から、データを書き換えられる | PostgreSQLでは、SQLと値を分けずに送ると、[1回で複数の文を実行できる](https://www.postgresql.org/docs/16/protocol-flow.html) | 読むだけの画面も、プレースホルダーに直す |

## プレースホルダーが効く理由

プレースホルダーは、値が入る場所を示す記号です。`?`、`%s`、`$1` など、ライブラリによって違います。

```python
db.execute(
    "SELECT id, item FROM orders"
    " WHERE user_id = ? AND item = ?",
    (user_id, item),
)
```

![連結では入力の中のORを含めて条件の形が決まり、プレースホルダーでは先に形を決めてから値を入れることを、条件の木の形で比べた図](scene:sqli-tree)

### 値を組み込む場所

![データベース側で組み込む場合はSQLと値を別のメッセージで送り、ライブラリが組み込む場合は引用符を文字と分かる形に変えて1つのSQLにして送ることを比べた図](scene:sqli-binding)

| 組み込む場所 | ライブラリの例 |
| --- | --- |
| データベース | [node-postgres](https://node-postgres.com/features/queries)（値を渡したとき）、Pythonの[psycopg 3](https://www.psycopg.org/psycopg3/docs/basic/from_pg2.html#server-side-binding) |
| ライブラリ | psycopg2、PHPのPDO（[MySQLでの初期設定](https://www.php.net/manual/en/ref.pdo-mysql.php)） |

どちらでも防げますが、IPA（情報処理推進機構）は、原理的に問題が起きなくなる、[データベース側の方式のほうが優れている](https://www.ipa.go.jp/security/vuln/websecurity/sql.html)としています。

> | 避ける | すること |
> | --- | --- |
> | 入力の `'` を、自分のコードで `''` に変える（[データベースの設定で必要な変換が変わり、漏れる](https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html)） | ライブラリのプレースホルダーに任せる |
> | `'%s'` のように、プレースホルダーを引用符で囲む（[攻撃されるおそれがある](https://docs.djangoproject.com/en/5.2/topics/db/sql/#passing-parameters-into-raw)） | 引用符を付けずに書く |
> | JSONから取り出した値を、型を見ずに渡す（オブジェクトを[`列 = 値` の形に変えるライブラリ](https://github.com/mysqljs/sqlstring#escaping-query-values)があり、条件が変わる） | 文字列か数値であることを、先に確かめる |

## 値として渡せないもの

列名、テーブル名、`ASC` と `DESC` は、[プレースホルダーでは渡せません](https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html)。

![並び順の列をプレースホルダーで渡すと並び替わらず、コードに書いた一覧から選ぶと並び替わり、一覧にない入力は既定の順になることを示した図](scene:sqli-order-by)

商品名の配列 `items`（1件以上）は件数分の `?` で渡し、並び順は一覧から選ぶ例です。

```python
SORTS = {"price": "price DESC", "new": "id DESC"}
order = SORTS.get(request.args.get("sort"), "id")
marks = ",".join("?" * len(items))

db.execute(
    "SELECT id, item FROM orders"
    f" WHERE item IN ({marks}) ORDER BY {order}",
    items,
)
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `IN (?)` に `本,靴` を渡すと、0件になる | 全体が、1つの値になる | 件数の分だけプレースホルダーを並べる。PostgreSQLなら、`= ANY($1)` に配列を渡す |
> | 渡す配列が空のときだけ、エラーになる | PostgreSQLでは、`IN ()` が構文エラーになる | 空なら、SQLを実行せずに0件を返す |
> | `10%` の検索で、「100円引き」も見つかる | `LIKE` では、値の中の `%` と `_` も記号として働く | `\`、`%`、`_` の前に `\` を付けて渡す。SQLiteでは、`ESCAPE '\'` も書く |

## ORMでSQLを書くとき

ORMは、テーブルの行を、コードの[オブジェクト](topic:object-oriented)として扱うライブラリです。

![Rails、Django、Prismaのそれぞれで、条件やSQLを文字列で受け取る機能に入力を連結する危険な書き方と、値として分けて渡す安全な書き方を並べて比べた図](scene:sqli-orm)

書き方は、[Rails](https://guides.rubyonrails.org/security.html#sql-injection)、[Django](https://docs.djangoproject.com/en/5.2/topics/db/sql/)、[Prisma](https://www.prisma.io/docs/orm/prisma-client/using-raw-sql/raw-queries#sql-injection-prevention)の公式文書にあります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | SQLを文字列で書いていないのに、攻撃される | 利用者のJSONを、そのまま検索条件として渡している。Djangoでは、[この形で成立する問題](https://www.djangoproject.com/weblog/2025/nov/05/security-releases/)が修正された | 受け付ける項目名をコードに書き、値だけを取り出す。ライブラリも更新する |

## 保存した値を後で使うとき

![名前の欄に登録したSQLの一部が、登録では値のまま保存され、夜間の集計で連結されて初めて条件になり、全員の行が返るため、SQLを組み立てるところで防ぐことを順に示した図](scene:sqli-stored)

> | 避ける | すること |
> | --- | --- |
> | 「データベースから読んだ値」「社内の画面だけで使う値」を、連結してよいと判断する | 値の出どころで分けず、すべてプレースホルダーで渡す |
> | ストアドプロシージャ（データベースに保存した処理）を使えば安全だと考える | 中で文字列を連結して実行していれば[同じ問題が起きる](https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html)ため、中のSQLも直す |

## 漏れたときの被害を小さくする

### 接続するユーザーの権限

![管理者で接続するとすべてのテーブルと削除に届き、アプリ用のユーザーでは許可していない給与のテーブルと削除が断られ、注文と利用者のテーブルは読まれることを示した図](scene:sqli-privilege)

アプリ用のユーザー `app` に、注文の読み書きを許可します。テーブルの定義を変えるマイグレーションは、別のユーザーで行います。

```sql
GRANT SELECT, INSERT, UPDATE ON orders TO app;
```

PostgreSQLの `SERIAL` の列で番号を振るなら、[番号を作るシーケンスにも `USAGE` を許可](https://www.postgresql.org/docs/16/sql-grant.html)します。

### エラーの見せ方

![攻撃のSQLで起きたエラーの文に、パスワードのハッシュが含まれ、全文を画面に出すと攻撃者に読まれることと、全文をログに残して番号だけを画面に出すとエラーからは読まれないこと、連結が残っていれば答えの違いや時間で読まれることを示した図](scene:sqli-error)

## 見つけて、直し、確かめる

> 1. 連結しているSQLを検索します。変数に組み立ててから渡す箇所は見つからないため、`execute` や `raw` の呼び出し元もたどります。
> 2. [CodeQL](https://codeql.github.com/codeql-query-help/python/py-sql-injection/)などの静的解析（実行せずに調べる方法）で、入力がSQLに届く経路を探します。
> 3. プレースホルダーか、コードに書いた一覧に直します。
> 4. 引用符を含む値で、テストを追加します。
>
> ```bash
> git grep -nE "(SELECT|UPDATE|DELETE|WHERE|ORDER BY) .*(['\"] *[+%]|\{)"
> ```
>
> ```python
> @pytest.mark.parametrize(
>     "item", ["O'Reilly", "' OR '1'='1"])
> def test_入力した文字のまま検索する(item):
>     add_order(id=1, user_id=42, item=item)
>     add_order(id=2, user_id=43, item="靴")
>     res = client.get(
>         "/orders", query_string={"item": item})
>     assert res.status_code == 200
>     assert res.json == [1]
> ```

直す前のコードでは、1つ目の値で500が返り、2つ目の値で他人の注文2も返って、どちらも失敗します。

### 攻撃されたおそれがあるとき

> 1. 該当する機能を止めます。サーバーの電源を切る、作り直すなど、[記録を消す操作はしません](https://www.ipa.go.jp/security/sme/f55m8k0000001wpz-att/outline_guidance_incident.pdf)。
> 2. アクセスログ、アプリのログ、データベースのログを、別の場所に保存します。
> 3. 接続に使うユーザーの権限から、読まれた・変えられたおそれのあるテーブルを挙げます。
> 4. 連結を直してから公開し、漏れたおそれのあるパスワードやAPIキーを変えます。
> 5. 個人データが漏れたおそれがあれば、[個人情報保護委員会に報告](https://www.ppc.go.jp/personalinfo/legal/leakAction/)します。

### 同じ形の問題

入力の連結は、SQLのほかでも問題になります。HTMLは[XSS](topic:xss)、接続先のURLは[SSRF](topic:ssrf)で扱います。

| 渡し先 | 起きること | 防ぎ方 |
| --- | --- | --- |
| OSのコマンド | 別のコマンドを実行される | コマンドの文字列を解釈する[シェルを使わず](https://www.ipa.go.jp/security/vuln/websecurity/os-command.html)、引数を配列で渡す |
| ファイルのパス | `../` で、別のファイルを読まれる | [入力をファイル名に使わず](https://www.ipa.go.jp/security/vuln/websecurity/parameter.html)、IDから決める |
