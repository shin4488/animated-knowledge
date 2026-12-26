# CDN

世界の各地に置いたサーバーに応答を保存し、利用者の近くから返す仕組みです。リクエストが通る道、保存される条件、同じ応答を返す基準、別の利用者の情報を返さない設定、更新の反映、元のサーバーへの集中、どこが返した応答かの調べ方までを扱います。

## CDNで解決すること

サーバーが遠いほど、応答は遅くなります。CDNは、各地の拠点に、通信を中継する[リバースプロキシ](topic:proxy)を置き、保存した応答を利用者の近くから返します。応答を作る元のサーバーを、オリジンと呼びます。

![日本の利用者が米国東部のサーバーと3往復して580ミリ秒かかり、近くの拠点となら同じ3往復が28ミリ秒で終わることを、矢印と帯の長さで比べた図](scene:cdn-distance)

図の時間は、米国東部のAmazon S3（ファイルの保管サービス）と、AWSのCDNであるCloudFrontが配信する小さな画像に、日本から5回ずつ接続した中央値です。

![各地からの1,000件のリクエストが、CDNがなければすべてオリジンに届き、CDNがあれば拠点ごとに最初の1件だけを取り寄せて残りは保存した応答を返すため、合計3件になることを比べた図](scene:cdn-load)

| 応答 | 効果 |
| --- | --- |
| 画像、CSS、全員に同じページ | 拠点だけで返せる |
| 利用者ごとに違うページ、更新の処理 | 保存できず、毎回オリジンに届く。TCPとTLSの準備だけは、近くの拠点との間で済む |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 画像は速くなったのに、ページの表示が遅い | HTMLは保存されず、毎回オリジンで作っている | 全員に同じHTMLは、数秒でも保存する。保存できなければ、オリジンの処理を速くする |

## リクエストが通る道

CDNを使うときは、ホスト名からIPアドレスを調べる[DNS](topic:dns)で、サイトのホスト名をCDNに向けます。

![DNSがCDNのIPアドレスを返してブラウザが近くの拠点につながり、1回目は拠点がオリジンから取り寄せて保存し、2回目は拠点だけで返すことを順に示した図](scene:cdn-request)

近い拠点の選び方は、CDNごとに違います。CloudFrontはDNSの答えを変え、Cloudflareは[同じIPアドレスを各地の拠点で使います](https://developers.cloudflare.com/fundamentals/concepts/cloudflare-ip-addresses/)。

応答は、[リクエストが来た拠点](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/HowCloudFrontWorks.html)にだけ保存されます。拠点とオリジンの間に、もう1段のキャッシュを置くCDNもあります。

![中間のキャッシュがないと3つの拠点がそれぞれオリジンから取り寄せ、中間のキャッシュがあると東京の拠点が取り寄せた応答をロンドンと米国の拠点も受け取れるため、オリジンに届くのが1件になることを比べた図](scene:cdn-tier)

1か所にまとめるには、CloudFrontでは [Origin Shield](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/origin-shield.html)、Cloudflareでは [Tiered Cache](https://developers.cloudflare.com/cache/how-to/tiered-cache/) を有効にします。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | CDNの制限を避けて、オリジンに直接アクセスされる | オリジンが、だれからの接続も受け付けている | [CDNからのリクエストだけを許可する](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-restricting-access-to-origin.html) |

## 保存される条件

オリジンは、応答の `Cache-Control` ヘッダーで、CDNとブラウザの両方に指示します。基本の指定と、変更の有無を確かめる `ETag` は、[HTTP](topic:http)の記事にあります。

![max-age、s-maxage、private、no-storeのそれぞれの意味と、CDNとブラウザが応答を保存する時間を、1行ずつ比べた図](scene:cdn-directives)

[`s-maxage`](https://www.rfc-editor.org/rfc/rfc9111.html#section-5.2.2.10) は、CDNに対して `max-age` より優先されます。どちらも時間の上限で、あまり使われない応答は、[期限の前に消える](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/Expiration.html)ことがあります。

指定がないときの動きは、CDNごとに違います。次は初期設定で、CloudFrontは用意された設定の [CachingOptimized](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/using-managed-cache-policies.html#managed-cache-caching-optimized) を選んだ場合です。

| 指定のない応答 | CloudFront | [Cloudflare](https://developers.cloudflare.com/cache/concepts/default-cache-behavior/) |
| --- | --- | --- |
| 画像、CSS | 24時間 | 2時間 |
| HTML、JSON | 24時間 | 保存しない |
| 画像、CSSの404 | [10秒](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/HTTPStatusCodes.html) | 3分 |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 設定した覚えがないのに、HTMLが保存される | 指定のない応答を、CDNが初期設定で保存した | すべての応答に `Cache-Control` を付ける |
> | `private` を付けても保存される | CDNの設定が優先されている。CachingOptimizedは、`private` や `no-store` でも最短1秒は保存する | 保存しないパスは、CDNの設定でも止める。CloudFrontなら `CachingDisabled` を選ぶ |
> | ファイルを置いたのに、404のまま | 404の応答も保存されている | 先にファイルを置いてから、URLを公開する |

## キャッシュキー

拠点は、リクエストから作った「キャッシュキー」が同じなら、同じ応答を返します。クエリ文字列（URLの `?` より後）などのうち、何をキーに入れるかで、ヒットする割合と正しさが決まります。

![クエリ文字列をすべてキーに入れると同じページを2回取り寄せ、すべて外すと英語の利用者に日本語が返り、langだけを入れると同じ内容のときだけ保存した応答を返すことを比べた図](scene:cdn-key)

| 値 | CloudFront | [Cloudflare](https://developers.cloudflare.com/cache/how-to/cache-keys/) |
| --- | --- | --- |
| クエリ文字列 | [入れない](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/understanding-the-cache-key.html) | 入れる |
| Cookie、`Accept-Language`（利用者の言語） | 入れない | 入れない |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ほとんどヒットしない | `utm_source` や利用者のIDで、キーが分かれている | 内容を変えない値を、キーから外す |
> | `?page=2` を開いても、1ページ目が出る | クエリ文字列がキーになく、[オリジンにも送られていない](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/controlling-origin-requests.html) | `page` をキーに入れる |
> | 別の言語のページが返る | `Accept-Language` で内容を変えている。Cloudflareは、初期設定では、応答が変わる条件を示す [`Vary`](https://developers.cloudflare.com/cache/concepts/vary/) を見て分けない | `/en/` のように、URLを分ける |

## 別の利用者の情報を返さない

![拠点に保存された利用者Aの注文が利用者Bに返り、no-storeを付けるとBのリクエストがオリジンまで届くことを順に示した図](scene:cdn-leak)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 別の利用者の情報が表示される | CDNの設定で、ログイン後のパスまで保存の対象にしている | アプリで `private, no-store` を付け、CDNでもログイン後のパスを保存しない設定にする |
> | 認証用のトークンを付けて呼ぶAPIの応答が、別の利用者に返る | `public` や `s-maxage` を付けた。[認証付きの応答も、保存してよい](https://www.rfc-editor.org/rfc/rfc9111.html#section-3.5)という意味になる | 利用者ごとに違う応答には付けない |
> | 別の利用者としてログインした状態になる | Cookieを発行する `Set-Cookie` を含む応答が保存された。CloudFrontは、Cookieを転送する設定だと[一緒に保存する](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/Cookies.html) | Cookieを発行する応答は、保存しない |
> | `/orders/a.css` を開かされ、内容を盗まれる | アプリは `/orders` と同じ内容を返し、CDNは[拡張子を見て保存した](https://developers.cloudflare.com/cache/cache-security/cache-deception-armor/) | 存在しないパスには、404を返す |
>
> 起きてしまったら、次の順に対応します。
>
> 1. CDNの設定で、該当するパスの保存を止めます。
> 2. 保存された応答を、CDNから削除します。先に削除すると、また保存されます。
> 3. CDNのログで、該当するパスがヒットした件数と時間帯を調べます。

## 更新を反映する

期限の前に内容を変えたら、CDNから削除します。

![max-ageだけではCDNから削除した後もブラウザに50分間古い内容が残り、s-maxageと分けるとブラウザが毎回確認するため、すぐに変わることを比べた図](scene:cdn-update)

| 対象 | 指定の例 | 更新したとき |
| --- | --- | --- |
| 名前に、内容から計算した値（ハッシュ）を含むファイル | `max-age=31536000` | 名前が変わるため、[削除しなくてよい](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/Invalidation.html#Invalidation_Expiration) |
| 全員に同じHTML | `max-age=0, s-maxage=3600` | CDNから削除する |
| 更新の多い一覧 | `max-age=0, s-maxage=10` | 期限が切れるのを待つ |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 削除したのに、古い内容に戻る | オリジンの更新が終わる前に削除し、古い内容がまた保存された | すべてのサーバーを更新した後に削除する |
> | 一部のURLだけ、古いまま | クエリ文字列ごとに、別々に保存されている | CloudFrontでは [`/item*`](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/invalidation-specifying-objects.html) のように、まとめて指定する |
> | デプロイの後、画面が崩れる | 保存された古いHTMLが、削除済みのCSSを読もうとした | 更新前のファイルも、しばらくオリジンに残す |

## オリジンへの集中を防ぐ

![すべてを削除した直後にオリジンへ毎秒114件が届き、1ページだけの削除では増えないことを、1秒ごとの棒で比べた図](scene:cdn-purge-load)

図は、応答を60秒保存する設定で計った結果です。同じキーへの同時のリクエストは、[CloudFront](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/RequestAndResponseBehaviorCustomOrigin.html#request-custom-traffic-spikes)もCloudflareも、1件にまとめます。この実験でもまとめていますが、ページの種類が多ければ、その数だけ届きます。期限切れの集中は、[キャッシュ](topic:cache)の記事と同じ仕組みで起きます。

期限が切れた後の取り寄せは、利用者を待たせずに行えます。

![期限切れの直後の利用者が取り寄せを209ミリ秒待つ場合と、stale-while-revalidateで期限切れの応答をすぐに返し、裏で取り寄せる場合を比べた図](scene:cdn-revalidate)

オリジンの障害中も、保存した応答で答えられます。CloudFrontは、5xx（サーバー側のエラー）なら、指定がなくても[期限切れの応答を返します](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/HTTPStatusCodes.html#HTTPStatusCodes-no-custom-error-pages-in-cache)。404は、そのまま利用者に届きます。

![オリジンが500を返したときに期限切れの応答で答え、保存していないページはエラーになることを示した図](scene:cdn-origin-error)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 全削除の直後に、オリジンが落ちる | [すべてのリクエストがミスになった](https://developers.cloudflare.com/cache/how-to/purge-cache/purge-everything/) | 変えたURLだけを削除する |
> | `stale-while-revalidate` や `stale-if-error` が効かない | `s-maxage` と一緒に書いた。Cloudflareは、[期限切れの応答を返さなくなる](https://developers.cloudflare.com/cache/concepts/revalidation/#controlling-stale-behavior) | `s-maxage` を外し、CDNの保存時間は、設定機能の Cache Rules で決める |

## どこが返した応答かを調べる

応答ヘッダーに、保存した応答かどうかが書かれています。

![Cache-Control、Age、Cache-Statusの各行の意味と、オリジンから取り寄せたときの値を順に示した図](scene:cdn-headers)

`Cache-Status` は[標準のヘッダー](https://www.rfc-editor.org/rfc/rfc9211.html)ですが、独自のヘッダーを返すCDNもあります。CloudFrontは `X-Cache`、Cloudflareは [`CF-Cache-Status`](https://developers.cloudflare.com/cache/concepts/cache-responses/) です。

| 意味 | CloudFront | Cloudflare |
| --- | --- | --- |
| 保存した応答を返した | `Hit from cloudfront` | `HIT` |
| オリジンから取り寄せた | `Miss from cloudfront` | `MISS`、`EXPIRED` |
| 保存の対象ではない | `Miss from cloudfront` | `DYNAMIC` |

`Age` は、オリジンが応答を作るか、変更がないと確認してからの秒数です。同じURLを続けて開くと、期限まで増え、取り寄せ直すと0に戻ります。`Age` がなくても、[オリジンが返したとは限りません](https://www.rfc-editor.org/rfc/rfc9111.html#section-5.1)。

> 応答ヘッダーを表示する次のコマンドを、2回続けて実行します。1回目は、保存されていないだけのことがあります。
>
> ```bash
> curl -s -o /dev/null -D - https://example.com/ \
>   | grep -iE '^(age|cache-control|cache-status|x-cache|cf-cache-status|set-cookie):'
> ```
>
> | 2回目の結果 | 次に確認すること |
> | --- | --- |
> | ミスのまま | `Cache-Control`、`Set-Cookie`、キーに入る値 |
> | ヒットしたが、古い | オリジンの内容。新しければ、CDNから削除する |
> | curlでは新しく、ブラウザでは古い | ブラウザに保存された応答 |
> | 上のヘッダーが1つもない | DNSの向き先がCDNになっているか |
