import AppKit
import UniformTypeIdentifiers

func appName(_ url: URL?) -> String {
    guard let url else { return "未设置" }
    let stem = url.deletingPathExtension().lastPathComponent
    let titles = [
        "wpsoffice": "WPS Office", "TextEdit": "文本编辑", "Preview": "预览", "Console": "控制台", "Books": "图书",
        "Music": "音乐", "Photos": "照片", "Archive Utility": "归档实用工具", "Dictionary": "词典", "Notes": "备忘录",
        "Calculator": "计算器", "Mail": "邮件", "Calendar": "日历",
    ]
    return titles[stem] ?? stem
}
func normalized(_ text: String) -> String {
    text.lowercased().filter { !$0.isWhitespace && $0 != "." && $0 != "-" }
}
func same(_ lhs: URL?, _ rhs: URL?) -> Bool {
    lhs?.standardizedFileURL.path == rhs?.standardizedFileURL.path
}
struct Format: Identifiable {
    let kind: UTType
    var id: String { kind.identifier }
    let group: String
    let symbol: String
    let title: String
    var suffixes: [String]
    var current: URL?
    var label: String { suffixes.map { "." + $0 }.joined(separator: "  ") }
    var searchText: String {
        let other = appName(current) == "Visual Studio Code" ? " vscode" : ""
        return normalized(
            label + " " + title + " " + group + " " + appName(current) + " "
                + (current?.lastPathComponent ?? "") + other)
    }
    mutating func include(_ ext: String) {
        if !suffixes.contains(ext) { suffixes.append(ext) }
    }
}
struct Change: Identifiable {
    let item: Format
    let target: URL
    var id: String { item.id }
}
struct Record: Codable {
    let id: String
    let ext: String
    let before: URL?
    let after: URL
    init(_ change: Change) {
        id = change.id
        ext = change.item.suffixes.first ?? ""
        before = change.item.current
        after = change.target
    }
}
struct Outcome: Identifiable {
    let change: Change
    let ok: Bool
    let message: String
    var id: String { change.id }
}
protocol Associations {
    func lookup(_ type: UTType) -> URL?
    func set(_ url: URL, for type: UTType) async throws
    func present(_ url: URL) -> Bool
}
struct MacAssociations: Associations {
    func lookup(_ type: UTType) -> URL? { NSWorkspace.shared.urlForApplication(toOpen: type) }
    func present(_ url: URL) -> Bool {
        url.isFileURL && url.pathExtension.lowercased() == "app" && Bundle(url: url)?.executableURL != nil
    }
    func set(_ url: URL, for type: UTType) async throws {
        try await NSWorkspace.shared.setDefaultApplication(at: url, toOpen: type)
    }
}
enum Formats {
    static func parse(_ text: String) -> (good: [String], bad: [String]) {
        var good: [String] = []
        var bad: [String] = []
        for raw in text.lowercased().split(whereSeparator: { $0.isWhitespace || "，,、；;".contains($0) }) {
            var value = String(raw)
            if value.hasPrefix("*.") {
                value.removeFirst(2)
            } else if value.hasPrefix(".") {
                value.removeFirst()
            }
            if value.range(of: #"^[\p{L}\p{N}_+\-]{1,64}$"#, options: .regularExpression) != nil,
                let type = UTType(filenameExtension: value), !type.conforms(to: .directory),
                !type.conforms(to: .application), value != "app"
            {
                if !good.contains(value) { good.append(value) }
            } else {
                bad.append(String(raw))
            }
        }
        return (good, bad)
    }
    static func build(extra: [String], service: Associations) -> [Format] {
        var items: [Format] = []
        var offsets = [String: Int]()
        let added = TypeGroup(
            title: "自定义", symbol: "plus.square.on.square", items: extra.map { ($0, "自定义格式") })
        for section in typeGroups + [added] {
            for (ext, label) in section.items {
                guard let kind = UTType(filenameExtension: ext), !kind.conforms(to: .directory) else {
                    continue
                }
                if let index = offsets[kind.identifier] {
                    items[index].include(ext)
                    continue
                }
                var item = Format(
                    kind: kind, group: section.title, symbol: section.symbol, title: label,
                    suffixes: [ext], current: service.lookup(kind))
                for alias in kind.tags[.filenameExtension] ?? [] where !alias.isEmpty && alias != "*" {
                    let lowered = alias.lowercased()
                    if UTType(filenameExtension: lowered)?.identifier == kind.identifier {
                        item.include(lowered)
                    }
                }
                offsets[item.id] = items.count
                items.append(item)
            }
        }
        return items
    }
    static func installed(for items: [Format]) -> (all: [URL], handlers: [String: Set<String>]) {
        let ws = NSWorkspace.shared
        let fm = FileManager.default
        var handlers = [String: Set<String>]()
        var apps = [String: URL]()
        func add(_ app: URL) {
            guard app.pathExtension.lowercased() == "app", app.path != Bundle.main.bundleURL.path,
                !app.path.contains("/AppTranslocation/"), !app.path.contains("/Contents/"),
                fm.fileExists(atPath: app.path)
            else { return }
            apps[app.standardizedFileURL.path] = app
        }
        for dir in [
            "/Applications", "/Applications/Utilities", "/System/Applications",
            "/System/Applications/Utilities",
            fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path,
        ] {
            let urls =
                (try? fm.contentsOfDirectory(
                    at: URL(fileURLWithPath: dir), includingPropertiesForKeys: nil,
                    options: [.skipsHiddenFiles])) ?? []
            for url in urls { add(url) }
        }
        for item in items {
            let urls = ws.urlsForApplications(toOpen: item.kind)
            handlers[item.id] = Set(urls.map { $0.standardizedFileURL.path })
            for url in urls { add(url) }
            if let url = item.current { add(url) }
        }
        return (
            apps.values.sorted { appName($0).localizedStandardCompare(appName($1)) == .orderedAscending },
            handlers
        )
    }
}
