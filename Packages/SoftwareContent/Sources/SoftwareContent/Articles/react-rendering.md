# Reactの描画

Reactは、画面を作るJavaScriptのライブラリです。state（画面の元になる、変わる値）を変えてから画面が変わるまでの動きと、更新した値が古いまま見える、入力欄の中身が別の行にずれる、通信が止まらない、入力が遅いといった不具合の原因と直し方を説明します。

## 状態から画面を作る

![カートの個数が画面の3か所に出るとき、1か所ずつ書き換えると書き忘れたボタンだけが古い値のまま残り、Reactではstateだけを変えると関数がもう一度呼ばれて3か所がそろうことを比べた図](scene:react-why)

| 用語 | 意味 |
| --- | --- |
| コンポーネント | 画面の一部を返す関数 |
| state | コンポーネントが覚えておく、変わる値。`useState` で作り、`setCount` などの関数で変える |
| props | 親のコンポーネントから渡される値 |
| DOM | ブラウザが持つ、画面の要素のデータ |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 配列に足したのに、画面が変わらない | `items.push(x)` では、配列そのものは同じ。[変わっていないと判定される](https://ja.react.dev/reference/react/useState#ive-updated-the-state-but-the-screen-doesnt-update) | 新しい配列を渡す。`setItems([...items, x])` |
> | 合計が、明細と食い違う | 計算で出せる値を、別のstateにも入れている | [stateにせず](https://ja.react.dev/learn/choosing-the-state-structure#avoid-redundant-state)、呼ばれるたびに計算する |

## stateを変えてから、画面が変わるまで

コンポーネントを呼び出すことを[レンダー](https://ja.react.dev/learn/render-and-commit)、違いをDOMに反映することをコミットと呼びます。

![setCountを呼ぶと更新が予約され、クリックの処理が終わった後にReactがCartを呼び、前回と今回の結果を比べて、違っていた合計の文字だけをDOMに反映することを順に示した図](scene:react-steps)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 画面を見ているだけで、保存や計測の通信が何度も飛ぶ | コンポーネントの本体に書いた処理は、呼ばれるたびに動く | 本体では[計算だけ](https://ja.react.dev/learn/keeping-components-pure)を行う。操作に応じた処理は、`onClick` などの関数に書く |
> | 開発環境でだけ、ログが2回ずつ出る | 開発用の検査機能 [`StrictMode`](https://ja.react.dev/reference/react/StrictMode) が、計算以外の処理を見つけるために、2回呼ぶ | 本番では1回になる。外さずに、2回呼ばれても同じ結果になるように書く |

## 呼ばれるコンポーネントの範囲

![最初の表示ではAppから下のすべてが呼ばれ、Cartのstateを変えるとCartから下の5つだけが呼ばれて、画面が変わるのは結果が違ったTotalだけであることを、コンポーネントの親子の図で示した図](scene:react-tree)

呼ばれるきっかけは、次の3つです。表のcontextは、離れた子孫に、propsを使わずに値を渡す仕組みです。

| 呼ばれるきっかけ | 補足 |
| --- | --- |
| 自分のstateが変わった | 前と同じ値なら、更新は無視される |
| 親が呼ばれた | propsが同じでも、呼ばれる |
| 使っているcontextの値が変わった | 途中のコンポーネントが呼ばれなくても、[呼ばれる](https://ja.react.dev/reference/react/memo#updating-a-memoized-component-using-a-context) |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 1文字打つたびに、画面のすべてが呼ばれる | 入力欄のstateを、いちばん上のコンポーネントに置いている | stateを、[使う場所の近くに移す](https://ja.react.dev/reference/react/memo#should-you-add-memo-everywhere)。入力欄だけのコンポーネントに分ける |

## 更新した直後は、古い値が見える

stateの値は、[1回の呼び出しの中では変わりません](https://ja.react.dev/learn/state-as-a-snapshot)。

![setCountは更新を予約するだけなので直後のconsole.logには0が出て、関数がもう一度呼ばれるとcountと画面が1になることを、コードの行ごとに示した図](scene:react-snapshot)

### 続けて更新する

![setCount(count + 1)を3回呼ぶと「1にする」予約が3つ並んで次のcountは1になり、c => c + 1を渡すと「1を足す」予約が順に反映されて3になることを比べた図](scene:react-batch)

`createRoot`（表示の起点を作る関数）を使うReact 18以降では、`await` で待った後や、`setTimeout` で遅らせた後の更新も、[まとめて反映されます](https://ja.react.dev/blog/2022/03/29/react-v18#new-feature-automatic-batching)。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 更新した値を送ったつもりが、1つ前の値が届く | `setCount` の直後に、`count` を読んで送っている | 先に変数に入れ、両方で使う。`const next = count + 1` |
> | 通信を待つ間に足した分が、消える | `await` の後でも、`count` は、押したときの値のまま | 前の値を受け取る関数を渡す。`setCount(c => c + 1)` |

## `key` で、前回の行と対応させる

Reactは、前回と今回の結果を、[親子関係の中での位置](https://ja.react.dev/learn/preserving-and-resetting-state)で対応させます。一覧の行は、`key` で対応させます。

![前回と今回の一覧を並べ、配列の番号をkeyにすると、りんごの行に入力した「2個」が同じ番号のバナナの行に付き、商品のIDをkeyにすると、並びを逆にしてもりんごの行に付いたままになることを比べた図](scene:react-key)

行のコンポーネントが持つstateも、同じようにずれます。`key` を書かないと、[配列の番号が使われます](https://ja.react.dev/learn/rendering-lists#why-does-react-need-keys)。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 1行足すと、ほかの行の入力まで消える | `key` を、呼び出しのたびに `Math.random()` の乱数で作っている。毎回、別の行とみなされる | データのIDを使う。なければ、行を足すときに作り、データと一緒に持つ |
> | 編集する人を切り替えても、前の人の入力が残る | 同じ位置に、同じコンポーネントがある | `<Edit key={user.id} />` と書き、[人ごとに作り直させる](https://ja.react.dev/learn/preserving-and-resetting-state#resetting-a-form-with-a-key) |
> | 1文字打つたびに、入力欄のフォーカスが外れる | コンポーネントの中で、別のコンポーネントを定義している。毎回、[違う種類とみなされる](https://ja.react.dev/learn/preserving-and-resetting-state#different-components-at-the-same-position-reset-state) | 定義を、外に出す |

## `useEffect` で、外部と合わせる

`useEffect` は、接続、タイマー、通信など、[Reactの外にあるもの](https://ja.react.dev/learn/synchronizing-with-effects)を、stateに合わせるために使います。2つ目の引数に並べた値（依存）を前回と比べ、1つでも違うときに動きます。次に動く前と、画面から消えるときに動く処理を、後始末と呼びます。

![部屋を開くとDOMに反映した後でAに接続し、部屋を変えるとAから切断してからBに接続し、部屋が同じなら動かず、チャットを閉じるときにBから切断することを順に示した図](scene:react-effect-order)

### 止まらなくなる条件

依存に書いた値が、呼び出しのたびに変わり、その中でstateも変えると、[止まりません](https://ja.react.dev/reference/react/useEffect#my-effect-keeps-re-running-in-an-infinite-cycle)。2つ目の引数を省いたときも、同じです。

![呼び出しの中で作ったoptionsを依存に書くと、通信、stateの更新、もう一度の呼び出し、前回との比較が止まらずに回り、useEffectの関数の中で作って依存を空にすると1回で終わることを示した図](scene:react-effect-loop)

図の回数は、手元のサーバーで試した例です。

### 後始末を書く

後始末は、`useEffect` に渡した関数から、関数として返します。通信では、古い応答を捨てるために使います。応答の順番が入れ替わる仕組みは、[JavaScriptの非同期処理](topic:async-js)で扱っています。

```js
useEffect(() => {
  let ignore = false;
  getUser(id).then(user => {
    if (!ignore) setUser(user);
  });
  return () => { ignore = true; };
}, [id]);
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 前に選んだ人の情報に、戻ってしまう | 遅れて届いた、古い応答で上書きした | 上のコードのように、後始末で印を付けて捨てる |
> | 値を変えても、前の値で動き続ける | 使っている値を、依存に書いていない | [lint](https://ja.react.dev/reference/eslint-plugin-react-hooks/lints/exhaustive-deps)（コードの検査ツール）で見つける |
> | 画面を開き直すたびに、同じ処理が増える | タイマーや接続を、止めていない | `return () => clearInterval(timer)` のように、始めたものを止める |
> | 開発環境でだけ、通信が2回飛ぶ | `StrictMode` が、後始末の漏れを見つけるために、[1回多く動かす](https://ja.react.dev/reference/react/StrictMode#fixing-bugs-found-by-re-running-effects-in-development) | 後始末があれば、そのままでよい |

## 遅いときは、測ってから直す

操作の遅れを感じないなら、呼び出しを[減らす必要はありません](https://ja.react.dev/reference/react/memo#should-you-add-memo-everywhere)。遅い操作は、ブラウザの拡張機能 [React DevTools](https://ja.react.dev/learn/react-developer-tools)の、時間を測る「Profiler」で記録します。

![1文字打ったときの記録でListに35ミリ秒かかり、親が呼ばれたことが理由だと分かり、Listを省いた後は文字が出るまでの時間が約100ミリ秒から約35ミリ秒になることを示した図](scene:react-profile)

図の時間は、処理速度を4分の1に落としたChromeで、計測用のビルドを動かした例です。文字が出るまでの時間には、Reactが比べる時間や、ブラウザが描く時間も入ります。

> 1. Profilerの設定で「Record why each component rendered while profiling」をオンにします。
> 2. 記録を始め、遅い操作を1回だけ行って、止めます。
> 3. [幅の広い帯](https://legacy.reactjs.org/blog/2018/09/10/introducing-the-react-profiler.html)を選び、呼ばれた理由を見ます。
> 4. 次の表から対応を1つだけ試し、同じ操作でもう一度測ります。
> 5. 帯が短いのに遅いなら、開発者ツールの「パフォーマンス」で、React以外の処理を調べます。
>
> | 表示される理由 | 対応 |
> | --- | --- |
> | The parent component rendered. | 親のstateを下に移すか、`memo`（propsが同じなら呼び出しを省く関数）で包む |
> | Props changed | 値が同じなら、毎回作らずに、同じものを渡す |
> | Context changed | contextを読む部分を、別のコンポーネントに分ける |
> | Hooks changed | 自分のstateなどが変わった。表示する件数を減らすか、後に回す（次の節） |

### 呼び出しを省く

![memoを使わないとpropsが同じでもListと5,000行が呼ばれ、memoで包むと省かれ、呼び出しのたびに作り直した関数を渡すと省かれず、関数をuseCallbackで包むと再び省かれることを、前回と今回のpropsを比べて示した図](scene:react-memo)

[React Compiler](https://ja.react.dev/learn/react-compiler/introduction)は、この省略を、ビルドのときに自動で加えるツールです。[2025年10月に1.0が出て](https://ja.react.dev/blog/2025/10/07/react-compiler-1)、React 17以降で使えます。新しいコードでは、手で `memo` などを書くより、[Compilerに任せる](https://ja.react.dev/learn/react-compiler/introduction#what-should-i-do-about-usememo-usecallback-and-reactmemo)ことが勧められています。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `memo` を付けたのに、呼ばれる | 渡しているオブジェクトや関数を、毎回作っている | 値は `useMemo`、関数は `useCallback` で包むか、コンポーネントの外に出す |
> | React Compilerを入れても、最初の表示が遅い | 省けるのは、[主に2回目からの呼び出し](https://ja.react.dev/learn/react-compiler/introduction#what-kind-of-memoization-does-react-compiler-add) | 一度に表示する件数を減らす |

## 省けない呼び出しは、後に回す

打った文字で一覧を絞り込むときは、一覧の呼び出しを省けません。React 18で入った `useDeferredValue`（値の反映を後に回す関数）を使うと、[入力欄を先に描けます](https://ja.react.dev/reference/react/useDeferredValue#deferring-re-rendering-for-a-part-of-the-ui)。

![入力欄と一覧を一緒に描くと文字が出るまで約400ミリ秒かかり、useDeferredValueで一覧を後に回すと、次の文字が来たときに描きかけの一覧を捨てて、約20ミリ秒で文字が出ることを比べた図](scene:react-deferred)

図は、1行に1ミリ秒かかる一覧を200行描き、2文字目を0.1秒後に打った例です。

```jsx
const List = memo(SlowList);

function Search() {
  const [text, setText] = useState("");
  const query = useDeferredValue(text);
  return (
    <>
      <input
        value={text}
        onChange={e => setText(e.target.value)}
      />
      <List query={query} />
    </>
  );
}
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `useDeferredValue` を使っても、入力が遅い | 一覧が `memo` で包まれておらず、先に描く回でも呼ばれる | 一覧を `memo` で包む |
> | 1文字ごとに、検索の通信が飛ぶ | 後に回すのは描画だけで、[通信は減らない](https://ja.react.dev/reference/react/useDeferredValue#caveats) | 入力が止まるまで待ってから、送る |
> | 数千行の一覧で、まだ遅い | DOMの変更と、ブラウザの描画にも、行の数だけ時間がかかる | 見えている行だけを描くか、ページに分ける |
