import Foundation

public enum BarcodeNormalizer {
    /// Digits only. A 13-digit code with a leading 0 becomes the 12-digit UPC-A form DSLD indexes.
    public static func normalize(_ raw: String) -> String? {
        let digits = raw.filter(\.isNumber)
        guard digits.count >= 8 else { return nil }

        if digits.count == 13, digits.hasPrefix("0") {
            return String(digits.dropFirst())
        }
        if digits.count == 14, digits.hasPrefix("00") {
            return String(digits.dropFirst(2))
        }
        return digits
    }

    public static func candidates(from raw: String) -> [String] {
        guard let normalized = normalize(raw) else { return [] }
        var values = [normalized]
        let digits = raw.filter(\.isNumber)
        if digits != normalized {
            values.append(digits)
        }
        if normalized.count == 12 {
            values.append("0" + normalized)
        }
        var seen = Set<String>()
        return values.filter { seen.insert($0).inserted }
    }
}
