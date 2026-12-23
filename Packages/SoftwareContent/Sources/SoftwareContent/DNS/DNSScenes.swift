import KnowledgeUI
import SwiftUI

/// DNS の記事に差し込むアニメーション。IP アドレスと時間は、説明のための例
enum DNSScenes {
    static let all: [KnowledgeScene] = [
        resolution.scene(id: "dns-resolution"),
        cname.scene(id: "dns-cname"),
        cache.scene(id: "dns-cache"),
        negativeCache.scene(id: "dns-negative-cache"),
        switching.scene(id: "dns-switching"),
        troubleshooting.scene(id: "dns-troubleshooting"),
    ]

    private static let resolution = SequenceDiagram(
        participants: ["端末", "リゾルバー", "ルート・com", "権威サーバー"],
        steps: [
            .init(caption: "端末は、リゾルバーにwww.example.comのIPアドレスを問い合わせます。リゾルバーは、答えを知っているサーバーを上位から順に探します。", events: [
                .message(from: 0, to: 1, "www", tone: .request),
            ]),
            .init(caption: "ルートサーバーは、comを担当するサーバーを返します。comのサーバーは、example.comを担当する権威サーバーを返します。", events: [
                .message(from: 1, to: 2, "ルートへ", tone: .request),
                .message(from: 2, to: 1, "comの担当", tone: .response),
                .message(from: 1, to: 2, "comへ", tone: .request),
                .message(from: 2, to: 1, "権威の名前", tone: .response),
            ]),
            .init(caption: "権威サーバーは、登録されているIPアドレスを返します。リゾルバーは、それを端末に渡し、同時に保存します。", events: [
                .message(from: 1, to: 3, "www.example.com", tone: .request),
                .message(from: 3, to: 1, "203.0.113.10", tone: .response),
                .note(at: 1, "答えを保存"),
                .message(from: 1, to: 0, "IP", tone: .response),
            ]),
        ]
    )

    private static let cname = BlockDiagram(
        blocks: [
            .init(id: "www", text: "www.example.com", x: 0, width: 0.52, y: 0),
            .init(id: "type1", text: "自社のCNAME", x: 0.55, width: 0.45, y: 0, style: .label),
            .init(id: "alias", text: "d123.cdn.example.net", x: 0, width: 0.52, y: 70),
            .init(id: "type2", text: "CDN事業者のA", x: 0.55, width: 0.45, y: 70, style: .label),
            .init(id: "ip", text: "203.0.113.20", x: 0, width: 0.52, y: 140),
        ],
        steps: [
            .init(caption: "www.example.comには、IPアドレスではなく、CDNのホスト名をCNAMEレコードで登録しています。", events: [
                .mark(["www", "type1"], .request),
                .link(from: "www", to: "alias", .request),
            ]),
            .init(caption: "リゾルバーは、CNAMEの先のホスト名を続けて解決し、CDN事業者が登録したAレコードからIPアドレスを得ます。", events: [
                .mark(["alias", "type2"], .request),
                .link(from: "alias", to: "ip", .request),
                .mark(["ip"], .response),
            ]),
            .init(caption: "CDN事業者がIPアドレスを変えても、変わるのは事業者側のAレコードだけで、自分のレコードは直す必要がありません。", events: [
                .text("ip", "198.51.100.30"),
                .mark(["ip"], .note),
            ]),
        ]
    )

    private static let cache = SequenceDiagram(
        participants: ["端末", "リゾルバー", "権威サーバー"],
        steps: [
            .init(caption: "権威サーバーは、IPアドレスと一緒にTTLを返します。TTLが300なら、リゾルバーは答えを300秒間保存できます。", events: [
                .message(from: 0, to: 1, "www", tone: .request),
                .message(from: 1, to: 2, "www", tone: .request),
                .message(from: 2, to: 1, "…113.10", detail: "TTL 300", tone: .response),
                .message(from: 1, to: 0, "…113.10", detail: "TTL 300", tone: .response),
            ]),
            .init(caption: "100秒後にレコードを変更しました。リゾルバーは保存した答えを返すため、端末には古いIPアドレスが届きます。残りのTTLは200になります。", events: [
                .marker("100秒後"),
                .note(at: 2, "…113.20に変更"),
                .message(from: 0, to: 1, "www", tone: .request),
                .message(from: 1, to: 0, "…113.10", detail: "TTL 200", tone: .failure),
            ]),
            .init(caption: "最初の問い合わせから300秒を過ぎると、リゾルバーは権威サーバーに問い合わせ直し、新しいIPアドレスを返します。", events: [
                .marker("300秒後"),
                .message(from: 0, to: 1, "www", tone: .request),
                .message(from: 1, to: 2, "www", tone: .request),
                .message(from: 2, to: 1, "…113.20", detail: "TTL 300", tone: .response),
                .message(from: 1, to: 0, "…113.20", detail: "TTL 300", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let negativeCache = SequenceDiagram(
        participants: ["端末", "リゾルバー", "権威サーバー"],
        steps: [
            .init(caption: "api.example.comのレコードを作る前に、ブラウザで開いてしまいました。「存在しない」という答えも、リゾルバーに保存されます。", events: [
                .message(from: 0, to: 1, "api", tone: .request),
                .message(from: 1, to: 2, "api", tone: .request),
                .message(from: 2, to: 1, "NXDOMAIN", tone: .failure),
                .note(at: 1, "「存在しない」を保存"),
                .message(from: 1, to: 0, "NXDOMAIN", tone: .failure),
            ]),
            .init(caption: "直後にレコードを作っても、保存の期限が切れるまで、このリゾルバーは「存在しない」と答え続けます。", events: [
                .note(at: 2, "apiを作成", tone: .response),
                .message(from: 0, to: 1, "api", tone: .request),
                .message(from: 1, to: 0, "NXDOMAIN", tone: .failure),
            ]),
        ]
    )

    private static let switching: TimelineDiagram = {
        func old(_ start: Double, _ end: Double, label: String = "古いサーバー") -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: label, color: .orange)
        }
        func new(_ start: Double, _ end: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: "新しいサーバー", color: .blue)
        }
        return TimelineDiagram(
            groups: [
                .init(title: "TTLが3600秒（60分）のまま変更", lanes: [
                    .init(name: "利用者A", segments: [old(0, 35), new(35, 90)]),
                    .init(name: "利用者B", segments: [old(0, 65), new(65, 90)]),
                ]),
                .init(title: "先にTTLを60秒にしてから変更", lanes: [
                    .init(name: "利用者A", segments: [old(0, 10.5, label: ""), new(10.5, 90)]),
                    .init(name: "利用者B", segments: [old(0, 11, label: ""), new(11, 90)]),
                ]),
            ],
            steps: [
                .init(caption: "開始から10分の時点でAレコードを変えました。どちらの利用者も、保存された答えを使い、古いサーバーに接続し続けます。", group: 0, until: 30, motion: 1.8),
                .init(caption: "切り替わる時刻は、リゾルバーがいつ答えを保存したかで決まります。最大で変更の60分後まで、新旧の両方にアクセスが来ます。", group: 0, until: 90, motion: 2.6),
                .init(caption: "変更の前にTTLを60秒へ短くしておくと、どちらの利用者も、変更から1分ほどで新しいサーバーに移ります。", group: 1, until: 90, motion: 3),
            ],
            end: 90,
            axisLabel: "経過時間（全体で90分）"
        )
    }()

    private static let troubleshooting = SequenceDiagram(
        participants: ["調べる端末", "リゾルバー", "権威サーバー"],
        steps: [
            .init(caption: "まず権威サーバーに直接問い合わせ、登録した値を確かめます。ここで値が違えば、レコードの設定が誤っています。", events: [
                .message(from: 0, to: 2, "dig @権威サーバー", tone: .request),
                .message(from: 2, to: 0, "203.0.113.20（新しい値）", tone: .response),
            ]),
            .init(caption: "次に、いつも使うリゾルバーに問い合わせます。古い値が返るならキャッシュが残っており、表示されたTTLの秒数だけ待ちます。", events: [
                .message(from: 0, to: 1, "dig", tone: .request),
                .message(from: 1, to: 0, "古い値", detail: "TTL 1200", tone: .failure),
            ]),
            .init(caption: "digの結果が正しいのにアプリだけが失敗するときは、端末側の設定を見ます。hostsファイルやOSのキャッシュは、digの結果に表れません。", events: [
                .message(from: 0, to: 1, "dig", tone: .request),
                .message(from: 1, to: 0, "新しい値", tone: .response),
                .note(at: 0, "hosts・OSのキャッシュ・VPNを確認"),
            ], startsNewPage: true),
        ]
    )
}
