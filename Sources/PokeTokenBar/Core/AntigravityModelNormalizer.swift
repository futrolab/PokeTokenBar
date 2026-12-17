import Foundation

/// Normalizes Antigravity `response_model` (`1.19`) and `1.21` display-label fallbacks to canonical
/// `ModelPricing` keys while leaving raw `antigravity/<model>` strings intact on `Entry.model` for UI.
enum AntigravityModelNormalizer {
    private static let aliases: [String: String] = [
        "gemini-4-argon": "gemini-4-carbon",
        "gemini-3.7-flash": "gemini-3.8-flash",
    ]

    private static let effortSuffixes = [
        "-tiered-xhigh", "-tiered-high", "-tiered-medium", "-tiered-low", "-tiered-max",
        "-xhigh", "-high", "-medium", "-low", "-max",
        "-trial",
    ]

    private static let displayEffortTags = [
        " (extra high)", " (xhigh)", " (extra)", " (high)", " (medium)", " (low)", " (max)",
    ]

    private static let nestedPrefixes = [
        "google/", "models/", "anthropic/", "openai/",
    ]

    /// Maps an Antigravity model string (e.g. `"antigravity/gemini-4-hydrogen-tiered-high"` or
    /// `"antigravity/Gemini 4 Hydrogen (XHigh)"`) to a canonical `ModelPricing` lookup key.
    static func normalize(_ rawModel: String) -> String {
        var key = rawModel.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if key.hasPrefix("antigravity/") {
            key = String(key.dropFirst("antigravity/".count))
        }
        for prefix in nestedPrefixes where key.hasPrefix(prefix) {
            key = String(key.dropFirst(prefix.count))
            break
        }

        // Handle `1.21` display labels when `1.19` was absent (e.g. "Gemini 4 Hydrogen (High)").
        for tag in displayEffortTags where key.hasSuffix(tag) {
            key = String(key.dropLast(tag.count))
            break
        }
        if key.contains(" ") {
            key = key
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: "-")
        }

        // Strip suffix combinations in any order (effort, -tiered-*, -trial, and single-letter
        // routing suffixes on `gemini-*` models only).
        var changed = true
        while changed {
            changed = false
            for suffix in effortSuffixes where key.hasSuffix(suffix) && key.count > suffix.count {
                key = String(key.dropLast(suffix.count))
                changed = true
                break
            }
            if !changed,
               key.hasPrefix("gemini-"),
               key.count > "gemini-a".count,
               let last = key.last,
               last.isASCII && last.isLowercase,
               key[key.index(key.endIndex, offsetBy: -2)] == "-" {
                key = String(key.dropLast(2))
                changed = true
            }
        }

        return aliases[key] ?? key
    }
}
