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
        participants: ["ブラウザ", "DNSリゾルバー", "Webサーバー"],
        steps: [
            .init(caption: "名前解決を代行するDNSリゾルバーにホスト名を問い合わせ、WebサーバーのIPアドレスを受け取ります。", events: [
                .message(from: 0, to: 1, "example.com", tone: .request),
                .message(from: 1, to: 0, "203.0.113.10", tone: .response),
                .marker("time_namelookup 20ms"),
            ]),
            .init(caption: "そのIPアドレスの443番ポートに、要求のSYN、応答のSYN-ACK、確認のACKの順に送り合い、TCP接続を作ります。", events: [
                .message(from: 0, to: 2, "SYN", tone: .request),
                .message(from: 2, to: 0, "SYN-ACK", tone: .response),
                .message(from: 0, to: 2, "ACK", tone: .request),
                .marker("time_connect 70ms"),
            ]),
            .init(caption: "TLSハンドシェイクで、サーバーの身元を示す証明書を検証し、暗号化に使う鍵を決めます。TLS 1.3では1往復で済みます。", events: [
                .message(from: 0, to: 2, "ClientHello", tone: .request),
                .message(from: 2, to: 0, "ServerHello, 証明書, Finished", tone: .response),
                .message(from: 0, to: 2, "Finished", tone: .request),
                .marker("time_appconnect 120ms"),
            ], startsNewPage: true),
            .init(caption: "ここで初めてHTTPリクエストを送ります。サーバーの処理が終わると、レスポンスが届き始めます。", events: [
                .message(from: 0, to: 2, "GET /products", tone: .request),
                .note(at: 2, "処理 80ms"),
                .message(from: 2, to: 0, "200 OK", tone: .response),
                .marker("time_starttransfer 250ms"),
            ]),
        ]
    )

    private static let connectionReuse = TimelineDiagram(
        groups: [
            .init(title: "新しい接続で送る", lanes: [
                .init(name: "1回目", segments: [
                    .init(start: 0, end: 20, label: "DNS", color: .purple),
                    .init(start: 20, end: 70, label: "TCP", color: .orange),
                    .init(start: 70, end: 120, label: "TLS", color: .teal),
                    .init(start: 120, end: 250, label: "HTTP", color: .blue),
                ]),
            ], result: "250ms"),
            .init(title: "同じ接続を再利用する", lanes: [
                .init(name: "2回目", segments: [
                    .init(start: 0, end: 130, label: "HTTP", color: .blue),
                ]),
            ], result: "130ms"),
        ],
        steps: [
            .init(caption: "1回目のリクエストは、DNS・TCP・TLSの準備に120msかかり、HTTPのやり取りと合わせて250msになります。", group: 0, until: 250, motion: 3),
            .init(caption: "接続を閉じずに2回目を送ると、準備の120msがなくなり、HTTPのやり取りの130msだけで終わります。", group: 1, until: 130, motion: 1.6),
        ],
        end: 260,
        axisLabel: "経過時間"
    )

    // MARK: - メッセージの構造

    private static let message = MessageDiagram(
        messages: [
            .init(title: "リクエスト", parts: [
                .init(name: "リクエスト行", lines: ["POST /orders HTTP/1.1"], color: .blue),
                .init(name: "ヘッダー", lines: ["Host: api.example.com", "Content-Type: application/json", "Content-Length: 24"], color: .orange),
                .init(name: "空行", lines: [""], color: .gray),
                .init(name: "ボディ", lines: [#"{"item_id":42,"count":1}"#], color: .purple),
            ]),
            .init(title: "レスポンス", parts: [
                .init(name: "ステータス行", lines: ["HTTP/1.1 201 Created"], color: .blue),
                .init(name: "ヘッダー", lines: ["Location: /orders/1001", "Content-Type: application/json", "Content-Length: 11"], color: .orange),
                .init(name: "空行", lines: [""], color: .gray),
                .init(name: "ボディ", lines: [#"{"id":1001}"#], color: .purple),
            ]),
        ],
        steps: [
            .init(caption: "1行目はリクエスト行で、メソッド・対象のパス・HTTPのバージョンを並べます。", message: 0, parts: [0]),
            .init(caption: "ヘッダーは「名前: 値」の形で付加情報を渡します。Content-Typeはボディの形式、Content-Lengthはボディのバイト数を示します。", message: 0, parts: [1]),
            .init(caption: "空行でヘッダーが終わり、その後にボディが続きます。ボディは送るデータの本体で、この例では24バイトのJSONです。", message: 0, parts: [2, 3]),
            .init(caption: "レスポンスの1行目はステータス行で、処理の結果を3桁のステータスコードで返します。", message: 1, parts: [0]),
            .init(caption: "Locationヘッダーは、作成した注文のURLを示します。", message: 1, parts: [1]),
            .init(caption: "リクエストと同じように、空行の後にボディが続きます。作成した注文のIDが入っています。", message: 1, parts: [2, 3]),
        ]
    )

    // MARK: - メソッドと再送

    private static let retry = SequenceDiagram(
        participants: ["クライアント", "注文API"],
        steps: [
            .init(caption: "注文は作成されましたが、201のレスポンスが途中で失われました。クライアントからは、成功したかどうか分かりません。", events: [
                .message(from: 0, to: 1, "POST /orders", tone: .request),
                .note(at: 1, "注文1001を作成"),
                .message(from: 1, to: 0, "201 Created", tone: .response, isLost: true),
                .note(at: 0, "タイムアウト", tone: .failure),
            ]),
            .init(caption: "そのまま再送すると、サーバーは別の注文として処理し、注文が2件できます。", events: [
                .message(from: 0, to: 1, "POST /orders", detail: "再送", tone: .request),
                .note(at: 1, "注文1002を作成（重複）", tone: .failure),
                .message(from: 1, to: 0, "201 Created", tone: .response),
            ]),
            .init(caption: "リクエストに、重複を見分けるIdempotency-Keyを付け、サーバーは処理結果をキーと一緒に保存します。", events: [
                .message(from: 0, to: 1, "POST /orders", detail: "Idempotency-Key: 7f3a", tone: .request),
                .note(at: 1, "注文1001を作成し、7f3aを保存"),
                .message(from: 1, to: 0, "201 Created", tone: .response, isLost: true),
                .note(at: 0, "タイムアウト", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "同じキーで再送すると、サーバーは保存した結果を返します。注文は1件のままです。", events: [
                .message(from: 0, to: 1, "POST /orders", detail: "Idempotency-Key: 7f3a", tone: .request),
                .note(at: 1, "7f3aは処理済み", tone: .response),
                .message(from: 1, to: 0, "201 Created", detail: "注文1001", tone: .response),
            ]),
        ]
    )

    // MARK: - ステータスコード

    private static let statusCodes = SequenceDiagram(
        participants: ["ブラウザ", "プロキシ", "アプリ"],
        steps: [
            .init(caption: "200：アプリが処理を終え、結果を返しました。プロキシはそのまま中継します。", events: [
                .message(from: 0, to: 1, "GET", detail: "/orders/1", tone: .request),
                .message(from: 1, to: 2, "GET", detail: "/orders/1", tone: .request),
                .message(from: 2, to: 1, "200", tone: .response),
                .message(from: 1, to: 0, "200", tone: .response),
            ], secondsPerEvent: 0.7),
            .init(caption: "404：リクエストはアプリまで届きましたが、対象のデータやURLがありませんでした。", events: [
                .message(from: 0, to: 1, "GET", detail: "/orders/999", tone: .request),
                .message(from: 1, to: 2, "GET", detail: "/orders/999", tone: .request),
                .note(at: 2, "注文999がない"),
                .message(from: 2, to: 1, "404", tone: .failure),
                .message(from: 1, to: 0, "404", tone: .failure),
            ], startsNewPage: true, secondsPerEvent: 0.7),
            .init(caption: "500：アプリの処理中に例外が起き、アプリ自身がエラーを返しました。", events: [
                .message(from: 0, to: 1, "GET", detail: "/orders/1", tone: .request),
                .message(from: 1, to: 2, "GET", detail: "/orders/1", tone: .request),
                .note(at: 2, "例外が発生", tone: .failure),
                .message(from: 2, to: 1, "500", tone: .failure),
                .message(from: 1, to: 0, "500", tone: .failure),
            ], startsNewPage: true, secondsPerEvent: 0.7),
            .init(caption: "502：プロキシがアプリに接続できないか、正しいレスポンスを受け取れません。エラーを返すのはプロキシです。", events: [
                .message(from: 0, to: 1, "GET", detail: "/orders/1", tone: .request),
                .message(from: 1, to: 2, "GET", tone: .request, isLost: true),
                .note(at: 1, "接続を拒否された", tone: .failure),
                .message(from: 1, to: 0, "502", tone: .failure),
            ], startsNewPage: true, secondsPerEvent: 0.7),
            .init(caption: "504：アプリの応答が、プロキシの待ち時間の上限までに届きません。アプリ側では処理が続いていることがあります。", events: [
                .message(from: 0, to: 1, "GET", detail: "/orders/1", tone: .request),
                .message(from: 1, to: 2, "GET", detail: "/orders/1", tone: .request),
                .note(at: 2, "処理に90秒"),
                .note(at: 1, "60秒で打ち切り", tone: .failure),
                .message(from: 1, to: 0, "504", tone: .failure),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    // MARK: - ステートレスと Cookie

    private static let cookie = SequenceDiagram(
        participants: ["ブラウザ", "サーバー"],
        steps: [
            .init(caption: "ログインすると、サーバーは記録（セッション）を作り、IDをSet-Cookieヘッダーで渡します。ブラウザはこれを保存します。", events: [
                .message(from: 0, to: 1, "POST /login", tone: .request),
                .note(at: 1, "k3v9 = 利用者42 を保存"),
                .message(from: 1, to: 0, "200 OK", detail: "Set-Cookie: session_id=k3v9", tone: .response),
                .note(at: 0, "Cookieを保存"),
            ]),
            .init(caption: "次のリクエストには、ブラウザがCookieを自動で付けます。サーバーはIDからセッションを探し、利用者を特定します。", events: [
                .message(from: 0, to: 1, "GET /orders", detail: "Cookie: session_id=k3v9", tone: .request),
                .note(at: 1, "k3v9 → 利用者42", tone: .response),
                .message(from: 1, to: 0, "200 OK", tone: .response),
            ]),
            .init(caption: "Cookieがないと、直前にログインした利用者からのリクエストでも、サーバーには区別できません。", events: [
                .message(from: 0, to: 1, "GET /orders", detail: "Cookieなし", tone: .request),
                .note(at: 1, "利用者を特定できない", tone: .failure),
                .message(from: 1, to: 0, "401 Unauthorized", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let sessionStore = SequenceDiagram(
        participants: ["ブラウザ", "サーバーA", "サーバーB"],
        steps: [
            .init(caption: "サーバーが2台あり、ログインをサーバーAが処理しました。セッションはサーバーAのメモリにだけあります。", events: [
                .message(from: 0, to: 1, "POST /login", tone: .request),
                .note(at: 1, "メモリにk3v9を保存"),
                .message(from: 1, to: 0, "200 OK", tone: .response),
            ]),
            .init(caption: "次のリクエストがサーバーBに振り分けられると、k3v9が見つからず、ログインしていない扱いになります。", events: [
                .message(from: 0, to: 2, "GET /orders", detail: "Cookie: session_id=k3v9", tone: .request),
                .note(at: 2, "k3v9がない", tone: .failure),
                .message(from: 2, to: 0, "401 Unauthorized", tone: .failure),
            ]),
            .init(caption: "セッションを、すべてのサーバーから読める共有ストア（Redisなどのデータベース）に保存します。", events: [
                .message(from: 0, to: 1, "POST /login", tone: .request),
                .note(at: 1, "共有ストアにk3v9を保存"),
                .message(from: 1, to: 0, "200 OK", tone: .response),
            ], startsNewPage: true),
            .init(caption: "サーバーBも共有ストアからk3v9を取得できるため、どのサーバーに振り分けられても利用者を特定できます。", events: [
                .message(from: 0, to: 2, "GET /orders", detail: "Cookie: session_id=k3v9", tone: .request),
                .note(at: 2, "共有ストアからk3v9を取得", tone: .response),
                .message(from: 2, to: 0, "200 OK", tone: .response),
            ]),
        ]
    )

    // MARK: - 別オリジンへのリクエスト（CORS）

    private static let cors = SequenceDiagram(
        participants: ["ブラウザ", "API"],
        steps: [
            .init(caption: "app.example.comのページが、api.example.comへJSONをPOSTします。ブラウザは先にOPTIONSを送り、許可されているかを確認します。これをプリフライトと呼びます。", events: [
                .message(from: 0, to: 1, "OPTIONS /orders", detail: "プリフライト", tone: .request),
                .note(at: 1, "app.example.comからのPOSTを許可"),
                .message(from: 1, to: 0, "204 No Content", detail: "許可のヘッダーあり", tone: .response),
            ]),
            .init(caption: "許可を確認できると、ブラウザはPOSTを送ります。レスポンスにも許可のヘッダーが付いているため、JavaScriptが内容を読めます。", events: [
                .message(from: 0, to: 1, "POST /orders", tone: .request),
                .message(from: 1, to: 0, "201 Created", detail: "許可のヘッダーあり", tone: .response),
                .note(at: 0, "JavaScriptに渡す", tone: .response),
            ]),
            .init(caption: "許可のヘッダーが返らないと、ブラウザはPOSTを送りません。サーバーのログに残るのはOPTIONSだけになります。", events: [
                .message(from: 0, to: 1, "OPTIONS /orders", detail: "プリフライト", tone: .request),
                .message(from: 1, to: 0, "204 No Content", detail: "許可のヘッダーなし", tone: .failure),
                .note(at: 0, "CORSのエラー（POSTは送らない）", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "追加のヘッダーがないGETなどでは、プリフライトを行いません。サーバーは処理を終えていますが、ブラウザはレスポンスをJavaScriptに渡しません。", events: [
                .message(from: 0, to: 1, "GET /orders", tone: .request),
                .note(at: 1, "処理を行う"),
                .message(from: 1, to: 0, "200 OK", detail: "許可のヘッダーなし", tone: .failure),
                .note(at: 0, "CORSのエラー（内容を読めない）", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    // MARK: - キャッシュ

    private static let cache = SequenceDiagram(
        participants: ["ブラウザ", "サーバー"],
        steps: [
            .init(caption: "1回目はサーバーから取得し、レスポンスを保存します。max-age=60は、60秒間は再利用してよいという指定です。", events: [
                .message(from: 0, to: 1, "GET /app.css", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: #"max-age=60, ETag: "v1""#, tone: .response),
                .note(at: 0, "レスポンスを保存"),
            ]),
            .init(caption: "30秒後は期限内なので、サーバーに問い合わせず、保存したレスポンスを使います。", events: [
                .marker("30秒後"),
                .note(at: 0, "保存済みを使う（通信なし）", tone: .response),
            ]),
            .init(caption: "90秒後は期限切れなので、If-None-MatchでETagを送って確認します。変更がなければ、ボディのない304が返ります。", events: [
                .marker("90秒後"),
                .message(from: 0, to: 1, "GET /app.css", detail: #"If-None-Match: "v1""#, tone: .request),
                .message(from: 1, to: 0, "304 Not Modified", detail: "ボディなし", tone: .response),
                .note(at: 0, "保存済みを使う", tone: .response),
            ]),
            .init(caption: "サーバーのファイルが変わっていれば、200と新しいボディ、新しいETagが返ります。ブラウザは保存した内容を置き換えます。", events: [
                .marker("ファイルの更新後、期限が切れたとき"),
                .message(from: 0, to: 1, "GET /app.css", detail: #"If-None-Match: "v1""#, tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: #"新しいボディ, ETag: "v2""#, tone: .response),
                .note(at: 0, "新しいレスポンスを保存"),
            ], startsNewPage: true),
        ]
    )

    private static let cacheDeploy = SequenceDiagram(
        participants: ["ブラウザ", "サーバー"],
        steps: [
            .init(caption: "app.jsにmax-age=86400を付けて配信すると、ブラウザは1日間、保存したファイルをそのまま使います。", events: [
                .message(from: 0, to: 1, "GET /app.js", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "max-age=86400", tone: .response),
                .note(at: 0, "app.jsを保存"),
            ]),
            .init(caption: "デプロイでapp.jsの内容を変えても、URLは同じなので、ブラウザは期限が切れるまで古いファイルを使います。", events: [
                .marker("デプロイ後"),
                .note(at: 1, "app.jsの内容を変更"),
                .note(at: 0, "古いapp.jsを使う（通信なし）", tone: .failure),
            ]),
            .init(caption: "ファイル名に内容のハッシュを入れて長く保存させ、HTMLには毎回確認するno-cacheを付けます。", events: [
                .message(from: 0, to: 1, "GET /", tone: .request),
                .message(from: 1, to: 0, "200 OK（no-cache）", detail: "app.3f9a.jsを参照", tone: .response),
                .message(from: 0, to: 1, "GET /app.3f9a.js", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "max-age=31536000", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.8),
            .init(caption: "デプロイするとファイル名が変わり、HTMLが新しい名前を参照します。URLが違うため古いキャッシュは使われず、新しいファイルを取得します。", events: [
                .marker("デプロイ後"),
                .message(from: 0, to: 1, "GET /", tone: .request),
                .message(from: 1, to: 0, "200 OK（no-cache）", detail: "app.8b21.jsを参照", tone: .response),
                .note(at: 0, "保存済みのapp.3f9a.jsは使わない"),
                .message(from: 0, to: 1, "GET /app.8b21.js", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "max-age=31536000", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.8),
        ]
    )

    // MARK: - HTTP/1.1・HTTP/2・HTTP/3

    private static let fileColors: [(name: String, color: Color)] = [("CSS", .blue), ("JS", .orange), ("画像", .green)]

    private static let multiplexing: TimelineDiagram = {
        func waiting(_ start: Double, _ end: Double, _ label: String = "") -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: label, color: DiagramTone.waiting.color, style: .waiting)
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
                .init(title: "HTTP/1.1（1つの接続）", lanes: [
                    .init(name: "CSS", segments: [waiting(0, 10), .init(start: 10, end: 30, label: "受信", color: .blue)]),
                    .init(name: "JS", segments: [waiting(0, 40, "順番待ち"), .init(start: 40, end: 70, label: "受信", color: .orange)]),
                    .init(name: "画像", segments: [waiting(0, 80, "順番待ち"), .init(start: 80, end: 110, label: "受信", color: .green)]),
                ]),
                .init(title: "HTTP/2（1つの接続）", lanes: fileColors.indices.map { file in
                    .init(name: fileColors[file].name, segments: [waiting(0, 10)] + frames[file])
                }),
            ],
            steps: [
                .init(caption: "HTTP/1.1では、CSSを受信し終えるまで、同じ接続でJSのレスポンスを受け取れません。点線は待ち時間を示します。", group: 0, until: 30, motion: 1.2),
                .init(caption: "JS、画像の順に、前のレスポンスが終わってから次が始まります。リクエストの往復も毎回待ちます。", group: 0, until: 110, motion: 3),
                .init(caption: "HTTP/2では、3つのリクエストを同時に送ります。レスポンスはフレームに分かれ、1つの接続の中で混ざって届きます。", group: 1, until: 40, motion: 1.6),
                .init(caption: "前のファイルの完了を待つ時間がなくなり、同じ回線の速さでも早く終わります。", group: 1, until: 90, motion: 2),
            ],
            end: 114,
            axisLabel: "経過時間（模式図）"
        )
    }()

    private static let packetLoss: TimelineDiagram = {
        func packet(_ time: Double, _ color: Color) -> TimelineDiagram.Segment {
            .init(start: time, end: time + 1, color: color)
        }
        func waiting(_ start: Double, _ end: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: "待ち", color: DiagramTone.waiting.color, style: .waiting)
        }
        let lost = TimelineDiagram.Segment(start: 3, end: 4, color: DiagramTone.failure.color, style: .lost)
        return TimelineDiagram(
            groups: [
                .init(title: "HTTP/2（TCP）", lanes: [
                    .init(name: "CSS", segments: [packet(0, .blue), waiting(4, 8), packet(8, .blue)]),
                    .init(name: "JS", segments: [packet(1, .orange), lost, waiting(4, 8), packet(8, .orange)]),
                    .init(name: "画像", segments: [packet(2, .green), waiting(5, 8), packet(8, .green)]),
                ]),
                .init(title: "HTTP/3（QUIC）", lanes: [
                    .init(name: "CSS", segments: [packet(0, .blue), packet(4, .blue)]),
                    .init(name: "JS", segments: [packet(1, .orange), lost, waiting(4, 8), packet(8, .orange)]),
                    .init(name: "画像", segments: [packet(2, .green), packet(5, .green)]),
                ]),
            ],
            steps: [
                .init(caption: "3つのファイルのパケットを順に受信している途中で、JSのパケットが1つ失われました（赤い印）。", group: 0, until: 4, motion: 1.8),
                .init(caption: "TCPは接続全体で順序を守ります。後から届いたCSSと画像のデータも、JSの再送が届くまでブラウザに渡されません。", group: 0, until: 9, motion: 2.4),
                .init(caption: "HTTP/3がTCPの代わりに使うQUICでも、JSのパケットが同じように失われたとします。", group: 1, until: 4, motion: 1.8),
                .init(caption: "QUICは、ファイルごとの流れ（ストリーム）の中で順序を守ります。待つのはJSだけで、CSSと画像は届いた時点で処理できます。", group: 1, until: 9, motion: 2.4),
            ],
            end: 9.3,
            axisLabel: "経過時間（模式図）"
        )
    }()

    // MARK: - 障害を調べる順序

    private static let troubleshooting = SequenceDiagram(
        participants: ["DNS", "curl", "プロキシ", "アプリ"],
        steps: [
            .init(caption: "名前解決に失敗すると、接続先のIPアドレスが分からず、ここで終わります。", events: [
                .message(from: 1, to: 0, "問い合わせ", tone: .request),
                .message(from: 0, to: 1, "該当なし", tone: .failure),
                .note(at: 1, "Could not resolve host", tone: .failure),
            ]),
            .init(caption: "TCP接続の失敗には2種類あります。Connection refusedは、そのポートで待ち受けるプロセスがないときなどに出ます。タイムアウトは、ファイアウォールなどで通信が捨てられ、返事がないときに出ます。", events: [
                .marker("名前解決は成功"),
                .message(from: 1, to: 2, "SYN", tone: .request, isLost: true),
                .note(at: 1, "Connection refused / タイムアウト", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "接続できても、証明書の期限切れやホスト名の不一致があると、TLSで止まります。HTTPリクエストはまだ送られていません。", events: [
                .marker("名前解決・TCP接続は成功"),
                .message(from: 1, to: 2, "TLS開始", tone: .request),
                .message(from: 2, to: 1, "証明書", tone: .response),
                .note(at: 1, "certificate has expired", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "ステータスコードが返れば、通信の準備は成功しています。5xxなら、アプリのログに同じ時刻のリクエストがあるかで、プロキシとアプリのどちらを調べるかを決めます。", events: [
                .marker("名前解決・TCP接続・TLSは成功"),
                .message(from: 1, to: 2, "GET /", tone: .request),
                .message(from: 2, to: 3, "GET /", tone: .request),
                .note(at: 3, "ログに残っているか"),
                .message(from: 2, to: 1, "5xx", tone: .failure),
            ], startsNewPage: true),
        ]
    )
}
