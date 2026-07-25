import Foundation

/// Parses PercentTrack's custom .ptk format:
///
///   <stage1>
///   <loaderPercentage>47%</loaderPercentage>
///   <description>Preparing…</description>
///   </stage1>
///   <stage2>
///   ...
///   </stage2>
///   <end>
///
/// This is intentionally NOT strict XML (no single root element required) —
/// it's a simple ordered set of <stageN> blocks. A writer producing this file
/// incrementally (appending stages as work progresses) is expected to finish
/// each write with a trailing <end> tag; PTKParser treats a file with no
/// <end> as still being written and refuses to report a result, so a poll
/// that lands mid-write doesn't show a half-written stage as current.
enum PTKParser {
    struct Stage {
        let number: Int
        let percent: Double
        let description: String
    }

    struct Result {
        let stages: [Stage]
        var latest: Stage? { stages.last }
    }

    enum PTKError: Error, CustomStringConvertible {
        case missingEndTag
        case noStagesFound

        var description: String {
            switch self {
            case .missingEndTag: return "File is missing a trailing <end> — still being written?"
            case .noStagesFound: return "No <stageN> blocks found in file."
            }
        }
    }

    static func parse(_ raw: String) -> Swift.Result<Result, PTKError> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        guard hasEndTag(trimmed) else {
            return .failure(.missingEndTag)
        }

        guard let stageRegex = try? NSRegularExpression(
            pattern: #"<stage(\d+)>(.*?)</stage\d+>"#,
            options: [.dotMatchesLineSeparators, .caseInsensitive]
        ) else {
            return .failure(.noStagesFound)
        }

        let nsRange = NSRange(trimmed.startIndex..., in: trimmed)
        let matches = stageRegex.matches(in: trimmed, options: [], range: nsRange)

        guard !matches.isEmpty else {
            return .failure(.noStagesFound)
        }

        var stages: [Stage] = []
        for match in matches {
            guard let numberRange = Range(match.range(at: 1), in: trimmed),
                  let bodyRange = Range(match.range(at: 2), in: trimmed) else { continue }

            let number = Int(trimmed[numberRange]) ?? (stages.count + 1)
            let body = String(trimmed[bodyRange])

            let percent = extractPercent(from: body) ?? 0
            let description = extractDescription(from: body) ?? ""

            stages.append(Stage(number: number, percent: percent, description: description))
        }

        // Stage order in the file wins over the number in the tag, in case of
        // typos or gaps — but sort by declared number when it's sane, since
        // a writer might append out of order.
        let ordered = stages.sorted { $0.number < $1.number }

        return .success(Result(stages: ordered))
    }

    private static func hasEndTag(_ text: String) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: #"<end\s*/?>(\s*</end>)?\s*$"#, options: [.caseInsensitive]) else {
            return false
        }
        let range = NSRange(text.startIndex..., in: text)
        return regex.firstMatch(in: text, options: [], range: range) != nil
    }

    private static func extractPercent(from body: String) -> Double? {
        guard let regex = try? NSRegularExpression(
            pattern: #"<loaderPercentage>\s*([\d.]+)\s*%?\s*>?\s*</loaderPercentage>"#,
            options: [.caseInsensitive]
        ) else { return nil }
        let range = NSRange(body.startIndex..., in: body)
        guard let match = regex.firstMatch(in: body, options: [], range: range),
              let numRange = Range(match.range(at: 1), in: body) else { return nil }
        return Double(body[numRange])
    }

    private static func extractDescription(from body: String) -> String? {
        guard let regex = try? NSRegularExpression(
            pattern: #"<description>(.*?)</description>"#,
            options: [.dotMatchesLineSeparators, .caseInsensitive]
        ) else { return nil }
        let range = NSRange(body.startIndex..., in: body)
        guard let match = regex.firstMatch(in: body, options: [], range: range),
              let descRange = Range(match.range(at: 1), in: body) else { return nil }
        return body[descRange].trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
