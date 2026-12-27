import AppKit
import UniformTypeIdentifiers

/// Turns file bytes into document text and documents back into file bytes.
///
/// Every open and save path goes through here, so a save only ever uses the
/// document it was asked to save (never whichever editor happens to be focused).
enum DocumentIO {
    struct Text {
        var string: String
        var encoding: String.Encoding = .utf8
        var hasBOM = false
    }

    enum Failure: LocalizedError {
        case notText
        case unrepresentable(String.Encoding)

        var errorDescription: String? {
            switch self {
            case .notText:
                return "This doesn’t look like a text file, so it was not opened."
            case .unrepresentable(let encoding):
                return "Some characters can’t be saved as \(DocumentIO.name(of: encoding))."
            }
        }
    }

    // UTF-32 LE must be tested before UTF-16 LE: its mark starts with the same two bytes.
    private static let byteOrderMarks: [(mark: [UInt8], encoding: String.Encoding)] = [
        ([0x00, 0x00, 0xFE, 0xFF], .utf32BigEndian),
        ([0xFF, 0xFE, 0x00, 0x00], .utf32LittleEndian),
        ([0xEF, 0xBB, 0xBF], .utf8),
        ([0xFE, 0xFF], .utf16BigEndian),
        ([0xFF, 0xFE], .utf16LittleEndian),
    ]

    /// Decodes file contents, or throws. It never substitutes an empty string,
    /// and it only accepts an encoding that reproduces the original bytes.
    static func decode(_ data: Data) throws -> Text {
        for (mark, encoding) in byteOrderMarks where data.starts(with: mark) {
            guard let string = exactString(data.dropFirst(mark.count), encoding) else { throw Failure.notText }
            return Text(string: string, encoding: encoding, hasBOM: true)
        }

        let candidates: [String.Encoding]
        if data.contains(0) {
            // NUL bytes mean either UTF-16 without a mark or a binary file.
            guard let utf16 = unmarkedUTF16(data) else { throw Failure.notText }
            candidates = [utf16]
        } else {
            candidates = [.utf8, .windowsCP1252, .isoLatin1]
        }
        for encoding in candidates {
            if let string = exactString(data, encoding) {
                return Text(string: string, encoding: encoding)
            }
        }
        throw Failure.notText
    }

    static func encode(_ text: Text) throws -> Data {
        guard let body = text.string.data(using: text.encoding) else {
            throw Failure.unrepresentable(text.encoding)
        }
        guard text.hasBOM, let mark = byteOrderMarks.first(where: { $0.encoding == text.encoding })?.mark else {
            return body
        }
        return Data(mark) + body
    }

    /// The bytes to write for `document` in the given format.
    static func data(for document: Document, as type: UTType) throws -> Data {
        guard type == .rtf || type == .html else {
            return try encode(Text(string: document.content, encoding: document.textEncoding, hasBOM: document.hasBOM))
        }
        let attributed = document.attributedContent ?? NSAttributedString(
            string: document.content,
            attributes: [.font: NSFont.monospacedSystemFont(ofSize: editorFontSize, weight: .regular)])
        var attributes: [NSAttributedString.DocumentAttributeKey: Any] = [.documentType: NSAttributedString.DocumentType.rtf]
        if type == .html {
            attributes = [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue,
            ]
        }
        return try attributed.data(from: NSRange(location: 0, length: attributed.length), documentAttributes: attributes)
    }

    nonisolated static func name(of encoding: String.Encoding) -> String {
        switch encoding {
        case .utf8: return "UTF-8"
        case .utf16, .utf16BigEndian, .utf16LittleEndian: return "UTF-16"
        case .utf32, .utf32BigEndian, .utf32LittleEndian: return "UTF-32"
        case .windowsCP1252: return "Windows-1252"
        case .isoLatin1: return "ISO-8859-1"
        default: return String.localizedName(of: encoding)
        }
    }

    private static var editorFontSize: CGFloat {
        let size = UserDefaults.standard.double(forKey: "editor.fontSize")
        return size > 0 ? size : 14
    }

    private static func exactString(_ data: Data, _ encoding: String.Encoding) -> String? {
        let bytes = Data(data)
        guard let string = String(data: bytes, encoding: encoding), string.data(using: encoding) == bytes else {
            return nil
        }
        return string
    }

    /// Mostly-Latin UTF-16 has its zero bytes almost entirely on one side of each pair.
    private static func unmarkedUTF16(_ data: Data) -> String.Encoding? {
        guard data.count % 2 == 0 else { return nil }
        var zeros = [0, 0]
        for (index, byte) in data.enumerated() where byte == 0 {
            zeros[index % 2] += 1
        }
        if zeros[1] > data.count / 8, zeros[0] == 0 { return .utf16LittleEndian }
        if zeros[0] > data.count / 8, zeros[1] == 0 { return .utf16BigEndian }
        return nil
    }
}
