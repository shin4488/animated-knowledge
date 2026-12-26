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
        participants: ["ブラウザ", "途中の機器", "サーバー"],
        steps: [
            .init(caption: "HTTPは内容をそのまま送ります。公衆Wi-Fiなど、途中の機器を管理する人は、パスワードを読み取れます。", events: [
                .message(from: 0, to: 1, "POST /login", detail: "pass=abc123", tone: .request),
                .note(at: 1, "内容を読める", tone: .failure),
                .message(from: 1, to: 2, "POST /login", detail: "pass=abc123", tone: .request),
            ]),
            .init(caption: "レスポンスを書き換えることもできます。ブラウザには、書き換えられたことが分かりません。", events: [
                .message(from: 2, to: 1, "200 OK", tone: .response),
                .note(at: 1, "内容を書き換える", tone: .failure),
                .message(from: 1, to: 0, "200 OK", detail: "改ざん後", tone: .failure),
            ]),
            .init(caption: "HTTPSでは、途中の機器には暗号化されたデータしか見えません。元に戻す（復号する）鍵は、ブラウザとサーバーだけが持ちます。", events: [
                .message(from: 0, to: 1, "8f 2a c1 …", tone: .request),
                .note(at: 1, "内容は読めない", tone: .response),
                .message(from: 1, to: 2, "8f 2a c1 …", tone: .request),
                .note(at: 2, "復号して処理する", tone: .response),
            ], startsNewPage: true),
            .init(caption: "途中で1バイトでも変えると、受け取った側の検査で一致せず、接続が切られます。", events: [
                .message(from: 2, to: 1, "d4 07 9b …", tone: .response),
                .note(at: 1, "データを変える", tone: .failure),
                .message(from: 1, to: 0, "d4 07 00 …", tone: .failure),
                .note(at: 0, "改ざんを検出して切断", tone: .response),
            ]),
        ]
    )

    private static let handshake = SequenceDiagram(
        participants: ["ブラウザ", "サーバー"],
        steps: [
            .init(caption: "ブラウザは、使える暗号方式、鍵を作るための値、接続したいホスト名を送ります。", events: [
                .message(from: 0, to: 1, "ClientHello", detail: "鍵の材料A, ホスト名", tone: .request),
            ]),
            .init(caption: "サーバーも鍵を作るための値を返します。双方は、自分の秘密の値と相手の値から同じ鍵を計算します。鍵そのものは送りません。", events: [
                .message(from: 1, to: 0, "ServerHello", detail: "鍵の材料B", tone: .response),
                .note(at: 0, "共通の鍵を計算"),
                .note(at: 1, "共通の鍵を計算"),
            ]),
            .init(caption: "ここから先は暗号化されます。サーバーは、証明書と、秘密鍵で作った署名を送ります。ブラウザは、証明書と署名の両方を検証します。", events: [
                .marker("以後は暗号化"),
                .message(from: 1, to: 0, "証明書, 署名, Finished", tone: .response),
                .note(at: 0, "証明書と署名を検証", tone: .response),
            ]),
            .init(caption: "検証に成功すると、ブラウザは完了を伝え、続けてHTTPリクエストを送ります。待ち時間は1往復で済みます。", events: [
                .message(from: 0, to: 1, "Finished", tone: .request),
                .message(from: 0, to: 1, "GET /", tone: .request),
            ]),
        ]
    )

    private static let chain = BlockDiagram(
        blocks: [
            .init(id: "root", text: "ルート証明書", x: 0, width: 0.5, y: 0),
            .init(id: "rootNote", text: "端末に入っている", x: 0.53, width: 0.47, y: 0, style: .label),
            .init(id: "middle", text: "中間証明書", x: 0, width: 0.5, y: 70),
            .init(id: "middleNote", text: "サーバーが送る", x: 0.53, width: 0.47, y: 70, style: .label),
            .init(id: "leaf", text: "www.example.com", x: 0, width: 0.5, y: 140),
            .init(id: "leafNote", text: "サーバーが送る", x: 0.53, width: 0.47, y: 140, style: .label),
        ],
        steps: [
            .init(caption: "ブラウザは、サーバー証明書のホスト名と有効期間を調べます。次に、証明書に署名した認証局を、中間証明書で確かめます。", events: [
                .mark(["leaf"], .request),
                .text("leafNote", "名前と期限を確認"),
                .link(from: "leaf", to: "middle", .request),
                .mark(["middle"], .request),
            ]),
            .init(caption: "中間証明書に署名したルート証明書が、端末にはじめから入っていれば、信頼できると判断します。", events: [
                .link(from: "middle", to: "root", .request),
                .mark(["root", "middle", "leaf"], .response),
                .text("rootNote", "信頼できる"),
                .mark(["rootNote"], .response),
            ]),
            .init(caption: "サーバーに中間証明書を設定し忘れると、サーバー証明書からルート証明書までたどれず、検証に失敗します。", events: [
                .text("middle", ""),
                .text("middleNote", "送られていない"),
                .mark(["middleNote"], .failure),
                .mark(["leaf"], .request),
                .link(from: "leaf", to: "root", .failure, isBlocked: true),
                .mark(["leaf"], .failure),
            ], startsNewPage: true),
        ]
    )

    private static let renewal = TimelineDiagram(
        groups: [
            .init(title: "更新して、サーバーに読み込ませる", lanes: [
                .init(name: "ファイル", segments: [
                    .init(start: 0, end: 60, label: "1枚目", color: .blue),
                    .init(start: 60, end: 120, label: "2枚目", color: .green),
                ]),
                .init(name: "配信中", segments: [
                    .init(start: 0, end: 60, label: "1枚目", color: .blue),
                    .init(start: 60, end: 120, label: "2枚目", color: .green),
                ]),
            ]),
            .init(title: "更新したが、読み込ませていない", lanes: [
                .init(name: "ファイル", segments: [
                    .init(start: 0, end: 60, label: "1枚目", color: .blue),
                    .init(start: 60, end: 120, label: "2枚目", color: .green),
                ]),
                .init(name: "配信中", segments: [
                    .init(start: 0, end: 90, label: "1枚目", color: .blue),
                    .init(start: 90, end: 120, label: "期限切れ", color: .red),
                ]),
            ]),
        ],
        steps: [
            .init(caption: "有効期間が90日の証明書を、60日目に更新しました。サーバーに新しいファイルを読み込ませると、配信中の証明書も替わります。", group: 0, until: 120, motion: 3),
            .init(caption: "ファイルだけを更新しても、起動時に読んだ証明書を使い続けるサーバーがあります。60日目には何も起きません。", group: 1, until: 75, motion: 2.2),
            .init(caption: "90日目に、配信中の1枚目の期限が切れます。ファイルの期限だけを監視していると、この失敗に気付けません。", group: 1, until: 120, motion: 1.6),
        ],
        end: 120,
        axisLabel: "経過日数（全体で120日）"
    )

    private static let termination = SequenceDiagram(
        participants: ["ブラウザ", "プロキシ", "アプリ"],
        steps: [
            .init(caption: "プロキシがTLSを終端し、アプリにはHTTPで中継します。元の通信がHTTPSだったことは、ヘッダーで伝えます。", events: [
                .message(from: 0, to: 1, "GET /", detail: "HTTPS", tone: .request),
                .note(at: 1, "復号する"),
                .message(from: 1, to: 2, "GET /", detail: "Proto: https", tone: .request),
                .message(from: 2, to: 1, "200 OK", tone: .response),
                .message(from: 1, to: 0, "200 OK", detail: "HTTPS", tone: .response),
            ]),
            .init(caption: "アプリがこのヘッダーを見ないと、HTTPで届いたと判断し、HTTPSのURLへ移動させるリダイレクトを返します。", events: [
                .message(from: 0, to: 1, "GET /", detail: "HTTPS", tone: .request),
                .message(from: 1, to: 2, "GET /", detail: "HTTP", tone: .request),
                .note(at: 2, "HTTPと判断", tone: .failure),
                .message(from: 2, to: 0, "301 https://…", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "ブラウザはHTTPSで開き直しますが、アプリには再びHTTPで届きます。同じ移動を繰り返し、最後にブラウザがエラーを表示します。", events: [
                .message(from: 0, to: 1, "GET /", detail: "HTTPS", tone: .request),
                .message(from: 1, to: 2, "GET /", tone: .request),
                .message(from: 2, to: 0, "301 https://…", tone: .failure),
                .note(at: 0, "リダイレクトの繰り返しで停止", tone: .failure),
            ]),
        ]
    )
}
