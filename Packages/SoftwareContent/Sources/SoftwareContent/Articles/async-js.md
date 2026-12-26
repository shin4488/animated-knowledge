# JavaScriptの非同期処理

応答を待つ間に、ほかの処理を進める仕組みです。コードが動く順番と、画面が固まる、エラーが消える、古い結果で上書きされるといった不具合の防ぎ方を扱います。

## 待つ間に、ほかの処理を進める

JavaScriptのコードは、ふつう1つのスレッド（処理を順に進める単位）で、1つずつ動きます。

![スレッドを止めて応答を待つとクリックの反応が遅れ、スレッドを空けて待つと、応答を待つ間にすぐ反応できることを比べた図](scene:async-benefit)

応答を待つ処理は、コードを動かすスレッドの外側で行われます。そのため、スレッドは[応答を待つ間も止まりません](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Execution_model#never_blocking)。代わりに、コードが書いた順には動かなくなり、次の不具合が起きます。

| 不具合 | 原因 | 直し方 |
| --- | --- | --- |
| 順番が入れ替わる | 待つ処理の続きが、後から動く | `await`（結果を待つ書き方）でつなぐ |
| 二重に送信される | 待つ間に、ほかの処理が動く | 待つ前に、状態を変える |
| 画面が固まる | 重い計算が、スレッドを占有する | 区切るか、別のスレッドに移す |
| エラーが消える | 失敗を受け取るコードがない | `try` の中で `await` する |
| 古い結果が表示される | 応答が、送った順に届かない | 前の通信を取り消す |

## 実行の順番

呼び出し中の関数の積み重ねを、コールスタックと呼びます。これが空になると、マイクロタスクとタスクの、2つの待ち行列（キュー）から次の処理を取り出します。図の `log` は `console.log` です。`setTimeout` は、指定時間の後に処理を動かす関数です。Promiseは結果を後で受け取るための値で、`then` に続きの処理を渡します。

![log A、setTimeout、Promiseのthen、log Dを順に実行すると、Bの処理はタスク、Cの処理はマイクロタスクの待ち行列に入り、A、D、C、Bの順に出力されることを示した図](scene:async-order)

| 順 | 動くもの | 例 |
| --- | --- | --- |
| 1 | 今のコードを、最後まで | 関数の呼び出し |
| 2 | マイクロタスクを、[待ち行列が空になるまで](https://developer.mozilla.org/en-US/docs/Web/API/HTML_DOM_API/Microtask_guide/In_depth) | `then`、`await` の続き |
| 3 | タスクを1つ。終わったら2に戻る | `setTimeout`、クリック |

動いている途中のコードに、別の処理が[割り込むことはありません](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Execution_model#run-to-completion)。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `setTimeout(f, 0)` の `f` が、すぐに動かない | 今のコードとマイクロタスクが、先に動く | 時間ではなく、`await` で前の処理の完了を待つ |
> | 環境によって、動く順番が変わる | 別々の待ち行列や、別々の通信の順番に頼っている | 順番が必要な処理は、`await` でつなぐ |

## await で中断する

`async` を付けた関数は、Promiseをすぐに返します。

![loadを呼ぶとその場で1が出力され、awaitでloadだけが中断して呼び出した側が2を出力し、応答が届くと続きがマイクロタスクの待ち行列を経て動き、3を出力する図](scene:async-await)

呼び出した側も結果を待つなら、`await load()` と書きます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 画面に `[object Promise]` と出る | `await` を付けずに、Promiseをそのまま使った | 値を使う前に `await` を付ける |
> | 全件の保存が終わる前に、「完了」と出る | [`forEach` は、Promiseを待たない](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Array/forEach) | `for...of` の中で `await` する |
> | `if (isAdmin())` が、常に真になる | `async` 関数が返すPromiseは、真と判定される | `if (await isAdmin())` と書く |

## 待つ間に、状態が変わる

割り込まれないのは、`await` までの間だけです。

![awaitの後で送信中の印をtrueにすると、待つ間に2回目の送信もfalseを見て注文が2件になり、awaitの前にtrueにすると2回目がtrueを見て送信をやめることを比べた図](scene:async-interleaving)

```js
async function submit() {
  if (sending) return;
  sending = true;
  try {
    await checkStock();
    await sendOrder();
  } finally {
    sending = false;
  }
}
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 画面で防いでも、注文が2件になる | 別のタブや、通信の再送からも届く | サーバー側でも、[一意制約](topic:transaction)（同じ値の登録を断るDBの設定）で防ぐ |
> | トークン（ログインを示す値）の更新が、同時に何回も呼ばれる | 結果が届く前に、ほかの処理も更新を始める | 結果ではなく、Promiseを変数に入れて共有する（`token ??= refresh()` は、空のときだけ呼ぶ）。失敗したら、空に戻す |
> | 足したはずの件数が、足りない | 読んだ値に、`await` の後で足している | `await` の後で、値を読み直してから足す |

## 重い処理は、`async` でも速くならない

`async` を付けても、計算は同じスレッドで動きます。空いた時間を使えるのは、待つだけの処理です。

![1秒の計算を続けた場合と、await nullで区切って続きがマイクロタスクとして先に動く場合は、クリックの反応まで約900ミリ秒かかり、setTimeoutで区切ると、続きもタスクになり、間にクリックが動いて約50ミリ秒で反応することを比べた図](scene:async-blocking)

`await` の続きはマイクロタスクなので、タスクであるクリックより先に動きます。`setTimeout` の続きは、クリックと同じタスクです。

図は、50ミリ秒の計算を20回行い、開始の100ミリ秒後にボタンを押した測定です。`setTimeout` で区切ると、合計の時間は約1,000ミリ秒から約1,070ミリ秒に延びました。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 一覧を絞り込むと、文字の入力が遅れて表示される | [50ミリ秒を超えるタスク](https://web.dev/articles/optimize-long-tasks)が、画面を止めている | 一度に扱う件数を減らす。残りは `setTimeout` で区切る |
> | 区切っても、計算そのものが遅い | 計算の量は減らない | [Web Worker](https://developer.mozilla.org/en-US/docs/Web/API/Web_Workers_API/Using_web_workers)に移し、別のスレッドで計算する |

### サーバーでは、ほかの利用者を待たせる

サーバーでJavaScriptを動かすNode.jsでは、[すべてのリクエストの処理が、同じスレッドで動きます](https://nodejs.org/en/learn/asynchronous-work/dont-block-the-event-loop)。図の `pbkdf2` は、パスワードのハッシュ（元に戻せない値）を計算する関数です。

![利用者Aの重い計算をpbkdf2Syncで行うと、利用者Bの軽い処理はスレッドが空くまで約200ミリ秒待たされ、pbkdf2で別のスレッドに任せると約2ミリ秒で返ることを比べた図](scene:async-blocked-server)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | アクセスが増えると、全員の応答が遅れる | リクエストの処理で、`readFileSync`（ファイルを読む関数）などを使っている | `Sync` の付かない関数を使う |
> | 大きなデータを受け取ると、全体が止まる | `JSON.parse` の時間は、データの大きさで増える | 受け取る大きさに、上限を付ける |

## まとめて待つ

互いの結果を使わない通信は、同時に送れます。

![3つの通信を1つずつawaitすると合計の600ミリ秒、Promise.allでまとめて待つといちばん遅い300ミリ秒で終わり、注文の番号で明細を取るように前の結果を使う通信はまとめられないことを示した図](scene:async-parallel)

```js
const [user, orders, news] = await Promise.all([
  getUser(), getOrders(), getNews(),
]);
```

結果は、渡した順に並びます。

| 書き方 | 1つが失敗したとき |
| --- | --- |
| `Promise.all` | すぐに失敗になる。[ほかの処理は取り消されない](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Promise/all) |
| `Promise.allSettled` | すべての終わりを待ち、成功と失敗を分けて返す |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `catch` があるのに、Node.jsのプロセス（実行中のプログラム）が終わる | 2つを先に始めて順に `await` すると、1つ目を待つ間に起きた2つ目の失敗を受け取れない | 始めたものは、すぐに `Promise.all` へ渡す |

### 同時に送る数を制限する

件数が増えるものを `Promise.all` に渡すと、すべてを一度に送ります。

![同時に2件まで受け付けるサーバーに6件を一度に送ると4件が429で断られ、送る枠を2つにして空いたら次を送ると6件とも成功することを比べた図](scene:async-limit)

> 図の「枠」は、次のコードで作れます。
>
> ```js
> async function mapLimit(items, limit, work) {
>   const results = [];
>   let next = 0;
>   async function run() {
>     while (next < items.length) {
>       const i = next++;
>       results[i] = await work(items[i]);
>     }
>   }
>   await Promise.all(
>     Array.from({ length: limit }, run)
>   );
>   return results;
> }
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 1件の失敗で、残りの結果も受け取れない | `work` の失敗が、全体の失敗になる | `work` の中で `catch` し、失敗も結果として返す |
> | 数を制限しても、時間がかかる | 1件ずつ取得するAPIを、件数の分だけ呼んでいる | まとめて取得するAPIがあれば、1回で呼ぶ |

## エラーが消える

`try` と `catch` で受け取れるのは、`try` の中で `await` したPromiseの失敗です。

![awaitを付けないと「保存しました」と表示してtryを抜けた後に失敗し、catchに届かず受け取り手がなくなり、awaitを付けると失敗が例外としてcatchに届くことを比べた図](scene:async-lost-error)

Node.jsは、受け取られなかった失敗があると、初期設定では[プロセスを終了します](https://nodejs.org/api/cli.html#--unhandled-rejectionsmode)。ブラウザの画面は、そのまま動きます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 失敗したのに、「保存しました」と出る | `await` を書き忘れた | [`no-floating-promises`](https://typescript-eslint.io/rules/no-floating-promises/) などのlint（コードの検査ツール）で見つける |
> | 500が返っても、`catch` に入らない | 通信する関数の[`fetch` は、404や500では失敗にならない](https://developer.mozilla.org/en-US/docs/Web/API/Window/fetch) | `if (!res.ok) throw new Error(res.status)` を書く |
> | 失敗した後も、読み込み中の表示が残る | 成功したときにだけ、表示を消している | 表示を消す処理を、`finally` に書く |

## 古い応答で上書きされる

[HTTP](topic:http)の応答は、送った順に届くとは限りません。

![to、tokyoの順に検索を送ると、tokyoの結果が先に届いて表示された後、toの結果が遅れて届き、入力欄と合わない古い結果で上書きされる図](scene:async-stale-response)

### 前の通信を取り消す

`AbortController` を使うと、送った通信を取り消せます。取り消しは、`fetch` に渡した `signal` で伝わります。

![次の検索を送る前に前の検索をabortで取り消すと、前のfetchはAbortErrorで終わってtokyoの結果だけが表示されるが、サーバーで始まった処理は続くことがあると示した図](scene:async-abort)

```js
let controller;

async function search(word) {
  controller?.abort();
  controller = new AbortController();
  const { signal } = controller;
  const q = encodeURIComponent(word);
  try {
    const res = await fetch(`/search?q=${q}`, { signal });
    if (!res.ok) throw new Error(res.status);
    show(await res.json());
  } catch (e) {
    if (e.name !== "AbortError") showError(e);
  }
}
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 開発環境では起きない | 応答が速く、順番が入れ替わらない | 先に送ったほうの応答を、わざと遅らせて試す |
> | 別の画面に移った後に、前の画面の結果が出る | 前の画面の通信が、残っている | 画面を閉じるときに `abort()` を呼ぶ |
> | 応答が来ないまま、待ち続ける | 待つ時間の上限がない | [`AbortSignal.timeout`](https://developer.mozilla.org/en-US/docs/Web/API/AbortSignal/timeout_static) で上限を決める。取り消しと併用するなら、`AbortSignal.any` でまとめる |
> | 取り消せない処理の結果で、上書きされる | `signal` を受け取らない関数を使っている | 始めた順に番号を付け、最新の番号でなければ捨てる |
> | 通信を取り消したのに、サーバー側では登録されている | 取り消せるのは、応答を待つことだけ | 結果をサーバーに問い合わせてから、やり直す |

## ブラウザとNode.jsの違い

順番の決まりは同じですが、周りの仕組みが違います。

| 比べる点 | ブラウザ | Node.js |
| --- | --- | --- |
| タスクの例 | クリック、タイマー | リクエストの受信、タイマー |
| 画面の更新 | タスクの合間に行う | ない |
| 受け取られなかった失敗 | コンソールに出る | プロセスが終わる |
| 重い計算を移す先 | Web Worker | `worker_threads` |
| Node.jsだけの待ち行列 | なし | [`process.nextTick`](https://nodejs.org/en/learn/asynchronous-work/event-loop-timers-and-nexttick)（今の処理の直後に動く） |

> 原因の分からない不具合は、次の順に調べます。
>
> 1. コンソールかサーバーのログで、受け取られなかった失敗を探します。
> 2. `async` 関数を呼ぶ行のすべてに、`await` か `catch` があるかを見ます。
> 3. 開発者ツールの「ネットワーク」タブで、送った順と届いた順を比べます。
> 4. 「パフォーマンス」で記録し、長く続くタスクを探します。
