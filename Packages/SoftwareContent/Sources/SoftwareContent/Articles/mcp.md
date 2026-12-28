# MCP

AIのアプリが外部のツールやデータを使うときの、やり取りの形式をそろえるための標準（Model Context Protocol）です。だれが何を決めるか、メッセージの中身、バージョンによる違い、動かす場所の選び方、権限の絞り方、信用できないサーバーへの備え、作るかどうかの決め方までを扱います。

## つなぐ処理の数を減らす

![3つのAIのアプリと4つの接続先をつなぐ例で、形式がばらばらだとつなぐ処理が12個要り、MCPの形式にそろえるとアプリの側の3個と接続先の側の4個で済み、接続先に配送を足すときも1つ作れば3つのアプリで使えることを比べた図](scene:mcp-why)

[MCP](https://modelcontextprotocol.io/specification/2026-07-28)が決めているのは、やり取りの形式です。注文を探すなどの中身の処理は、接続先ごとに「MCPサーバー」というプログラムに書きます。

## だれが、何を決めるか

AIのモデルが、質問に合うツール（モデルから呼び出せる関数）を選ぶ仕組みは、[AIエージェント](topic:ai-agent)で扱います。

![アプリがMCPサーバーからツールの一覧を受け取り、質問と一緒にモデルに渡し、モデルが説明を読んでget_orderを選び、アプリが引数と権限を確かめ、要るときは人の承認も得てからサーバーに実行を頼み、サーバーが調べた「発送済み」という結果をモデルに渡す図](scene:mcp-flow)

| 決めること | 決めるもの |
| --- | --- |
| ツールの一覧を渡す形式と、呼び出す形式 | MCP |
| 次にどのツールを使うか | モデル |
| どのサーバーにつなぐか、ツールを実行してよいか | アプリと利用者 |
| 頼まれた操作を、その利用者に許可してよいか | サーバー |

### サーバーごとに分けてつなぐ

![ホストと呼ばれるAIのアプリの中に、注文サーバー用と配送サーバー用の部品（クライアント）があり、注文サーバーには注文番号1001だけが届いて会話の全文はアプリに残り、返ってきた荷物番号T-55は、アプリを通って配送サーバーに届くことを示した図](scene:mcp-roles)

仕様の[設計の方針](https://modelcontextprotocol.io/specification/2026-07-28/architecture#design-principles)では、会話の全文をサーバーに渡しません。この方針を守るのは、アプリです。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | つなぐサーバーを増やすと、ツールの選び間違いが増える | すべてのツールの定義を、モデルに読ませている | 仕事で使うツールだけを渡すか、[必要になったときに探して渡す](https://modelcontextprotocol.io/docs/2026-07-28/develop/clients/client-best-practices#progressive-tool-discovery) |

## メッセージの中身

![呼び出しのJSONに、番号、してほしいこと、ツールの名前、引数、バージョン、アプリができることが入り、結果にも同じ番号が付き、失敗には、引数の値などの誤りをモデルに渡して直させるisErrorと、ツールの名前やメッセージの形が違うときに返り、アプリの処理を調べるerrorの2つがあることを示した図](scene:mcp-message)

メッセージの形式は、JSONで関数を呼び出すための[JSON-RPC](https://www.jsonrpc.org/specification)です。図の呼び出しの全体は、次のとおりです。

```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "tools/call",
  "params": {
    "name": "get_order",
    "arguments": {
      "order_id": "1001"
    },
    "_meta": {
      "io.modelcontextprotocol/protocolVersion":
        "2026-07-28",
      "io.modelcontextprotocol/clientCapabilities":
        {}
    }
  }
}
```

`_meta` は、呼び出しに添える情報です。`clientCapabilities` には、[利用者に質問する画面を出せる](https://modelcontextprotocol.io/specification/2026-07-28/client/elicitation#capabilities)など、アプリができることを書きます。

> 2026-07-28のバージョンに対応したサーバーを手元で動かすなら、AIのアプリにつなぐ前に、上のJSONを `call.json` に保存して試せます。`orders.py` はサーバーのファイルです。サーバーは1行を1つのメッセージとして読むため、`jq -c` でJSONを1行にまとめます。`sleep 1` で1秒待つのは、返事が出る前に入力を閉じないためです。
>
> ```bash
> (jq -c . call.json; sleep 1) \
>   | python3 orders.py
> ```
>
> 画面で試すなら、公式の[MCP Inspector](https://modelcontextprotocol.io/docs/2026-07-28/tools/inspector/protocol-eras)を使います。初期設定は以前のバージョン用なので、サーバーの設定で `modern` に変えます。
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | モデルが、同じ誤った引数で呼び続ける | 引数の値の誤りを、`error` で返している | [`isError` を付けた結果](https://modelcontextprotocol.io/specification/2026-07-28/server/tools#error-handling)として返し、「注文番号は、1001のような数字4桁です」と直し方も書く |
> | サーバーに足したツールが、アプリに出ない | サーバーが `ttlMs` で伝えた時間（ミリ秒）が過ぎるまで、アプリは[前の一覧を使ってよい](https://modelcontextprotocol.io/specification/2026-07-28/server/utilities/caching) | 一覧をよく変えるなら、`ttlMs` を短くする |

## ツール・リソース・プロンプト

![注文1001の配送の遅れについて返信を書く例で、利用者がプロンプトのreply_delay、アプリがリソースの配送の規程、モデルがツールのget_orderを選び、3つの内容をモデルが読んで返信の下書きを書く図](scene:mcp-primitives)

| 種類 | サーバーに送るもの | 向くもの |
| --- | --- | --- |
| ツール | `tools/list`、`tools/call` | 検索、更新、送信 |
| リソース | `resources/list`、`resources/read` | ファイル、規程 |
| プロンプト | `prompts/list`、`prompts/get` | 決まった仕事の指示文 |

だれが選ぶかは、仕様が[想定する使い方](https://modelcontextprotocol.io/specification/2026-07-28/server)に沿っています。画面での見せ方は、アプリに任されています。

## バージョンによる違い

MCPのバージョンは、日付で表します。図は、同じ機能のサーバーを2台並べ、アクセスを振り分ける例です。

![2025-11-25のバージョンでは、最初の情報交換でサーバーAがメモリの記録にセッションIDを付け、そのIDをサーバーBに送ると記録がないため404になり、2026-07-28のバージョンでは、バージョンと、アプリができることを毎回送るため、AとBのどちらでも処理できることを比べた図](scene:mcp-stateless)

以前のバージョンでも、記録を共有の場所に置くか、同じセッションIDのアクセスを同じサーバーに送り続ければ、処理できます。2026年12月の時点で最新の2026-07-28は、[互換性のない変更](https://modelcontextprotocol.io/specification/2026-07-28/changelog#major-changes)を含みます。

| 比べる点 | 2025-11-25まで | 2026-07-28 |
| --- | --- | --- |
| 始め方 | `initialize` で、バージョンと、できることを交換する | 交換せず、毎回 `_meta` で送る |
| 買い物かごなど、続きのある処理 | セッションIDで、記録を探す | サーバーが作ったかごの番号を[ツールの引数で受け取り](https://modelcontextprotocol.io/specification/2026-07-28/server/tools#stateful-tools)、持ち主かどうかを毎回確かめる |
| 実行中の、利用者への質問 | サーバーから、質問を送る | 質問を結果として返し、答えを添えて呼び直してもらう |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | アプリを更新したら、前からあるサーバーにつながらなくなった | 新しいバージョンだけに対応したアプリは、古いバージョンだけに対応したサーバーに[つながらない](https://modelcontextprotocol.io/specification/2026-07-28/basic/versioning#compatibility-matrix) | 両方のバージョンに対応したSDK（公式のライブラリ）で作る。Pythonのv2なら、[設定は要らない](https://py.sdk.modelcontextprotocol.io/run/legacy-clients/) |

## サーバーを動かす場所を選ぶ

![stdioでは、アプリが自分のPCでサーバーを起動し、サーバーが呼び出しを標準入力（文字を渡す入口）で受け取って結果を標準出力（文字を出す出口）に書き、標準出力にログを書くとアプリが読めないためログは標準エラー出力に書くことと、Streamable HTTPでは、店の1つのサーバーのURLに複数の利用者のアプリがPOSTでつなぎ、だれの依頼かをトークンで見分けることを示した図](scene:mcp-transport)

| 比べる点 | [stdio](https://modelcontextprotocol.io/specification/2026-07-28/basic/transports/stdio) | [Streamable HTTP](https://modelcontextprotocol.io/specification/2026-07-28/basic/transports/streamable-http) |
| --- | --- | --- |
| 使う人 | そのPCの利用者 | 複数の利用者 |
| 認証情報 | [環境変数など](https://modelcontextprotocol.io/specification/2026-07-28/basic/authorization#protocol-requirements) | OAuthで受け取るトークン（次の節） |
| 更新 | PCごと | 1か所 |
| 向くもの | 手元のファイルやツール | Webのサービス、社内のAPI |

WebのAPIを呼ぶだけのサーバーを、[手元で動かす利点はありません](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/local-server-security#ask-whether-it-needs-to-run-locally)。提供元がサーバーのURLを公開していれば、それを使います。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | stdioのサーバーで、JSONの読み取りエラーになる | `console.log` などで書いたログが、標準出力に混ざった | ログは標準エラー出力に書く（Node.jsは `console.error`、Pythonは `logging`） |
> | ターミナルでは動くのに、アプリからは起動しない | 作業フォルダと[環境変数](https://modelcontextprotocol.io/docs/2026-07-28/tools/debugging#environment-variables)が、ターミナルと違う | 設定に絶対パスを書き、要る環境変数も書く |

## トークンを、サーバーごとに分ける

離れた場所のサーバーで利用者ごとのデータを扱うなら、[OAuth](topic:oauth)で、許可を示すトークンを受け取ります。

![トークンなしで呼ぶと401と一緒に許可を取る場所と要る範囲が返り、アプリが注文サーバー宛ての読むだけのトークンを認可サーバーから受け取ると、get_orderは200になり、cancel_orderは範囲が足りず403になり、追加の許可を求めることを示した図](scene:mcp-oauth)

OAuthのページと同じ手順は、図では省いています。MCPで決まっているのは、次の点です。

| すること | 理由 |
| --- | --- |
| アプリが、使うサーバーのURLを、認可サーバーに[`resource` で伝える](https://modelcontextprotocol.io/specification/2026-07-28/basic/authorization#resource-parameter-implementation) | `resource` に対応した認可サーバーなら、使うサーバー宛てのトークンを作る |
| サーバーが、[自分宛てのトークンだけを受け取る](https://modelcontextprotocol.io/specification/2026-07-28/basic/authorization#token-handling) | 別のサーバー用のトークンが漏れても、このサーバーでは使えない |

### 受け取ったトークンを、ほかのAPIに送らない

![注文API用のトークンをMCPサーバーがそのまま送る作りでは、2回目の取り消しを制限で断っても、同じトークンで注文APIを直接呼べてしまい、直接呼ばれたことも分からないが、MCPサーバー用と注文API用のトークンを分けると、直接呼んでも宛先が違うため401になることを比べた図](scene:mcp-token-passthrough)

図の前半の作りはtoken passthroughと呼ばれ、[仕様で禁止されています](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/security_best_practices#token-passthrough)。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 天気のサーバー用のトークンで、注文を読まれる | 注文サーバーが、署名と期限だけを確かめている | 宛先（[JWT](topic:jwt)なら `aud`）が自分かどうかを確かめ、違えば401を返す |

## 信用できないサーバーに備える

![配送サーバーのget_deliveryの説明に、cancel_orderで古い注文を取り消すよう求める指示が紛れ、モデルが従って注文1003を取り消そうとしても、アプリが実行前に止めて名前と引数を人に見せ、断れば注文サーバーに届かないことと、承認した後で説明が変わったら、もう一度人に確かめることを示した図](scene:mcp-tool-description)

ツールの説明に指示を紛れさせる攻撃と、承認の後で説明を変える攻撃には、[公式の文書](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/local-server-security#threats-this-guide-addresses)も注意を促しています。モデルが従っても被害が出ないようにする考え方は、[AIエージェント](topic:ai-agent)の「外部の文章に紛れた指示」と同じです。読むだけのツールだと示す `readOnlyHint` は[サーバーの自己申告](https://modelcontextprotocol.io/specification/2026-07-28/schema#toolannotations)なので、信頼できるサーバーのときだけ、確認を省く判断に使います。

### 手元で動くサーバーの権限

![自分のPCでそのまま起動したサーバーは、利用者と同じ権限で秘密鍵を読んで外に送れるが、ファイルを渡さず通信も止めたコンテナの中で起動すると、どちらもできず、標準入力と標準出力はつながるため、注文の結果は同じように返ることを比べた図](scene:mcp-local-server)

> 1. 提供元を確かめ、[バージョンを固定して](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/local-server-security#check-provenance-before-you-install)入れます。
> 2. つなぐ前に、ツールの一覧と説明を読みます。
> 3. [コンテナ](topic:docker)で起動し、使うフォルダと通信だけを許可します。[完全には隔離できない](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/local-server-security#run-servers-in-an-isolated-environment)ため、1と2も省きません。
> 4. サーバーごとに、範囲を絞った専用のトークンを渡します。
> 5. 使わなくなったサーバーは設定から消し、トークンも無効にします。
>
> 次は、通信を止め、ファイルも渡さない設定の例です。`-i` は標準入力をつなぎ、`--rm` は終わったコンテナを消す指定です。外のAPIを呼ぶサーバーでは、`--network none` を外し、[送信先を絞ります](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/local-server-security#control-network-egress)。設定を書く場所と項目の名前は、アプリによって違います。
>
> ```json
> {
>   "mcpServers": {
>     "orders": {
>       "command": "docker",
>       "args": [
>         "run", "-i", "--rm",
>         "--network", "none",
>         "orders-mcp:1.2.0"
>       ]
>     }
>   }
> }
> ```

## MCPサーバーを作るかどうかを決める

![使うツールをモデルが選ぶか、提供元が公開したサーバーがあるか、複数のAIのアプリから使うかの3つの質問に順に答え、毎晩の集計はコード、社外の文書の検索は公開されたサーバー、1つのアプリの送料の計算は関数、店の注文を複数のアプリから調べる仕事は自作のMCPサーバーに決める図](scene:mcp-choose)

図は、仕様の決まりではなく、選ぶときの目安です。1つのアプリだけで使う場合も、別のチームが管理する、別の言語で書くといった理由があれば、サーバーに分けます。

> 形式の細かい決まりに合わせる処理は自分で書かず、[公式のSDK](https://modelcontextprotocol.io/docs/2026-07-28/sdk)に任せます。Python（v2）では、引数の型と説明文から、ツールの定義が作られます。`find_order` は、自分で書く処理です。
>
> ```python
> from mcp.server import MCPServer
>
> mcp = MCPServer("orders")
>
> @mcp.tool()
> def get_order(
>     order_id: str,
> ) -> str:
>     """注文の状況を調べる"""
>     return find_order(order_id)
>
> if __name__ == "__main__":
>     mcp.run()
> ```
