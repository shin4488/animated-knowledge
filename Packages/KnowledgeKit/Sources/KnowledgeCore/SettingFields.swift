import Foundation

/// 設定ファイルの `{ }` から作る値。
/// 省ける項目は `field.update` で読み、書いていなければ、型で決めた初期値のままにする
public protocol SettingValue: Decodable, SendableMetatype {
    init(_ field: SettingFields) throws
}

extension SettingValue {
    public init(from decoder: any Decoder) throws {
        let field = try SettingFields(decoder)
        try self.init(field)
        try field.finish()
    }
}

/// 決まった名前の中から選ぶ値
public protocol SettingChoice: RawRepresentable, CaseIterable, Decodable where RawValue == String {}

extension SettingChoice {
    public init(from decoder: any Decoder) throws {
        let name = try decoder.singleValueContainer().decode(String.self)
        guard let value = Self(rawValue: name) else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: decoder.codingPath, debugDescription: SettingFields.unknownChoice(name, in: Self.allCases.map(\.rawValue))
            ))
        }
        self = value
    }
}

/// 設定ファイルの `{ }` の項目。項目の名前の書き間違いに気付けるよう、使わなかった項目が残っていれば失敗にする
public final class SettingFields {
    private struct Name: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }

        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    private let container: KeyedDecodingContainer<Name>
    private let userInfo: [CodingUserInfoKey: Any]
    private var names: [String] = []

    init(_ decoder: any Decoder) throws {
        container = try decoder.container(keyedBy: Name.self)
        userInfo = decoder.userInfo
    }

    /// 必要な項目
    public func callAsFunction<Value: Decodable>(_ name: String) throws -> Value {
        names.append(name)
        return try container.decode(Value.self, forKey: Name(stringValue: name))
    }

    /// 必要な項目を、決まった名前の中から選ぶ
    public func callAsFunction<Value>(_ name: String, in choices: [String: Value]) throws -> Value {
        let choice: String = try self(name)
        guard let value = choices[choice] else { throw error(Self.unknownChoice(choice, in: choices.keys.sorted()), at: name) }
        return value
    }

    /// 1つ以上並べる、必要な項目
    public func list<Value: Decodable>(_ name: String) throws -> [Value] {
        let values: [Value] = try self(name)
        guard !values.isEmpty else { throw error("1つ以上必要です", at: name) }
        return values
    }

    /// 省ける項目。書いてあるときだけ `value` を置き換える
    public func update<Value: Decodable>(_ value: inout Value, _ name: String) throws {
        if contains(name) { value = try self(name) }
    }

    public func update<Value>(_ value: inout Value, _ name: String, in choices: [String: Value]) throws {
        if contains(name) { value = try self(name, in: choices) }
    }

    /// 書いてある項目によって、種類が決まるときに使う
    public func first(of names: [String]) throws -> String {
        guard let name = names.first(where: { container.contains(Name(stringValue: $0)) }) else { throw error("\(names.joined(separator: "、")) のどれかが必要です") }
        return name
    }

    private func contains(_ name: String) -> Bool {
        names.append(name)
        return container.contains(Name(stringValue: name))
    }

    fileprivate static func unknownChoice(_ choice: String, in choices: [String]) -> String {
        "「\(choice)」は使えません。使えるのは \(choices.joined(separator: "、"))"
    }

    /// ファイルを読む側が渡した値
    public func context<Value>(_ key: CodingUserInfoKey) -> Value? { userInfo[key] as? Value }

    /// ファイルの中の場所を付けた失敗
    public func error(_ message: String, at name: String? = nil) -> any Error {
        let path = container.codingPath + (name.map { [Name(stringValue: $0)] } ?? [])
        return DecodingError.dataCorrupted(.init(codingPath: path, debugDescription: message))
    }

    func finish() throws {
        let unknown = container.allKeys.map(\.stringValue).filter { !names.contains($0) }.sorted()
        guard unknown.isEmpty else {
            throw error("知らない項目 \(unknown.joined(separator: "、")) があります。使えるのは \(Set(names).sorted().joined(separator: "、"))")
        }
    }
}

/// コメントを書ける JSON5 の設定ファイル
public enum SettingFile {
    /// 直す場所が分かるよう、失敗にファイルの名前と場所を付ける
    public struct ReadingError: Error, CustomStringConvertible {
        public let description: String
    }

    public static func read<Value: Decodable>(_ type: Value.Type, from url: URL, context: [CodingUserInfoKey: any Sendable] = [:]) throws -> Value {
        let decoder = JSONDecoder()
        decoder.allowsJSON5 = true
        decoder.userInfo = context
        do {
            return try decoder.decode(type, from: Data(contentsOf: url))
        } catch let error as DecodingError {
            throw ReadingError(description: "\(url.lastPathComponent) \(describe(error))")
        }
    }

    private static func describe(_ error: DecodingError) -> String {
        let (context, name): (DecodingError.Context, String?) = switch error {
        case .keyNotFound(let key, let context): (context, key.stringValue)
        case .typeMismatch(_, let context), .valueNotFound(_, let context), .dataCorrupted(let context): (context, nil)
        @unknown default: (.init(codingPath: [], debugDescription: "\(error)"), nil)
        }
        let path = context.codingPath.map { key in key.intValue.map { "[\($0)]" } ?? "." + key.stringValue }.joined()
        // 書式の誤りは、行と桁が下位の失敗にだけ入っている
        let detail = (context.underlyingError as NSError?)?.userInfo[NSDebugDescriptionErrorKey] as? String
        return "\(path): " + (name.map { "項目 \($0) が必要です" } ?? detail ?? context.debugDescription)
    }
}
