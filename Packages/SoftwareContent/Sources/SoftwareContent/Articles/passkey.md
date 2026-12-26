# パスキー

パスワードの代わりに、端末に保存した鍵でログインする仕組みです。偽サイトで使えない理由、登録とログインの流れ、サーバーで確かめる項目、端末をなくしたときの復旧、パスワードからの移行までを扱います。

## なぜパスワードをやめるのか

パスワードは、入力した相手に知られます。使い捨てコードを足しても、偽サイトがすぐに本物へ送れば、ログインされます。

![偽サイトが入力されたパスワードと使い捨てコードを本物に送ってログインし、パスキーではドメインが違うため何も渡らないことを順に示した図](scene:passkey-phishing)

米国の標準化機関NISTの指針も、手で入力するコードは[フィッシング耐性があるとはみなさない](https://pages.nist.gov/800-63-4/sp800-63b.html#verifimpers)としています（2025年8月）。

| 比べる点 | パスワード | パスキー |
| --- | --- | --- |
| サーバーに保存するもの | パスワードのハッシュ（元に戻せない値） | 公開鍵（署名を確かめる鍵） |
| 送るもの | パスワード | 1回だけ使える署名（端末の秘密鍵で作る値） |
| ほかのサイトでの使い回し | 起きる | サイトごとに別の鍵になる |
| 偽サイト | 入力すると盗まれる | 使えない |

## 登録する

パスキーの中身は、[公開鍵と秘密鍵](topic:public-key)の組です。ブラウザのWebAuthnというAPIで作ります。

![サーバーがチャレンジを送り、端末が本人を確かめて鍵の組を作り、公開鍵だけをサーバーに保存することを示した図](scene:passkey-register)

パスキーを作る `navigator.credentials.create()` に渡す主な設定は、次のとおりです。

| 設定 | 値と理由 |
| --- | --- |
| `rp.id` | パスキーを使うドメイン。後から変えられない |
| `user.id` | ランダムな番号。[メールアドレスは入れない](https://www.w3.org/TR/webauthn-3/#sctn-user-handle-privacy) |
| `residentKey` | `required`。名前を入力せずにログインできる |
| `userVerification` | `required`。顔、指紋、PINでの確認を必須にする |
| `excludeCredentials` | 登録済みのID。同じ保存先に2つ作るのを防ぐ |

## ログインする

![サーバーがチャレンジを送り、端末が本人を確かめて署名し、サーバーが公開鍵で検証してセッションを始めることを示した図](scene:passkey-login)

検証が済んだ後は、パスワードでログインしたときと同じです。[セッション](topic:auth)で、ログインを保ちます。

## 偽サイトで使えない理由

![shop.exampleのパスキーは、同じドメインとサブドメインで使え、似た名前の別のドメインでは使えず、一覧に載せた別のドメインでは使えることを示した図](scene:passkey-rp-id)

許可するオリジン（関連オリジン）の一覧は、`https://shop.example/.well-known/webauthn` に置きます。Chrome 128、Safari 18、Firefox 152から[使えます](https://passkeys.dev/device-support/)（2026年9月）。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ドメインを変えたら、全員のパスキーが使えなくなった | パスキーは、作ったときのRP IDに結び付いている | [関連オリジン](https://web.dev/articles/webauthn-related-origin-requests)の一覧に新しいドメインを載せ、古いRP IDを使い続ける |
> | `www` で作ったパスキーを、`login` で使えない | RP IDを省くと、ページのホスト名になる | 登録とログインの両方で、共通の親のドメインを指定する |

## サーバーで確かめる

サーバーに届く応答は、だれでも作って送れます。ログインを認める前に、[決められた項目](https://www.w3.org/TR/webauthn-3/#sctn-verifying-assertion)をすべて確かめます。

![clientDataJSONの種類、チャレンジ、オリジン、authenticatorDataのRP IDとフラグ、署名を順に確かめることを示した図](scene:passkey-verify)

名前を入力しないログインでは、保存しておいた公開鍵を応答の `id` で探し、`userHandle`（登録時の `user.id`）が、その持ち主の番号と同じかを確かめます。残りの検証は、次のように書けます。`base64url` はデータをURLに使える文字だけで表す形式、`der` と `spki` は鍵の保存形式です。図の値は、Chromeの試験用の機能で作りました。

```js
import {
  createHash, createPublicKey, verify,
} from "node:crypto";

const sha256 = (data) =>
  createHash("sha256").update(data).digest();

// resは、base64urlから戻した応答
function verifyLogin(res, challenge, passkey) {
  const client = JSON.parse(res.clientDataJSON);
  const auth = res.authenticatorData;
  const key = createPublicKey({
    key: passkey.publicKey,
    format: "der",
    type: "spki",
  });
  const signed = Buffer.concat([
    auth, sha256(res.clientDataJSON),
  ]);
  return client.type === "webauthn.get"
    && client.challenge === challenge
    && client.origin === "https://shop.example"
    && auth.subarray(0, 32)
      .equals(sha256("shop.example"))
    && (auth[32] & 0x01) !== 0 // 操作した
    && (auth[32] & 0x04) !== 0 // 本人を確かめた
    && verify("sha256", signed, key, res.signature);
}
```

実際の開発では、登録の検証や、ほかの署名の方式にも対応した[ライブラリ](https://passkeys.dev/docs/tools-libraries/libraries/)を使います。

### チャレンジは1回だけ使う

![応答を受け取るとチャレンジを消すため、同じ応答を攻撃者が送っても401になることを示した図](scene:passkey-challenge)

> | 避ける | すること |
> | --- | --- |
> | チャレンジを、ブラウザで作る | サーバーで[16バイト以上](https://www.w3.org/TR/webauthn-3/#sctn-cryptographic-challenges)のランダムな値を作り、数分で無効にする |
> | すべてのサブドメインのオリジンを許す（利用者のページを置くサブドメインから、[署名を取られる](https://www.w3.org/TR/webauthn-3/#sctn-code-injection)） | ログインに使うオリジンだけを、一覧に書く |

## ログイン画面を作る

![画面を開いたときにgetを呼んで待ち、入力欄に触れるとパスキーとパスワードが並び、どちらかを選んでログインすることを示した図](scene:passkey-autofill)

入力欄に `webauthn` を書き、選ばれるまで待つ `mediation: "conditional"` を付けて `get()` を呼びます。候補に出るのは、[Chrome 108、Safari 16.1、Firefox 122から](https://passkeys.dev/device-support/)です。JSONを引数の形に変える `parseRequestOptionsFromJSON()` は、[2025年3月](https://developer.mozilla.org/en-US/docs/Web/API/PublicKeyCredential/parseRequestOptionsFromJSON_static)に、主要なブラウザで使えるようになりました。

```html
<input name="email"
  autocomplete="username webauthn">
```

```js
const res = await fetch("/passkey/options");
const passkey = await navigator.credentials.get({
  mediation: "conditional",
  publicKey: PublicKeyCredential
    .parseRequestOptionsFromJSON(await res.json()),
});
await fetch("/passkey/login", {
  method: "POST",
  headers: { "Content-Type": "application/json" },
  body: JSON.stringify(passkey),
});
```

## パスワードから移行する

![パスワードだけ、両方、パスキーだけの3段階で、パスワードが残る間は偽サイトに渡るおそれがあることを表で示した図](scene:passkey-migration)

> 1. パスワードでログインした直後に、パスキーを作るよう勧めます。[Chrome 136やSafari 18から](https://passkeys.dev/device-support/)は、保存済みのパスワードでログインしたときに、パスキーを[自動で作る](https://developer.chrome.com/docs/identity/webauthn-conditional-create)こともできます。
> 2. ログイン画面で、パスキーを候補に出します。
> 3. 設定画面に、登録したパスキーの一覧を出します。作った日と最後に使った日を示し、消せるようにします。
> 4. 予備の手段がある人から、パスワードを消せるようにします。

## 端末の間で同期する

![iPhoneのパスキーがiCloudキーチェーンでMacに同期され、WindowsではQRコードで使うか、別のパスキーを作ることを示した図](scene:passkey-sync)

同期の範囲は、保存先で決まります（各社の文書を2026年12月に確認）。

| 保存先 | 使える範囲 |
| --- | --- |
| [iCloudキーチェーン](https://support.apple.com/en-us/102195) | 同じApple Accountの端末 |
| [Googleパスワードマネージャー](https://support.google.com/chrome/answer/13168025?hl=en) | 同じGoogleアカウントのAndroidとChrome |
| [Windows Hello](https://support.google.com/chrome/answer/13168025?hl=en)（Windowsの認証機能） | そのPCだけ |
| [セキュリティキー](https://support.google.com/chrome/answer/13168025?hl=en)（鍵を保存するUSBなどの機器） | そのキーだけ |

Androidでは、2026年9月から、対応するパスワード管理アプリの間でパスキーを[移せます](https://blog.google/products-and-platforms/platforms/android/switch-password-managers/)。

同期できるパスキーかどうかは、`authenticatorData` の[フラグ](https://www.w3.org/TR/webauthn-3/#sctn-credential-backup)で分かります。`00011101` の右から4番目が「同期できる」、5番目が「同期済み」です。同期できないパスキーだけの人には、別の保存先にもう1つ作るよう勧めます。

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | QRコードを読み取っても、ログインが進まない | スマートフォンが[近くにあるか](https://support.microsoft.com/en-us/accounts-billing/security/what-are-passkeys-why-they-matter)も確かめている | [Bluetoothをオン](https://support.google.com/accounts/answer/13548313?hl=en)にする |

## 端末をなくしたとき

![同期先から戻すか予備のパスキーを使い、復旧の手順がメールのリンクだけだと攻撃者も入れるため、2つの方法で確かめることを示した図](scene:passkey-recovery)

同期先から戻すときも、本人の確認があります。Appleでは、アカウントのパスワード、登録した電話番号に届くコード、前の端末のパスコードを[求められます](https://support.apple.com/en-us/102195)（2024年9月）。

[2つの方法](https://pages.nist.gov/800-63-4/sp800-63b.html#recovery-at-aal2)での確認と、連絡先への[通知](https://pages.nist.gov/800-63-4/sp800-63b.html#recoverynotification)は、2要素の認証（2種類の手段で確かめる方法）が要るアカウントの復旧に、NISTの指針が求める条件です。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | なくした端末から、ログインされるおそれがある | 端末のロックを解除されると、パスキーも使われる | 利用者が、設定画面で登録を消せるようにする。ログイン中のセッションも終わらせる |
> | 消したパスキーが、ログインの候補に出続ける | サーバーで消しても、端末には残る | [`signalUnknownCredential()`](https://developer.chrome.com/docs/identity/webauthn-signal-api) で、使えないことを端末に知らせる |

## パスキーでも防げないこと

パスキーが守るのは、ログインのときだけです。ログインの後は、[Cookie](topic:cookie)などの、セッションの値を守る必要があります。

![ログイン後のCookieを盗まれると別の端末でも使われるが、重要な操作の前に署名を求めると止められることを示した図](scene:passkey-limits)

重要な操作の前の確かめ直しは、Webの安全対策を扱う団体[OWASP](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html#require-re-authentication-for-sensitive-features)も勧めています。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 本物のサイトで、利用者になりすまされる | [XSS](topic:xss)でページに入れられた不正なスクリプトは、本物のオリジンで動く | XSSを防ぎ、外部のスクリプトを減らす |
> | 共用の端末で、ほかの人にログインされる | 端末のロックを解除できる人は、[パスキーも使える](https://support.google.com/accounts/answer/13548313?hl=en) | 共用の端末では作らないよう、作る画面で案内する |

## うまく動かないとき

![APIの有無、RP ID、端末の署名、サーバーの検証の順に調べ、止まった場所で出るエラーが変わることを示した図](scene:passkey-troubleshooting)

次は、Chrome 159で確かめたエラーです。

| エラー | 原因 |
| --- | --- |
| `SecurityError: This is an invalid domain.` | `127.0.0.1` で開いた。`localhost` に変える |
| `SecurityError: The relying party ID is not…` | RP IDが、ページのドメインでも、その親でもない |
| `InvalidStateError` | `excludeCredentials` にあるパスキーが、端末にすでにある |
| `NotAllowedError: The operation either timed out…` | 取り消し、時間切れ、使えるパスキーがない |
| `OperationError: A request is already pending.` | 自動入力で待っている間に、もう一度呼んだ。`AbortController` で、前の処理を止める |
