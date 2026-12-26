# コンテナ（Docker）

アプリと、動かすのに必要なものを、イメージという1つのまとまりにし、どの環境でも同じように、コンテナとして動かす仕組みです。2つの違い、ビルドを速くする順序、つながらない・データが消える・止まらない・急に落ちる原因と直し方を扱います。

## コンテナで解決すること

アプリは、コードだけでは動きません。言語の実行環境（Node.jsなど）、ライブラリ、OSのファイルも必要で、バージョンが違うと、同じコードでも結果が変わります。

![コードだけを渡すとサーバーの古いNode.jsでエラーになり、アプリとNode.jsをまとめたイメージを渡すとPCと同じ動作になることを比べた図](scene:docker-why)

| 用語 | 意味 |
| --- | --- |
| イメージ | アプリ、必要なファイル、起動するコマンドをまとめたもの |
| コンテナ | イメージから起動した、ほかから隔離されたプロセス（実行中のプログラム） |
| レジストリ | イメージを保管し、配る場所。Docker Hubなど |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | コードは同じなのに、ビルドし直すと動作が変わる | `node:latest` が指すイメージが、新しいバージョンに変わった | `node:24.22.1-slim` のように、バージョンを指定する |
> | サーバーで `exec format error` が出る | イメージは、[CPUの種類が違うと動かない](https://docs.docker.com/build/building/multi-platform/)。Apple SiliconのMacで作ると、arm64用になる | `docker build --platform linux/amd64` のように、サーバーのCPUに合わせて作る |
> | 環境ごとに、イメージを作り直している | 接続先などの設定を、イメージに入れている | 設定は、起動するときに環境変数で渡し、同じイメージを使う |

## イメージとコンテナ

![読み取り専用の層を重ねたイメージから2つのコンテナを起動し、それぞれが自分だけの書き込み層を持つことを示した図](scene:docker-image)

### コンテナはプロセス

![2つのコンテナのプロセスがホストのカーネルを共有し、プロセスの番号はホストと中で違い、PID 1が終わるとコンテナも止まることを示した図](scene:docker-process)

MacとWindowsのDocker Desktopは、1つの[小さなLinuxの仮想マシン](https://docs.docker.com/learn/content/what-is-a-container/)の中でコンテナを動かします。上の図の「ホスト」は、この仮想マシンです。この後の、ポートやフォルダの説明に出てくる「ホスト」は、自分のPCです。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 起動した直後に、コンテナが止まる | PID 1のプロセスが終わった。アプリをバックグラウンド（終了を待たない形）で起動すると起きる | アプリを、フォアグラウンドで動かす。理由は `docker logs` で確かめる |
> | コンテナの中で直した設定が、元に戻る | 作り直したコンテナは、イメージの内容から始まる | 作り方（Dockerfile）を直し、イメージを作り直す |

## ビルドを速くする

Dockerfileは、イメージの作り方を書くファイルです。`FROM` は元にするイメージ、`WORKDIR` は作業フォルダ、`COPY` はファイルのコピー、`RUN` はコマンドの実行、`CMD` は起動コマンドです。変わっていない層は、前回の結果（キャッシュ）を使います。1つの層が変わると、[それより後の層もすべて作り直します](https://docs.docker.com/build/cache/)。

![全体を先にコピーするとコードを直すたびにパッケージを入れ直し、一覧だけを先にコピーするとnpm ciまでキャッシュを使えることを比べた図](scene:docker-cache)

```dockerfile
FROM node:24-slim
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
CMD ["node", "server.js"]
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | コードを1行直すだけで、毎回何分も待つ | 変わりやすいファイルを、先にコピーしている | 変わりにくいものから順に書く |
> | 関係のない変更でも、やり直しになる | `COPY . .` が、`.git` やログもコピーしている | 要らないものを `.dockerignore` に書く。`node_modules` と `.env` も入れる |
> | 入れ直したいパッケージが、古いまま | `RUN` は、前の層が変わらず、[命令の文字列も同じならキャッシュを使う](https://docs.docker.com/build/cache/invalidation/#run-instructions) | `docker build --no-cache` で作り直す |
> | イメージが大きく、配るのに時間がかかる | コンパイラなど、ビルドだけに使うツールが残っている | 実行に必要なファイルだけを、別の小さなイメージへ[コピーする](https://docs.docker.com/build/building/multi-stage/)。Goの例では、248MBの環境で作り、できたイメージは11MB |
> | イメージから、秘密の値を読み取られる | `ARG`（ビルド時の変数）で渡した値は、履歴を表示する `docker history` で見える | ビルド中だけ読める [`RUN --mount=type=secret`](https://docs.docker.com/build/building/secrets/) で渡す |
> | `no space left on device` で失敗する | 古いイメージと、ビルドのキャッシュがたまっている | `docker system df` で内訳を見て、使っていないものだけを消す |

## つながらない原因

コンテナは、1つずつ別のネットワークを持ちます。

![ポートを公開しないと接続できず、-pで転送し、アプリが0.0.0.0で待ち受けると接続できることを順に示した図](scene:docker-publish)

### コンテナどうしをつなぐ

![アプリからlocalhostにつなぐと自分のコンテナを指して失敗し、dbという名前でつなぐとDockerがIPアドレスに変えてデータベースのコンテナに届くことを比べた図](scene:docker-localhost)

Docker Compose（複数のコンテナを動かすツール）は、[1つのネットワークを自動で作り](https://docs.docker.com/compose/how-tos/networking/)、設定に書いた名前で接続できるようにします。`docker run` で別々に起動したときは、`docker network create` で作ったネットワークを、両方に指定します。初期設定のネットワークでは、[名前で接続できません](https://docs.docker.com/engine/network/drivers/bridge/)。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `Connection refused` になる | ポートを公開していない。または、番号が違う | `docker ps` の一覧の `PORTS` で、公開した番号を確かめる |
> | `Connection reset`（切断）や空の応答になる | アプリが `127.0.0.1` だけで待っている。または、`-p` の右側の番号が違う | `0.0.0.0` で待つ。`-p` は「ホスト:コンテナ」の順に書く |
> | コンテナから、PCで動くサーバーにつながらない | `localhost` は、コンテナ自身を指す | Docker Desktopでは、[`host.docker.internal`](https://docs.docker.com/desktop/features/networking/networking-how-tos/) を使う |
> | 起動した直後だけ、データベースにつながらない | コンテナは動いていても、[接続を受ける準備が終わっていない](https://docs.docker.com/compose/how-tos/startup-order/) | `healthcheck` で準備を確認し、`condition: service_healthy` で完了まで待つ |
> | 開発用のデータベースに、ほかの端末からも接続できる | `-p 5432:5432` は、[ホストの外にも公開する](https://docs.docker.com/engine/network/port-publishing/) | `-p 127.0.0.1:5432:5432` と書く |

## データが消える原因

残したいデータは、コンテナの外に置きます。

![コンテナを作り直すと書き込み層のデータは消え、ボリュームに保存したデータは新しいコンテナから続けて使えることを比べた図](scene:docker-volume)

| 保存する場所 | 向くもの |
| --- | --- |
| 書き込み層 | 消えてもよい一時ファイル |
| ボリューム | データベースのデータ |
| バインドマウント（ホストのフォルダをそのまま見せる） | 開発中のコード |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `docker compose down`（コンテナの削除）の後、データベースが空になった | `-v` を付けると、[ボリュームも消す](https://docs.docker.com/reference/cli/docker/compose/down/) | 止めるだけなら `-v` を付けない |
> | 作り直すたびに、データベースが空になる | 名前のないボリュームは、[コンテナごとに別のものが作られる](https://docs.docker.com/engine/storage/volumes/#named-and-anonymous-volumes) | `-v db-data:保存先` のように、名前を付ける |
> | 名前を付けても、PostgreSQLのデータが残らない | 割り当てる場所が違う。[保存先は、バージョンによって違う](https://github.com/docker-library/docs/blob/master/postgres/README.md#pgdata) | 17以前は `/var/lib/postgresql/data`、18以降は `/var/lib/postgresql` に割り当てる |
> | デプロイすると、利用者の画像が消える | 書き込み層に保存している | ファイル保存サービスなど、コンテナの外に保存する |
> | イメージに入れたファイルが見えない | 同じ場所のバインドマウントが、[元のファイルを隠している](https://docs.docker.com/engine/storage/bind-mounts/) | 割り当てる場所を分ける |

## 正しく止める

`docker stop` は、PID 1のプロセスに終了を求める通知（`SIGTERM`）を送り、終わるのを待ちます。待つ時間は[初期値が10秒](https://docs.docker.com/reference/cli/docker/container/stop/)で、`-t` やDockerの設定で変わります。

![CMDをシェル経由で書くとSIGTERMがアプリに届かず10秒後に強制終了され、配列で書くとアプリに直接届いて自分で終了できることを比べた図](scene:docker-stop)

図は `node:24-slim` の動作です。`node:24-alpine` のように、シェルがアプリに置き換わって `SIGTERM` が届くイメージもありますが、配列で書けば、どのイメージでもアプリに直接届きます。

終了の処理は、アプリに書きます。Node.jsでは、次の `server.close` で新しい接続を断り、処理中のリクエストを終えてから止まります。

```javascript
process.on("SIGTERM", () => {
  server.close(() => process.exit(0));
});
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 止めるのに、毎回10秒かかる | `CMD node server.js` のように書くと、多くのイメージで[シェルがPID 1になる](https://docs.docker.com/reference/dockerfile/#shell-form-entrypoint-example) | `CMD ["node", "server.js"]` と、配列で書く |
> | 起動用のスクリプトを挟むと、`SIGTERM` が届かない | スクリプトが、PID 1のまま残っている | 最後の行を `exec node server.js` にし、アプリに置き換える |
> | 配列で書いても、`SIGTERM` で止まらない | PID 1は、[処理が書かれていない `SIGTERM` を無視する](https://man7.org/linux/man-pages/man7/pid_namespaces.7.html) | `SIGTERM` の処理を書く |
>
> デプロイでリクエストを失敗させないためには、通信を振り分ける[ロードバランサー](topic:proxy)からの転送も、先に止めます。

## 急に落ちる原因

コンテナには、使えるメモリの上限を付けられます。1つがメモリを使い切って、ほかを止めるのを防ぐためです。

![メモリの上限を200MBにしたコンテナで、使用量が増え続けて193MBになり、上限を超えようとしてSIGKILLで強制終了されることを帯の長さで示した図](scene:docker-memory)

図の値は、メモリの代わりにディスクを使うスワップを止めて測りました（`-m 200m --memory-swap 200m`）。

終了コードの137は、128に `SIGKILL` の番号9を足した値です。`docker stop` の時間切れでも同じ値になるため、`OOMKilled` で見分けます。`true` なら、メモリ不足です。

```bash
docker inspect -f '{{.State.ExitCode}} {{.State.OOMKilled}}' app
```

| 終了コード | 意味 |
| --- | --- |
| 0 | 正常に終わった |
| 1など | アプリのエラー。ログを見る |
| 126、127 | コマンドを[実行できない、見つからない](https://docs.docker.com/engine/containers/run/#exit-status) |
| 137 | `SIGKILL` で強制終了された |
| 143 | `SIGTERM` で終わった |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 負荷が高いときだけ、137で落ちる | 上限が、必要な量より小さい | 負荷が高いときの使用量を `docker stats` で測り、余裕を持たせる |
> | 上限を上げても、しばらくすると落ちる | 使い終わったメモリを、解放していない | 時間と使用量の関係を記録し、増え続ける処理を直す |
> | メモリの量に合わせて動くアプリが、落ちる | `os.totalmem()` など、上限ではなく[ホストの量を返す](https://nodejs.org/api/os.html#ostotalmem)関数がある | 使う量の上限を、アプリの設定でも指定する |
>
> 動かないときは、次の順に調べます。
>
> 1. `docker ps -a` で、状態と終了コードを見ます。
> 2. `docker logs` で、最後の出力を見ます。起動の失敗は、多くの場合ここに理由があります。
> 3. 137なら、`OOMKilled` を見ます。
> 4. 動いているのにつながらなければ、公開したポートと、アプリが待っているアドレスを見ます。
> 5. `docker run --rm -it --entrypoint sh イメージ名` で中に入り、ファイルと環境変数を確かめます。
