import Foundation

public struct ParsedLabel: Codable, Sendable, Hashable {
    public var productName: String?
    public var servingsPerContainer: Int?
    public var nutrients: [NutrientAmount]
    public var rawLines: [String]

    public init(
        productName: String? = nil,
        servingsPerContainer: Int? = nil,
        nutrients: [NutrientAmount],
        rawLines: [String]
    ) {
        self.productName = productName
        self.servingsPerContainer = servingsPerContainer
        self.nutrients = nutrients
        self.rawLines = rawLines
    }
}

public enum LabelOCRParser {
    private static let amountPattern = try! NSRegularExpression(
        pattern: #"([A-Za-z][A-Za-z0-9\s\-\+\(\)\/,'\.]{1,60}?)\s+(\d{1,3}(?:,\d{3})*(?:\.\d+)?|\d+(?:\.\d+)?)\s*(mcg|µg|ug|mg|g|iu|IU)\b"#,
        options: [.caseInsensitive]
    )

    private static let servingsPattern = try! NSRegularExpression(
        pattern: #"servings?\s+per\s+container[:\s]+(\d+)"#,
        options: [.caseInsensitive]
    )

    public static func parse(_ text: String) -> ParsedLabel {
        let lines = text
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var nutrients: [NutrientAmount] = []
        var seen = Set<String>()

        for line in lines {
            let range = NSRange(line.startIndex..<line.endIndex, in: line)
            let matches = amountPattern.matches(in: line, options: [], range: range)
            for match in matches {
                guard
                    let nameRange = Range(match.range(at: 1), in: line),
                    let amountRange = Range(match.range(at: 2), in: line),
                    let unitRange = Range(match.range(at: 3), in: line)
                else { continue }

                let rawName = cleanName(String(line[nameRange]))
                guard rawName.count >= 2 else { continue }
                let amountText = String(line[amountRange]).replacingOccurrences(of: ",", with: "")
                guard let amount = Double(amountText) else { continue }
                let unit = NutrientNormalizer.unit(from: String(line[unitRange]))
                let key = NutrientNormalizer.key(for: rawName)
                let identity = "\(key.rawValue)-\(rawName.lowercased())-\(amount)-\(unit.rawValue)"
                guard seen.insert(identity).inserted else { continue }

                nutrients.append(
                    NutrientAmount(
                        key: key,
                        displayName: rawName,
                        amount: amount,
                        unit: unit
                    )
                )
            }
        }

        return ParsedLabel(
            productName: inferProductName(from: lines),
            servingsPerContainer: inferServings(from: text),
            nutrients: nutrients,
            rawLines: lines
        )
    }

    private static func cleanName(_ raw: String) -> String {
        var name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefixes = ["supplement facts", "amount per serving", "serving size"]
        for prefix in prefixes where name.lowercased().hasPrefix(prefix) {
            name = String(name.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let asRange = name.range(of: " as ", options: .caseInsensitive) {
            name = String(name[..<asRange.lowerBound])
        }
        return name.trimmingCharacters(in: CharacterSet(charactersIn: ":-•· "))
    }

    private static func inferServings(from text: String) -> Int? {
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = servingsPattern.firstMatch(in: text, options: [], range: range),
              let servingsRange = Range(match.range(at: 1), in: text)
        else { return nil }
        return Int(text[servingsRange])
    }

    private static func inferProductName(from lines: [String]) -> String? {
        for line in lines.prefix(6) {
            let lower = line.lowercased()
            if lower.contains("supplement facts") || lower.contains("serving") || lower.contains("amount per") {
                continue
            }
            if line.count >= 3, line.rangeOfCharacter(from: .letters) != nil {
                return line
            }
        }
        return nil
    }
}
