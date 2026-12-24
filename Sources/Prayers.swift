import Foundation

enum Nusach: String, CaseIterable, Identifiable {
    case ashkenaz, sefard, edot
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ashkenaz: "אשכנז"
        case .sefard: "ספרד"
        case .edot: "עדות המזרח"
        }
    }
}

struct ExtraLine: Decodable, Hashable {
    let text: String
    let note: Bool
}

/// One nusach as copied from Sefaria by tools/fetch_text.py.
struct Prayer: Decodable {
    let version: String
    let license: String
    let when: String
    let before: String
    let condition: String
    let phrase: String
    let after: String
    let extras: [ExtraLine]

    func blessing(returning: Bool) -> String {
        before + (returning ? phrase + " " : "") + after
    }

    /// What is read aloud: the blessing, and the verses when they are open on screen.
    func spoken(returning: Bool, withExtras: Bool) -> [String] {
        var parts = [blessing(returning: returning)]
        if withExtras { parts += extras.filter { !$0.note }.map(\.text) }
        return parts.map(Speech.clean)
    }

    static let all: [String: Prayer] = {
        guard let url = Bundle.main.url(forResource: "prayers", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: Prayer].self, from: data)
        else { return [:] }
        return decoded
    }()
}

enum Speech {
    /// Prepares a line for the synthesizer: the Name is never voiced as written, and reading
    /// instructions and cantillation marks are dropped. The displayed text is not touched.
    static func clean(_ text: String) -> String {
        var line = text
            .replacingOccurrences(of: #"\([^)]*\)|\[[^\]]*\]"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"ג['׳] פעמים"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\u{05BE}", with: " ")
            .replacingOccurrences(of: "\u{05C3}", with: ".")
        line.unicodeScalars.removeAll { (0x0591...0x05AF).contains($0.value) || $0.value == 0x05BD || $0.value == 0x05C0 }
        return line.split(whereSeparator: \.isWhitespace).map { sayName(String($0)) }.joined(separator: " ")
    }

    static func letters(_ word: String) -> String {
        String(String.UnicodeScalarView(word.unicodeScalars.filter { (0x05D0...0x05EA).contains($0.value) }))
    }

    private static let spokenName = "אֲדוֹנָי"
    private static let prefixed = ["": spokenName, "ו": "וַאֲדוֹנָי", "ב": "בַּאֲדוֹנָי",
                                   "ל": "לַאֲדוֹנָי", "מ": "מֵאֲדוֹנָי", "ה": spokenName]

    private static func sayName(_ word: String) -> String {
        let bare = letters(word)
        for name in ["יהוה", "יי"] where bare.hasSuffix(name) {
            if let replacement = prefixed[String(bare.dropLast(name.count))] {
                let tail = word.unicodeScalars.reversed().prefix { ".,:;!?".unicodeScalars.contains($0) }
                return replacement + String(String.UnicodeScalarView(tail.reversed()))
            }
        }
        return word
    }
}
