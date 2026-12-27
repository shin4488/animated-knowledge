import KnowledgeUI
import SwiftUI

/// HTTP の記事に差し込むアニメーション。所要時間などの数値は、説明のための例
enum HTTPScenes {
    static let all: [KnowledgeScene] = [
        connection.scene(id: "connection"),
        connectionReuse.scene(id: "connection-reuse"),
        message.scene(id: "message"),
        retry.scene(id: "retry"),
        statusCodes.scene(id: "status-codes"),
        cookie.scene(id: "cookie"),
        sessionStore.scene(id: "session-store"),
        cors.scene(id: "cors"),
        cache.scene(id: "cache"),
        cacheDeploy.scene(id: "cache-deploy"),
        multiplexing.scene(id: "multiplexing"),
        packetLoss.scene(id: "packet-loss"),
        troubleshooting.scene(id: "troubleshooting"),
    ]

    // MARK: - 通信が始まるまで

    private static let connection = SequenceDiagram(
        participants: ["クライアント\nブラウザやアプリ", "DNSリゾルバー\nIPアドレスを調べる", "サーバー\nページを返す"],
        steps: [
            .init(caption: "はじめに、接続先のIPアドレスを調べます。", events: [
                .marker("1. 名前解決"),
                .message(from: 0, to: 1, "example.com", detail: "IPアドレスは？", tone: .request),
                .message(from: 1, to: 0, "203.0.113.10", detail: "見つかった", tone: .response),
                .marker("開始から20ms（curlのnamelookup）"),
            ]),
            .init(caption: "そのIPアドレスに、TCPで接続します。", events: [
                .marker("2. TCP接続（データを順番に届ける準備）"),
                .message(from: 0, to: 2, "SYN", detail: "443番ポートに接続したい", tone: .request),
                .message(from: 2, to: 0, "SYN-ACK", detail: "受け入れる", tone: .response),
                .note(at: 0, "1往復に50ms\nサーバーが遠いほど長い"),
                .message(from: 0, to: 2, "ACK", detail: "確認した", tone: .request),
                .marker("開始から70ms（curlのconnect）"),
            ], startsNewPage: true),
            .init(caption: "通信を暗号化する準備をします。", events: [
                .marker("3. TLSの準備（TLS 1.3は1往復）"),
                .message(from: 0, to: 2, "ClientHello", detail: "暗号化を始めたい", tone: .request),
                .message(from: 2, to: 0, "ServerHello, 証明書", detail: "鍵を作る値と、身元の証明", tone: .response),
                .note(at: 0, "証明書を確かめ\n暗号化の鍵を決める", tone: .response),
                .marker("開始から120ms（curlのappconnect）"),
            ], startsNewPage: true),
            .init(caption: "ここで初めて、リクエストを送ります。", events: [
                .marker("4. HTTPのやり取り"),
                .message(from: 0, to: 2, "GET /products", detail: "リクエスト：ページが欲しい", tone: .request),
                .note(at: 2, "処理に80ms"),
                .message(from: 2, to: 0, "200 OK", detail: "レスポンス：ページを返す", tone: .response),
                .marker("開始から250ms（curlのstarttransfer）"),
            ], startsNewPage: true),
        ]
    )

    private static let connectionReuse = TimelineDiagram(
        groups: [
            .init(title: "1回目：新しく接続して送る", lanes: [
                .init(name: "内容", segments: [
                    .init(start: 0, end: 20, label: "DNS", color: .purple),
                    .init(start: 20, end: 70, label: "TCP", color: .orange),
                    .init(start: 70, end: 120, label: "TLS", color: .teal),
                    .init(start: 120, end: 250, label: "HTTPのやり取り", color: .blue),
                ]),
                .init(name: "時間", segments: [
                    .init(start: 0, end: 120, label: "接続の準備に120ms", color: DiagramTone.note.color, style: .text),
                    .init(start: 120, end: 250, label: "130ms", color: .blue, style: .text),
                ]),
            ], result: "合計250ms"),
            .init(title: "2回目：閉じずに残した接続で送る", lanes: [
                .init(name: "内容", segments: [
                    .init(start: 0, end: 130, label: "HTTPのやり取り", color: .blue),
                    .init(start: 130, end: 250, label: "準備がいらない", color: DiagramTone.response.color, style: .text),
                ]),
                .init(name: "時間", segments: [
                    .init(start: 0, end: 130, label: "130ms", color: .blue, style: .text),
                    .init(start: 130, end: 250, label: "120ms短い", color: DiagramTone.response.color, style: .text),
                ]),
            ], result: "合計130ms"),
        ],
        steps: [
            .init(caption: "新しい接続では、準備から始めます。", group: 0, until: 120),
            .init(caption: "準備が終わってから、やり取りします。", group: 0, until: 250),
            .init(caption: "接続を残しておくと、すぐに送れます。", group: 1, until: 250),
        ],
        end: 252,
        axisLabel: "経過時間（数値は例）"
    )

    // MARK: - メッセージの構造

    private static let message = MessageDiagram(
        messages: [
            .init(title: "リクエスト（クライアント → サーバー）", parts: [
                .init(name: "注文を作成", lines: ["POST /orders HTTP/1.1"], color: .blue, note: "リクエスト行：メソッド（操作）、対象のパス、バージョン"),
                .init(name: "送り先のホスト", lines: ["Host: api.example.com"], color: .orange, note: "ヘッダー：付加情報を「名前: 値」で渡す"),
                .init(name: "ボディの形式", lines: ["Content-Type: application/json"], color: .orange),
                .init(name: "ボディのバイト数", lines: ["Content-Length: 24"], color: .orange),
                .init(name: "空行：ヘッダーの終わり", lines: [""], color: .gray),
                .init(name: "商品42を1個", lines: [#"{"item_id":42,"count":1}"#], color: .purple, note: "ボディ：送るデータの本体"),
            ]),
            .init(title: "レスポンス（サーバー → クライアント）", parts: [
                .init(name: "作成できた", lines: ["HTTP/1.1 201 Created"], color: .blue, note: "ステータス行：結果を3桁の数字で返す"),
                .init(name: "作成した注文のURL", lines: ["Location: /orders/1001"], color: .orange),
                .init(name: "ボディの形式", lines: ["Content-Type: application/json"], color: .orange),
                .init(name: "ボディのバイト数", lines: ["Content-Length: 11"], color: .orange),
                .init(name: "空行：ヘッダーの終わり", lines: [""], color: .gray),
                .init(name: "作成した注文のID", lines: [#"{"id":1001}"#], color: .purple),
            ]),
        ],
        steps: [
            .init(caption: "1行目で、何をしてほしいかを伝えます。", message: 0, parts: [0]),
            .init(caption: "2行目からは、付加情報を並べます。", message: 0, parts: [1]),
            .init(caption: "ボディの読み方も、ヘッダーで伝えます。", message: 0, parts: [2, 3]),
            .init(caption: "空行の後に、送るデータが続きます。", message: 0, parts: [4, 5]),
            .init(caption: "レスポンスの1行目は、処理の結果です。", message: 1, parts: [0]),
            .init(caption: "ヘッダーの形は、リクエストと同じです。", message: 1, parts: [1, 2, 3]),
            .init(caption: "空行の後に、返すデータが続きます。", message: 1, parts: [4, 5]),
        ]
    )

    // MARK: - メソッドと再送

    private static let retry = SequenceDiagram(
        participants: ["クライアント\n注文する", "注文API\n注文を登録する"],
        steps: [
            .init(caption: "注文はできたのに、返事が届きません。", events: [
                .marker("そのまま送り直す場合"),
                .message(from: 0, to: 1, "POST /orders", detail: "1件注文したい", tone: .request),
                .note(at: 1, "注文1001を作成"),
                .message(from: 1, to: 0, "201 Created", detail: "作成できた", tone: .response, isLost: true),
                .note(at: 0, "返事が来ない\n作成されたか分からない", tone: .failure),
            ]),
            .init(caption: "そのまま送り直すと、注文が重複します。", events: [
                .message(from: 0, to: 1, "POST /orders", detail: "もう一度送る", tone: .request),
                .note(at: 1, "POSTは冪等でない\n→ 別の注文とみなし\n注文1002も作成", tone: .failure),
                .note(at: 0, "1件のつもりが、2件になる", tone: .failure),
            ]),
            .init(caption: "注文ごとに違うキーを付けて送ります。", events: [
                .marker("重複を見分けるキーを付ける場合"),
                .message(from: 0, to: 1, "POST /orders", detail: "Idempotency-Key: 7f3a", tone: .request),
                .note(at: 1, "注文1001を作成し\n7f3aと結果を保存"),
                .message(from: 1, to: 0, "201 Created", tone: .response, isLost: true),
                .note(at: 0, "返事が来ない", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "同じキーなら、保存した結果を返します。", events: [
                .message(from: 0, to: 1, "POST /orders", detail: "同じキー7f3aで送り直す", tone: .request),
                .note(at: 1, "7f3aは処理済み\n新しく作らない", tone: .response),
                .message(from: 1, to: 0, "201 Created", detail: "作成済みの注文1001", tone: .response),
                .note(at: 0, "注文は1件のまま", tone: .response),
            ]),
        ]
    )

    // MARK: - ステータスコード

    /// 行ごとに、右から左へ戻る結果を並べ、コードを決めた場所を比べる
    private static let statusCodes: BlockDiagram = {
        let rows = (0 ..< 5).flatMap { row -> [BlockDiagram.Block] in
            let y = 58 + CGFloat(row) * 50
            return [
                .init(id: "code\(row)", text: "", x: 0, width: 0.25, y: y, lines: 2),
                .init(id: "proxy\(row)", text: "", x: 0.36, width: 0.3, y: y, lines: 2),
                .init(id: "app\(row)", text: "", x: 0.77, width: 0.23, y: y, lines: 2),
            ]
        }
        let request: [BlockDiagram.Event] = [
            .link(from: "browser", to: "proxy", .request),
            .link(from: "proxy", to: "app", .request),
        ]
        /// アプリの結果を、プロキシがそのまま中継する
        func relayed(_ row: Int, app: String, code: String, tone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .text("app\(row)", app, tone),
                .together([.link(from: "app\(row)", to: "proxy\(row)", tone), .text("proxy\(row)", "中継する")]),
                .together([.link(from: "proxy\(row)", to: "code\(row)", tone), .text("code\(row)", code, tone)]),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "browser", text: "ブラウザ\n注文を見る", x: 0, width: 0.25, y: 0, lines: 2),
                .init(id: "proxy", text: "プロキシ\n中継する", x: 0.36, width: 0.3, y: 0, lines: 2),
                .init(id: "app", text: "アプリ\n処理する", x: 0.77, width: 0.23, y: 0, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 314, style: .note, lines: 2),
            ] + rows,
            steps: [
                .init(caption: "アプリの結果を、プロキシが中継します。", events: request + relayed(0, app: "注文1が\nある", code: "200\n成功", tone: .response)),
                .init(caption: "届いても、対象がなければ404です。", events: request + relayed(1, app: "注文999が\nない", code: "404\n対象がない", tone: .failure)),
                .init(caption: "処理の失敗は、アプリが500で返します。", events: request + relayed(2, app: "例外が\n発生", code: "500\nアプリの失敗", tone: .failure) + [
                    .text("result", "404と500を決めたのは、アプリ\n→ アプリのログから調べる", .note),
                ]),
                .init(caption: "接続できないときなどは、502になります。", events: [
                    .together([.link(from: "browser", to: "proxy", .request), .text("result", "")]),
                    .together([.text("proxy3", "中継する"), .text("app3", "停止中", .waiting)]),
                    .link(from: "proxy3", to: "app3", .failure, isBlocked: true),
                    .text("proxy3", "正しい応答を\n受け取れない", .failure),
                    .together([.link(from: "proxy3", to: "code3", .failure), .text("code3", "502\n中継の失敗", .failure)]),
                    .text("result", "502を決めたのは、プロキシ\n→ プロキシのログから調べる", .note),
                ]),
                .init(caption: "アプリは、処理を続けていることがあります。", events: [
                    .together([.link(from: "browser", to: "proxy", .request), .text("proxy4", "中継する"), .text("result", "")]),
                    .together([.link(from: "proxy4", to: "app4", .request), .text("app4", "処理に\n90秒かかる", .waiting)]),
                    .text("proxy4", "60秒で\n待つのをやめる", .failure),
                    .together([.link(from: "proxy4", to: "code4", .failure), .text("code4", "504\n時間切れ", .failure)]),
                    .text("result", "504を決めたのも、プロキシ\n→ プロキシのログから調べる", .note),
                ]),
            ]
        )
    }()

    // MARK: - ステートレスと Cookie

    private static let cookie = SequenceDiagram(
        participants: ["ブラウザ\nCookieを保存する", "サーバー\n利用者を見分ける"],
        steps: [
            .init(caption: "ログインすると、識別用のIDを受け取ります。", events: [
                .message(from: 0, to: 1, "POST /login", detail: "利用者42でログイン", tone: .request),
                .note(at: 1, "記録（セッション）を作る\nk3v9 = 利用者42"),
                .message(from: 1, to: 0, "200 OK", detail: "Set-Cookie: session_id=k3v9\nこのIDを保存してほしい", tone: .response),
                .note(at: 0, "Cookieとして保存"),
            ]),
            .init(caption: "次からは、ブラウザが自動でIDを送ります。", events: [
                .message(from: 0, to: 1, "GET /orders", detail: "Cookie: session_id=k3v9\n自動で付ける", tone: .request),
                .note(at: 1, "k3v9の記録を探す\n→ 利用者42だと分かる", tone: .response),
                .message(from: 1, to: 0, "200 OK", detail: "利用者42の注文", tone: .response),
            ]),
            .init(caption: "サーバーは、前のリクエストと結び付けません。", events: [
                .marker("Cookieがない場合"),
                .message(from: 0, to: 1, "GET /orders", detail: "IDなし", tone: .request),
                .note(at: 1, "1件ずつ、単独で解釈する\n→ ログインの直後でも\nだれからか分からない", tone: .failure),
                .message(from: 1, to: 0, "401 Unauthorized", detail: "ログインが必要", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let sessionStore = BlockDiagram(
        blocks: [
            .init(id: "title", text: "リクエストを2台に振り分ける構成\nログインの記録（セッション）を、各サーバーに保存", x: 0, width: 1, y: 0, style: .label, lines: 2),
            .init(id: "browser", text: "ブラウザ", x: 0.22, width: 0.56, y: 42, lines: 2),
            .init(id: "a", text: "サーバーA", x: 0, width: 0.4, y: 130),
            .init(id: "b", text: "サーバーB", x: 0.6, width: 0.4, y: 130),
            .init(id: "memoryA", text: "Aのメモリ\n記録なし", x: 0, width: 0.4, y: 200, lines: 2),
            .init(id: "memoryB", text: "Bのメモリ\n記録なし", x: 0.6, width: 0.4, y: 200, lines: 2),
            .init(id: "store", text: "", x: 0.15, width: 0.7, y: 200, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 252, style: .note),
        ],
        steps: [
            .init(caption: "ログインの記録は、Aだけに残ります。", events: [
                .link(from: "browser", to: "a", .request, label: "1. ログイン"),
                .together([.link(from: "a", to: "memoryA", .request, label: "記録を保存"), .text("memoryA", "Aのメモリ\nk3v9 = 利用者42", .request)]),
                .text("browser", "ブラウザ\nk3v9（記録のID）を保存", .response),
            ]),
            .init(caption: "別のサーバーには、その記録がありません。", events: [
                .link(from: "browser", to: "b", .request, label: "2. 注文を見たい\n（k3v9）"),
                .together([.link(from: "b", to: "memoryB", .request, label: "k3v9を探す"), .text("memoryB", "Bのメモリ\nk3v9がない", .failure)]),
                .text("result", "401：ログインしていない扱いになる", .failure),
            ]),
            .init(caption: "記録を、サーバーの外の1か所に置きます。", events: [
                .text("title", "リクエストを2台に振り分ける構成\nログインの記録（セッション）を、共有ストアに保存"),
                .text("memoryA", ""), .text("memoryB", ""),
                .text("store", "共有ストア（Redisなど）\n記録なし"),
                .link(from: "browser", to: "a", .request, label: "1. ログイン"),
                .together([.link(from: "a", to: "store", .request, label: "記録を保存"), .text("store", "共有ストア（Redisなど）\nk3v9 = 利用者42", .request)]),
                .text("browser", "ブラウザ\nk3v9（記録のID）を保存", .response),
            ], startsNewPage: true),
            .init(caption: "どのサーバーも、同じ記録を読めます。", events: [
                .link(from: "browser", to: "b", .request, label: "2. 注文を見たい\n（k3v9）"),
                .together([.link(from: "store", to: "b", .response, label: "k3v9を読む"), .text("b", "サーバーB", .response)]),
                .text("result", "200：Bでも、利用者42だと分かる", .response),
            ]),
        ]
    )

    // MARK: - 別オリジンへのリクエスト（CORS）

    private static let cors = SequenceDiagram(
        participants: ["JavaScript\napp.example.com", "ブラウザ\n許可を確かめる", "API\napi.example.com"],
        steps: [
            .init(caption: "送ってよいかを、先に問い合わせます。", events: [
                .marker("APIの許可がある場合：JSONのPOST"),
                .message(from: 0, to: 1, "POSTしたい", tone: .request),
                .note(at: 1, "ホストが違う = 別オリジン\nJSONのPOSTは\n先に許可を確かめる"),
                .message(from: 1, to: 2, "OPTIONS", detail: "送ってよいか", tone: .request),
                .message(from: 2, to: 1, "204", detail: "許可ヘッダーあり", tone: .response),
            ]),
            .init(caption: "許可があると、本来のリクエストを送ります。", events: [
                .message(from: 1, to: 2, "POST", tone: .request),
                .message(from: 2, to: 1, "201", detail: "許可ヘッダーあり", tone: .response),
                .message(from: 1, to: 0, "結果", detail: "内容を読める", tone: .response),
            ]),
            .init(caption: "許可がないと、POSTは送られません。", events: [
                .marker("APIの許可がない場合：JSONのPOST"),
                .message(from: 0, to: 1, "POSTしたい", tone: .request),
                .message(from: 1, to: 2, "OPTIONS", detail: "送ってよいか", tone: .request),
                .message(from: 2, to: 1, "204", detail: "許可ヘッダーなし", tone: .failure),
                .note(at: 1, "POSTを送らない", tone: .failure),
                .message(from: 1, to: 0, "CORSのエラー", tone: .failure),
                .note(at: 2, "ログに残るのは\nOPTIONSだけ"),
            ], startsNewPage: true),
            .init(caption: "GETは届きますが、結果を読めません。", events: [
                .marker("APIの許可がない場合：GET"),
                .message(from: 0, to: 1, "GETしたい", tone: .request),
                .note(at: 1, "ヘッダーを足さないGET\n→ 先に確かめない"),
                .message(from: 1, to: 2, "GET", tone: .request),
                .note(at: 2, "処理を終える"),
                .message(from: 2, to: 1, "200", detail: "許可ヘッダーなし", tone: .failure),
                .note(at: 1, "許可がないので\n内容を渡さない", tone: .failure),
                .message(from: 1, to: 0, "CORSのエラー", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    // MARK: - キャッシュ

    private static let cache = SequenceDiagram(
        participants: ["ブラウザ\n届いた内容を保存する", "サーバー\nファイルを返す"],
        steps: [
            .init(caption: "期限と、内容の版を一緒に受け取ります。", events: [
                .marker("1回目"),
                .message(from: 0, to: 1, "GET /app.css", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "Cache-Control: max-age=60\n60秒は、そのまま使える\nETag: \"v1\"（内容の版）", tone: .response),
                .note(at: 0, "内容と版を保存\n（キャッシュ）"),
            ]),
            .init(caption: "期限の間は、サーバーに問い合わせません。", events: [
                .marker("30秒後（期限の前）"),
                .note(at: 0, "通信せずに\n保存した内容を使う", tone: .response),
            ]),
            .init(caption: "期限が切れると、版を送って確かめます。", events: [
                .marker("90秒後（期限切れ）：変更なし"),
                .message(from: 0, to: 1, "GET /app.css", detail: "If-None-Match: \"v1\"\nv1から変わったか", tone: .request),
                .message(from: 1, to: 0, "304 Not Modified", detail: "変更なし（ボディは送らない）", tone: .response),
                .note(at: 0, "保存した内容を使う", tone: .response),
            ], startsNewPage: true),
            .init(caption: "変わっていれば、新しい内容が届きます。", events: [
                .marker("ファイルの更新後、期限切れ：変更あり"),
                .message(from: 0, to: 1, "GET /app.css", detail: "If-None-Match: \"v1\"", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "新しい内容、ETag: \"v2\"", tone: .response),
                .note(at: 0, "新しい内容に置き換える"),
            ]),
        ]
    )

    private static let cacheDeploy = SequenceDiagram(
        participants: ["ブラウザ\n届いた内容を保存する", "サーバー\nファイルを返す"],
        steps: [
            .init(caption: "期限を長くして、ファイルを保存させます。", events: [
                .marker("ファイル名が変わらない場合"),
                .message(from: 0, to: 1, "GET /app.js", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "max-age=86400（1日使える）", tone: .response),
                .note(at: 0, "app.jsを保存"),
            ]),
            .init(caption: "期限が切れるまで、更新に気付けません。", events: [
                .marker("デプロイ後"),
                .note(at: 1, "app.jsの中身を変更"),
                .note(at: 0, "URLが同じなので\n古いapp.jsを使う", tone: .failure),
            ]),
            .init(caption: "HTMLだけは、毎回確認させます。", events: [
                .marker("名前に、中身から計算したハッシュを入れる場合"),
                .message(from: 0, to: 1, "GET /", detail: "HTMLが欲しい", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "app.3f9a.jsを読み込む\nno-cache（毎回確認する）", tone: .response),
                .message(from: 0, to: 1, "GET /app.3f9a.js", detail: "3f9aがハッシュ", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "max-age=31536000（1年）", tone: .response),
            ], startsNewPage: true),
            .init(caption: "名前が変わるので、新しい方を取得します。", events: [
                .marker("デプロイ後（ハッシュを入れる場合）"),
                .note(at: 1, "中身を変更\n→ 名前がapp.8b21.jsになる"),
                .message(from: 0, to: 1, "GET /", detail: "HTMLは毎回確認する", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "app.8b21.jsを読み込む", tone: .response),
                .note(at: 0, "保存していない名前\n→ 取得する"),
                .message(from: 0, to: 1, "GET /app.8b21.js", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "新しいファイルを使える", tone: .response),
            ], startsNewPage: true),
        ]
    )

    // MARK: - HTTP/1.1・HTTP/2・HTTP/3

    private static let fileColors: [(name: String, color: Color)] = [("CSS", .blue), ("JS", .orange), ("画像", .green)]

    private static let multiplexing: TimelineDiagram = {
        func request(_ start: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: start + 10, label: "送信", color: DiagramTone.waiting.color)
        }
        func waiting(_ end: Double, _ label: String) -> TimelineDiagram.Segment {
            .init(start: 0, end: end, label: label, color: DiagramTone.waiting.color, style: .waiting)
        }
        // 1つの接続の帯域を分け合うため、フレームの長さの合計は HTTP/1.1 で3つのファイルを送る時間と同じになる
        let frameCounts = [4, 6, 6]
        var frames: [[TimelineDiagram.Segment]] = [[], [], []]
        var time = 10.0
        for round in 0 ..< 6 {
            for file in 0 ..< 3 where round < frameCounts[file] {
                frames[file].append(.init(start: time, end: time + 5, color: fileColors[file].color))
                time += 5
            }
        }
        return TimelineDiagram(
            groups: [
                .init(title: "HTTP/1.1：1つずつ順番に届く", lanes: [
                    .init(name: "CSS", segments: [request(0), .init(start: 10, end: 30, label: "受信", color: .blue)]),
                    .init(name: "JS", segments: [waiting(30, "CSSを待つ"), request(30), .init(start: 40, end: 70, label: "受信", color: .orange)]),
                    .init(name: "画像", segments: [waiting(70, "JSが終わるまで待つ"), request(70), .init(start: 80, end: 110, label: "受信", color: .green)]),
                ], result: "遅い"),
                .init(title: "HTTP/2：小さなフレームが混ざって届く", lanes: fileColors.indices.map { file in
                    .init(name: fileColors[file].name, segments: [request(0)] + frames[file])
                }, result: "早い"),
            ],
            steps: [
                .init(caption: "CSSが届き終わるまで、JSは待ちます。", group: 0, until: 30),
                .init(caption: "前が終わってから、次を頼みます。", group: 0, until: 110),
                .init(caption: "HTTP/2では、3つを同時に頼みます。", group: 1, until: 40),
                .init(caption: "前の完了を待たない分、早く終わります。", group: 1, until: 90),
            ],
            end: 112,
            axisLabel: "経過時間（模式図、どちらも接続は1つ）"
        )
    }()

    private static let packetLoss: TimelineDiagram = {
        func packet(_ time: Double, _ color: Color, _ label: String = "届く") -> TimelineDiagram.Segment {
            .init(start: time, end: time + 1, label: label, color: color)
        }
        func waiting(_ start: Double, _ end: Double, _ label: String) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: label, color: DiagramTone.waiting.color, style: .waiting)
        }
        func usable(_ start: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: 10, label: "すぐ使える", color: DiagramTone.response.color, style: .text)
        }
        let lost = TimelineDiagram.Segment(start: 3, end: 4, color: DiagramTone.failure.color, style: .lost)
        return TimelineDiagram(
            groups: [
                .init(title: "HTTP/2（TCP）：全体の順番を守る", lanes: [
                    .init(name: "CSS", segments: [packet(0, .blue), packet(4, .blue), waiting(5, 9, "JSを待つ"), packet(9, .blue, "使う")]),
                    .init(name: "JS", segments: [packet(1, .orange), lost, waiting(4, 8, "再送を待つ"), packet(8, .orange, "再送"), packet(9, .orange, "使う")]),
                    .init(name: "画像", segments: [packet(2, .green), packet(5, .green), waiting(6, 9, "JSを待つ"), packet(9, .green, "使う")]),
                ]),
                .init(title: "HTTP/3（QUIC）：ファイルごとに順番を守る", lanes: [
                    .init(name: "CSS", segments: [packet(0, .blue), packet(4, .blue), usable(5)]),
                    .init(name: "JS", segments: [packet(1, .orange), lost, waiting(4, 8, "再送を待つ"), packet(8, .orange, "再送"), packet(9, .orange, "使う")]),
                    .init(name: "画像", segments: [packet(2, .green), packet(5, .green), usable(6)]),
                ]),
            ],
            steps: [
                .init(caption: "JSのデータが1つ、途中で失われました。", group: 0, until: 4),
                .init(caption: "CSSと画像は、届いていても使えません。", group: 0, until: 10),
                .init(caption: "HTTP/3でも、同じように失われたとします。", group: 1, until: 4),
                .init(caption: "待つのは、失われたJSだけです。", group: 1, until: 10),
            ],
            end: 10.1,
            axisLabel: "経過時間（模式図、✕は失われたデータ）"
        )
    }()

    // MARK: - 障害を調べる順序

    private static let troubleshooting: BlockDiagram = {
        /// 右側の、止まったときに出る文と、その意味
        func failure(_ id: String, y: CGFloat, lines: Int = 1) -> [BlockDiagram.Block] {
            [
                .init(id: id, text: "", x: 0.46, width: 0.54, y: y),
                .init(id: id + "Note", text: "", x: 0.46, width: 0.54, y: y + 28, style: .note, lines: lines),
            ]
        }
        func fail(_ from: String, _ id: String, _ text: String, _ note: String) -> [BlockDiagram.Event] {
            [
                .together([.link(from: from, to: id, .failure), .text(id, text, .failure)]),
                .text(id + "Note", note, .failure),
            ]
        }
        func pass(_ from: String, _ to: String, _ text: String) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, .response, label: "成功"), .text(to, text, .request)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "stepName", text: "curl -v の通信の順番", x: 0, width: 0.36, y: 0, style: .label),
                .init(id: "failureName", text: "そこで止まったときの表示", x: 0.46, width: 0.54, y: 0, style: .label),
                .init(id: "dns", text: "1. 名前解決\nIPアドレスを調べる", x: 0, width: 0.36, y: 26, lines: 2),
                .init(id: "tcp", text: "", x: 0, width: 0.36, y: 119, lines: 2),
                .init(id: "tls", text: "", x: 0, width: 0.36, y: 216, lines: 2),
                .init(id: "http", text: "", x: 0, width: 0.36, y: 296, lines: 2),
                .init(id: "httpNote", text: "", x: 0, width: 0.36, y: 340, style: .note, lines: 3),
            ] + failure("resolve", y: 26) + failure("refused", y: 90) + failure("timeout", y: 154)
                + failure("certificate", y: 218, lines: 2) + failure("status", y: 296, lines: 3),
            steps: [
                .init(caption: "名前解決に失敗すると、接続できません。", events: [
                    .mark(["dns"], .request),
                ] + fail("dns", "resolve", "Could not resolve host", "接続先のIPアドレスが不明")),
                .init(caption: "接続の失敗は、2種類に分かれます。", events: [
                    pass("dns", "tcp", "2. TCP接続\nサーバーにつなぐ"),
                ] + fail("tcp", "refused", "Connection refused", "待ち受けるプロセスがないなど")
                    + fail("tcp", "timeout", "タイムアウト", "途中で捨てられ、返事がないなど")),
                .init(caption: "ここでは、リクエストをまだ送っていません。", events: [
                    pass("tcp", "tls", "3. TLS\n暗号化を準備する"),
                ] + fail("tls", "certificate", "certificate has expired", "証明書の期限切れ\nホスト名の不一致でも止まる")),
                .init(caption: "5xxなら、ログで調べる場所を決めます。", events: [
                    pass("tls", "http", "4. HTTP\nページを頼む"),
                    .text("httpNote", "1〜3で失敗すると\nアプリに届かず\nログも残らない", .note),
                ] + fail("http", "status", "5xx（サーバー側の問題）", "アプリに同じ時刻のログが\nある → アプリを調べる\nない → 手前のプロキシを調べる")),
            ]
        )
    }()
}
