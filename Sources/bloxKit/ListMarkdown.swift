import Foundation

public func parseListMarkdown(_ source: String) -> [ListItem] {
    var items: [ListItem] = []
    var inFence = false

    for rawLine in source.split(omittingEmptySubsequences: false, whereSeparator: { $0.isNewline }) {
        let trimmed = String(rawLine).trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
            inFence.toggle()
            continue
        }
        guard !inFence, !trimmed.isEmpty else { continue }
        guard !isThematicBreak(trimmed), !isHeading(trimmed) else { continue }

        var line = stripBlockquote(trimmed)
        var done = false
        if let task = stripTaskMarker(line) {
            line = task.text
            done = task.done
        } else if let bullet = stripBulletMarker(line) {
            line = bullet
        } else if let ordered = stripOrderedMarker(line) {
            line = ordered
        }

        let text = line.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { continue }
        items.append(ListItem(id: UUID(), text: text, done: done))
    }

    return items
}

private func isHeading(_ line: String) -> Bool {
    let hashes = line.prefix { $0 == "#" }
    guard (1...6).contains(hashes.count) else { return false }
    let rest = line.dropFirst(hashes.count)
    return rest.isEmpty || rest.first == " " || rest.first == "\t"
}

private func isThematicBreak(_ line: String) -> Bool {
    let compact = line.filter { $0 != " " && $0 != "\t" }
    guard compact.count >= 3, let first = compact.first, "-*_".contains(first) else { return false }
    return compact.allSatisfy { $0 == first }
}

private func stripBlockquote(_ line: String) -> String {
    var result = line
    while result.hasPrefix(">") {
        result = String(result.dropFirst()).trimmingCharacters(in: .whitespaces)
    }
    return result
}

private func stripTaskMarker(_ line: String) -> (text: String, done: Bool)? {
    let rest = stripBulletMarker(line) ?? line
    let chars = Array(rest)
    guard chars.count >= 3, chars[0] == "[", chars[2] == "]" else { return nil }
    guard chars[1] == " " || chars[1] == "x" || chars[1] == "X" else { return nil }
    let done = chars[1] == "x" || chars[1] == "X"
    let text = String(chars.dropFirst(3)).trimmingCharacters(in: .whitespaces)
    return (text, done)
}

private func stripBulletMarker(_ line: String) -> String? {
    guard let first = line.first, "-*+".contains(first) else { return nil }
    let rest = line.dropFirst()
    guard let space = rest.first, space == " " || space == "\t" else { return nil }
    return String(rest.dropFirst()).trimmingCharacters(in: .whitespaces)
}

private func stripOrderedMarker(_ line: String) -> String? {
    var index = line.startIndex
    while index < line.endIndex, line[index].isNumber {
        index = line.index(after: index)
    }
    guard index > line.startIndex, index < line.endIndex else { return nil }
    guard line[index] == "." || line[index] == ")" else { return nil }
    let afterMarker = line.index(after: index)
    guard afterMarker < line.endIndex, line[afterMarker] == " " || line[afterMarker] == "\t" else { return nil }
    return String(line[line.index(after: afterMarker)...]).trimmingCharacters(in: .whitespaces)
}
