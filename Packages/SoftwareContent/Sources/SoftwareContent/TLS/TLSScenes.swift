import KnowledgeUI
import SwiftUI

/// TLS の記事に差し込むアニメーション
enum TLSScenes {
    static let all: [KnowledgeScene] = [
        protection.scene(id: "tls-protection"),
        handshake.scene(id: "tls-handshake"),
        chain.scene(id: "tls-chain"),
        renewal.scene(id: "tls-renewal"),
        termination.scene(id: "tls-termination"),
    ]

    private static let protection = SequenceDiagram(
        participants: ["ブラウザ", "途中の機器\n公衆Wi-Fiなど", "サーバー"],
        steps: [
            .init(caption: "途中の機器を管理する人が、内容を読めます。", events: [
                .marker("HTTP：内容をそのまま送る"),
                .message(from: 0, to: 1, "POST /login", detail: "ログインする\npass=abc123", tone: .request),
                .note(at: 1, "管理する人が\nパスワードを読める", tone: .failure),
                .message(from: 1, to: 2, "POST /login", detail: "pass=abc123", tone: .request),
            ]),
            .init(caption: "内容を書き換えることもできます。", events: [
                .message(from: 2, to: 1, "200 OK", detail: "本物のページ", tone: .response),
                .note(at: 1, "ページを書き換える", tone: .failure),
                .message(from: 1, to: 0, "200 OK", detail: "偽のページ", tone: .failure),
                .note(at: 0, "変わったことに\n気付けない", tone: .failure),
            ]),
            .init(caption: "暗号化すると、途中では読めません。", events: [
                .marker("HTTPS：暗号化して送る"),
                .note(at: 0, "サーバーと決めた鍵で\n暗号化する", tone: .request),
                .message(from: 0, to: 1, "8f 2a c1 …", detail: "暗号化した\nログインの内容", tone: .request),
                .note(at: 1, "鍵がないので\n内容を読めない", tone: .response),
                .message(from: 1, to: 2, "8f 2a c1 …", tone: .request),
                .note(at: 2, "同じ鍵で元に戻す\n（復号）", tone: .response),
            ], startsNewPage: true),
            .init(caption: "書き換えても、受け取る側が気付きます。", events: [
                .marker("HTTPS：途中で書き換えられた場合"),
                .message(from: 2, to: 1, "d4 07 9b …", detail: "暗号化した\nページ", tone: .response),
                .note(at: 1, "1バイトだけ変える", tone: .failure),
                .message(from: 1, to: 0, "d4 07 00 …", detail: "変えたデータ", tone: .failure),
                .note(at: 0, "検査で改ざんに気付く\n→ 接続を切る", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let handshake = SequenceDiagram(
        participants: ["ブラウザ", "サーバー\n証明書と秘密鍵を持つ"],
        steps: [
            .init(caption: "ブラウザが、暗号化の準備を始めます。", events: [
                .marker("1. 暗号化に使う鍵を決める"),
                .message(from: 0, to: 1, "ClientHello", detail: "使える暗号方式、ホスト名\n鍵の材料A", tone: .request),
            ]),
            .init(caption: "材料を交換し、同じ鍵をそれぞれが作ります。", events: [
                .message(from: 1, to: 0, "ServerHello", detail: "鍵の材料B", tone: .response),
                .note(at: 0, "自分の秘密の値 ＋ 材料B\n→ 共通の鍵"),
                .note(at: 1, "自分の秘密の値 ＋ 材料A\n→ 共通の鍵（同じ値）"),
                .marker("鍵そのものは、一度も送らない"),
            ]),
            .init(caption: "接続先が本物かを、ブラウザが確かめます。", events: [
                .marker("2. 接続先を確かめる（ここから暗号化）"),
                .message(from: 1, to: 0, "証明書", detail: "ホスト名と公開鍵に、\n認証局（発行元）が署名", tone: .response),
                .note(at: 0, "認証局の署名を検証\n→ このホスト名の公開鍵", tone: .response),
                .note(at: 0, "証明書は、だれでもコピーできる\n→ 本当の持ち主かは、まだ不明"),
                .message(from: 1, to: 0, "サーバーの署名、Finished（完了）", detail: "持ち主だけが持つ秘密鍵で、\nこの接続のために作った値", tone: .response),
                .note(at: 0, "公開鍵で検証できた\n→ 対になる秘密鍵を持つ、本物", tone: .response),
            ], startsNewPage: true),
            .init(caption: "1往復待つだけで、リクエストを送れます。", events: [
                .marker("3. リクエストを送る"),
                .message(from: 0, to: 1, "Finished", detail: "準備の完了", tone: .request),
                .note(at: 0, "TLS 1.3で待つのは1往復だけ\n（ClientHelloと、その返事）", tone: .response),
                .message(from: 0, to: 1, "GET /", detail: "ページが欲しい", tone: .request),
            ], startsNewPage: true),
        ]
    )

    private static let chain = RegionDiagram(
        regions: [
            .init(title: "端末に、はじめから入っている", x: 0, width: 1, y: 28, height: 72),
            .init(title: "サーバーが送ってくる", x: 0, width: 1, y: 140, height: 160, isTitleAtBottom: true),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "クライアントが、3つを確かめる", x: 0, width: 1, y: 0, style: .label),
                .init(id: "root", text: "ルート証明書\n認証局の大もと", x: 0.03, width: 0.42, y: 52, lines: 2),
                .init(id: "middle", text: "中間証明書\nふだんの署名に使う", x: 0.03, width: 0.42, y: 148, lines: 2),
                .init(id: "leaf", text: "サーバー証明書\nwww.example.com", x: 0.03, width: 0.42, y: 234, lines: 2),
                .init(id: "rootNote", text: "", x: 0.49, width: 0.48, y: 52, style: .note, lines: 2),
                .init(id: "middleNote", text: "", x: 0.49, width: 0.48, y: 148, style: .note, lines: 2),
                .init(id: "leafNote", text: "", x: 0.49, width: 0.48, y: 234, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 308, style: .note),
            ],
            steps: [
                .init(caption: "まず、証明書の名前と期限を確かめます。", events: [
                    .mark(["leaf"], .request),
                    .text("leafNote", "1. 接続先の名前と同じ\n2. 有効期間の中にある", .response),
                    .mark(["leaf"], .response),
                ]),
                .init(caption: "次に、署名した認証局をたどります。", events: [
                    .together([.link(from: "leaf", to: "middle", .request, label: "だれが署名した？"), .mark(["middle"], .request)]),
                    .text("middleNote", "サーバー証明書に\n署名した認証局", .response),
                    .together([.link(from: "middle", to: "root", .request, label: "だれが署名した？"), .mark(["root"], .request)]),
                    .text("rootNote", "3. 端末が信頼している\n認証局まで、たどれた", .response),
                    .mark(["root", "middle", "leaf"], .response),
                    .text("result", "3つとも満たした → 証明書を信頼し、接続を続ける", .response),
                ]),
                .init(caption: "中間証明書がないと、たどれません。", events: [
                    .text("title", "サーバーに、中間証明書を設定し忘れた場合"),
                    .text("middle", " "),
                    .text("middleNote", "サーバーから\n送られてこない", .failure),
                    .link(from: "leaf", to: "middle", .failure, isBlocked: true),
                    .text("rootNote", "入っていても\nここまでたどれない", .waiting),
                    .together([.mark(["leaf"], .failure), .text("result", "1つでも満たさない → 接続を中止する", .failure)]),
                ], startsNewPage: true),
            ]
        )
    )

    private static let renewal = RegionDiagram(
        regions: [.init(title: "サーバー", x: 0, width: 0.7, y: 62, height: 164)],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "更新して、サーバーに読み込ませた場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "day", text: "0日目", x: 0.25, width: 0.5, y: 28),
                .init(id: "fileName", text: "証明書の\nファイル", x: 0.02, width: 0.25, y: 84, style: .label, lines: 2),
                .init(id: "liveName", text: "実際に使う\n証明書", x: 0.43, width: 0.25, y: 84, style: .label, lines: 2),
                .init(id: "file", text: "1枚目\n期限90日目", x: 0.02, width: 0.25, y: 128, lines: 2),
                .init(id: "live", text: " ", x: 0.43, width: 0.25, y: 128, lines: 2),
                .init(id: "browserName", text: "ブラウザ", x: 0.79, width: 0.21, y: 98, style: .label),
                .init(id: "browser", text: " ", x: 0.79, width: 0.21, y: 128, lines: 2),
                .init(id: "liveNote", text: "", x: 0.1, width: 0.58, y: 176, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 234, style: .note),
            ],
            steps: [
                .init(caption: "サーバーは、読み込んだ証明書を使います。", events: [
                    .together([.link(from: "file", to: "live", .request, label: "読み込む"), .text("live", "1枚目\n期限90日目", .request)]),
                    .together([.link(from: "live", to: "browser", .request, label: "送る"), .text("browser", "期限内\n接続できる", .response)]),
                ]),
                .init(caption: "読み込ませると、使う証明書も替わります。", events: [
                    .text("day", "60日目：更新", .note),
                    .text("file", "2枚目\n期限150日目", .response),
                    .together([.link(from: "file", to: "live", .response, label: "読み込む"), .text("live", "2枚目\n期限150日目", .response)]),
                    .text("day", "90日目：1枚目の期限", .note),
                    .together([.link(from: "live", to: "browser", .response, label: "送る"), .text("browser", "期限内\n接続できる", .response)]),
                    .text("result", "1枚目の期限が過ぎても、影響はない", .response),
                ]),
                .init(caption: "更新した日には、問題が起きません。", events: [
                    .text("title", "更新したが、サーバーに読み込ませていない場合"),
                    .text("live", "1枚目\n期限90日目"),
                    .text("day", "60日目：更新", .note),
                    .text("file", "2枚目\n期限150日目", .response),
                    .text("liveNote", "起動時に読んだ1枚目を\n使い続ける"),
                    .together([.link(from: "live", to: "browser", .request, label: "送る"), .text("browser", "期限内\n接続できる", .response)]),
                ], startsNewPage: true),
                .init(caption: "古い証明書の期限が来た日に、失敗します。", events: [
                    .text("day", "90日目：1枚目の期限", .note),
                    .text("live", "1枚目\n期限切れ", .failure),
                    .together([.link(from: "live", to: "browser", .failure, label: "送る"), .text("browser", "期限切れ\n接続を中止", .failure)]),
                    .text("result", "ファイルの期限だけを監視すると、気付けない", .failure),
                ]),
            ]
        )
    )

    private static let termination = SequenceDiagram(
        participants: ["ブラウザ", "プロキシ\n通信を中継する", "アプリ\nサーバー側"],
        steps: [
            .init(caption: "元がHTTPSだったことを、ヘッダーで伝えます。", events: [
                .marker("アプリが、ヘッダーを見る場合"),
                .message(from: 0, to: 1, "GET /", detail: "HTTPS（暗号化）", tone: .request),
                .note(at: 1, "暗号化を解き、ヘッダーを付ける\nX-Forwarded-Proto: https"),
                .message(from: 1, to: 2, "GET /", detail: "HTTP＋ヘッダー\n（元はHTTPS）", tone: .request),
                .note(at: 2, "元はHTTPSと分かる", tone: .response),
                .message(from: 2, to: 1, "200 OK", detail: "HTTP", tone: .response),
                .message(from: 1, to: 0, "200 OK", detail: "HTTPS（暗号化）", tone: .response),
            ]),
            .init(caption: "HTTPSで開いたことが、アプリに伝わりません。", events: [
                .marker("アプリが、ヘッダーを見ない場合"),
                .message(from: 0, to: 1, "GET /", detail: "HTTPS（暗号化）", tone: .request),
                .message(from: 1, to: 2, "GET /", detail: "HTTP＋ヘッダー\n（元はHTTPS）", tone: .request),
                .note(at: 2, "ヘッダーを見ないので\nHTTPで来たと判断", tone: .failure),
                .message(from: 2, to: 0, "301 https://…", detail: "HTTPでは受け付けないので、\nHTTPSで開き直して", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "開き直しても、同じことを繰り返します。", events: [
                .marker("ブラウザが、HTTPSで開き直す"),
                .message(from: 0, to: 1, "GET /", detail: "HTTPS（暗号化）", tone: .request),
                .message(from: 1, to: 2, "GET /", detail: "またHTTPになる", tone: .request),
                .message(from: 2, to: 0, "301 https://…", detail: "また、HTTPSで開き直して", tone: .failure),
                .marker("何度も繰り返す"),
                .note(at: 0, "移動が多すぎるので\nエラーを表示する", tone: .failure),
            ], startsNewPage: true),
        ]
    )
}
